import 'package:dio/dio.dart';
import 'package:web/web.dart' as web;

import '../../../core/config/app_config.dart';
import 'oidc_discovery.dart';
import 'oidc_pkce.dart';
import 'oidc_token_set.dart';

const _kVerifierKey = 'oidc_pkce_verifier';
const _kStateKey = 'oidc_state';

Future<OidcTokenSet?> tryCompleteOidcRedirect(AppConfig config) async {
  final uri = Uri.base;
  final code = uri.queryParameters['code'];
  final state = uri.queryParameters['state'];
  final error = uri.queryParameters['error'];
  if (error != null) {
    _clearPkceSession();
    _stripQueryFromUrl();
    throw StateError('OAuth error: $error ${uri.queryParameters['error_description'] ?? ''}');
  }
  if (code == null || state == null) return null;

  final storedState = web.window.sessionStorage.getItem(_kStateKey);
  final verifier = web.window.sessionStorage.getItem(_kVerifierKey);
  if (storedState == null || verifier == null || storedState != state) {
    return null;
  }

  final discovery = await OidcDiscoveryDocument.fetch(config);
  final dio = Dio();
  final response = await dio.post<Map<String, dynamic>>(
    discovery.tokenEndpoint.toString(),
    data: <String, dynamic>{
      'grant_type': 'authorization_code',
      'code': code,
      'redirect_uri': config.oauthRedirect,
      'client_id': config.oauthClientId,
      'code_verifier': verifier,
    },
    options: Options(
      contentType: Headers.formUrlEncodedContentType,
      headers: const <String, dynamic>{'Accept': 'application/json'},
    ),
  );

  final data = response.data;
  if (data == null) {
    throw StateError('Empty token response');
  }

  _clearPkceSession();
  _stripQueryFromUrl();

  return data.toOidcTokenSet();
}

/// Starts the browser redirect to Keycloak (call from an async `signIn`).
Future<void> startOidcAuthorizationRedirectAsync(AppConfig config) async {
  if (!config.oauthConfigured) {
    throw StateError('Set OAUTH_ISSUER, OAUTH_CLIENT_ID, OAUTH_REDIRECT via --dart-define');
  }
  if (!config.oauthRedirect.startsWith('http://') && !config.oauthRedirect.startsWith('https://')) {
    throw StateError(
      'Web login requires an http(s) OAUTH_REDIRECT. See README Web section.',
    );
  }

  final verifier = randomUrlSafeString(32);
  final challenge = codeChallengeS256(verifier);
  final state = randomUrlSafeString(16);

  web.window.sessionStorage.setItem(_kVerifierKey, verifier);
  web.window.sessionStorage.setItem(_kStateKey, state);

  final discovery = await OidcDiscoveryDocument.fetch(config);
  final auth = discovery.authorizationEndpoint;
  final qp = Map<String, String>.from(auth.queryParameters);
  qp['response_type'] = 'code';
  qp['client_id'] = config.oauthClientId;
  qp['redirect_uri'] = config.oauthRedirect;
  qp['scope'] = 'openid profile email';
  qp['state'] = state;
  qp['code_challenge'] = challenge;
  qp['code_challenge_method'] = 'S256';

  final authorizeUri = auth.replace(queryParameters: qp);
  web.window.location.assign(authorizeUri.toString());
}

Future<OidcTokenSet?> refreshViaTokenEndpoint({
  required AppConfig config,
  required String refreshToken,
}) async {
  final discovery = await OidcDiscoveryDocument.fetch(config);
  final dio = Dio();
  final response = await dio.post<Map<String, dynamic>>(
    discovery.tokenEndpoint.toString(),
    data: <String, dynamic>{
      'grant_type': 'refresh_token',
      'refresh_token': refreshToken,
      'client_id': config.oauthClientId,
    },
    options: Options(
      contentType: Headers.formUrlEncodedContentType,
      headers: const <String, dynamic>{'Accept': 'application/json'},
    ),
  );
  final data = response.data;
  if (data == null) return null;
  return data.toOidcTokenSet();
}

void _clearPkceSession() {
  web.window.sessionStorage.removeItem(_kVerifierKey);
  web.window.sessionStorage.removeItem(_kStateKey);
}

void _stripQueryFromUrl() {
  final loc = web.window.location;
  final path = loc.pathname;
  final search = loc.search;
  if (search.isEmpty) return;
  final base = '${loc.origin}$path';
  web.window.history.replaceState(null, '', base);
}
