import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../core/error/app_exception.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../shared/models/user.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthProvider extends ChangeNotifier {
  final DioClient _client;

  AuthStatus _status = AuthStatus.unknown;
  User? _user;
  bool _loading = false;
  String? _error;

  AuthProvider(this._client);

  AuthStatus get status => _status;
  User? get user => _user;
  bool get loading => _loading;
  String? get error => _error;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  int? get userId => _user?.id;

  Future<void> bootstrap() async {
    final token = await _client.tokenStorage.getAccessToken();
    if (token == null || token.isEmpty) {
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return;
    }
    try {
      await _loadProfile();
      _status = AuthStatus.authenticated;
    } catch (_) {
      await _client.tokenStorage.clear();
      _status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  Future<bool> login({
    required String email,
    required String password,
    bool rememberMe = true,
  }) async {
    _setLoading(true);
    _error = null;
    try {
      final res = await _client.dio.post(
        ApiEndpoints.login,
        data: {'email': email, 'password': password},
      );
      final body = res.data as Map<String, dynamic>;
      final token = body['token'] as String?;

      if (token == null || token.isEmpty) {
        _error = 'Сервер не повернув токен';
        return false;
      }

      await _client.tokenStorage.saveTokens(
        accessToken: token,
        refreshToken: token,
      );
      await _client.tokenStorage.saveRememberMe(rememberMe);

      await _loadProfile();
      _status = AuthStatus.authenticated;
      return true;
    } on DioException catch (e) {
      _error = _extractError(e);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> register({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _error = null;
    try {
      final res = await _client.dio.post(
        ApiEndpoints.register,
        data: {'email': email, 'password': password},
      );
      final body = res.data as Map<String, dynamic>;
      final token = body['token'] as String?;

      if (token == null || token.isEmpty) {
        _error = 'Сервер не повернув токен';
        return false;
      }

      await _client.tokenStorage.saveTokens(
        accessToken: token,
        refreshToken: token,
      );
      await _client.tokenStorage.saveRememberMe(true);

      await _loadProfile();
      _status = AuthStatus.authenticated;
      return true;
    } on DioException catch (e) {
      _error = _extractError(e);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> logout() async {
    await _client.tokenStorage.clear();
    _user = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  Future<void> _loadProfile() async {
    final res = await _client.dio.get(ApiEndpoints.userProfile);
    final body = res.data as Map<String, dynamic>;
    final data = body['data'] as Map<String, dynamic>? ?? body;
    _user = User.fromJson(data);
  }

  String _extractError(DioException e) {
    final appErr = e.error;
    if (appErr is AppException) return appErr.message;
    return e.message ?? 'Помилка мережі';
  }

  void _setLoading(bool value) {
    _loading = value;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}