import 'package:dio/dio.dart';
import '../../error/app_exception.dart';

class ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final appException = _mapError(err);
    handler.reject(
      DioException(
        requestOptions: err.requestOptions,
        response: err.response,
        type: err.type,
        error: appException,
        message: appException.message,
      ),
    );
  }

  AppException _mapError(DioException err) {
    switch (err.type) {
      case DioExceptionType.connectionTimeout:
        return AppException('Час з\'єднання вичерпано');
      case DioExceptionType.sendTimeout:
        return AppException('Час відправки вичерпано');
      case DioExceptionType.receiveTimeout:
        return AppException('Час отримання вичерпано');
      case DioExceptionType.badResponse:
        return _mapBadResponse(err);
      case DioExceptionType.cancel:
        return AppException('Запит скасовано');
      case DioExceptionType.connectionError:
        return AppException('Немає з\'єднання з сервером');
      case DioExceptionType.badCertificate:
        return AppException('Проблема з сертифікатом сервера');
      case DioExceptionType.unknown:
      default:
        return AppException('Невідома помилка: ${err.message}');
    }
  }

  AppException _mapBadResponse(DioException err) {
    final status = err.response?.statusCode;
    final data = err.response?.data;

    if (data is Map<String, dynamic>) {
      final serverMsg = data['error']?.toString();
      if (serverMsg != null && serverMsg.isNotEmpty) {
        return AppException(serverMsg, statusCode: status);
      }
    }

    switch (status) {
      case 400:
        return AppException('Некоректний запит', statusCode: status);
      case 401:
        return AppException('Невірний email або пароль', statusCode: status);
      case 403:
        return AppException('Доступ заборонено', statusCode: status);
      case 404:
        return AppException('Ресурс не знайдено', statusCode: status);
      case 422:
        return AppException('Помилка валідації', statusCode: status);
      case 429:
        return AppException('Забагато запитів', statusCode: status);
      default:
        if (status != null && status >= 500) {
          return AppException('Помилка сервера ($status)', statusCode: status);
        }
        return AppException('Помилка запиту ($status)', statusCode: status);
    }
  }
}