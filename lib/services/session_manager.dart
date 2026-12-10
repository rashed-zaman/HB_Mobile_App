import 'dart:convert';

import 'package:flutter/material.dart';

import '../screens/login_screen.dart';
import 'auth_session.dart';
import 'pos_shift_status_watcher.dart';

/// Manages global navigation on token expiration and JWT expiry checks.
class SessionManager {
  SessionManager._();

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static bool _isRedirectingToLogin = false;

  /// Returns true if [token] is a JWT whose `exp` claim is in the past.
  static bool isTokenExpired(String? token) {
    if (token == null || token.trim().isEmpty) return false;
    final parts = token.trim().split('.');
    if (parts.length != 3) return false;

    try {
      final normalized = base64Url.normalize(parts[1]);
      final payloadBytes = base64Url.decode(normalized);
      final payload = jsonDecode(utf8.decode(payloadBytes));
      if (payload is! Map<String, dynamic>) return false;

      final exp = payload['exp'];
      if (exp is num) {
        final expiry = DateTime.fromMillisecondsSinceEpoch(
          exp.toInt() * 1000,
          isUtc: true,
        );
        return DateTime.now().toUtc().isAfter(expiry);
      }
    } catch (_) {
      // If token cannot be parsed as JWT, let the backend decide via 401.
    }
    return false;
  }

  /// Destroys the active session, stops background watchers, and returns to [LoginScreen].
  static void logout() {
    PosShiftStatusWatcher.instance.reset();
    AuthSession.clear();

    final nav = navigatorKey.currentState;
    if (nav != null) {
      nav.pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    }
  }

  /// Clears the active session and sends the user back to [LoginScreen].
  static void handleSessionExpired({
    String message = 'Session expired. Please login again.',
  }) {
    if (_isRedirectingToLogin) return;
    _isRedirectingToLogin = true;

    PosShiftStatusWatcher.instance.reset();
    AuthSession.clear();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final nav = navigatorKey.currentState;
      if (nav != null) {
        nav.pushAndRemoveUntil(
          MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
          (_) => false,
        );
        final messenger = ScaffoldMessenger.maybeOf(nav.context);
        if (messenger != null) {
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(message),
                backgroundColor: Colors.red.shade700,
                behavior: SnackBarBehavior.floating,
              ),
            );
        }
      }
      Future<void>.delayed(const Duration(milliseconds: 500), () {
        _isRedirectingToLogin = false;
      });
    });
  }
}
