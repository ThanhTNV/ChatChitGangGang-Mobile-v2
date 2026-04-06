import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter_appauth/flutter_appauth.dart';

import '../../../core/auth/jwt_exp.dart';
import '../../../core/auth/token_storage.dart';
import '../../../core/config/app_config.dart';
import '../data/oidc_token_set.dart';
import '../data/oidc_web_login_stub.dart'
    if (dart.library.html) '../data/oidc_web_login_web.dart' as oidc_web;
import 'auth_refresh.dart';

/// Keycloak OIDC (PKCE) + secure token storage. See [docs/keycloak-flutter.md].
///
/// **Web:** [flutter_appauth] does not implement `authorizeAndExchangeCode` on web;
/// this class uses a browser redirect + token endpoint exchange ([oidc_web_login_web.dart]).
class OAuthSession {
  OAuthSession({
    required AppConfig config,
    required TokenStorage storage,
    required AuthRefresh auth,
    FlutterAppAuth? appAuth,
  })  : _config = config,
        _storage = storage,
        _auth = auth,
        _appAuth = appAuth ?? FlutterAppAuth();

  final AppConfig _config;
  final TokenStorage _storage;
  final AuthRefresh _auth;
  final FlutterAppAuth _appAuth;

  String? _accessToken;
  bool _refreshing = false;

  /// In-memory access token (also persisted). Used after refresh for Dio retry.
  String? get currentAccessToken => _accessToken;

  /// Call from [main] on **web** before [restoreOnLaunch] to finish the code→token step.
  Future<void> completeOidcRedirectIfPresent() async {
    if (!kIsWeb) return;
    try {
      final tokens = await oidc_web.tryCompleteOidcRedirect(_config);
      if (tokens == null) return;
      await _persistTokens(tokens);
    } catch (e, _) {
      debugPrint('OIDC redirect handling failed: $e');
    }
  }

  Future<void> restoreOnLaunch() async {
    final tokens = await _storage.read();
    if (tokens == null) {
      _auth.setSignedIn(false);
      return;
    }
    if (accessTokenLooksValid(tokens.accessToken)) {
      _accessToken = tokens.accessToken;
      _auth.setSignedIn(true);
      return;
    }
    final refresh = tokens.refreshToken;
    if (refresh != null && refresh.isNotEmpty) {
      final ok = await refreshAccessToken();
      if (ok) {
        _auth.setSignedIn(true);
        return;
      }
    }
    await signOut();
  }

  Future<void> signIn() async {
    if (!_config.oauthConfigured) {
      throw StateError('Set OAUTH_ISSUER, OAUTH_CLIENT_ID, OAUTH_REDIRECT via --dart-define');
    }
    if (kIsWeb) {
      await oidc_web.startOidcAuthorizationRedirectAsync(_config);
      return;
    }

    final result = await _appAuth.authorizeAndExchangeCode(
      AuthorizationTokenRequest(
        _config.oauthClientId,
        _config.oauthRedirect,
        discoveryUrl: _config.oidcDiscoveryUrl,
        scopes: ['openid', 'profile', 'email'],
      ),
    );
    final access = result.accessToken;
    if (access == null || access.isEmpty) {
      throw StateError('Token response missing access_token');
    }
    await _persistTokens(
      OidcTokenSet(
        accessToken: access,
        refreshToken: result.refreshToken,
        idToken: result.idToken,
      ),
    );
  }

  Future<void> _persistTokens(OidcTokenSet tokens) async {
    _accessToken = tokens.accessToken;
    await _storage.write(
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
      idToken: tokens.idToken,
    );
    _auth.setSignedIn(true);
  }

  /// Returns a usable access token, refreshing when expired/near-expiry when possible.
  Future<String?> ensureValidAccessToken() async {
    if (_accessToken != null && accessTokenLooksValid(_accessToken!)) {
      return _accessToken;
    }
    final stored = await _storage.read();
    if (stored != null && accessTokenLooksValid(stored.accessToken)) {
      _accessToken = stored.accessToken;
      return _accessToken;
    }
    final ok = await refreshAccessToken();
    return ok ? _accessToken : null;
  }

  Future<bool> refreshAccessToken() async {
    while (_refreshing) {
      await Future<void>.delayed(const Duration(milliseconds: 30));
    }
    _refreshing = true;
    try {
      final tokens = await _storage.read();
      final refresh = tokens?.refreshToken;
      if (refresh == null || refresh.isEmpty) return false;
      if (!_config.oauthConfigured) return false;

      if (kIsWeb) {
        final next = await oidc_web.refreshViaTokenEndpoint(
          config: _config,
          refreshToken: refresh,
        );
        if (next == null) return false;
        _accessToken = next.accessToken;
        await _storage.write(
          accessToken: next.accessToken,
          refreshToken: next.refreshToken ?? refresh,
          idToken: next.idToken ?? tokens?.idToken,
        );
        return true;
      }

      final result = await _appAuth.token(
        TokenRequest(
          _config.oauthClientId,
          _config.oauthRedirect,
          refreshToken: refresh,
          discoveryUrl: _config.oidcDiscoveryUrl,
        ),
      );
      final access = result.accessToken;
      if (access == null || access.isEmpty) return false;
      _accessToken = access;
      await _storage.write(
        accessToken: access,
        refreshToken: result.refreshToken ?? refresh,
        idToken: result.idToken ?? tokens?.idToken,
      );
      return true;
    } catch (_) {
      return false;
    } finally {
      _refreshing = false;
    }
  }

  Future<void> signOut() async {
    _accessToken = null;
    await _storage.clear();
    _auth.setSignedIn(false);
  }
}
