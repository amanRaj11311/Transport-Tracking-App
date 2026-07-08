import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiClient {
  static String? _authToken;
  static const String _tokenKey = 'auth_jwt_token';

  // --- 1. SESSION MANAGEMENT ---
  static Future<void> initSession() async {
    final prefs = await SharedPreferences.getInstance();
    _authToken = prefs.getString(_tokenKey);
  }

  static Future<void> clearSession() async {
    _authToken = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  // --- WE CALL THIS FROM LOGIN PAGE ---
  static Future<void> saveToken(String token) async {
    // CRITICAL FIX: .trim() removes any hidden newlines or spaces that break the HTTP header!
    _authToken = token.trim();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, _authToken!);

    print("🔑 [API CLIENT] Token securely saved in memory.");
  }

  // --- 2. GLOBAL HEADERS ---
  static Map<String, String> _getHeaders() {
    Map<String, String> headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      // Standard browser User-Agent to ensure Nginx doesn't block the mobile request
      'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) Chrome/120.0.0.0',
    };

    // Attach token safely
    if (_authToken != null && _authToken!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_authToken';
      headers['Cookie'] = 'token=$_authToken';
      print("📡 [API CLIENT] Sending request WITH authorization token attached.");
    } else {
      print("⚠️ [API CLIENT] Sending request WITHOUT a token! (Token is null)");
    }

    return headers;
  }

  // --- 3. API METHODS ---
  static Future<dynamic> getRequest(String url) async {
    try {
      print("🌐 GET Request to: $url");
      final response = await http.get(Uri.parse(url), headers: _getHeaders());
      return _processResponse(response);
    } catch (e) {
      if (e is Exception) throw e;
      throw Exception("Network connection failed.");
    }
  }

  static Future<dynamic> postRequest(String url, Map<String, dynamic> body) async {
    try {
      print("🌐 POST Request to: $url");
      final response = await http.post(Uri.parse(url), headers: _getHeaders(), body: jsonEncode(body));
      return _processResponse(response);
    } catch (e) {
      if (e.toString().startsWith('Exception:')) throw Exception(e.toString().replaceFirst('Exception: ', ''));
      throw Exception("Network connection failed.");
    }
  }

  static Future<dynamic> putRequest(String url, Map<String, dynamic> body) async {
    try {
      final response = await http.put(Uri.parse(url), headers: _getHeaders(), body: jsonEncode(body));
      return _processResponse(response);
    } catch (e) {
      if (e.toString().startsWith('Exception:')) throw Exception(e.toString().replaceFirst('Exception: ', ''));
      throw Exception("Network connection failed.");
    }
  }

  static Future<dynamic> patchRequest(String url, Map<String, dynamic> body) async {
    try {
      final response = await http.patch(Uri.parse(url), headers: _getHeaders(), body: jsonEncode(body));
      return _processResponse(response);
    } catch (e) {
      if (e.toString().startsWith('Exception:')) throw Exception(e.toString().replaceFirst('Exception: ', ''));
      throw Exception("Network connection failed.");
    }
  }

  static Future<dynamic> deleteRequest(String url) async {
    try {
      final response = await http.delete(Uri.parse(url), headers: _getHeaders());
      return _processResponse(response);
    } catch (e) {
      if (e.toString().startsWith('Exception:')) throw Exception(e.toString().replaceFirst('Exception: ', ''));
      throw Exception("Network connection failed.");
    }
  }

  // --- 4. ERROR HANDLER ---
  static dynamic _processResponse(http.Response response) {
    var responseJson;
    try {
      responseJson = jsonDecode(response.body);
    } catch (e) {
      throw Exception("Server Error: Status ${response.statusCode}");
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return responseJson;
    } else {
      String errorMessage = "Something went wrong";
      if (responseJson is Map && responseJson.containsKey('message')) {
        errorMessage = responseJson['message'];
      }
      throw Exception(errorMessage);
    }
  }
}