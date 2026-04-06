import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/ws/chat_socket_client.dart';

/// Phase B: connect to `/v1/ws?access_token=…` and show raw frames ([docs/keycloak-flutter.md]).
class ChatsPage extends ConsumerStatefulWidget {
  const ChatsPage({super.key});

  @override
  ConsumerState<ChatsPage> createState() => _ChatsPageState();
}

class _ChatsPageState extends ConsumerState<ChatsPage> {
  StreamSubscription<ChatSocketStatus>? _statusSub;
  StreamSubscription<String>? _msgSub;

  ChatSocketStatus _status = ChatSocketStatus.disconnected;
  String _lastMessage = '';

  @override
  void initState() {
    super.initState();
    final client = ref.read(chatSocketClientProvider);
    _statusSub = client.status.listen((s) {
      if (mounted) setState(() => _status = s);
    });
    _msgSub = client.messages.listen((m) {
      if (!mounted) return;
      final clipped = m.length > 400 ? '${m.substring(0, 400)}…' : m;
      setState(() => _lastMessage = clipped);
    });
  }

  @override
  void dispose() {
    unawaited(_statusSub?.cancel());
    unawaited(_msgSub?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(appConfigProvider);
    final client = ref.watch(chatSocketClientProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Chats')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Status: ${_status.name}', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text('WS base: ${config.wsBaseUrl}', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 16),
            Row(
              children: [
                FilledButton(
                  onPressed: _status == ChatSocketStatus.connecting
                      ? null
                      : () => client.connect(),
                  child: const Text('Connect'),
                ),
                const SizedBox(width: 12),
                FilledButton.tonal(
                  onPressed: () => client.disconnect(),
                  child: const Text('Disconnect'),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text('Last message', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(12),
                  child: SelectableText(
                    _lastMessage.isEmpty ? '(none)' : _lastMessage,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
