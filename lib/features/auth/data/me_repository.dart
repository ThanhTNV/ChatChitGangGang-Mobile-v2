import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';

final meRepositoryProvider = Provider<MeRepository>((ref) {
  return MeRepository(ref.watch(dioProvider));
});

class MeRepository {
  MeRepository(this._dio);

  final Dio _dio;

  /// `GET /v1/me` — requires valid Bearer token ([docs/keycloak-flutter.md]).
  Future<Map<String, dynamic>> fetchMe() async {
    final response = await _dio.get<Map<String, dynamic>>('/v1/me');
    final data = response.data;
    if (data == null) {
      throw StateError('Empty /v1/me response body');
    }
    return data;
  }
}
