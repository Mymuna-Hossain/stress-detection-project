import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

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

  static String _formatError(String prefix, http.Response response) {
    final decoded = _tryDecodeJson(response.body);
    if (decoded is Map && decoded.isNotEmpty) {
      return '$prefix: ${response.statusCode} - $decoded';
    }
    if (response.statusCode == 502 || response.statusCode == 503) {
      return '$prefix: Server is waking up (${response.statusCode}). Please try again in a few seconds.';
    }
    return '$prefix: ${response.statusCode}';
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

  // Save JWT tokens after login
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

    final response = await _client
        .post(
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
        )
        .timeout(_requestTimeout);

    final data = _tryDecodeJson(response.body);

    if (response.statusCode == 201 && data is Map) {
      return Map<String, dynamic>.from(data);
    } else {
      throw Exception(_formatError('Register Error', response));
    }
  }

  // Login user and save tokens
  static Future<Map<String, dynamic>> login({
    required String username,
    required String password,
  }) async {
    final url = Uri.parse('$baseUrl/api/login/');

    final response = await _client
        .post(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({
            'username': username,
            'password': password,
          }),
        )
        .timeout(_requestTimeout);

    final data = _tryDecodeJson(response.body);

    if (response.statusCode == 200 && data is Map) {
      final access = data['access'];
      final refresh = data['refresh'];

      if (access == null || refresh == null) {
        throw Exception('Login response does not contain tokens');
      }

      await saveTokens(
        access: access,
        refresh: refresh,
      );

      return Map<String, dynamic>.from(data);
    } else {
      throw Exception(_formatError('Login Error', response));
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

    final response = await _client
        .get(
          url,
          headers: await getAuthHeaders(),
        )
        .timeout(_requestTimeout);

    if (response.statusCode == 200) {
      final data = _tryDecodeJson(response.body);

      if (data is List) {
        return data;
      }

      if (data is Map && data['results'] is List) {
        return data['results'];
      }

      throw Exception('Unexpected API response format');
    } else {
      throw Exception(_formatError('History API Error', response));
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

    final response = await _client
        .post(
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
        )
        .timeout(_requestTimeout);

    final data = _tryDecodeJson(response.body);

    if (response.statusCode == 200 && data is Map) {
      return Map<String, dynamic>.from(data);
    } else {
      throw Exception(_formatError('Typing API Error', response));
    }
  }

  // Combine Face, Voice and Typing stress scores
  static Future<Map<String, dynamic>> analyzeCombinedStress({
    required double faceScore,
    required double voiceScore,
    required double typingScore,
  }) async {
    final url = Uri.parse('$baseUrl/api/combined-analysis/');

    final response = await _client
        .post(
          url,
          headers: await getAuthHeaders(),
          body: jsonEncode({
            'face_score': faceScore,
            'voice_score': voiceScore,
            'typing_score': typingScore,
          }),
        )
        .timeout(_requestTimeout);

    final data = _tryDecodeJson(response.body);

    if ((response.statusCode == 200 || response.statusCode == 201) &&
        data is Map) {
      return Map<String, dynamic>.from(data);
    } else {
      throw Exception(_formatError('Combined API Error', response));
    }
  }
}
