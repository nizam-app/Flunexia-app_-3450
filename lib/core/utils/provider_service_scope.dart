import 'package:flunexia_app/core/services/storage_service.dart';
import 'package:flunexia_app/core/utils/need_types.dart';
import 'package:flunexia_app/features/profile/data/profile_repository.dart';

/// Scopes provider-facing trip/request views by service category.
class ProviderServiceScope {
  ProviderServiceScope._();

  static Future<String?> loadProviderType({
    StorageService? storageService,
    ProfileRepository? profileRepository,
  }) async {
    final storage = storageService ?? StorageService();
    final profile = profileRepository ?? ProfileRepository();

    final cached = await storage.getUser();
    final cachedType = cached?.providerType?.trim();
    if (cachedType != null && cachedType.isNotEmpty) {
      return cachedType;
    }

    try {
      final user = await profile.fetchProfile();
      final type = user.providerType?.trim();
      if (type != null && type.isNotEmpty) return type;
    } catch (_) {}

    return cachedType;
  }

  static bool isFullPackageBooking(
    String? bookingMode, [
    List<String> needTypes = const [],
  ]) {
    final mode = _normalize(bookingMode);
    if (mode.isEmpty) return false;

    return mode == 'bundled' ||
        mode == 'full package' ||
        mode == 'fullpackage' ||
        mode == 'full_package' ||
        mode.contains('full package') ||
        mode.contains('fullpackage');
  }

  static bool isMultipleProvidersBooking(
    String? bookingMode,
    List<String> needTypes,
  ) {
    if (isFullPackageBooking(bookingMode, needTypes)) return false;

    final mode = _normalize(bookingMode);
    if (mode == 'multiple' ||
        mode == 'multiple providers' ||
        mode == 'multiple_providers' ||
        mode == 'split' ||
        mode == 'per service' ||
        mode == 'per_service') {
      return true;
    }

    return needTypes.length > 1;
  }

  static String? needTypeForProviderType(String? providerType) {
    switch (_normalize(providerType)) {
      case 'hotel':
      case 'accommodation':
        return 'Hotel';
      case 'restaurant':
      case 'catering':
      case 'food & catering':
        return 'Restaurant';
      case 'transport':
        return 'Transport';
      case 'activity':
      case 'guide & tour':
      case 'equipment':
        return 'Activity';
      default:
        return null;
    }
  }

  static bool matchesNeedType(String expected, String actual) {
    final left = NeedTypes.toApi(expected).toLowerCase();
    final right = NeedTypes.toApi(actual).toLowerCase();
    return left == right;
  }

  static bool providerHandlesNeedType(String? providerType, String needType) {
    final mapped = needTypeForProviderType(providerType);
    if (mapped == null) return true;
    return matchesNeedType(mapped, needType);
  }

  static bool tripVisibleToProvider({
    required String? providerType,
    required List<String> tripNeedTypes,
    required String? bookingMode,
  }) {
    if (isFullPackageBooking(bookingMode, tripNeedTypes)) return true;
    if (tripNeedTypes.isEmpty) return true;

    final mapped = needTypeForProviderType(providerType);
    if (mapped == null) return true;

    return tripNeedTypes.any((type) => matchesNeedType(mapped, type));
  }

  static String? itineraryNeedType(String itineraryType) {
    switch (_normalize(itineraryType)) {
      case 'transfer':
      case 'pickup':
        return 'Transport';
      case 'stay':
        return 'Hotel';
      case 'meal':
      case 'restaurant':
      case 'dining':
        return 'Restaurant';
      case 'activity':
      case 'destination':
      case 'tour':
        return 'Activity';
      default:
        return null;
    }
  }

  static bool itineraryVisibleToProvider({
    required String itineraryType,
    required String? providerType,
    required bool isFullPackage,
  }) {
    if (isFullPackage) return true;

    final mapped = needTypeForProviderType(providerType);
    if (mapped == null) return true;

    final itemNeedType = itineraryNeedType(itineraryType);
    if (itemNeedType == null) return false;
    return matchesNeedType(mapped, itemNeedType);
  }

  static String displayServiceType({
    required List<String> needTypes,
    required String? bookingMode,
    required String? providerType,
  }) {
    if (isFullPackageBooking(bookingMode, needTypes)) {
      return 'Full Service';
    }

    final mapped = needTypeForProviderType(providerType);
    if (mapped != null) {
      for (final type in needTypes) {
        if (matchesNeedType(mapped, type)) {
          return NeedTypes.toUi(type);
        }
      }
      return NeedTypes.toUi(mapped);
    }

    if (needTypes.isNotEmpty) return NeedTypes.toUi(needTypes.first);
    return 'Service';
  }

  static String _normalize(String? value) =>
      value?.trim().toLowerCase().replaceAll('_', ' ') ?? '';
}
