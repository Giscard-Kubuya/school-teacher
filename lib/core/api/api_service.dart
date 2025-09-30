import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Base API service for all modules to communicate with Laravel backend
/// Provides standardized HTTP methods and error handling
class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  static ApiService get instance => _instance;

  // TODO: Move to config file or environment variables
  static const String baseUrl = 'http://127.0.0.1:8001/api';
  static const Duration timeout = Duration(seconds: 30);

  /// Make GET request
  Future<ApiResponse<T>> get<T>(
    String endpoint, {
    Map<String, String>? queryParams,
    Map<String, String>? headers,
  }) async {
    try {
      final uri = _buildUri(endpoint, queryParams);
      debugPrint('🌐 GET: $uri');

      final response = await http
          .get(
            uri,
            headers: _buildHeaders(headers),
          )
          .timeout(timeout);

      return _handleResponse<T>(response);
    } catch (e) {
      debugPrint('❌ GET Error: $e');
      return ApiResponse.error('Network error: $e');
    }
  }

  /// Make POST request
  Future<ApiResponse<T>> post<T>(
    String endpoint, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    try {
      final uri = _buildUri(endpoint);
      debugPrint('🌐 POST: $uri');
      debugPrint('📤 Body: ${jsonEncode(body)}');

      final response = await http
          .post(
            uri,
            headers: _buildHeaders(headers),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(timeout);

      return _handleResponse<T>(response);
    } catch (e) {
      debugPrint('❌ POST Error: $e');
      return ApiResponse.error('Network error: $e');
    }
  }

  /// Make PUT request
  Future<ApiResponse<T>> put<T>(
    String endpoint, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    try {
      final uri = _buildUri(endpoint);
      debugPrint('🌐 PUT: $uri');
      debugPrint('📤 Body: ${jsonEncode(body)}');

      final response = await http
          .put(
            uri,
            headers: _buildHeaders(headers),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(timeout);

      return _handleResponse<T>(response);
    } catch (e) {
      debugPrint('❌ PUT Error: $e');
      return ApiResponse.error('Network error: $e');
    }
  }

  /// Make DELETE request
  Future<ApiResponse<T>> delete<T>(
    String endpoint, {
    Map<String, String>? headers,
  }) async {
    try {
      final uri = _buildUri(endpoint);
      debugPrint('🌐 DELETE: $uri');

      final response = await http
          .delete(
            uri,
            headers: _buildHeaders(headers),
          )
          .timeout(timeout);

      return _handleResponse<T>(response);
    } catch (e) {
      debugPrint('❌ DELETE Error: $e');
      return ApiResponse.error('Network error: $e');
    }
  }

  /// Check if API is reachable
  Future<bool> checkConnectivity() async {
    try {
      final response = await get('/health');
      return response.success;
    } catch (e) {
      debugPrint('🔌 Connectivity check failed: $e');
      return false;
    }
  }

  /// Build URI with query parameters
  Uri _buildUri(String endpoint, [Map<String, String>? queryParams]) {
    final uri = Uri.parse('$baseUrl$endpoint');
    if (queryParams != null && queryParams.isNotEmpty) {
      return uri.replace(queryParameters: queryParams);
    }
    return uri;
  }

  /// Build headers with default Content-Type
  Map<String, String> _buildHeaders(Map<String, String>? customHeaders) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (customHeaders != null) {
      headers.addAll(customHeaders);
    }

    return headers;
  }

  /// Handle HTTP response and convert to ApiResponse
  ApiResponse<T> _handleResponse<T>(http.Response response) {
    debugPrint('📥 Response [${response.statusCode}]: ${response.body}');

    try {
      final data = jsonDecode(response.body);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return ApiResponse<T>.success(data);
      } else {
        final errorMessage =
            data['message'] ?? data['error'] ?? 'Unknown error';
        return ApiResponse<T>.error(errorMessage,
            statusCode: response.statusCode);
      }
    } catch (e) {
      debugPrint('❌ JSON decode error: $e');
      return ApiResponse<T>.error('Invalid response format');
    }
  }
}

/// Standardized API response wrapper
class ApiResponse<T> {
  final bool success;
  final T? data;
  final String? error;
  final int? statusCode;

  ApiResponse._({
    required this.success,
    this.data,
    this.error,
    this.statusCode,
  });

  factory ApiResponse.success(T data) {
    return ApiResponse._(
      success: true,
      data: data,
    );
  }

  factory ApiResponse.error(String error, {int? statusCode}) {
    return ApiResponse._(
      success: false,
      error: error,
      statusCode: statusCode,
    );
  }

  @override
  String toString() {
    if (success) {
      return 'ApiResponse.success(data: $data)';
    } else {
      return 'ApiResponse.error(error: $error, statusCode: $statusCode)';
    }
  }
}

/// Network connectivity states
enum ConnectivityState {
  connected,
  disconnected,
  checking,
}

/// Helper extension for easier error handling
extension ApiResponseExtension<T> on ApiResponse<T> {
  /// Get data or throw exception if error
  T get dataOrThrow {
    if (success && data != null) {
      return data!;
    }
    throw Exception(error ?? 'Unknown API error');
  }

  /// Get data or return default value
  T dataOrDefault(T defaultValue) {
    return success && data != null ? data! : defaultValue;
  }

  /// Check if error is due to network issues
  bool get isNetworkError {
    return !success && (statusCode == null || statusCode! >= 500);
  }

  /// Check if error is due to client issues (4xx)
  bool get isClientError {
    return !success &&
        statusCode != null &&
        statusCode! >= 400 &&
        statusCode! < 500;
  }
}
