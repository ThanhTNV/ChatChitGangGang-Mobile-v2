import 'dart:async';

import 'package:web_socket_channel/status.dart' as ws_status;
import 'package:web_socket_channel/web_socket_channel.dart';

import '../config/app_config.dart';
import '../../features/auth/application/oauth_session.dart';
import 'chat_ws_uri.dart';

/// Phase B: minimal realtime client — connect with query `access_token` per API docs.
///
/// Exponential backoff reconnect on abnormal close; cap attempts per [maxReconnectAttempts].
class ChatSocketClient {
  ChatSocketClient({
    required AppConfig config,
    required OAuthSession oauth,
    this.maxReconnectAttempts = 8,
  })  : _config = config,
        _oauth = oauth;

  final AppConfig _config;
  final OAuthSession _oauth;
  final int maxReconnectAttempts;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  int _attempt = 0;
  Timer? _reconnectTimer;
  bool _disposeRequested = false;

  final StreamController<ChatSocketStatus> _status =
      StreamController<ChatSocketStatus>.broadcast();

  Stream<ChatSocketStatus> get status => _status.stream;

  final StreamController<String> _messages = StreamController<String>.broadcast();

  Stream<String> get messages => _messages.stream;

  bool get isConnected => _channel != null;

  Future<void> connect() async {
    if (_disposeRequested) return;
    await _connectInternal(isReconnect: false);
  }

  Future<void> _connectInternal({required bool isReconnect}) async {
    if (_disposeRequested) return;
    if (!isReconnect) {
      _attempt = 0;
      _reconnectTimer?.cancel();
    }

    _status.add(ChatSocketStatus.connecting);

    final token = await _oauth.ensureValidAccessToken();
    if (token == null || token.isEmpty) {
      _status.add(ChatSocketStatus.error);
      return;
    }

    final uri = chatWebSocketUri(_config.wsBaseUrl, token);

    try {
      await _subscription?.cancel();
      await _channel?.sink.close(ws_status.normalClosure);
      _channel = WebSocketChannel.connect(uri);
      _attempt = 0;
      _status.add(ChatSocketStatus.connected);

      _subscription = _channel!.stream.listen(
        (dynamic data) {
          if (data is String) {
            _messages.add(data);
          } else {
            _messages.add(data.toString());
          }
        },
        onError: (_) {
          _status.add(ChatSocketStatus.error);
          _scheduleReconnect();
        },
        onDone: () {
          _status.add(ChatSocketStatus.disconnected);
          _channel = null;
          _scheduleReconnect();
        },
        cancelOnError: false,
      );
    } catch (_) {
      _status.add(ChatSocketStatus.error);
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    if (_disposeRequested) return;
    if (_attempt >= maxReconnectAttempts) {
      _status.add(ChatSocketStatus.error);
      return;
    }
    final delay = Duration(seconds: 1 << _attempt.clamp(0, 6));
    _attempt++;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(delay, () {
      if (_disposeRequested) return;
      _connectInternal(isReconnect: true);
    });
  }

  Future<void> disconnect() async {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _attempt = maxReconnectAttempts;
    await _subscription?.cancel();
    _subscription = null;
    await _channel?.sink.close(ws_status.normalClosure);
    _channel = null;
    _status.add(ChatSocketStatus.disconnected);
  }

  Future<void> dispose() async {
    _disposeRequested = true;
    _reconnectTimer?.cancel();
    await _subscription?.cancel();
    await _channel?.sink.close(ws_status.goingAway);
    _channel = null;
    await _status.close();
    await _messages.close();
  }
}

enum ChatSocketStatus {
  connecting,
  connected,
  disconnected,
  error,
}
