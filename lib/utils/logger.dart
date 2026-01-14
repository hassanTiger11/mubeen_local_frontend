import 'package:flutter/foundation.dart';

/// Logger آمن يطبع فقط في وضع التطوير (debug mode)
/// في build release، لن يطبع أي شيء
class SafeLogger {
  /// طباعة رسالة فقط في debug mode
  static void debug(String message) {
    if (kDebugMode) {
      debugPrint(message);
    }
    // في release mode، لا يحدث شيء
  }

  /// طباعة رسالة خطأ فقط في debug mode
  static void error(String message, [Object? error]) {
    if (kDebugMode) {
      if (error != null) {
        debugPrint('❌ $message: $error');
      } else {
        debugPrint('❌ $message');
      }
    }
  }

  /// طباعة رسالة نجاح فقط في debug mode
  static void success(String message) {
    if (kDebugMode) {
      debugPrint('✅ $message');
    }
  }

  /// طباعة رسالة معلومات فقط في debug mode
  static void info(String message) {
    if (kDebugMode) {
      debugPrint('ℹ️ $message');
    }
  }
}

