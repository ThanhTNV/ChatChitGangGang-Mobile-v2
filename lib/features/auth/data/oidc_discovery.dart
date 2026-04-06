import 'package:dio/dio.dart';

import '../../../core/config/app_config.dart';

class OidcDiscoveryDocument {
  const OidcDiscoveryDocument({
    required this.authorizationEndpoint,
    required this.tokenEndpoint,
  });

  final Uri authorizationEndpoint;
  final Uri tokenEndpoint;

  static Future<OidcDiscoveryDocument> fetch(AppConfig config) async {
    final dio = Dio();
    final response = await dio.get<Map<String, dynamic>>(config.oidcDiscoveryUrl);
    final data = response.data;
    if (data == null) {
      throw StateError('Empty OIDC discovery response');
    }
    final auth = data['authorization_endpoint'];
    final token = data['token_endpoint'];
    if (auth is! String || token is! String) {
      throw StateError('discovery missing authorization_endpoint or token_endpoint');
    }
    return OidcDiscoveryDocument(
      authorizationEndpoint: Uri.parse(auth),
      tokenEndpoint: Uri.parse(token),
    );
  }
}
