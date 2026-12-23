import 'package:dio/dio.dart';

/// Where the API lives, given when the app is built or run:
/// `--dart-define=API_BASE_URL=http://10.0.2.2:8000`. It is never written in
/// the code. Empty means this build has no accounts.
const apiBaseUrl = String.fromEnvironment('API_BASE_URL');

/// A Dio client for `/api/v1`. [token] is asked for on every request, so a new
/// login is used straight away. [onUnauthorized] runs when the server answers
/// 401 to a request that carried a token (the token is wrong or revoked).
Dio createApiClient({
  required String baseUrl,
  required String? Function() token,
  required void Function() onUnauthorized,
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl.endsWith('/') ? '${baseUrl}api/v1' : '$baseUrl/api/v1',
      headers: {Headers.acceptHeader: Headers.jsonContentType},
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );
  dio.interceptors.add(
    AuthInterceptor(token: token, onUnauthorized: onUnauthorized),
  );
  return dio;
}

/// Adds `Authorization: Bearer <token>` when there is a token, and reports a
/// 401 on such a request.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({required this.token, required this.onUnauthorized});

  final String? Function() token;
  final void Function() onUnauthorized;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final current = token();
    if (current != null && !options.headers.containsKey('Authorization')) {
      options.headers['Authorization'] = 'Bearer $current';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final sentToken = err.requestOptions.headers.containsKey('Authorization');
    if (err.response?.statusCode == 401 && sentToken) onUnauthorized();
    handler.next(err);
  }
}
