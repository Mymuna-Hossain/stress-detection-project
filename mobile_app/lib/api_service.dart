import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiException implements Exception {
  final String message;
  const ApiException(this.message);

  @override
  String toString() => message;
}

class ApiService {
  // Online Django Backend URL
  static const String baseUrl =
      'https://stress-detection-backend-1.onrender.com';

  static final http.Client _client = http.Client();
  static const Duration _requestTimeout = Duration(seconds: 60);

  // Safely decode JSON so HTML wake-up/error pages don't throw FormatException
  static dynamic _tryDecodeJson(String body) {
    try {
      return jsonDecode(body);
    } catch (_) {
      return null;
    }
  }

  static String _formatError(String context, http.Response response) {
    if (context == 'login' && response.statusCode == 401) {
      return 'Invalid username or password. Please try again.';
    }
    if (response.statusCode == 401) {
      return 'Your session has expired. Please log in again.';
    }
    if (response.statusCode == 502 || response.statusCode == 503) {
      return 'Service is starting up. Please wait a moment and try again.';
    }
    if (response.statusCode >= 500) {
      return 'Something went wrong on our end. Please try again in a moment.';
    }

    final decoded = _tryDecodeJson(response.body);
    if (decoded is Map) {
      if (decoded['error'] is String && (decoded['error'] as String).isNotEmpty) {
        return decoded['error'] as String;
      }
      if (decoded['detail'] is String && (decoded['detail'] as String).isNotEmpty) {
        return decoded['detail'] as String;
      }
      for (final value in decoded.values) {
        if (value is List && value.isNotEmpty) {
          return value.first.toString();
        }
        if (value is String && value.isNotEmpty) {
          return value;
        }
      }
    }

    return 'Something went wrong. Please try again.';
  }

  static Future<http.Response> _send(Future<http.Response> request) async {
    try {
      return await request.timeout(_requestTimeout);
    } on TimeoutException {
      throw const ApiException('Connection timed out. Please try again.');
    } on http.ClientException {
      throw const ApiException(
        'No internet connection. Please check your network and try again.',
      );
    }
  }

  // Execute an authenticated request; if access token expired (401), refresh and retry once
  static Future<http.Response> _sendAuthenticated(
    Future<http.Response> Function(Map<String, String> headers) requestBuilder,
  ) async {
    var response = await _send(requestBuilder(await getAuthHeaders()));

    if (response.statusCode == 401) {
      final refreshed = await refreshAccessToken();
      if (refreshed) {
        response = await _send(requestBuilder(await getAuthHeaders()));
      }
      if (response.statusCode == 401) {
        await logout();
        throw const ApiException(
          'Your session has expired. Please log in again.',
        );
      }
    }

    return response;
  }

  // Wake up Render backend silently in the background when the app starts
  static Future<void> warmUpServer() async {
    try {
      await _client
          .get(Uri.parse('$baseUrl/api/health/'))
          .timeout(_requestTimeout);
    } catch (_) {
      // Ignore warm-up errors; real requests will surface errors to the user
    }
  }

  // Save JWT tokens after login/refresh
  static Future<void> saveTokens({
    required String access,
    required String refresh,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('access_token', access);
    await prefs.setString('refresh_token', refresh);
  }

  // Get saved access token
  static Future<String?> getAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  // Get saved refresh token
  static Future<String?> getRefreshToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('refresh_token');
  }

  // Exchange refresh token for a new access token
  static Future<bool> refreshAccessToken() async {
    final refreshToken = await getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      return false;
    }

    try {
      final response = await _send(
        _client.post(
          Uri.parse('$baseUrl/api/token/refresh/'),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({'refresh': refreshToken}),
        ),
      );

      if (response.statusCode == 200) {
        final data = _tryDecodeJson(response.body);
        if (data is Map && data['access'] is String) {
          final newAccess = data['access'] as String;
          final newRefresh =
              data['refresh'] is String ? data['refresh'] as String : refreshToken;
          await saveTokens(access: newAccess, refresh: newRefresh);
          return true;
        }
      }
    } catch (_) {
      // Treat refresh failure as expired session
    }

    return false;
  }

  // Get authorization headers
  static Future<Map<String, String>> getAuthHeaders() async {
    final token = await getAccessToken();

    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // Register new user
  static Future<Map<String, dynamic>> register({
    required String username,
    required String email,
    required String password,
  }) async {
    final url = Uri.parse('$baseUrl/api/register/');

    final response = await _send(
      _client.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'username': username,
          'email': email,
          'password': password,
        }),
      ),
    );

    final data = _tryDecodeJson(response.body);

    if (response.statusCode == 201 && data is Map) {
      return Map<String, dynamic>.from(data);
    } else {
      throw ApiException(_formatError('register', response));
    }
  }

  // Login user and save tokens
  static Future<Map<String, dynamic>> login({
    required String username,
    required String password,
  }) async {
    final url = Uri.parse('$baseUrl/api/login/');

    final response = await _send(
      _client.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'username': username,
          'password': password,
        }),
      ),
    );

    final data = _tryDecodeJson(response.body);

    if (response.statusCode == 200 && data is Map) {
      final access = data['access'];
      final refresh = data['refresh'];

      if (access == null || refresh == null) {
        throw const ApiException('Unable to sign in right now. Please try again.');
      }

      await saveTokens(
        access: access,
        refresh: refresh,
      );

      return Map<String, dynamic>.from(data);
    } else {
      throw ApiException(_formatError('login', response));
    }
  }

  // Logout user
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('access_token');
    await prefs.remove('refresh_token');
  }

  // Get previous stress reports
  static Future<List<dynamic>> getReports() async {
    final url = Uri.parse('$baseUrl/api/stress/');

    final response = await _sendAuthenticated(
      (headers) => _client.get(url, headers: headers),
    );

    if (response.statusCode == 200) {
      final data = _tryDecodeJson(response.body);

      if (data is List) {
        return data;
      }

      if (data is Map && data['results'] is List) {
        return data['results'];
      }

      throw const ApiException(
        'Unable to load your history right now. Please try again.',
      );
    } else {
      throw ApiException(_formatError('history', response));
    }
  }

  // Send typing features to Django
  static Future<Map<String, dynamic>> analyzeTyping({
    required double charsPerSec,
    required double mistakesPerChar,
    required double difficultyScore,
    required double wordMistakeRate,
    required double accuracyPercent,
    required double sleepHours,
  }) async {
    final url = Uri.parse('$baseUrl/api/typing-analysis/');

    final response = await _send(
      _client.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'chars_per_sec': charsPerSec,
          'mistakes_per_char': mistakesPerChar,
          'difficulty_score': difficultyScore,
          'word_mistake_rate': wordMistakeRate,
          'accuracy_percent': accuracyPercent,
          'sleep_hours': sleepHours,
        }),
      ),
    );

    final data = _tryDecodeJson(response.body);

    if (response.statusCode == 200 && data is Map) {
      return Map<String, dynamic>.from(data);
    } else {
      throw ApiException(_formatError('typing', response));
    }
  }

  // Combine Face, Voice and Typing stress scores
  static Future<Map<String, dynamic>> analyzeCombinedStress({
    required double faceScore,
    required double voiceScore,
    required double typingScore,
  }) async {
    final url = Uri.parse('$baseUrl/api/combined-analysis/');

    final response = await _sendAuthenticated(
      (headers) => _client.post(
        url,
        headers: headers,
        body: jsonEncode({
          'face_score': faceScore,
          'voice_score': voiceScore,
          'typing_score': typingScore,
        }),
      ),
    );

    final data = _tryDecodeJson(response.body);

    if ((response.statusCode == 200 || response.statusCode == 201) &&
        data is Map) {
      return Map<String, dynamic>.from(data);
    } else {
      throw ApiException(_formatError('combined', response));
    }
  }
}
