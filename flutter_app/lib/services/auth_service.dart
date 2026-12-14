import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth_interceptor.dart';
import '../features/students/data/datasources/student_local_ds.dart';
import '../core/constants/api_constants.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();

  factory AuthService() => _instance;

  AuthService._internal() {
    _init();
  }

  late final Dio _dio;

  void _init() {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.apiV1BaseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );

    _dio.interceptors.add(AuthInterceptor());
  }

  // LOGIN

  Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await _dio.post(
      '/auth/login',
      data: {'email': email, 'password': password},
    );

    final data = response.data['data'] as Map<String, dynamic>;

    await _saveAuthData(data);

    return data['user'] as Map<String, dynamic>;
  }

  // REGISTER

  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    String? studentId,
  }) async {
    final response = await _dio.post(
      '/auth/register',
      data: {
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': password,
        if (studentId != null && studentId.isNotEmpty) 'student_id': studentId,
      },
    );

    final data = response.data['data'] as Map<String, dynamic>;

    await _saveAuthData(data);

    return data['user'] as Map<String, dynamic>;
  }

  // GET CURRENT USER

  Future<Map<String, dynamic>> getMe({
    bool redirectOnUnauthorized = true,
  }) async {
    final response = await _dio.get(
      '/auth/me',
      options: Options(extra: {'skipAuthRedirect': !redirectOnUnauthorized}),
    );

    final user = response.data['data'] as Map<String, dynamic>;

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('user_data', jsonEncode(user));

    return user;
  }

  // LOGOUT

  Future<void> logout() async {
    try {
      await _dio.post(
        '/auth/logout',
        options: Options(extra: {'skipAuthRedirect': true}),
      );
    } catch (_) {
      // Clear local session even if the API fails.
    }

    await clearAuthData();
  }

  // UPDATE PROFILE

  Future<Map<String, dynamic>> updateProfile({
    String? name,
    String? studentId,
  }) async {
    final response = await _dio.put(
      '/auth/profile',
      data: {'name': name, 'student_id': studentId},
    );

    final user = response.data['data'] as Map<String, dynamic>;

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('user_data', jsonEncode(user));

    return user;
  }

  // GET CACHED USER

  Future<Map<String, dynamic>?> getCachedUser() async {
    final prefs = await SharedPreferences.getInstance();

    final json = prefs.getString('user_data');

    return json != null ? jsonDecode(json) as Map<String, dynamic> : null;
  }

  // SAVE AUTHENTICATION DATA

  Future<void> _saveAuthData(Map<String, dynamic> data) async {
    await StudentLocalDataSource().clearCache();
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('auth_token', data['token'] as String);

    await prefs.setString('user_data', jsonEncode(data['user']));
  }

  // CLEAR AUTHENTICATION DATA

  Future<void> clearAuthData() async {
    await StudentLocalDataSource().clearCache();
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove('auth_token');
    await prefs.remove('user_data');
  }
}
