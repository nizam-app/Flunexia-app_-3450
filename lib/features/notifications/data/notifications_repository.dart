import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:flunexia_app/core/constants/api_constants.dart';
import 'package:flunexia_app/core/services/api_service.dart';
import 'package:flunexia_app/core/services/storage_service.dart';
import 'package:flunexia_app/features/create_trip/data/trip_repository.dart';
import 'package:flunexia_app/features/notifications/data/models/notification_model.dart';

class NotificationsRepository {
  NotificationsRepository({
    ApiService? apiService,
    StorageService? storageService,
  })  : _apiService = apiService ?? ApiService(),
        _storageService = storageService ?? StorageService();

  final ApiService _apiService;
  final StorageService _storageService;

  Future<NotificationsListResponse> fetchNotifications({
    bool? read,
    int page = 1,
    int limit = 30,
  }) async {
    final token = await _requireToken();
    final params = <String>['page=$page', 'limit=$limit'];
    if (read != null) params.add('read=$read');

    final response = await _get(
      '${ApiConstants.notifications}?${params.join('&')}',
      token,
    );
    final data = _decodeMap(response);
    if (response.statusCode == 200 && data['success'] == true) {
      return NotificationsListResponse.fromJson(data);
    }
    throw TripException(_extractErrorMessage(data, response.statusCode));
  }

  Future<void> markRead(String notificationId) async {
    final token = await _requireToken();
    final response = await _patch(
      ApiConstants.notificationRead(notificationId),
      token,
      const {},
    );
    _decodeMap(response);
  }

  Future<void> markAllRead() async {
    final token = await _requireToken();
    final response = await _patch(
      ApiConstants.notificationsReadAll,
      token,
      const {},
    );
    _decodeMap(response);
  }

  Future<String> _requireToken() async {
    final token = await _storageService.getToken();
    if (token == null || token.isEmpty) {
      throw TripException('You are not logged in. Please sign in again.');
    }
    return token;
  }

  Future<http.Response> _get(String endpoint, String token) async {
    try {
      return await _apiService.get(endpoint, token: token);
    } on http.ClientException {
      throw TripException(
        'Unable to connect. Please check your internet connection.',
      );
    }
  }

  Future<http.Response> _patch(
    String endpoint,
    String token,
    Map<String, dynamic> body,
  ) async {
    try {
      return await _apiService.patch(endpoint, body: body, token: token);
    } on http.ClientException {
      throw TripException(
        'Unable to connect. Please check your internet connection.',
      );
    }
  }

  Map<String, dynamic> _decodeMap(http.Response response) {
    if (response.body.trim().isEmpty) {
      if (response.statusCode == 401 || response.statusCode == 403) {
        throw TripException('Session expired. Please sign in again.');
      }
      throw TripException('Empty server response. Please try again.');
    }

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw TripException('Invalid server response. Please try again.');
      }
      if (response.statusCode >= 400) {
        throw TripException(_extractErrorMessage(decoded, response.statusCode));
      }
      return decoded;
    } catch (error) {
      if (error is TripException) rethrow;
      throw TripException('Invalid server response. Please try again.');
    }
  }

  String _extractErrorMessage(Map<String, dynamic> data, int statusCode) {
    final message = data['message'];
    if (message is String && message.isNotEmpty) return message;
    if (statusCode == 401 || statusCode == 403) {
      return 'Session expired. Please sign in again.';
    }
    return 'Failed to load notifications.';
  }
}
