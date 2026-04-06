import 'package:flutter_secure_storage/flutter_secure_storage.dart';

const _kAccess = 'oauth_access_token';
const _kRefresh = 'oauth_refresh_token';
const _kId = 'oauth_id_token';

class TokenStorage {
  TokenStorage([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  Future<void> write({
    required String accessToken,
    String? refreshToken,
    String? idToken,
  }) async {
    await _storage.write(key: _kAccess, value: accessToken);
    if (refreshToken != null) {
      await _storage.write(key: _kRefresh, value: refreshToken);
    }
    if (idToken != null) {
      await _storage.write(key: _kId, value: idToken);
    }
  }

  Future<StoredTokens?> read() async {
    final access = await _storage.read(key: _kAccess);
    if (access == null || access.isEmpty) return null;
    final refresh = await _storage.read(key: _kRefresh);
    final id = await _storage.read(key: _kId);
    return StoredTokens(
      accessToken: access,
      refreshToken: refresh,
      idToken: id,
    );
  }

  Future<void> clear() async {
    await _storage.delete(key: _kAccess);
    await _storage.delete(key: _kRefresh);
    await _storage.delete(key: _kId);
  }
}

class StoredTokens {
  const StoredTokens({
    required this.accessToken,
    this.refreshToken,
    this.idToken,
  });

  final String accessToken;
  final String? refreshToken;
  final String? idToken;
}
