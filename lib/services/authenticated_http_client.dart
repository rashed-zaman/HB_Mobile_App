import 'dart:convert';

import 'package:http/http.dart' as http;

import 'auth_session.dart';
import 'session_manager.dart';

/// HTTP client wrapper that detects expired JWT tokens and 401 responses,
/// clears the session, and redirects the user back to the login screen.
class AuthenticatedHttpClient extends http.BaseClient {
  AuthenticatedHttpClient({http.Client? inner})
      : _inner = inner ?? http.Client();

  final http.Client _inner;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (SessionManager.isTokenExpired(AuthSession.accessToken)) {
      SessionManager.handleSessionExpired();
      final body = utf8.encode(
        jsonEncode({'message': 'Session expired. Please login again.'}),
      );
      return http.StreamedResponse(
        Stream<List<int>>.value(body),
        401,
        request: request,
        headers: const {'content-type': 'application/json'},
      );
    }

    final response = await _inner.send(request);
    if (response.statusCode == 401) {
      SessionManager.handleSessionExpired();
    }
    return response;
  }

  @override
  void close() {
    _inner.close();
  }
}
