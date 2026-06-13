class ApiConstants {
  ApiConstants._();

  /// Override at build time: `--dart-define=API_BASE_URL=http://10.0.2.2:5000/api/v1`
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    //defaultValue: 'https://fluenixa-backend.onrender.com/api/v1',
    defaultValue: 'https://api.flunexia.fr/api/v1',
  );



  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String logout = '/auth/logout';
  static const String forgotPassword = '/auth/forgot-password';
  static const String mobileDashboard = '/mobile/dashboard';
  static const String trips = '/trips';
  static const String requests = '/requests';
  static const String offers = '/offers';
  static const String usersMe = '/users/me';
  static const String usersMeAvatar = '/users/me/avatar';
  static const String favorites = '/favorites';
  static const String notifications = '/notifications';
  static const String notificationsReadAll = '/notifications/read-all';
  static const String destinationImage = '/utils/destination-image';

  static String requestsList({String? status, String? trip, String? needType}) {
    final params = <String>[];
    if (status != null && status.isNotEmpty) params.add('status=$status');
    if (trip != null && trip.isNotEmpty) params.add('trip=$trip');
    if (needType != null && needType.isNotEmpty) {
      params.add('needType=${Uri.encodeQueryComponent(needType)}');
    }
    if (params.isEmpty) return requests;
    return '$requests?${params.join('&')}';
  }

  static String tripsList({int page = 1, int limit = 20, String? status}) {
    final params = <String>['page=$page', 'limit=$limit'];
    if (status != null && status.isNotEmpty) params.add('status=$status');
    return '$trips?${params.join('&')}';
  }

  static String tripById(String tripId) => '/trips/$tripId';
  static String tripDuplicate(String tripId) => '/trips/$tripId/duplicate';

  static String requestsByTrip(String tripId) => '/requests?trip=$tripId';
  static String requestById(String requestId) => '/requests/$requestId';
  static String requestStatus(String requestId) =>
      '/requests/$requestId/status';
  static String requestHistory(String requestId) =>
      '/requests/$requestId/history';
  static String requestMessages(String requestId) =>
      '/requests/$requestId/messages';
  static String requestOffers(String requestId) =>
      '/requests/$requestId/offers';
  static String offerById(String offerId) => '/offers/$offerId';
  static String offerStatus(String offerId) => '/offers/$offerId/status';
  static String favoriteProvider(String providerId) =>
      '/favorites/$providerId';
  static String notificationRead(String notificationId) =>
      '/notifications/$notificationId/read';
  static String destinationImageQuery(String query) =>
      '$destinationImage?q=${Uri.encodeQueryComponent(query)}';
}
