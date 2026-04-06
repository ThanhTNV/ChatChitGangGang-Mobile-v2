import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config/app_config.dart';
import 'ws/chat_socket_client.dart';
import '../features/auth/application/auth_refresh.dart';
import '../features/auth/application/oauth_session.dart';

final appConfigProvider = Provider<AppConfig>(
  (ref) => throw StateError('appConfigProvider must be overridden in main()'),
);

final authRefreshProvider = Provider<AuthRefresh>(
  (ref) => throw StateError('authRefreshProvider must be overridden in main()'),
);

final oauthSessionProvider = Provider<OAuthSession>(
  (ref) => throw StateError('oauthSessionProvider must be overridden in main()'),
);

/// Realtime chat socket (`/v1/ws?access_token=…`). Disposed when the provider is torn down.
final chatSocketClientProvider = Provider<ChatSocketClient>((ref) {
  final config = ref.watch(appConfigProvider);
  final oauth = ref.watch(oauthSessionProvider);
  final client = ChatSocketClient(config: config, oauth: oauth);
  ref.onDispose(client.dispose);
  return client;
});
