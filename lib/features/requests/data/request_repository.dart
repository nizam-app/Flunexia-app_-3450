import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:flunexia_app/core/constants/api_constants.dart';
import 'package:flunexia_app/core/services/api_service.dart';
import 'package:flunexia_app/core/services/storage_service.dart';
import 'package:flunexia_app/core/utils/need_types.dart';
import 'package:flunexia_app/features/create_trip/data/trip_repository.dart';
import 'package:flunexia_app/features/requests/data/models/request_detail_model.dart';

class RequestRepository {
  RequestRepository({
    ApiService? apiService,
    StorageService? storageService,
  })  : _apiService = apiService ?? ApiService(),
        _storageService = storageService ?? StorageService();

  final ApiService _apiService;
  final StorageService _storageService;

  Future<List<BookingRequestModel>> fetchRequests({
    String? status,
    String? needType,
  }) async {
    return _fetchRequestList(
      ApiConstants.requestsList(
        status: status,
        needType: needType != null ? NeedTypes.toApi(needType) : null,
      ),
    );
  }

  Future<List<BookingRequestModel>> fetchRequestsForTrip(String tripId) async {
    return _fetchRequestList(ApiConstants.requestsList(trip: tripId));
  }

  Future<List<BookingRequestModel>> _fetchRequestList(String endpoint) async {
    final token = await _requireToken();

    http.Response response;
    try {
      response = await _apiService.get(endpoint, token: token);
    } on http.ClientException {
      throw TripException(
        'Unable to connect. Please check your internet connection.',
      );
    }

    final data = _decodeMap(response);
    if (response.statusCode == 200 && data['success'] == true) {
      return RequestsListResponse.fromJson(data).requests;
    }

    throw TripException(_extractErrorMessage(data, response.statusCode));
  }

  Future<RequestDetailModel> fetchRequest(String requestId) async {
    final token = await _requireToken();
    final response = await _get(ApiConstants.requestById(requestId), token);
    final data = _decodeMap(response);

    if (response.statusCode == 200 && data['success'] == true) {
      final requestJson = data['request'];
      if (requestJson is Map<String, dynamic>) {
        return RequestDetailModel.fromJson(requestJson);
      }
    }
    throw TripException(_extractErrorMessage(data, response.statusCode));
  }

  Future<List<RequestHistoryEntryModel>> fetchHistory(String requestId) async {
    final token = await _requireToken();
    final response = await _get(ApiConstants.requestHistory(requestId), token);
    final data = _decodeMap(response);

    if (response.statusCode == 200 && data['success'] == true) {
      final raw = data['history'];
      if (raw is List) {
        return raw
            .whereType<Map>()
            .map(
              (item) => RequestHistoryEntryModel.fromJson(
                Map<String, dynamic>.from(item),
              ),
            )
            .toList();
      }
    }
    throw TripException(_extractErrorMessage(data, response.statusCode));
  }

  Future<RequestDetailModel> createRequest({
    required String tripId,
    required String needType,
    required String message,
    String? providerId,
  }) async {
    final token = await _requireToken();
    final body = <String, dynamic>{
      'trip': tripId,
      'needType': NeedTypes.toApi(needType),
      'message': message.trim(),
    };
    if (providerId != null && providerId.isNotEmpty) {
      body['provider'] = providerId;
    }

    final response = await _post(ApiConstants.requests, token, body);
    final data = _decodeMap(response);

    if ((response.statusCode == 200 || response.statusCode == 201) &&
        data['success'] == true) {
      final requestJson = data['request'];
      if (requestJson is Map<String, dynamic>) {
        return RequestDetailModel.fromJson(requestJson);
      }
    }
    throw TripException(_extractErrorMessage(data, response.statusCode));
  }

  /// Opens pending service requests for each trip need type that does not
  /// already have one. Safe to call after publish or when viewing trip details.
  Future<int> ensureRequestsForTrip({
    required String tripId,
    required List<String> needTypes,
    String? message,
  }) async {
    if (tripId.trim().isEmpty || needTypes.isEmpty) return 0;

    final existing = await fetchRequestsForTrip(tripId);
    final openTypes = existing.map((request) => request.needType).toSet();
    final trimmedMessage = message?.trim() ?? '';
    var created = 0;

    for (final needType in needTypes) {
      final apiType = NeedTypes.toApi(needType);
      if (openTypes.contains(apiType)) continue;

      await createRequest(
        tripId: tripId,
        needType: apiType,
        message: trimmedMessage,
      );
      openTypes.add(apiType);
      created++;
    }

    return created;
  }

  Future<RequestDetailModel> updateRequest({
    required String requestId,
    required String message,
  }) async {
    final token = await _requireToken();
    final response = await _patch(
      ApiConstants.requestById(requestId),
      token,
      {'message': message.trim()},
    );
    final data = _decodeMap(response);

    if (response.statusCode == 200 && data['success'] == true) {
      final requestJson = data['request'];
      if (requestJson is Map<String, dynamic>) {
        return RequestDetailModel.fromJson(requestJson);
      }
    }
    throw TripException(_extractErrorMessage(data, response.statusCode));
  }

  Future<void> deleteRequest(String requestId) async {
    final token = await _requireToken();
    final response = await _delete(ApiConstants.requestById(requestId), token);
    _decodeMap(response);
  }

  Future<RequestDetailModel> updateRequestStatus({
    required String requestId,
    required String status,
  }) async {
    final token = await _requireToken();
    final response = await _patch(
      ApiConstants.requestStatus(requestId),
      token,
      {'status': status},
    );
    final data = _decodeMap(response);

    if (response.statusCode == 200 && data['success'] == true) {
      final requestJson = data['request'];
      if (requestJson is Map<String, dynamic>) {
        return RequestDetailModel.fromJson(requestJson);
      }
    }
    throw TripException(_extractErrorMessage(data, response.statusCode));
  }

  Future<RequestDetailModel> postMessage({
    required String requestId,
    required String body,
  }) async {
    final token = await _requireToken();
    final response = await _post(
      ApiConstants.requestMessages(requestId),
      token,
      {'body': body.trim()},
    );
    final data = _decodeMap(response);

    if ((response.statusCode == 200 || response.statusCode == 201) &&
        data['success'] == true) {
      final requestJson = data['request'];
      if (requestJson is Map<String, dynamic>) {
        return RequestDetailModel.fromJson(requestJson);
      }
    }
    throw TripException(_extractErrorMessage(data, response.statusCode));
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

  Future<http.Response> _post(
    String endpoint,
    String token,
    Map<String, dynamic> body,
  ) async {
    try {
      return await _apiService.post(endpoint, body: body, token: token);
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

  Future<http.Response> _delete(String endpoint, String token) async {
    try {
      return await _apiService.delete(endpoint, token: token);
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

    final error = data['error'];
    if (error is String && error.isNotEmpty) return error;
    if (error is Map) {
      final nested = error['message'];
      if (nested is String && nested.isNotEmpty) return nested;
    }

    if (statusCode == 401 || statusCode == 403) {
      return 'Session expired. Please sign in again.';
    }

    return 'Failed to load requests. Please try again.';
  }
}
