import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

enum FrappeAuthField { email, password, otp }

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

  static const String _kAuthTokenKey = 'musaf_auth_token';
  static const String _kUserDataKey = 'musaf_user_data';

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
      // If body contains authentication error, return it
      if (body.toLowerCase().contains('authenticationerror') || 
          body.toLowerCase().contains('authentication error')) {
        return {
          'exception': 'AuthenticationError',
          'message': 'Authentication failed. Please login again.',
        };
      }
      // ignore decode errors
    }
    return null;
  }

  String? _extractMessage(Map<String, dynamic>? payload) {
    if (payload == null) {
      return null;
    }
    
    // Check for authentication errors first
    if (payload['exception'] is String) {
      final exception = payload['exception'] as String;
      if (exception.toLowerCase().contains('authentication') || 
          exception.toLowerCase().contains('auth')) {
        return payload['message'] as String? ?? 'Authentication failed. Please login again.';
      }
    }
    
    final message = payload['message'];
    if (message is String) {
      // Check if message contains authentication error
      if (message.toLowerCase().contains('authenticationerror') ||
          message.toLowerCase().contains('authentication error')) {
        return 'Authentication failed. Please login again.';
      }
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

  Future<void> forgotPassword({required String email}) async {
    final uri = _buildUri('/api/method/musaf.api.main_chat_flutter.send_password_reset_otp');
    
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
        }),
      ).timeout(const Duration(seconds: 15));
    } catch (e) {
      throw FrappeAuthException('Connection error. Please check your internet connection.');
    }

    final payload = _decodeJsonBody(response.body);

    if (response.statusCode != 200) {
      final message = _extractMessage(payload) ?? 'Unable to send password reset code. Please try again.';
      throw FrappeAuthException(message, field: FrappeAuthField.email);
    }

    if (payload == null) {
      throw FrappeAuthException('Empty response from server.');
    }

    // Frappe returns message in "message" field
    final messageData = payload['message'];
    if (messageData == null) {
      final errorMsg = _extractMessage(payload);
      throw FrappeAuthException(errorMsg ?? 'Invalid response format from server.');
    }
  }

  Future<void> verifyPasswordResetOtp({required String email, required String otp}) async {
    final uri = _buildUri('/api/method/musaf.api.main_chat_flutter.verify_password_reset_otp');
    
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
          'otp': otp,
        }),
      ).timeout(const Duration(seconds: 15));
    } catch (e) {
      throw FrappeAuthException('Connection error. Please check your internet connection.');
    }

    final payload = _decodeJsonBody(response.body);

    if (response.statusCode != 200) {
      final message = _extractMessage(payload) ?? 'Invalid verification code. Please try again.';
      throw FrappeAuthException(message, field: FrappeAuthField.otp);
    }

    if (payload == null) {
      throw FrappeAuthException('Empty response from server.');
    }

    // Frappe returns message in "message" field
    final messageData = payload['message'];
    if (messageData == null) {
      final errorMsg = _extractMessage(payload);
      throw FrappeAuthException(errorMsg ?? 'Invalid response format from server.');
    }
  }

  Future<void> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final uri = _buildUri('/api/method/musaf.api.main_chat_flutter.reset_password_with_otp');
    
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
          'otp': otp,
          'new_password': newPassword,
          'confirm_password': confirmPassword,
        }),
      ).timeout(const Duration(seconds: 15));
    } catch (e) {
      throw FrappeAuthException('Connection error. Please check your internet connection.');
    }

    final payload = _decodeJsonBody(response.body);

    if (response.statusCode != 200) {
      final message = _extractMessage(payload) ?? 'Unable to reset password. Please try again.';
      throw FrappeAuthException(message, field: FrappeAuthField.password);
    }

    if (payload == null) {
      throw FrappeAuthException('Empty response from server.');
    }

    // Frappe returns message in "message" field
    final messageData = payload['message'];
    if (messageData == null) {
      final errorMsg = _extractMessage(payload);
      throw FrappeAuthException(errorMsg ?? 'Invalid response format from server.');
    }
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
    Map<String, dynamic> root;
    if (message is Map<String, dynamic>) {
      root = Map<String, dynamic>.from(message);
    } else if (!payload.containsKey('message')) {
      root = payload;
    } else {
      throw FrappeAuthException('Received unexpected profile payload.');
    }

    // الشكل الجديد للاستجابة:
    // { "profile": { ...user fields... }, "token": "<new_api_secret>" }
    // للحفاظ على التوافق، إذا وُجدت "profile" نستخدمها، وإلا نعامل الجذر كبروفايل كما كان سابقاً.
    Map<String, dynamic> profile;
    if (root['profile'] is Map<String, dynamic>) {
      profile = Map<String, dynamic>.from(root['profile'] as Map<String, dynamic>);
      final newToken = root['token'];
      if (newToken is String && newToken.isNotEmpty) {
        // حدّث التوكن في الذاكرة
        setAuthToken(newToken);
        // واحفظه أيضاً في SharedPreferences ليُستخدم بعد إعادة فتح التطبيق
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_kAuthTokenKey, newToken);
        } catch (_) {
          // نتجاهل أخطاء التخزين حتى لا نكسر تجربة المستخدم
        }
      }
    } else {
      profile = root;
    }

    setCurrentUser(profile);
    return profile;
  }

  Future<Map<String, dynamic>> saveMobileMainChat(Map<String, dynamic> data) async {
    final uri = _buildUri('/api/method/musaf.api.main_chat_flutter.save_mobile_main_chat');

    http.Response response;
    try {
      // Increase timeout if image is being sent (larger payload)
      final hasImage = data.containsKey('id_image_data');
      final timeoutDuration = hasImage ? const Duration(seconds: 60) : const Duration(seconds: 20);
      
      response = await _http
          .post(
            uri,
            headers: _buildHeaders(includeJson: true),
            body: jsonEncode({'data': data}),
          )
          .timeout(timeoutDuration);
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
      final msg = _extractMessage(payload) ?? 'Unable to update avatar.';
      throw FrappeAuthException(msg);
    }

    if (payload == null) {
      throw FrappeAuthException('Empty response from server while updating avatar.');
    }

    // الاستجابة الجديدة من الباك إند:
    // {
    //   "file_url": "...",
    //   "user": { "name": "...", "full_name": "...", "email": "..." },
    //   "token": "<api_secret>"
    // }
    //
    // أو داخل "message": { ... } حسب نمط Frappe المعتاد.
    final raw = payload['message'] ?? payload;
    if (raw is! Map<String, dynamic>) {
      throw FrappeAuthException('Unexpected response while updating avatar.');
    }
    final root = Map<String, dynamic>.from(raw);

    // حفظ التوكن الجديد (إن وجد) كما في تحديث بيانات المستخدم
    final newToken = root['token'];
    if (newToken is String && newToken.isNotEmpty) {
      setAuthToken(newToken);
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_kAuthTokenKey, newToken);
      } catch (_) {
        // تجاهل أخطاء التخزين حتى لا تتعطل التجربة
      }
    }

    // حفظ بيانات المستخدم المحدثة (إن وُجدت) في الذاكرة و SharedPreferences
    final user = root['user'];
    if (user is Map<String, dynamic>) {
      final userMap = Map<String, dynamic>.from(user);
      setCurrentUser(userMap);
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_kUserDataKey, jsonEncode(userMap));
      } catch (_) {
        // تجاهل أخطاء التخزين
      }
    }

    final fileUrl = root['file_url'];
    if (fileUrl is String && fileUrl.isNotEmpty) {
      return fileUrl;
    }

    throw FrappeAuthException('Unexpected response while updating avatar (missing file_url).');
  }

  Future<String> updateMainChatIdImage({
    required String mainChatName,
    required String filename,
    required String base64Data,
  }) async {
    final uri = _buildUri('/api/method/musaf.api.main_chat_flutter.update_main_chat_id_image');

    http.Response response;
    try {
      response = await _http
          .post(
            uri,
            headers: _buildHeaders(includeJson: true),
            body: jsonEncode({
              'main_chat_name': mainChatName,
              'filename': filename,
              'filedata': base64Data,
            }),
          )
          .timeout(const Duration(seconds: 60)); // نفس مهلة حفظ الحالة
    } catch (e) {
      throw FrappeAuthException('Connection error while uploading ID image.');
    }

    final payload = _decodeJsonBody(response.body);
    if (response.statusCode != 200) {
      final message = _extractMessage(payload) ?? 'Unable to upload ID image.';
      throw FrappeAuthException(message);
    }

    if (payload == null) {
      throw FrappeAuthException('Empty response from server while uploading ID image.');
    }

    final message = payload['message'];
    if (message is Map<String, dynamic> && message['file_url'] is String) {
      return message['file_url'] as String;
    }
    if (payload['file_url'] is String) {
      return payload['file_url'] as String;
    }

    throw FrappeAuthException('Unexpected response while uploading ID image.');
  }

  Future<Map<String, dynamic>> saveReportCase({
    required String description,
    String? locationAddress,
    double? latitude,
    double? longitude,
    String? floor,
    String? caseType,
    String? caseSeverity,
    String? reporterName,
    String? reporterPhone,
  }) async {
    final uri = _buildUri('/api/method/musaf.api.main_chat_flutter.save_report_case');

    // Build headers - allow guest access (no token required)
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    
    // Add auth token if available
    if (_authToken != null) {
      final email = (_currentUser != null ? (_currentUser!['email'] as String?) : null) ?? '';
      final userIdentifier = email.isNotEmpty 
          ? email 
          : (_currentUser != null ? (_currentUser!['name'] as String?) : null) ?? '';
      if (userIdentifier.isNotEmpty) {
        headers['Authorization'] = 'token $userIdentifier:$_authToken';
      }
    }

    http.Response response;
    try {
      response = await _http
          .post(
            uri,
            headers: headers,
            body: jsonEncode({
              'description': description,
              'location_address': locationAddress ?? '',
              'latitude': latitude,
              'longitude': longitude,
              'floor': floor,
              'case_type': caseType,
              'case_severity': caseSeverity,
              'reporter_name': reporterName,
              'reporter_phone': reporterPhone,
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

  Future<List<Map<String, dynamic>>> getAllReportCases() async {
    // #region agent log
    final startTime = DateTime.now().millisecondsSinceEpoch;
    try {
      final logFile = File(r'c:\Users\hsnnm\dev\mubeen\Mubeen-Flutter-App\.cursor\debug.log');
      await logFile.writeAsString('{"id":"log_${startTime}_a","timestamp":$startTime,"location":"frappe_client.dart:874","message":"getAllReportCases entry","data":{"hypothesisId":"A","runId":"run1","sessionId":"debug-session"}}\n', mode: FileMode.append);
    } catch (_) {}
    // #endregion
    final uri = _buildUri('/api/method/musaf.api.main_chat_flutter.get_all_report_cases');

    http.Response response;
    // #region agent log
    final beforeRequestTime = DateTime.now().millisecondsSinceEpoch;
    try {
      final logFile = File(r'c:\Users\hsnnm\dev\mubeen\Mubeen-Flutter-App\.cursor\debug.log');
      final uriStr = uri.toString();
      await logFile.writeAsString('{"id":"log_${beforeRequestTime}_b","timestamp":$beforeRequestTime,"location":"frappe_client.dart:879","message":"Before HTTP GET request","data":{"hypothesisId":"A","runId":"run1","sessionId":"debug-session","uri":"$uriStr"}}\n', mode: FileMode.append);
    } catch (_) {}
    // #endregion
    try {
      response = await _http
          .get(
            uri,
            headers: _buildHeaders(),
          )
          .timeout(const Duration(seconds: 20));
      // #region agent log
      final afterRequestTime = DateTime.now().millisecondsSinceEpoch;
      final requestDuration = afterRequestTime - beforeRequestTime;
      try {
        final logFile = File(r'c:\Users\hsnnm\dev\mubeen\Mubeen-Flutter-App\.cursor\debug.log');
        await logFile.writeAsString('{"id":"log_${afterRequestTime}_c","timestamp":$afterRequestTime,"location":"frappe_client.dart:884","message":"After HTTP GET request","data":{"hypothesisId":"A","runId":"run1","sessionId":"debug-session","statusCode":${response.statusCode},"requestDurationMs":$requestDuration,"responseBodyLength":${response.body.length}}}\n', mode: FileMode.append);
      } catch (_) {}
      // #endregion
    } catch (e) {
      // #region agent log
      final errorTime = DateTime.now().millisecondsSinceEpoch;
      try {
        final logFile = File(r'c:\Users\hsnnm\dev\mubeen\Mubeen-Flutter-App\.cursor\debug.log');
        final errorStr = e.toString().replaceAll('"', '\\"');
        await logFile.writeAsString('{"id":"log_${errorTime}_d","timestamp":$errorTime,"location":"frappe_client.dart:886","message":"HTTP GET error","data":{"hypothesisId":"A","runId":"run1","sessionId":"debug-session","error":"$errorStr"}}\n', mode: FileMode.append);
      } catch (_) {}
      // #endregion
      throw FrappeAuthException('Connection error while fetching all report cases: ${e.toString()}');
    }

    // #region agent log
    final beforeParseTime = DateTime.now().millisecondsSinceEpoch;
    try {
      final logFile = File(r'c:\Users\hsnnm\dev\mubeen\Mubeen-Flutter-App\.cursor\debug.log');
      await logFile.writeAsString('{"id":"log_${beforeParseTime}_e","timestamp":$beforeParseTime,"location":"frappe_client.dart:889","message":"Before JSON decode","data":{"hypothesisId":"D","runId":"run1","sessionId":"debug-session"}}\n', mode: FileMode.append);
    } catch (_) {}
    // #endregion
    final payload = _decodeJsonBody(response.body);
    // #region agent log
    final afterParseTime = DateTime.now().millisecondsSinceEpoch;
    final parseDuration = afterParseTime - beforeParseTime;
    try {
      final logFile = File(r'c:\Users\hsnnm\dev\mubeen\Mubeen-Flutter-App\.cursor\debug.log');
      await logFile.writeAsString('{"id":"log_${afterParseTime}_f","timestamp":$afterParseTime,"location":"frappe_client.dart:889","message":"After JSON decode","data":{"hypothesisId":"D","runId":"run1","sessionId":"debug-session","parseDurationMs":$parseDuration}}\n', mode: FileMode.append);
    } catch (_) {}
    // #endregion
    if (response.statusCode != 200) {
      final message = _extractMessage(payload) ?? 'Unable to fetch all report cases.';
      throw FrappeAuthException(message);
    }

    if (payload == null) {
      throw FrappeAuthException('Empty response from server while fetching all report cases.');
    }

    final message = payload['message'];
    if (message is Map<String, dynamic> && message['cases'] is List) {
      // #region agent log
      final endTime = DateTime.now().millisecondsSinceEpoch;
      final totalDuration = endTime - startTime;
      final casesCount = (message['cases'] as List).length;
      try {
        final logFile = File(r'c:\Users\hsnnm\dev\mubeen\Mubeen-Flutter-App\.cursor\debug.log');
        await logFile.writeAsString('{"id":"log_${endTime}_g","timestamp":$endTime,"location":"frappe_client.dart:901","message":"getAllReportCases exit","data":{"hypothesisId":"A","runId":"run1","sessionId":"debug-session","totalDurationMs":$totalDuration,"casesCount":$casesCount}}\n', mode: FileMode.append);
      } catch (_) {}
      // #endregion
      return List<Map<String, dynamic>>.from(message['cases']);
    }
    if (payload['cases'] is List) {
      // #region agent log
      final endTime = DateTime.now().millisecondsSinceEpoch;
      final totalDuration = endTime - startTime;
      final casesCount = (payload['cases'] as List).length;
      try {
        final logFile = File(r'c:\Users\hsnnm\dev\mubeen\Mubeen-Flutter-App\.cursor\debug.log');
        await logFile.writeAsString('{"id":"log_${endTime}_h","timestamp":$endTime,"location":"frappe_client.dart:904","message":"getAllReportCases exit","data":{"hypothesisId":"A","runId":"run1","sessionId":"debug-session","totalDurationMs":$totalDuration,"casesCount":$casesCount}}\n', mode: FileMode.append);
      } catch (_) {}
      // #endregion
      return List<Map<String, dynamic>>.from(payload['cases']);
    }

    throw FrappeAuthException('Unexpected response while fetching all report cases.');
  }

  Future<Map<String, dynamic>> updateReportCaseStatus({
    required String reportCaseName,
    String? status,
    String? registerUser,
  }) async {
    final uri = _buildUri('/api/method/musaf.api.main_chat_flutter.update_report_case_status');

    http.Response response;
    try {
      response = await _http
          .post(
            uri,
            headers: _buildHeaders(includeJson: true),
            body: jsonEncode({
              'report_case_name': reportCaseName,
              'status': status,
              'register_user': registerUser,
            }),
          )
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      throw FrappeAuthException('Connection error while updating report case status: ${e.toString()}');
    }

    final payload = _decodeJsonBody(response.body);
    if (response.statusCode != 200) {
      final message = _extractMessage(payload) ?? 'Unable to update report case status.';
      throw FrappeAuthException(message);
    }

    if (payload == null) {
      throw FrappeAuthException('Empty response from server while updating report case status.');
    }

    final message = payload['message'];
    if (message is Map<String, dynamic>) {
      return message;
    }

    throw FrappeAuthException('Unexpected response while updating report case status.');
  }

  /// Generate structured medical report from a full conversation text.
  Future<Map<String, dynamic>> extractMedicalReportFromConversation({
    required String conversationText,
  }) async {
    final uri = _buildUri(
      '/api/method/musaf.api.main_chat_flutter.extract_medical_report_from_conversation',
    );

    http.Response response;
    try {
      response = await _http
          .post(
            uri,
            headers: _buildHeaders(includeJson: true),
            body: jsonEncode({
              'conversation_text': conversationText,
            }),
          )
          .timeout(const Duration(seconds: 30));
    } catch (e) {
      throw FrappeAuthException(
        'Connection error while generating medical report: ${e.toString()}',
      );
    }

    final payload = _decodeJsonBody(response.body);
    if (response.statusCode != 200) {
      final message =
          _extractMessage(payload) ?? 'Unable to generate medical report.';
      throw FrappeAuthException(message);
    }

    if (payload == null) {
      throw FrappeAuthException(
        'Empty response from server while generating medical report.',
      );
    }

    final message = payload['message'];
    if (message is Map<String, dynamic>) {
      return message;
    }

    throw FrappeAuthException('Unexpected response while generating report.');
  }

  Future<Map<String, dynamic>> getReportCaseByName(String reportCaseName) async {
    final uri = _buildUri('/api/method/musaf.api.main_chat_flutter.get_report_case_by_name');

    http.Response response;
    try {
      response = await _http
          .post(
            uri,
            headers: _buildHeaders(includeJson: true),
            body: jsonEncode({
              'report_case_name': reportCaseName,
            }),
          )
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      throw FrappeAuthException('Connection error while fetching report case: ${e.toString()}');
    }

    final payload = _decodeJsonBody(response.body);
    if (response.statusCode != 200) {
      final message = _extractMessage(payload) ?? 'Unable to fetch report case.';
      throw FrappeAuthException(message);
    }

    if (payload == null) {
      throw FrappeAuthException('Empty response from server while fetching report case.');
    }

    final message = payload['message'];
    if (message is Map<String, dynamic>) {
      return message;
    }

    throw FrappeAuthException('Unexpected response while fetching report case.');
  }

  Future<List<Map<String, dynamic>>> getMainChatCases() async {
    final uri = _buildUri('/api/method/musaf.api.main_chat_flutter.get_main_chat_cases');

    http.Response response;
    try {
      response = await _http
          .get(
            uri,
            headers: _buildHeaders(),
          )
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      throw FrappeAuthException('Connection error while fetching main chat cases: ${e.toString()}');
    }

    final payload = _decodeJsonBody(response.body);
    if (response.statusCode != 200) {
      final message = _extractMessage(payload) ?? 'Unable to fetch main chat cases.';
      throw FrappeAuthException(message);
    }

    if (payload == null) {
      throw FrappeAuthException('Empty response from server while fetching main chat cases.');
    }

    final message = payload['message'];
    if (message is Map<String, dynamic> && message['cases'] is List) {
      return List<Map<String, dynamic>>.from(message['cases']);
    }
    if (payload['cases'] is List) {
      return List<Map<String, dynamic>>.from(payload['cases']);
    }

    throw FrappeAuthException('Unexpected response while fetching main chat cases.');
  }

  Future<Map<String, dynamic>> getMainChatByName(String name) async {
    final uri = _buildUri('/api/method/musaf.api.main_chat_flutter.get_main_chat_by_name?name=$name');

    http.Response response;
    try {
      response = await _http
          .get(
            uri,
            headers: _buildHeaders(),
          )
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      throw FrappeAuthException('Connection error while fetching main chat: ${e.toString()}');
    }

    final payload = _decodeJsonBody(response.body);
    if (response.statusCode != 200) {
      final message = _extractMessage(payload) ?? 'Unable to fetch main chat.';
      throw FrappeAuthException(message);
    }

    if (payload == null) {
      throw FrappeAuthException('Empty response from server while fetching main chat.');
    }

    final message = payload['message'];
    if (message is Map<String, dynamic>) {
      return message;
    }
    if (payload['data'] is Map<String, dynamic>) {
      return payload['data'] as Map<String, dynamic>;
    }

    throw FrappeAuthException('Unexpected response while fetching main chat.');
  }

  /// Delete a Main Chat record by its name.
  ///
  /// Uses backend method endpoint:
  /// DELETE /api/method/musaf.api.main_chat_flutter.delete_main_chat?name=<MAIN_CHAT_NAME>
  ///
  /// Note: the authenticated user must have delete permissions.
  Future<void> deleteMainChatByName({
    required String mainChatName,
  }) async {
    final encodedName = Uri.encodeQueryComponent(mainChatName);
    final uri = _buildUri(
      '/api/method/musaf.api.main_chat_flutter.delete_main_chat?name=$encodedName',
    );

    http.Response response;
    try {
      response = await _http
          .delete(
            uri,
            headers: _buildHeaders(),
          )
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      throw FrappeAuthException(
        'Connection error while deleting main chat: ${e.toString()}',
      );
    }

    // Frappe may respond with 200 or 202/204 depending on configuration.
    if (response.statusCode == 200 ||
        response.statusCode == 202 ||
        response.statusCode == 204) {
      return;
    }

    final payload = _decodeJsonBody(response.body);
    final message = _extractMessage(payload) ?? 'Unable to delete main chat.';
    throw FrappeAuthException(message);
  }

  Future<void> deleteAccount() async {
    final uri = _buildUri('/api/method/musaf.api.main_chat_flutter.delete_user_account');

    http.Response response;
    try {
      response = await _http
          .post(
            uri,
            headers: _buildHeaders(includeJson: true),
            body: jsonEncode({}),
          )
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      throw FrappeAuthException('Connection error while deleting account: ${e.toString()}');
    }

    final payload = _decodeJsonBody(response.body);
    if (response.statusCode != 200) {
      final message = _extractMessage(payload) ?? 'Unable to delete account.';
      throw FrappeAuthException(message);
    }

    if (payload == null) {
      throw FrappeAuthException('Empty response from server while deleting account.');
    }

    final message = payload['message'];
    if (message is Map<String, dynamic>) {
      final status = message['status'] as String?;
      if (status == 'success') {
        return;
      }
      final errorMsg = message['message'] as String? ?? 'Failed to delete account.';
      throw FrappeAuthException(errorMsg);
    }

    throw FrappeAuthException('Unexpected response while deleting account.');
  }

  Future<Map<String, dynamic>> getSettings() async {
    final uri = _buildUri('/api/method/musaf.api.main_chat_flutter.get_settings');

    debugPrint('🔍 Calling getSettings: $uri');
    debugPrint('🔑 Auth token: ${_authToken != null ? "${_authToken!.substring(0, 10)}..." : "null"}');
    debugPrint('👤 Current user: ${_currentUser?['email'] ?? _currentUser?['name'] ?? "null"}');

    http.Response response;
    try {
      final headers = _buildHeaders();
      debugPrint('📤 Headers: ${headers.keys}');
      
      response = await _http
          .get(
            uri,
            headers: headers,
          )
          .timeout(const Duration(seconds: 20));
      
      debugPrint('📥 Response status: ${response.statusCode}');
      debugPrint('📥 Response body: ${response.body.substring(0, response.body.length > 500 ? 500 : response.body.length)}');
    } catch (e) {
      debugPrint('❌ Connection error: $e');
      throw FrappeAuthException('Connection error while fetching settings: ${e.toString()}');
    }

    final payload = _decodeJsonBody(response.body);
    if (response.statusCode != 200) {
      final message = _extractMessage(payload) ?? 'Unable to fetch settings.';
      debugPrint('❌ getSettings failed: Status ${response.statusCode}, Message: $message');
      debugPrint('Full response: ${response.body}');
      throw FrappeAuthException(message);
    }

    if (payload == null) {
      debugPrint('❌ Empty payload from server');
      throw FrappeAuthException('Empty response from server while fetching settings.');
    }

    final message = payload['message'];
    if (message is Map<String, dynamic>) {
      debugPrint('✅ Settings retrieved successfully');
      return message;
    }
    if (!payload.containsKey('message')) {
      debugPrint('✅ Settings retrieved (no message wrapper)');
      return payload;
    }

    debugPrint('❌ Unexpected response format');
    throw FrappeAuthException('Unexpected response while fetching settings.');
  }

  /// Get all translation languages from Translation Languages doctype
  Future<List<Map<String, dynamic>>> getTranslationLanguages() async {
    final uri = _buildUri('/api/method/musaf.api.main_chat_flutter.get_translation_languages');

    http.Response response;
    try {
      response = await _http
          .get(
            uri,
            headers: _buildHeaders(),
          )
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      debugPrint('❌ Connection error while fetching translation languages: $e');
      throw FrappeAuthException('Connection error while fetching translation languages: ${e.toString()}');
    }

    debugPrint('📡 Translation languages response status: ${response.statusCode}');
    debugPrint('📡 Translation languages response body: ${response.body}');

    final payload = _decodeJsonBody(response.body);
    if (response.statusCode != 200) {
      final message = _extractMessage(payload) ?? 'Unable to fetch translation languages.';
      debugPrint('❌ Failed to fetch translation languages: $message');
      throw FrappeAuthException(message);
    }

    if (payload == null) {
      debugPrint('❌ Empty response from server while fetching translation languages.');
      throw FrappeAuthException('Empty response from server while fetching translation languages.');
    }

    final message = payload['message'];
    
    // Try different response formats
    if (message is Map<String, dynamic> && message['languages'] is List) {
      final languages = List<Map<String, dynamic>>.from(message['languages']);
      debugPrint('✅ Loaded ${languages.length} translation languages from message.languages');
      return languages;
    }
    if (payload['languages'] is List) {
      final languages = List<Map<String, dynamic>>.from(payload['languages']);
      debugPrint('✅ Loaded ${languages.length} translation languages from payload.languages');
      return languages;
    }
    if (message is List) {
      final languages = List<Map<String, dynamic>>.from(message);
      debugPrint('✅ Loaded ${languages.length} translation languages from message (List)');
      return languages;
    }
    if (payload['data'] is List) {
      final languages = List<Map<String, dynamic>>.from(payload['data']);
      debugPrint('✅ Loaded ${languages.length} translation languages from payload.data');
      return languages;
    }

    debugPrint('❌ Unexpected response format. Payload keys: ${payload.keys}');
    debugPrint('❌ Message type: ${message.runtimeType}, Message: $message');
    throw FrappeAuthException('Unexpected response format while fetching translation languages.');
  }

  void dispose() {
    _http.close();
  }
}
