import 'package:dio/dio.dart';

class AppException implements Exception {
  final String message;
  final int? statusCode;
  final DioExceptionType? type;

  AppException(this.message, {this.statusCode, this.type});

  @override
  String toString() => message;
}