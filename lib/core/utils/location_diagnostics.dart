import 'package:flutter/foundation.dart';

abstract final class LocationDiagnostics {
  static void log(String message, [Map<String, Object?>? data]) {
    if (!kDebugMode) return;
    debugPrint('[LocationPicker] $message');
    if (data != null) {
      debugPrint('[LocationPicker] $data');
    }
  }

  static void logError(String message, Object error, StackTrace stackTrace) {
    if (!kDebugMode) return;
    debugPrint('[LocationPicker] $message: $error');
    debugPrintStack(stackTrace: stackTrace);
  }
}
