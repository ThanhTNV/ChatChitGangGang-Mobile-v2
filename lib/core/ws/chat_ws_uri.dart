/// Builds `GET /v1/ws?access_token=…` as a **WebSocket** URI ([docs/keycloak-flutter.md]).
///
/// [httpBase] is the same origin as REST (e.g. `http://localhost:8080`). Path `/v1/ws` is appended;
/// override later with a `WS_PATH` define if the API differs.
Uri chatWebSocketUri(String httpBase, String accessToken) {
  final base = Uri.parse(httpBase);
  final scheme = base.scheme == 'https' ? 'wss' : 'ws';
  final rootPath = base.path.replaceAll(RegExp(r'/+$'), '');
  final wsPath = rootPath.isEmpty ? '/v1/ws' : '$rootPath/v1/ws';
  return Uri(
    scheme: scheme,
    host: base.host,
    port: base.hasPort ? base.port : null,
    path: wsPath,
    queryParameters: {'access_token': accessToken},
  );
}
