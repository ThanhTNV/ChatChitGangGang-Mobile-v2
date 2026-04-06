import 'package:chatchitganggang_mobile/app/chat_chit_app.dart';
import 'package:chatchitganggang_mobile/app/router.dart';
import 'package:chatchitganggang_mobile/core/auth/token_storage.dart';
import 'package:chatchitganggang_mobile/core/config/app_config.dart';
import 'package:chatchitganggang_mobile/core/config/app_flavor.dart';
import 'package:chatchitganggang_mobile/core/providers.dart';
import 'package:chatchitganggang_mobile/features/auth/application/auth_refresh.dart';
import 'package:chatchitganggang_mobile/features/auth/application/oauth_session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows Keycloak login', (WidgetTester tester) async {
    const config = AppConfig(
      flavor: AppFlavor.dev,
      oauthIssuer: '',
      oauthClientId: '',
      oauthRedirect: 'test://oauthredirect',
      apiBaseUrl: 'http://localhost:8080',
      wsBaseUrl: 'http://localhost:8080',
      livekitUrl: '',
    );
    final auth = AuthRefresh();
    final oauth = OAuthSession(
      config: config,
      storage: TokenStorage(),
      auth: auth,
    );
    final router = createGoRouter(auth);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(config),
          authRefreshProvider.overrideWithValue(auth),
          oauthSessionProvider.overrideWithValue(oauth),
        ],
        child: ChatChitApp(router: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Keycloak'), findsOneWidget);
  });
}
