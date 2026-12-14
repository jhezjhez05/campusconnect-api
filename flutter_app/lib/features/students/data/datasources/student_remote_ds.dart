import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/errors/app_exception.dart';

import '../models/student_model.dart';

class StudentRemoteDataSource {
  final Dio _dio = DioClient().dio;

  // HANDLE DIO ERRORS

  Future<T> _request<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DioException catch (e) {
      final error = e.error;

      if (error is AppException) {
        throw error;
      }

      throw DioClient.mapError(e);
    }
  }

  // GET ALL STUDENTS

  Future<Map<String, dynamic>> getStudents({int page = 1, String? search}) {
    return _request(() async {
      final response = await _dio.get(
        ApiConstants.students,
        queryParameters: {
          'page': page,
          'per_page': ApiConstants.defaultPerPage,
          if (search != null && search.isNotEmpty) 'search': search,
        },
      );

      final data = response.data as Map<String, dynamic>;

      final items = (data['data'] as List)
          .map((e) => StudentModel.fromJson(e as Map<String, dynamic>))
          .toList();

      final meta = data['meta'] as Map<String, dynamic>;

      return {
        'students': items,
        'total': meta['total'] as int,
        'last_page': meta['last_page'] as int,
      };
    });
  }

  // GET SINGLE STUDENT

  Future<StudentModel> getStudent(int id) {
    return _request(() async {
      final response = await _dio.get(ApiConstants.student(id));

      final json = response.data as Map<String, dynamic>;

      return StudentModel.fromJson(
        (json['data'] ?? json) as Map<String, dynamic>,
      );
    });
  }

  // CREATE STUDENT

  Future<StudentModel> createStudent(Map<String, dynamic> data) {
    return _request(() async {
      final response = await _dio.post(ApiConstants.students, data: data);

      return StudentModel.fromJson(
        response.data['data'] as Map<String, dynamic>,
      );
    });
  }

  // UPDATE STUDENT

  Future<StudentModel> updateStudent(int id, Map<String, dynamic> data) {
    return _request(() async {
      final response = await _dio.put(ApiConstants.student(id), data: data);

      return StudentModel.fromJson(
        response.data['data'] as Map<String, dynamic>,
      );
    });
  }

  // DELETE STUDENT

  Future<void> deleteStudent(int id) {
    return _request(() async {
      await _dio.delete(ApiConstants.student(id));
    });
  }
}
