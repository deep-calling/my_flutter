class ApiException implements Exception {
  final String message;
  final int? code;
  ApiException(this.message, {this.code});

  @override
  String toString() => 'ApiException($code): $message';
}

class TokenExpiredException implements Exception {
  final String message;
  TokenExpiredException([this.message = 'Token失效，请重新登录']);

  @override
  String toString() => 'TokenExpiredException: $message';
}
