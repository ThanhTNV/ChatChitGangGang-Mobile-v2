import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/chat_chit_app.dart';
import 'app/router.dart';
import 'core/auth/token_storage.dart';
import 'core/config/app_config.dart';
import 'core/providers.dart';
import 'features/auth/application/auth_refresh.dart';
import 'features/auth/application/oauth_session.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.fromEnvironment();
  final storage = TokenStorage();
  final auth = AuthRefresh();
  final oauth = OAuthSession(config: config, storage: storage, auth: auth);
  if (kIsWeb) {
    await oauth.completeOidcRedirectIfPresent();
  }
  await oauth.restoreOnLaunch();
  final router = createGoRouter(auth);

  runApp(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(config),
        authRefreshProvider.overrideWithValue(auth),
        oauthSessionProvider.overrideWithValue(oauth),
      ],
      child: ChatChitApp(router: router),
    ),
  );
}
