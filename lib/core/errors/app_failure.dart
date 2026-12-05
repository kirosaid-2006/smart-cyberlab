import 'package:firebase_auth/firebase_auth.dart';
import 'package:dio/dio.dart';

/// Unified error mapper converting low-level exceptions into clear user messages.
class AppFailure implements Exception {
  final String message;
  final String? code;

  const AppFailure(this.message, {this.code});

  @override
  String toString() => message;

  factory AppFailure.fromException(Object error) {
    if (error is AppFailure) return error;

    if (error is FirebaseAuthException) {
      return AppFailure(_mapAuthCode(error.code), code: error.code);
    }

    if (error is FirebaseException) {
      if (error.code == 'permission-denied') {
        return const AppFailure(
          'Access denied by security rules. You do not have permission for this action.',
          code: 'permission-denied',
        );
      }
      if (error.code == 'unavailable') {
        return const AppFailure(
          'Service temporarily unavailable. Offline cached data is being used.',
          code: 'unavailable',
        );
      }
      return AppFailure(error.message ?? 'Firebase error occurred.', code: error.code);
    }

    if (error is DioException) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return const AppFailure(
            'Request timed out. Please check your network and tap Retry.',
            code: 'timeout',
          );
        case DioExceptionType.connectionError:
          return const AppFailure(
            'No internet connection. Please reconnect and try again.',
            code: 'offline',
          );
        case DioExceptionType.badResponse:
          final status = error.response?.statusCode;
          if (status == 429) {
            return const AppFailure(
              'API rate limit / quota reached. Wait a moment and retry.',
              code: 'rate_limit',
            );
          }
          if (status == 401 || status == 403) {
            return const AppFailure(
              'Invalid or unauthorized API key. Check your key in Settings.',
              code: 'unauthorized',
            );
          }
          return AppFailure('Server returned HTTP $status.', code: 'http_$status');
        default:
          return const AppFailure('Network request failed. Please try again.');
      }
    }

    return AppFailure(error.toString().replaceFirst('Exception: ', ''));
  }

  static String _mapAuthCode(String code) {
    switch (code) {
      case 'user-not-found':
      case 'invalid-credential':
        return 'Invalid email or password.';
      case 'wrong-password':
        return 'Incorrect password.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'network-request-failed':
        return 'No internet connection. Unable to reach authentication server.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a bit before trying again.';
      default:
        return 'Authentication failed ($code).';
    }
  }
}
