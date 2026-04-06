import 'package:dio/dio.dart';

import '../../features/auth/application/oauth_session.dart';

/// Attaches Bearer access token; on **401** refreshes once then retries (see [OAuthSession]).
class AuthInterceptor extends Interceptor {
  AuthInterceptor({required Dio dio, required OAuthSession oauth})
      : _dio = dio,
        _oauth = oauth;

  final Dio _dio;
  final OAuthSession _oauth;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    _oauth.ensureValidAccessToken().then((token) {
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
      handler.next(options);
    }).catchError((Object e, StackTrace st) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: e,
          stackTrace: st,
        ),
      );
    });
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final status = err.response?.statusCode;
    if (status != 401) {
      return handler.next(err);
    }
    if (err.requestOptions.extra['auth_retry'] == true) {
      await _oauth.signOut();
      return handler.next(err);
    }
    final refreshed = await _oauth.refreshAccessToken();
    if (!refreshed) {
      await _oauth.signOut();
      return handler.next(err);
    }
    final token = _oauth.currentAccessToken;
    if (token == null || token.isEmpty) {
      await _oauth.signOut();
      return handler.next(err);
    }
    final opts = err.requestOptions;
    opts.extra['auth_retry'] = true;
    opts.headers['Authorization'] = 'Bearer $token';
    try {
      final response = await _dio.fetch(opts);
      return handler.resolve(response);
    } catch (e) {
      if (e is DioException) {
        return handler.next(e);
      }
      return handler.next(err);
    }
  }
}
