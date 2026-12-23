import 'package:dio/dio.dart';

import '../core/config.dart';
import 'token_storage.dart';

/// Single Dio instance used by every service.
/// Attaches `Authorization: Bearer <token>` when a JWT is stored.
class ApiClient {
  ApiClient(this._tokenStorage) {
    dio = Dio(
      BaseOptions(
        baseUrl: apiBaseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
        headers: {'Content-Type': 'application/json'},
        responseType: ResponseType.json,
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _tokenStorage.read();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
      ),
    );
  }

  final TokenStorage _tokenStorage;
  late final Dio dio;

  /// Turns any failure into a message that can be shown to the user.
  static String messageOf(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['error'] is String) {
        return data['error'] as String;
      }

      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return 'The request timed out. Please try again.';
        case DioExceptionType.connectionError:
          return 'Cannot reach the server. Check that the backend is running.';
        case DioExceptionType.badResponse:
          return 'The server returned an unexpected response.';
        default:
          return 'Something went wrong. Please try again.';
      }
    }
    return 'Something went wrong. Please try again.';
  }

  /// The API error `code` (e.g. MISSING_DELIVERY_DETAILS), if any.
  static String? codeOf(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['code'] is String) return data['code'] as String;
    }
    return null;
  }
}
