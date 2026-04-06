import '../../../core/config/app_config.dart';
import 'oidc_token_set.dart';

/// Non-web: [flutter_appauth] handles OIDC.
Future<OidcTokenSet?> tryCompleteOidcRedirect(AppConfig config) async => null;

Future<void> startOidcAuthorizationRedirectAsync(AppConfig config) async {
  throw UnsupportedError('Browser OIDC is only compiled for web targets.');
}

Future<OidcTokenSet?> refreshViaTokenEndpoint({
  required AppConfig config,
  required String refreshToken,
}) async =>
    null;
