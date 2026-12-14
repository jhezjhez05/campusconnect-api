sealed class AppException implements Exception {
  final String message;

  const AppException(this.message);

  @override
  String toString() => message;
}

// CLIENT ERRORS

class ClientException extends AppException {
  final int statusCode;
  final Map<String, dynamic>? errors;

  const ClientException(super.message, this.statusCode, {this.errors});
}

// SERVER ERRORS

class ServerException extends AppException {
  const ServerException(super.message);
}

// NETWORK ERRORS

class NetworkException extends AppException {
  const NetworkException(super.message);
}

// UNKNOWN ERRORS

class UnknownException extends AppException {
  const UnknownException(super.message);
}
