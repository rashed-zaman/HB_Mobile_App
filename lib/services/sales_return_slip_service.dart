import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/sales_return_slip.dart';
import 'auth_session.dart';
import 'authenticated_http_client.dart';

class SalesReturnSlipException implements Exception {
  const SalesReturnSlipException(this.message);

  final String message;

  @override
  String toString() => message;
}

class SalesReturnSlipService {
  SalesReturnSlipService({http.Client? client})
      : _client = client ?? AuthenticatedHttpClient();

  final http.Client _client;

  Future<SalesReturnSlip> lookupByNumber({
    required String returnNumber,
    String? paymentMethod,
  }) async {
    final slipNo = returnNumber.trim();
    if (slipNo.isEmpty) {
      throw const SalesReturnSlipException('Return slip number is required.');
    }

    final headers = <String, String>{
      'Accept': 'application/json',
    };
    final auth = AuthSession.authorizationHeader;
    if (auth != null) {
      headers['Authorization'] = auth;
    }

    try {
      final response = await _client
          .get(
            ApiConfig.salesReturnSlipByNumber(
              returnNumber: slipNo,
              paymentMethod: paymentMethod,
            ),
            headers: headers,
          )
          .timeout(const Duration(seconds: 20));

      final decoded = _decodeObject(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw SalesReturnSlipException(
          _readErrorMessage(decoded) ??
              'Failed to lookup slip (${response.statusCode}).',
        );
      }
      if (decoded['status'] != true) {
        throw SalesReturnSlipException(
          _readErrorMessage(decoded) ?? 'Slip lookup failed.',
        );
      }

      final data = decoded['data'];
      if (data is! Map<String, dynamic>) {
        throw const SalesReturnSlipException('Invalid slip lookup response.');
      }
      return SalesReturnSlip.fromJson(data);
    } on SalesReturnSlipException {
      rethrow;
    } catch (e) {
      throw SalesReturnSlipException(e.toString());
    }
  }

  void close() => _client.close();

  Map<String, dynamic> _decodeObject(String body) {
    if (body.trim().isEmpty) return {};
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) return decoded;
    return {};
  }

  String? _readErrorMessage(Map<String, dynamic> decoded) {
    final message = decoded['message']?.toString().trim();
    if (message != null && message.isNotEmpty) return message;
    return null;
  }
}
