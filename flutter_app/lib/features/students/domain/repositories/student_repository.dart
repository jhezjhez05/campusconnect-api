import '../entities/student.dart';

abstract interface class StudentRepository {
  // GET STUDENTS WITH PAGINATION

  Future<({List<Student> students, int total, int lastPage})> getStudents({
    int page = 1,
    String? search,
  });

  // GET SINGLE STUDENT

  Future<Student> getStudent(int id);

  // CREATE STUDENT

  Future<Student> createStudent(Map<String, dynamic> data);

  // UPDATE STUDENT

  Future<Student> updateStudent(int id, Map<String, dynamic> data);

  // DELETE STUDENT

  Future<void> deleteStudent(int id);
}
