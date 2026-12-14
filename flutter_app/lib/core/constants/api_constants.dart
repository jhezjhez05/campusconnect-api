class ApiConstants {
  ApiConstants._();

  // API BASE URL FOR CHROME

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000/api',
  );

  static const String apiV1BaseUrl = '$baseUrl/v1';

  // STUDENT ENDPOINTS

  static const String students = '/v1/students';

  static String student(int id) => '/v1/students/$id';

  // AUTH ENDPOINTS

  static const String login = '/v1/auth/login';

  static const String logout = '/v1/auth/logout';

  static const String me = '/v1/auth/me';

  // PAGINATION

  static const int defaultPerPage = 10;
}
