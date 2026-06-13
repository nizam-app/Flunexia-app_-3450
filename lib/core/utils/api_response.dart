import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiParseException implements Exception {
  ApiParseException(this.message);

  final String message;

  @override
  String toString() => message;
}

Map<String, dynamic> decodeJsonMap(http.Response response) {
  if (response.body.trim().isEmpty) {
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw ApiParseException('Session expired. Please sign in again.');
    }
    throw ApiParseException('Empty server response. Please try again.');
  }

  try {
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw ApiParseException('Invalid server response. Please try again.');
    }
    if (response.statusCode >= 400) {
      throw ApiParseException(extractErrorMessage(decoded, response.statusCode));
    }
    return decoded;
  } catch (error) {
    if (error is ApiParseException) rethrow;
    throw ApiParseException('Invalid server response. Please try again.');
  }
}

String extractErrorMessage(Map<String, dynamic> data, int statusCode) {
  final message = data['message'];
  if (message is String && message.isNotEmpty) return message;

  final error = data['error'];
  if (error is String && error.isNotEmpty) return error;
  if (error is Map) {
    final nested = error['message'];
    if (nested is String && nested.isNotEmpty) return nested;
  }

  if (statusCode == 401 || statusCode == 403) {
    return 'Session expired. Please sign in again.';
  }

  return 'Request failed. Please try again.';
}
