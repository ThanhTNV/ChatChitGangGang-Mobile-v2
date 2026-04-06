import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';
import 'auth_interceptor.dart';

/// REST client: base URL from [AppConfig], Bearer + refresh via [AuthInterceptor].
final dioProvider = Provider<Dio>((ref) {
  final config = ref.watch(appConfigProvider);
  final oauth = ref.watch(oauthSessionProvider);
  final dio = Dio(
    BaseOptions(
      baseUrl: config.apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );
  dio.interceptors.add(AuthInterceptor(dio: dio, oauth: oauth));
  return dio;
});
