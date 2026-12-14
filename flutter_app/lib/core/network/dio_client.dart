import 'package:dio/dio.dart';

import '../constants/api_constants.dart';
import '../errors/app_exception.dart';

import '../../services/auth_interceptor.dart';

class DioClient {
  DioClient._();

  static final DioClient _instance = DioClient._();

  factory DioClient() => _instance;

  late final Dio _dio = _buildDio();

  Dio get dio => _dio;

  // BUILD DIO CLIENT

  Dio _buildDio() {
    final dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,

        connectTimeout: const Duration(seconds: 10),

        receiveTimeout: const Duration(seconds: 15),

        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );

    // EXISTING AUTH INTERCEPTOR FROM MODULE 14

    dio.interceptors.add(AuthInterceptor());

    // ERROR INTERCEPTOR

    dio.interceptors.add(
      InterceptorsWrapper(
        onError: (DioException e, handler) {
          handler.next(e.copyWith(error: mapError(e)));
        },
      ),
    );

    return dio;
  }

  // MAP DIO ERRORS TO APP EXCEPTIONS

  static AppException mapError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return const NetworkException(
          'Connection timed out. Check your network.',
        );

      case DioExceptionType.connectionError:
        return const NetworkException('Cannot connect to server.');

      case DioExceptionType.badResponse:
        final status = e.response?.statusCode ?? 0;

        final data = e.response?.data;

        final message = data is Map
            ? data['message']?.toString() ?? 'Server error'
            : 'Server error';

        final rawErrors = data is Map ? data['errors'] : null;

        final errors = rawErrors is Map
            ? Map<String, dynamic>.from(rawErrors)
            : null;

        if (status >= 500) {
          return ServerException(message);
        }

        return ClientException(message, status, errors: errors);

      default:
        return UnknownException(e.message ?? 'An unexpected error occurred.');
    }
  }
}
