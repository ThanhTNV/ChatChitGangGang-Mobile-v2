import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class ChatChitApp extends StatelessWidget {
  const ChatChitApp({required this.router, super.key});

  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'ChatChit',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      routerConfig: router,
    );
  }
}
