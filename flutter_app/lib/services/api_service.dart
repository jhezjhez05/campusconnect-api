import 'package:dio/dio.dart';

import '../models/announcement.dart';
import '../models/event.dart';
import '../models/schedule.dart';
import '../core/constants/api_constants.dart';

import 'auth_interceptor.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();

  factory ApiService() => _instance;

  ApiService._internal() {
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

  // ANNOUNCEMENTS

  Future<List<Announcement>> getAnnouncements({
    String? category,
    bool? pinned,
  }) async {
    final params = <String, dynamic>{};

    if (category != null) {
      params['category'] = category;
    }

    if (pinned == true) {
      params['pinned'] = 'true';
    }

    final response = await _dio.get('/announcements', queryParameters: params);

    return (response.data['data'] as List)
        .map((j) => Announcement.fromJson(j))
        .toList();
  }

  Future<void> createAnnouncement(Map<String, dynamic> data) async {
    await _dio.post('/announcements', data: data);
  }

  Future<void> updateAnnouncement(int id, Map<String, dynamic> data) async {
    await _dio.put('/announcements/$id', data: data);
  }

  Future<void> deleteAnnouncement(int id) async {
    await _dio.delete('/announcements/$id');
  }

  // EVENTS

  Future<List<Event>> getEvents({String? category, String? status}) async {
    final params = <String, dynamic>{};

    if (category != null) {
      params['category'] = category;
    }

    if (status != null) {
      params['status'] = status;
    }

    final response = await _dio.get('/events', queryParameters: params);

    return (response.data['data'] as List)
        .map((j) => Event.fromJson(j))
        .toList();
  }

  Future<void> createEvent(Map<String, dynamic> data) async {
    await _dio.post('/events', data: data);
  }

  Future<void> updateEvent(int id, Map<String, dynamic> data) async {
    await _dio.put('/events/$id', data: data);
  }

  Future<void> deleteEvent(int id) async {
    await _dio.delete('/events/$id');
  }

  // RSVP

  Future<Map<String, dynamic>> rsvpToEvent(int eventId) async {
    final response = await _dio.post('/events/$eventId/rsvp');

    return response.data['data'] as Map<String, dynamic>;
  }

  // SCHEDULE

  Future<ScheduleData> getSchedule({int? userId}) async {
    final response = await _dio.get('/schedules', queryParameters: {
      'user_id': ?userId,
    });

    return ScheduleData.fromJson(response.data['data']);
  }

  Future<void> createSchedule(Map<String, dynamic> data) async {
    await _dio.post('/schedules', data: data);
  }

  Future<void> updateSchedule(int id, Map<String, dynamic> data) async {
    await _dio.put('/schedules/$id', data: data);
  }

  Future<void> deleteSchedule(int id) async {
    await _dio.delete('/schedules/$id');
  }

  // NOTIFICATIONS

  Future<Map<String, dynamic>> getNotifications({
    bool unreadOnly = false,
    String? type,
  }) async {
    final params = <String, dynamic>{};

    if (unreadOnly) {
      params['unread'] = 'true';
    }

    if (type != null) {
      params['type'] = type;
    }

    final response = await _dio.get('/notifications', queryParameters: params);

    return response.data['data'] as Map<String, dynamic>;
  }

  // MARK AS READ

  Future<void> markNotificationRead(int notificationId) async {
    await _dio.patch('/notifications/$notificationId/read');
  }

  // DELETE NOTIFICATION

  Future<void> deleteNotification(int notificationId) async {
    await _dio.delete('/notifications/$notificationId');
  }

  Future<void> createNotification(Map<String, dynamic> data) async {
    await _dio.post('/notifications', data: data);
  }

  Future<void> updateNotification(int id, Map<String, dynamic> data) async {
    await _dio.put('/notifications/$id', data: data);
  }

  Future<List<Map<String, dynamic>>> getUsers({String? search, String? role}) async {
    final response = await _dio.get('/users', queryParameters: {
      if (search != null && search.isNotEmpty) 'search': search,
      if (role != null && role.isNotEmpty) 'role': role,
    });
    return (response.data['data'] as List).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> createUser(Map<String, dynamic> data) async {
    final response = await _dio.post('/users', data: data);
    return response.data['data'] as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateUser(int id, Map<String, dynamic> data) async {
    final response = await _dio.put('/users/$id', data: data);
    return response.data['data'] as Map<String, dynamic>;
  }

  Future<void> deleteUser(int id) async {
    await _dio.delete('/users/$id');
  }
}

// ERROR HANDLING

String apiError(Object e, String fallback) {
  if (e is DioException) {
    if (e.type == DioExceptionType.connectionError) {
      return 'No internet connection. Check your WiFi.';
    }

    if (e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionTimeout) {
      return 'Connection timed out. Please try again.';
    }

    final data = e.response?.data;

    if (data is Map && data['message'] is String) {
      return data['message'] as String;
    }
  }

  return fallback;
}
