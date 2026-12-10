import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const _channel = MethodChannel('com.example.hb_sales/device_id');

Map<String, dynamic>? _memoryLoginPayload;

/// Saves the full login API response in memory only for the current app run.
///
/// For security, login tokens are not persisted across app restarts; closing
/// the app destroys the session and requires a fresh login.
Future<void> saveLoginPayload(Map<String, dynamic> payload) async {
  _memoryLoginPayload = Map<String, dynamic>.from(payload);
}

/// Returns the in-memory login API response for the current app run, or null.
Future<Map<String, dynamic>?> getStoredLoginPayload() async {
  if (_memoryLoginPayload != null) {
    return Map<String, dynamic>.from(_memoryLoginPayload!);
  }
  return null;
}

Future<void> clearLoginPayload() async {
  _memoryLoginPayload = null;

  if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
    try {
      await _channel.invokeMethod<void>('clearLoginPayload');
    } on PlatformException {
      // Ignore.
    } on MissingPluginException {
      // Ignore.
    }
  }
}
