import 'dart:convert';

import 'package:flunexia_app/core/constants/api_constants.dart';
import 'package:flunexia_app/core/services/api_service.dart';
import 'package:flunexia_app/core/services/storage_service.dart';
import 'package:flunexia_app/features/auth/data/models/login_response_model.dart';

class AuthException implements Exception {
  AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AuthRepository {
  AuthRepository({
    ApiService? apiService,
    StorageService? storageService,
  })  : _apiService = apiService ?? ApiService(),
        _storageService = storageService ?? StorageService();

  final ApiService _apiService;
  final StorageService _storageService;

  Future<LoginResponseModel> login({
    required String email,
    required String password,
  }) async {
    final response = await _apiService.post(
      ApiConstants.login,
      body: {
        'email': email.trim(),
        'password': password,
      },
    );

    return _parseAuthResponse(response);
  }

  Future<LoginResponseModel> register({
    required String email,
    required String password,
    required String name,
    required String accountType,
    String? organizationType,
    String? providerType,
  }) async {
    final body = <String, dynamic>{
      'email': email.trim(),
      'password': password,
      'name': name.trim(),
      'accountType': accountType,
    };
    if (organizationType != null && organizationType.trim().isNotEmpty) {
      body['organizationType'] = organizationType.trim();
    }
    if (providerType != null && providerType.trim().isNotEmpty) {
      body['providerType'] = providerType.trim();
    }

    final response = await _apiService.post(ApiConstants.register, body: body);
    return _parseAuthResponse(response, successCodes: const [200, 201]);
  }

  Future<String> forgotPassword({required String email}) async {
    final response = await _apiService.post(
      ApiConstants.forgotPassword,
      body: {'email': email.trim()},
    );

    Map<String, dynamic> data;
    try {
      data = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw AuthException('Invalid server response. Please try again.');
    }

    if (response.statusCode == 200 && data['success'] == true) {
      return data['message'] as String? ??
          'If an account exists, a reset link has been sent to your email.';
    }

    throw AuthException(
      data['message'] as String? ??
          data['error'] as String? ??
          'Could not send reset email. Please try again.',
    );
  }

  Future<LoginResponseModel> _parseAuthResponse(
    dynamic response, {
    List<int> successCodes = const [200],
  }) async {
    Map<String, dynamic> data;
    try {
      data = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw AuthException('Invalid server response. Please try again.');
    }

    if (successCodes.contains(response.statusCode) && data['success'] == true) {
      final loginResponse = LoginResponseModel.fromJson(data);
      if (loginResponse.token.isEmpty) {
        throw AuthException('Authentication failed. No token received.');
      }
      await _storageService.saveToken(loginResponse.token);
      await _storageService.saveUser(loginResponse.user);
      return loginResponse;
    }

    final message = data['message'] as String? ??
        data['error'] as String? ??
        'Authentication failed. Please try again.';
    throw AuthException(message);
  }

  Future<void> clearSession() => _storageService.clearSession();
}
