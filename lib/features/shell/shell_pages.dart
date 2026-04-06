import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../auth/data/me_repository.dart';

class CallsPlaceholderPage extends StatelessWidget {
  const CallsPlaceholderPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const _PlaceholderScaffold(title: 'Calls', body: 'Phase D: LiveKit');
  }
}

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  bool _loadingMe = false;
  String? _meError;
  Map<String, dynamic>? _me;

  Future<void> _fetchMe() async {
    setState(() {
      _loadingMe = true;
      _meError = null;
    });
    try {
      final data = await ref.read(meRepositoryProvider).fetchMe();
      if (!mounted) return;
      setState(() {
        _me = data;
        _loadingMe = false;
      });
    } catch (e) {
      if (!mounted) return;
      final message = e is DioException
          ? '${e.response?.statusCode ?? ''} ${e.message ?? e}'.trim()
          : e.toString();
      setState(() {
        _meError = message;
        _loadingMe = false;
      });
    }
  }

  Future<void> _signOut() async {
    await ref.read(oauthSessionProvider).signOut();
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(appConfigProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            title: const Text('GET /v1/me'),
            subtitle: Text(
              _loadingMe
                  ? 'Loading…'
                  : _meError != null
                      ? _meError!
                      : _me == null
                          ? 'Tap refresh to load'
                          : const JsonEncoder.withIndent('  ').convert(_me),
            ),
            isThreeLine: true,
          ),
          FilledButton.tonal(
            onPressed: _loadingMe ? null : _fetchMe,
            child: const Text('Refresh profile'),
          ),
          const Divider(),
          ListTile(
            title: const Text('API base'),
            subtitle: Text(config.apiBaseUrl),
          ),
          ListTile(
            title: const Text('WebSocket base'),
            subtitle: Text(config.wsBaseUrl),
          ),
          ListTile(
            title: const Text('OAuth issuer'),
            subtitle: Text(config.oauthIssuer.isEmpty ? '(not set)' : config.oauthIssuer),
          ),
          ListTile(
            title: const Text('OAuth client id'),
            subtitle: Text(config.oauthClientId.isEmpty ? '(not set)' : config.oauthClientId),
          ),
          ListTile(
            title: const Text('OAuth redirect'),
            subtitle: Text(config.oauthRedirect),
          ),
          const Divider(),
          FilledButton.tonal(
            onPressed: _signOut,
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
  }
}

class _PlaceholderScaffold extends StatelessWidget {
  const _PlaceholderScaffold({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Text(body, textAlign: TextAlign.center),
      ),
    );
  }
}
