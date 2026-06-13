import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:flunexia_app/core/constants/api_constants.dart';
import 'package:flunexia_app/core/services/api_service.dart';
import 'package:flunexia_app/features/create_trip/data/trip_repository.dart';

class DestinationImageResult {
  const DestinationImageResult({
    required this.url,
    this.source,
    this.attribution,
  });

  final String url;
  final String? source;
  final String? attribution;

  factory DestinationImageResult.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const DestinationImageResult(url: '');
    return DestinationImageResult(
      url: json['url']?.toString() ?? '',
      source: json['source']?.toString(),
      attribution: json['attribution']?.toString(),
    );
  }
}

class UtilsRepository {
  UtilsRepository({ApiService? apiService}) : _apiService = apiService ?? ApiService();

  final ApiService _apiService;

  Future<DestinationImageResult> fetchDestinationImage(String query) async {
    if (query.trim().isEmpty) {
      return const DestinationImageResult(url: '');
    }

    http.Response response;
    try {
      response = await _apiService.get(
        ApiConstants.destinationImageQuery(query.trim()),
      );
    } on http.ClientException {
      throw TripException(
        'Unable to connect. Please check your internet connection.',
      );
    }

    if (response.body.trim().isEmpty) {
      return const DestinationImageResult(url: '');
    }

    try {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200 && data['success'] == true) {
        final image = data['image'];
        if (image is Map<String, dynamic>) {
          return DestinationImageResult.fromJson(image);
        }
      }
    } catch (_) {}

    return const DestinationImageResult(url: '');
  }
}
