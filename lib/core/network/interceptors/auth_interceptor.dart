import 'package:dio/dio.dart';
import '../../storage/token_storage.dart';
import '../api_endpoints.dart';

class AuthInterceptor extends Interceptor {
  final TokenStorage _tokenStorage;

  AuthInterceptor(this._tokenStorage);

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.uri.host == 'reqres.in') {
      options.headers[ApiEndpoints.apiKeyHeader] = ApiEndpoints.apiKey;
    }

    final isAuthEndpoint = options.path == ApiEndpoints.login ||
        options.path == ApiEndpoints.register;

    if (!isAuthEndpoint) {
      final token = await _tokenStorage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }

    super.onRequest(options, handler);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    super.onError(err, handler);
  }
}