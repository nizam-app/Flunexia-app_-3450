import 'package:flutter/material.dart';
import 'package:flunexia_app/core/services/api_service.dart';
import 'package:flunexia_app/core/services/storage_service.dart';
import 'package:flunexia_app/core/constants/api_constants.dart';
import 'package:flunexia_app/core/utils/api_response.dart';
import 'package:flunexia_app/features/auth/data/models/user_model.dart';
import 'package:flunexia_app/features/auth/screens/login_screen.dart';
import 'package:flunexia_app/features/organizer Dashboard/screens/organizer_dashboard.dart';
import 'package:flunexia_app/features/provider_dashbord/screens/provider_dashbord_screen.dart';

class SessionManager {
  SessionManager({
    StorageService? storage,
    ApiService? api,
  })  : _storage = storage ?? StorageService(),
        _api = api ?? ApiService();

  final StorageService _storage;
  final ApiService _api;

  Future<UserModel?> restoreUser() async {
    final token = await _storage.getToken();
    if (token == null || token.isEmpty) return null;

    final cached = await _storage.getUser();
    if (cached != null && cached.id.isNotEmpty) return cached;

    try {
      final response = await _api.get(ApiConstants.usersMe, token: token);
      final data = decodeJsonMap(response);
      if (data['success'] == true && data['user'] is Map<String, dynamic>) {
        final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
        await _storage.saveUser(user);
        return user;
      }
    } catch (_) {
      await _storage.clearSession();
    }
    return null;
  }

  Future<void> logout(BuildContext context) async {
    final token = await _storage.getToken();
    if (token != null && token.isNotEmpty) {
      try {
        await _api.post(ApiConstants.logout, token: token);
      } catch (_) {}
    }
    await _storage.clearSession();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  static Widget homeForRole(String role) {
    if (role == 'provider') return const ProviderDashboardScreen();
    return const OrganizerDashboard();
  }
}
