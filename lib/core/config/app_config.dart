import 'app_flavor.dart';

/// Runtime configuration from `--dart-define` (no secrets in repo).
///
/// Keys: `FLAVOR`, `OAUTH_ISSUER`, `OAUTH_CLIENT_ID`, `OAUTH_REDIRECT`,
/// `API_BASE_URL`, `WS_BASE_URL`, `LIVEKIT_URL`.
///
/// Default **`OAUTH_CLIENT_ID`** is `internal-comm-api` when not passed via `--dart-define`.
class AppConfig {
  const AppConfig({
    required this.flavor,
    required this.oauthIssuer,
    required this.oauthClientId,
    required this.oauthRedirect,
    required this.apiBaseUrl,
    required this.wsBaseUrl,
    required this.livekitUrl,
  });

  final AppFlavor flavor;
  final String oauthIssuer;
  final String oauthClientId;

  /// Must match a **Valid redirect URI** on the Keycloak client (e.g. `com.example.app:/oauthredirect`).
  final String oauthRedirect;
  final String apiBaseUrl;
  final String wsBaseUrl;
  final String livekitUrl;

  factory AppConfig.fromEnvironment() {
    const flavorRaw = String.fromEnvironment('FLAVOR', defaultValue: 'dev');
    return AppConfig(
      flavor: appFlavorFromString(flavorRaw),
      oauthIssuer: const String.fromEnvironment('OAUTH_ISSUER', defaultValue: ''),
      oauthClientId: const String.fromEnvironment(
        'OAUTH_CLIENT_ID',
        defaultValue: 'internal-comm-api',
      ),
      oauthRedirect: const String.fromEnvironment(
        'OAUTH_REDIRECT',
        defaultValue: 'com.example.chatchitganggang_mobile://oauthredirect',
      ),
      apiBaseUrl: const String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'http://localhost:8080',
      ),
      wsBaseUrl: const String.fromEnvironment(
        'WS_BASE_URL',
        defaultValue: 'http://localhost:8080',
      ),
      livekitUrl: const String.fromEnvironment('LIVEKIT_URL', defaultValue: ''),
    );
  }

  String get oidcDiscoveryUrl {
    final base = oauthIssuer.endsWith('/') ? oauthIssuer.substring(0, oauthIssuer.length - 1) : oauthIssuer;
    return '$base/.well-known/openid-configuration';
  }

  bool get oauthConfigured =>
      oauthIssuer.isNotEmpty && oauthClientId.isNotEmpty && oauthRedirect.isNotEmpty;
}
