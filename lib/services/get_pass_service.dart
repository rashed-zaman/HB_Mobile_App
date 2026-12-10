import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/get_pass_detail.dart';
import 'auth_session.dart';
import 'authenticated_http_client.dart';

class GetPassException implements Exception {
  const GetPassException(this.message);

  final String message;

  @override
  String toString() => message;
}

class GetPassService {
  GetPassService({http.Client? client})
      : _client = client ?? AuthenticatedHttpClient();

  final http.Client _client;

  Future<GetPassDetail> lookup(String invoiceNumber) =>
      _post(ApiConfig.getPassLookup, invoiceNumber);

  Future<GetPassDetail> confirm(String invoiceNumber) =>
      _post(ApiConfig.getPassConfirm, invoiceNumber);

  Future<GetPassDetail> _post(Uri uri, String invoiceNumber) async {
    final trimmed = invoiceNumber.trim();
    if (trimmed.isEmpty) {
      throw const GetPassException('Please enter an invoice number.');
    }

    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    final auth = AuthSession.authorizationHeader;
    if (auth != null) {
      headers['Authorization'] = auth;
    }

    try {
      final response = await _client
          .post(
            uri,
            headers: headers,
            body: jsonEncode({'invoiceNumber': trimmed}),
          )
          .timeout(const Duration(seconds: 25));

      final decoded = _decodeObject(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw GetPassException(
          _readErrorMessage(decoded) ??
              'Request failed (${response.statusCode}).',
        );
      }
      if (decoded['status'] != true) {
        throw GetPassException(
          _readErrorMessage(decoded) ?? 'Get pass request failed.',
        );
      }
      final data = decoded['data'];
      if (data is! Map) {
        throw const GetPassException('Invalid get pass response.');
      }
      return GetPassDetail.fromJson(Map<String, dynamic>.from(data));
    } on TimeoutException {
      throw const GetPassException('Request timed out. Please try again.');
    } on GetPassException {
      rethrow;
    } catch (e) {
      throw GetPassException(e.toString());
    }
  }

  Map<String, dynamic> _decodeObject(String body) {
    if (body.trim().isEmpty) return {};
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    return {};
  }

  String? _readErrorMessage(Map<String, dynamic> decoded) {
    final message = decoded['message']?.toString().trim();
    if (message != null && message.isNotEmpty) return message;
    return null;
  }
}
