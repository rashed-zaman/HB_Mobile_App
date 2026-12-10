import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/pos_b2b_pending_approval_item.dart';
import '../models/pos_bill_response.dart';
import 'auth_session.dart';
import 'authenticated_http_client.dart';

class PosB2bPendingApprovalException implements Exception {
  const PosB2bPendingApprovalException(this.message);

  final String message;

  @override
  String toString() => message;
}

class PosB2bPendingApprovalService {
  PosB2bPendingApprovalService({http.Client? client})
      : _client = client ?? AuthenticatedHttpClient();

  final http.Client _client;

  Future<List<PosB2bPendingApprovalItem>> listPending() async {
    final decoded = await _get(ApiConfig.b2bPendingApprovalList);
    final data = decoded['data'];
    if (data is! List) {
      throw const PosB2bPendingApprovalException('Invalid pending list response.');
    }
    return data
        .whereType<Map>()
        .map((e) => PosB2bPendingApprovalItem.fromJson(Map<String, dynamic>.from(e)))
        .where((e) => e.trackingId > 0)
        .toList();
  }

  Future<PosBillResponse> loadBill(int billId) async {
    final decoded = await _get(ApiConfig.b2bPendingApprovalBill(billId));
    final data = decoded['data'];
    if (data is! Map) {
      throw const PosB2bPendingApprovalException('Invalid bill detail response.');
    }
    return PosBillResponse.fromJson(Map<String, dynamic>.from(data));
  }

  Future<String> approve(int trackingId, {String? comments}) async {
    final decoded = await _post(
      ApiConfig.b2bPendingApprovalApprove(trackingId),
      body: {'comments': comments},
    );
    return _readMessage(decoded) ?? 'Bill approved successfully.';
  }

  Future<String> reject(int trackingId, {required String comments}) async {
    final trimmed = comments.trim();
    if (trimmed.isEmpty) {
      throw const PosB2bPendingApprovalException('Rejection reason is required.');
    }
    final decoded = await _post(
      ApiConfig.b2bPendingApprovalReject(trackingId),
      body: {'comments': trimmed},
    );
    return _readMessage(decoded) ?? 'Bill rejected.';
  }

  Future<Map<String, dynamic>> _get(Uri uri) async {
    try {
      final response = await _client
          .get(uri, headers: _headers())
          .timeout(const Duration(seconds: 25));
      return _parseEnvelope(response);
    } on TimeoutException {
      throw const PosB2bPendingApprovalException(
        'Request timed out. Please try again.',
      );
    } on PosB2bPendingApprovalException {
      rethrow;
    } catch (e) {
      throw PosB2bPendingApprovalException(e.toString());
    }
  }

  Future<Map<String, dynamic>> _post(
    Uri uri, {
    required Map<String, dynamic> body,
  }) async {
    try {
      final response = await _client
          .post(
            uri,
            headers: _headers(jsonBody: true),
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 25));
      return _parseEnvelope(response);
    } on TimeoutException {
      throw const PosB2bPendingApprovalException(
        'Request timed out. Please try again.',
      );
    } on PosB2bPendingApprovalException {
      rethrow;
    } catch (e) {
      throw PosB2bPendingApprovalException(e.toString());
    }
  }

  Map<String, String> _headers({bool jsonBody = false}) {
    final headers = <String, String>{
      'Accept': 'application/json',
      if (jsonBody) 'Content-Type': 'application/json',
    };
    final auth = AuthSession.authorizationHeader;
    if (auth != null) {
      headers['Authorization'] = auth;
    }
    return headers;
  }

  Map<String, dynamic> _parseEnvelope(http.Response response) {
    final decoded = _decodeObject(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw PosB2bPendingApprovalException(
        _readMessage(decoded) ?? 'Request failed (${response.statusCode}).',
      );
    }
    if (decoded['status'] != true) {
      throw PosB2bPendingApprovalException(
        _readMessage(decoded) ?? 'Request failed.',
      );
    }
    return decoded;
  }

  Map<String, dynamic> _decodeObject(String body) {
    if (body.trim().isEmpty) return {};
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    return {};
  }

  String? _readMessage(Map<String, dynamic> decoded) {
    final message = decoded['message']?.toString().trim();
    if (message != null && message.isNotEmpty) return message;
    return null;
  }
}
