class OidcTokenSet {
  const OidcTokenSet({
    required this.accessToken,
    this.refreshToken,
    this.idToken,
  });

  final String accessToken;
  final String? refreshToken;
  final String? idToken;
}

extension OidcTokenResponseX on Map<String, dynamic> {
  OidcTokenSet toOidcTokenSet() {
    final access = this['access_token'];
    if (access is! String || access.isEmpty) {
      throw StateError('token response missing access_token');
    }
    final refresh = this['refresh_token'];
    final id = this['id_token'];
    return OidcTokenSet(
      accessToken: access,
      refreshToken: refresh is String ? refresh : null,
      idToken: id is String ? id : null,
    );
  }
}
