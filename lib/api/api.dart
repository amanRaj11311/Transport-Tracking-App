import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiClient {
  static String? _authToken;
  static const String _tokenKey = 'auth_jwt_token';
  
  // 🔥 Global callback for unauthorized responses (401)
  static VoidCallback? onUnauthorized;
  static bool _isAlertShowing = false;

  // --- 1. SESSION MANAGEMENT ---
  static Future<void> initSession() async {
    final prefs = await SharedPreferences.getInstance();
    _authToken = prefs.getString(_tokenKey);
    print("🔄 [API CLIENT] Session initialized. Token exists: ${_authToken != null}");
  }

  static bool get isLoggedIn => _authToken != null && _authToken!.isNotEmpty;

  static Future<void> clearSession() async {
    _authToken = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    _isAlertShowing = false;
  }

  // --- WE CALL THIS FROM LOGIN PAGE ---
  static Future<void> saveToken(String token, {bool persist = true}) async {
    _authToken = token.trim();

    if (persist) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, _authToken!);
      print("🔑 [API CLIENT] Token securely saved in persistent storage.");
    } else {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tokenKey);
      print("🔑 [API CLIENT] Token kept in memory only (Session only).");
    }
  }

  // --- 2. GLOBAL HEADERS ---
  static Map<String, String> _getHeaders() {
    Map<String, String> headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) Chrome/120.0.0.0',
    };

    if (_authToken != null && _authToken!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_authToken';
      headers['Cookie'] = 'token=$_authToken';
    }

    return headers;
  }

  // --- 3. API METHODS ---
  static Future<dynamic> getRequest(String url) async {
    try {
      final response = await http.get(Uri.parse(url), headers: _getHeaders());
      return _processResponse(response);
    } catch (e) {
      rethrow;
    }
  }

  static Future<dynamic> postRequest(String url, Map<String, dynamic> body) async {
    try {
      final response = await http.post(Uri.parse(url), headers: _getHeaders(), body: jsonEncode(body));
      return _processResponse(response);
    } catch (e) {
      rethrow;
    }
  }

  static Future<dynamic> putRequest(String url, Map<String, dynamic> body) async {
    try {
      final response = await http.put(Uri.parse(url), headers: _getHeaders(), body: jsonEncode(body));
      return _processResponse(response);
    } catch (e) {
      rethrow;
    }
  }

  static Future<dynamic> patchRequest(String url, Map<String, dynamic> body) async {
    try {
      final response = await http.patch(Uri.parse(url), headers: _getHeaders(), body: jsonEncode(body));
      return _processResponse(response);
    } catch (e) {
      rethrow;
    }
  }

  static Future<dynamic> deleteRequest(String url) async {
    try {
      final response = await http.delete(Uri.parse(url), headers: _getHeaders());
      return _processResponse(response);
    } catch (e) {
      rethrow;
    }
  }

  // --- 4. ERROR HANDLER ---
  static dynamic _processResponse(http.Response response) {
    if (response.statusCode == 401) {
      if (onUnauthorized != null && !_isAlertShowing) {
        _isAlertShowing = true;
        onUnauthorized!();
      }
      throw Exception("Unauthorized: Session Expired");
    }

    dynamic responseJson;
    try {
      responseJson = jsonDecode(response.body);
    } catch (e) {
      throw Exception("Invalid JSON Response");
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return responseJson;
    }

    throw Exception(responseJson['message'] ?? "Error ${response.statusCode}");
  }
}
