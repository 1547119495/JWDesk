// lib/exceptions/token_expired_exception.dart
class TokenExpiredException implements Exception {
  final String message;
  TokenExpiredException(this.message);
}