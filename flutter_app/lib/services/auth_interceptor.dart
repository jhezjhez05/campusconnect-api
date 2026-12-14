import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app/router.dart';

class AuthInterceptor extends Interceptor {
  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');

    final isPublic =
        options.path == '/auth/login' || options.path == '/auth/register';

    if (!isPublic && token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }

    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final path = err.requestOptions.path;

    final isPublic = path == '/auth/login' || path == '/auth/register';

    if (err.response?.statusCode == 401 && !isPublic) {
      final prefs = await SharedPreferences.getInstance();

      await prefs.remove('auth_token');
      await prefs.remove('user_data');

      final skipRedirect = err.requestOptions.extra['skipAuthRedirect'] == true;

      if (!skipRedirect) {
        appRouter.go('/login');
      }
    }

    handler.next(err);
  }
}
