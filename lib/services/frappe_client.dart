import 'dart:convert';

import 'package:http/http.dart' as http;

enum FrappeAuthField { email, password }

class FrappeAuthException implements Exception {
  FrappeAuthException(this.message, {this.field});

  final String message;
  final FrappeAuthField? field;

  @override
  String toString() => message;
}

class FrappeClient {
  FrappeClient({
    required String baseUrl,
    http.Client? httpClient,
  })  : _baseUrl = _normalizeBaseUrl(baseUrl),
        _http = httpClient ?? http.Client();

  final String _baseUrl;
  final http.Client _http;

  String? _cookieHeader;
  String? _csrfToken;
  String? _authToken;
  Map<String, dynamic>? _currentUser;

  static String _normalizeBaseUrl(String value) {
    if (value.endsWith('/')) {
      return value.substring(0, value.length - 1);
    }
    return value;
  }

  Uri _buildUri(String path) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$_baseUrl$normalizedPath');
  }

  Map<String, String> _buildHeaders({Map<String, String>? headers, bool includeJson = false}) {
    final result = <String, String>{
      'Accept': 'application/json',
      if (includeJson) 'Content-Type': 'application/json',
    };

    // Use Frappe token scheme: Authorization: token <email>:<api_secret>
    if (_authToken != null) {
      final email = (_currentUser != null ? (_currentUser!['email'] as String?) : null) ?? '';
      // Fallback to name if email is not available
      final userIdentifier = email.isNotEmpty 
          ? email 
          : (_currentUser != null ? (_currentUser!['name'] as String?) : null) ?? '';
      if (userIdentifier.isNotEmpty) {
        result['Authorization'] = 'token $userIdentifier:$_authToken';
      }
    }

    if (_cookieHeader != null) {
      result['Cookie'] = _cookieHeader!;
    }
    if (_csrfToken != null) {
      result['X-Frappe-CSRF-Token'] = _csrfToken!;
    }
    if (headers != null) {
      result.addAll(headers);
    }
    return result;
  }

  void setAuthToken(String? token) {
    _authToken = token;
  }

  void setCurrentUser(Map<String, dynamic>? user) {
    _currentUser = user;
  }

  Map<String, dynamic>? get currentUser => _currentUser;

  String? get authToken => _authToken;

  void _updateAuthState(http.Response response) {
    final rawCookies = response.headers['set-cookie'];
    if (rawCookies != null && rawCookies.isNotEmpty) {
      final segments = rawCookies.split(RegExp(r', (?=[^;]+?=)'));
      final cookiePairs = <String>[];
      for (final segment in segments) {
        final trimmed = segment.trim();
        if (trimmed.isEmpty) {
          continue;
        }
        final parts = trimmed.split(';');
        if (parts.isEmpty) {
          continue;
        }
        final keyValue = parts.first.trim();
        if (keyValue.isEmpty) {
          continue;
        }
        cookiePairs.add(keyValue);
      }
      if (cookiePairs.isNotEmpty) {
        _cookieHeader = cookiePairs.join('; ');
      }
    }

    final csrf = response.headers['x-frappe-csrf-token'];
    if (csrf != null && csrf.isNotEmpty) {
      _csrfToken = csrf;
    }
  }

  Map<String, dynamic>? _decodeJsonBody(String? body) {
    if (body == null || body.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {
      // ignore decode errors
    }
    return null;
  }

  String? _extractMessage(Map<String, dynamic>? payload) {
    if (payload == null) {
      return null;
    }
    final message = payload['message'];
    if (message is String) {
      return message;
    }
    if (message is Map<String, dynamic>) {
      if (message['message'] is String) {
        return message['message'] as String;
      }
      if (message['error'] is String) {
        return message['error'] as String;
      }
      if (message['message'] is Map<String, dynamic>) {
        final nested = message['message'] as Map<String, dynamic>;
        if (nested['message'] is String) {
          return nested['message'] as String;
        }
      }
    }
    if (payload['_message'] is String) {
      return payload['_message'] as String;
    }
    if (payload['_server_messages'] is String) {
      try {
        final messages = jsonDecode(payload['_server_messages'] as String);
        if (messages is List && messages.isNotEmpty) {
          final last = messages.last;
          if (last is String) {
            try {
              final nested = jsonDecode(last);
              if (nested is Map && nested['message'] is String) {
                return nested['message'] as String;
              }
            } catch (_) {
              return last;
            }
          }
        }
      } catch (_) {
        // ignore parsing errors
      }
    }
    if (payload['exception'] is String) {
      return payload['exception'] as String;
    }
    return null;
  }

  FrappeAuthField? _classifyField(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('password')) {
      return FrappeAuthField.password;
    }
    if (lower.contains('email') || lower.contains('user') || lower.contains('username')) {
      return FrappeAuthField.email;
    }
    return null;
  }

  Future<Map<String, dynamic>> login({required String email, required String password}) async {
    final uri = _buildUri('/api/method/musaf.api.main_chat_flutter.login');
    
    http.Response response;
    try {
      response = await _http.post(
        uri,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      ).timeout(const Duration(seconds: 15));
    } catch (e) {
      throw FrappeAuthException('Connection error. Please check your internet connection.');
    }

    _updateAuthState(response);
    final payload = _decodeJsonBody(response.body);

    if (response.statusCode != 200) {
      final message = _extractMessage(payload) ?? 'Unable to sign in. Please try again.';
      throw FrappeAuthException(message, field: _classifyField(message));
    }

    if (payload == null) {
      throw FrappeAuthException('Empty response from server.');
    }

    // Frappe wraps the response in "message" field
    final messageData = payload['message'];
    if (messageData == null || messageData is! Map<String, dynamic>) {
      final errorMsg = _extractMessage(payload);
      throw FrappeAuthException(errorMsg ?? 'Invalid response format from server.');
    }

    final status = messageData['status'] as String?;
    if (status != 'success') {
      final errorMsg = messageData['message'] as String? ?? _extractMessage(payload) ?? 'Login failed. Please try again.';
      throw FrappeAuthException(errorMsg, field: _classifyField(errorMsg));
    }

    final token = messageData['token'] as String?;
    final user = messageData['user'] as Map<String, dynamic>?;

    if (token == null || user == null) {
      throw FrappeAuthException('Invalid response format from server.');
    }

    _authToken = token;
    _currentUser = user;

    return {
      'token': token,
      'user': user,
    };
  }

  Future<Map<String, dynamic>> register({
    required String fullName,
    required String email,
    required String nationalId,
    required String phone,
    required String password,
    required String membership,
  }) async {
    final uri = _buildUri('/api/method/musaf.api.main_chat_flutter.register_mobile_user');
    
    http.Response response;
    try {
      response = await _http.post(
        uri,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'full_name': fullName,
          'email': email,
          'national_id': nationalId,
          'mobile': phone,
          'password': password,
          'membership': membership,
        }),
      ).timeout(const Duration(seconds: 15));
    } catch (e) {
      throw FrappeAuthException('Connection error. Please check your internet connection.');
    }

    _updateAuthState(response);
    final payload = _decodeJsonBody(response.body);

    if (response.statusCode != 200) {
      final message = _extractMessage(payload) ?? 'Unable to register. Please try again.';
      throw FrappeAuthException(message, field: _classifyField(message));
    }

    if (payload == null) {
      throw FrappeAuthException('Empty response from server.');
    }

    final message = payload['message'];
    if (message is Map<String, dynamic>) {
      return message;
    }

    if (!payload.containsKey('message')) {
      return payload;
    }

    throw FrappeAuthException('Received unexpected response from server.');
  }

  Future<Map<String, dynamic>> fetchProfile() async {
    final uri = _buildUri('/api/method/musaf.api.main_chat_flutter.get_user_profile');
    final response = await _http.get(uri, headers: _buildHeaders());
    _updateAuthState(response);

    final payload = _decodeJsonBody(response.body);
    if (response.statusCode != 200) {
      final message = _extractMessage(payload) ?? 'Unable to fetch profile.';
      throw FrappeAuthException(message, field: _classifyField(message));
    }

    if (payload == null) {
      throw FrappeAuthException('Empty response from server.');
    }

    final message = payload['message'];
    Map<String, dynamic> profile;
    if (message is Map<String, dynamic>) {
      profile = message;
    } else if (!payload.containsKey('message')) {
      profile = payload;
    } else {
      throw FrappeAuthException('Received unexpected profile payload.');
    }

    // Keep current user in sync so that token auth works across screens
    setCurrentUser(profile);
    return profile;
  }

  Future<Map<String, dynamic>> updateUserProfile({
    String? fullName,
    String? email,
    String? nationalId,
    String? age,
    String? medicalId,
  }) async {
    final uri = _buildUri('/api/method/musaf.api.main_chat_flutter.update_user_profile');
    final body = <String, dynamic>{};
    if (fullName != null) body['full_name'] = fullName;
    if (email != null) body['email'] = email;
    if (nationalId != null) body['national_id'] = nationalId;
    if (age != null) body['age'] = age;
    if (medicalId != null) body['medical_id'] = medicalId;

    // Update currentUser email if provided to ensure Authorization header is correct
    if (email != null && _currentUser != null) {
      _currentUser!['email'] = email;
    }

    http.Response response;
    try {
      response = await _http.post(
        uri,
        headers: _buildHeaders(includeJson: true),
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 15));
    } catch (e) {
      throw FrappeAuthException('Connection error. Please check your internet connection.');
    }

    _updateAuthState(response);
    final payload = _decodeJsonBody(response.body);

    if (response.statusCode != 200) {
      final message = _extractMessage(payload) ?? 'Unable to update profile.';
      throw FrappeAuthException(message);
    }

    if (payload == null) {
      throw FrappeAuthException('Empty response from server.');
    }

    final message = payload['message'];
    Map<String, dynamic> profile;
    if (message is Map<String, dynamic>) {
      profile = message;
    } else if (!payload.containsKey('message')) {
      profile = payload;
    } else {
      throw FrappeAuthException('Received unexpected profile payload.');
    }

    setCurrentUser(profile);
    return profile;
  }

  Future<Map<String, dynamic>> saveMobileMainChat(Map<String, String> data) async {
    final uri = _buildUri('/api/method/musaf.api.main_chat_flutter.save_mobile_main_chat');

    http.Response response;
    try {
      response = await _http
          .post(
            uri,
            headers: _buildHeaders(includeJson: true),
            body: jsonEncode({'data': data}),
          )
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      throw FrappeAuthException('Connection error while saving case.');
    }

    final payload = _decodeJsonBody(response.body);
    if (response.statusCode != 200 && response.statusCode != 201) {
      final message = _extractMessage(payload) ?? 'Unable to save case.';
      throw FrappeAuthException(message);
    }

    if (payload == null) {
      throw FrappeAuthException('Empty response from server when saving case.');
    }

    final message = payload['message'];
    if (message is Map<String, dynamic>) {
      return message;
    }
    if (!payload.containsKey('message')) {
      return payload;
    }
    throw FrappeAuthException('Unexpected response while saving case.');
  }

  Future<void> updatePassword({
    required String oldPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final uri = _buildUri('/api/method/musaf.api.main_chat_flutter.update_user_password');

    http.Response response;
    try {
      response = await _http.post(
        uri,
        headers: _buildHeaders(includeJson: true),
        body: jsonEncode({
          'old_password': oldPassword,
          'new_password': newPassword,
          'confirm_password': confirmPassword,
        }),
      ).timeout(const Duration(seconds: 15));
    } catch (e) {
      throw FrappeAuthException('Connection error. Please check your internet connection.');
    }

    final payload = _decodeJsonBody(response.body);
    if (response.statusCode != 200) {
      final message = _extractMessage(payload) ?? 'Unable to update password.';
      throw FrappeAuthException(message, field: FrappeAuthField.password);
    }
  }

  Future<String> updateUserAvatar({
    required String filename,
    required String base64Data,
    bool isPrivate = false,
  }) async {
    final uri = _buildUri('/api/method/musaf.api.main_chat_flutter.update_user_avatar');

    http.Response response;
    try {
      response = await _http
          .post(
            uri,
            headers: _buildHeaders(includeJson: true),
            body: jsonEncode({
              'filename': filename,
              'filedata': base64Data,
              'is_private': isPrivate ? 1 : 0,
            }),
          )
          .timeout(const Duration(seconds: 30));
    } catch (e) {
      throw FrappeAuthException('Connection error while uploading avatar.');
    }

    final payload = _decodeJsonBody(response.body);
    if (response.statusCode != 200) {
      final message = _extractMessage(payload) ?? 'Unable to update avatar.';
      throw FrappeAuthException(message);
    }

    if (payload == null) {
      throw FrappeAuthException('Empty response from server while updating avatar.');
    }

    final message = payload['message'];
    if (message is Map<String, dynamic> && message['file_url'] is String) {
      return message['file_url'] as String;
    }
    if (payload['file_url'] is String) {
      return payload['file_url'] as String;
    }

    throw FrappeAuthException('Unexpected response while updating avatar.');
  }

  Future<Map<String, dynamic>> saveReportCase({
    required String description,
    String? locationAddress,
    double? latitude,
    double? longitude,
  }) async {
    final uri = _buildUri('/api/method/musaf.api.main_chat_flutter.save_report_case');

    http.Response response;
    try {
      response = await _http
          .post(
            uri,
            headers: _buildHeaders(includeJson: true),
            body: jsonEncode({
              'description': description,
              'location_address': locationAddress ?? '',
              'latitude': latitude,
              'longitude': longitude,
            }),
          )
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      throw FrappeAuthException('Connection error while saving report case.');
    }

    final payload = _decodeJsonBody(response.body);
    if (response.statusCode != 200 && response.statusCode != 201) {
      final message = _extractMessage(payload) ?? 'Unable to save report case.';
      throw FrappeAuthException(message);
    }

    if (payload == null) {
      throw FrappeAuthException('Empty response from server while saving report case.');
    }

    final message = payload['message'];
    if (message is Map<String, dynamic>) {
      return message;
    }
    if (payload['status'] == 'success') {
      return payload;
    }

    throw FrappeAuthException('Unexpected response while saving report case.');
  }

  Future<List<Map<String, dynamic>>> getReportCases() async {
    final uri = _buildUri('/api/method/musaf.api.main_chat_flutter.get_report_cases');

    http.Response response;
    try {
      response = await _http
          .get(
            uri,
            headers: _buildHeaders(),
          )
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      throw FrappeAuthException('Connection error while fetching report cases: ${e.toString()}');
    }

    final payload = _decodeJsonBody(response.body);
    if (response.statusCode != 200) {
      final message = _extractMessage(payload) ?? 'Unable to fetch report cases.';
      throw FrappeAuthException(message);
    }

    if (payload == null) {
      throw FrappeAuthException('Empty response from server while fetching report cases.');
    }

    final message = payload['message'];
    if (message is Map<String, dynamic> && message['cases'] is List) {
      return List<Map<String, dynamic>>.from(message['cases']);
    }
    if (payload['cases'] is List) {
      return List<Map<String, dynamic>>.from(payload['cases']);
    }

    throw FrappeAuthException('Unexpected response while fetching report cases.');
  }

  void dispose() {
    _http.close();
  }
}
