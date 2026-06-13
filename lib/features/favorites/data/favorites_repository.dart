import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:flunexia_app/core/constants/api_constants.dart';
import 'package:flunexia_app/core/services/api_service.dart';
import 'package:flunexia_app/core/services/storage_service.dart';
import 'package:flunexia_app/features/create_trip/data/trip_repository.dart';
import 'package:flunexia_app/features/favorites/data/models/favorite_model.dart';

class FavoritesRepository {
  FavoritesRepository({
    ApiService? apiService,
    StorageService? storageService,
  })  : _apiService = apiService ?? ApiService(),
        _storageService = storageService ?? StorageService();

  final ApiService _apiService;
  final StorageService _storageService;

  Future<List<FavoriteProviderModel>> fetchFavorites() async {
    final token = await _requireToken();
    final response = await _get(ApiConstants.favorites, token);
    final data = _decodeMap(response);

    if (response.statusCode == 200 && data['success'] == true) {
      final raw = data['providers'] ?? data['favorites'];
      if (raw is List) {
        return raw
            .whereType<Map>()
            .map(
              (item) => FavoriteProviderModel.fromJson(
                Map<String, dynamic>.from(
                  item is Map<String, dynamic> && item.containsKey('provider')
                      ? item['provider'] as Map<String, dynamic>
                      : item as Map<String, dynamic>,
                ),
              ),
            )
            .toList();
      }
      return const [];
    }
    throw TripException(_extractErrorMessage(data, response.statusCode));
  }

  Future<void> addFavorite(String providerId) async {
    final token = await _requireToken();
    final response = await _post(
      ApiConstants.favoriteProvider(providerId),
      token,
      const {},
    );
    _decodeMap(response);
  }

  Future<void> removeFavorite(String providerId) async {
    final token = await _requireToken();
    final response = await _delete(
      ApiConstants.favoriteProvider(providerId),
      token,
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
    if (statusCode == 401 || statusCode == 403) {
      return 'Session expired. Please sign in again.';
    }
    return 'Failed to update favorites.';
  }
}
