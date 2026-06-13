int _readInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

String _readString(dynamic value) {
  if (value == null) return '';
  if (value is String) return value;
  return value.toString();
}

class ProviderDashboardStatsModel {
  const ProviderDashboardStatsModel({
    required this.availableRequests,
    required this.submittedOffers,
    required this.pendingResponses,
    required this.acceptedOffers,
    required this.completedBookings,
    required this.rejectedOffers,
  });

  final int availableRequests;
  final int submittedOffers;
  final int pendingResponses;
  final int acceptedOffers;
  final int completedBookings;
  final int rejectedOffers;

  factory ProviderDashboardStatsModel.fromJson(Map<String, dynamic> json) {
    return ProviderDashboardStatsModel(
      availableRequests: _readInt(json['availableRequests']),
      submittedOffers: _readInt(json['submittedOffers']),
      pendingResponses: _readInt(json['pendingResponses']),
      acceptedOffers: _readInt(json['acceptedOffers']),
      completedBookings: _readInt(json['completedBookings']),
      rejectedOffers: _readInt(json['rejectedOffers']),
    );
  }
}

class ProviderDashboardOrganizerModel {
  const ProviderDashboardOrganizerModel({
    required this.id,
    required this.name,
    this.organizationType,
    this.avatar,
  });

  final String id;
  final String name;
  final String? organizationType;
  final String? avatar;

  factory ProviderDashboardOrganizerModel.fromJson(Map<String, dynamic> json) {
    return ProviderDashboardOrganizerModel(
      id: _readString(json['_id'] ?? json['id']),
      name: _readString(json['name']),
      organizationType: json['organizationType'] as String?,
      avatar: json['avatar'] as String?,
    );
  }
}

class ProviderDashboardTripModel {
  const ProviderDashboardTripModel({
    required this.id,
    required this.title,
    required this.location,
    required this.status,
    this.startDate,
    this.endDate,
    this.participants = 0,
    this.needTypes = const [],
    this.bookingMode,
    this.image,
  });

  final String id;
  final String title;
  final String location;
  final String status;
  final String? startDate;
  final String? endDate;
  final int participants;
  final List<String> needTypes;
  final String? bookingMode;
  final String? image;

  factory ProviderDashboardTripModel.fromJson(Map<String, dynamic> json) {
    return ProviderDashboardTripModel(
      id: _readString(json['_id'] ?? json['id']),
      title: _readString(json['title']),
      location: _readString(json['location']),
      status: _readString(json['status']),
      startDate: json['startDate'] as String?,
      endDate: json['endDate'] as String?,
      participants: _readInt(json['participants']),
      needTypes: (json['needTypes'] as List<dynamic>?)
              ?.map((item) => item.toString())
              .toList() ??
          const [],
      bookingMode: json['bookingMode'] as String?,
      image: json['image'] as String?,
    );
  }
}

class ProviderDashboardRequestModel {
  const ProviderDashboardRequestModel({
    required this.id,
    required this.needType,
    required this.status,
    this.trip,
    this.organizer,
    this.message,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String needType;
  final String status;
  final ProviderDashboardTripModel? trip;
  final ProviderDashboardOrganizerModel? organizer;
  final String? message;
  final String? createdAt;
  final String? updatedAt;

  factory ProviderDashboardRequestModel.fromJson(Map<String, dynamic> json) {
    final tripJson = json['trip'];
    final organizerJson = json['organizer'];

    return ProviderDashboardRequestModel(
      id: _readString(json['_id'] ?? json['id']),
      needType: _readString(json['needType']),
      status: _readString(json['status']),
      message: json['message'] as String?,
      createdAt: json['createdAt'] as String?,
      updatedAt: json['updatedAt'] as String?,
      trip: tripJson is Map<String, dynamic>
          ? ProviderDashboardTripModel.fromJson(tripJson)
          : null,
      organizer: organizerJson is Map<String, dynamic>
          ? ProviderDashboardOrganizerModel.fromJson(organizerJson)
          : null,
    );
  }
}

class ProviderDashboardResponseModel {
  const ProviderDashboardResponseModel({
    required this.success,
    required this.role,
    required this.unreadCount,
    required this.stats,
    required this.recentRequests,
  });

  final bool success;
  final String role;
  final int unreadCount;
  final ProviderDashboardStatsModel stats;
  final List<ProviderDashboardRequestModel> recentRequests;

  factory ProviderDashboardResponseModel.fromJson(Map<String, dynamic> json) {
    final recent = json['recent'];
    final requests = recent is Map<String, dynamic>
        ? recent['requests'] as List<dynamic>? ?? const []
        : const [];

    return ProviderDashboardResponseModel(
      success: json['success'] == true,
      role: _readString(json['role']),
      unreadCount: _readInt(json['unreadCount']),
      stats: ProviderDashboardStatsModel.fromJson(
        json['stats'] is Map<String, dynamic>
            ? json['stats'] as Map<String, dynamic>
            : {},
      ),
      recentRequests: requests
          .whereType<Map>()
          .map(
            (request) => ProviderDashboardRequestModel.fromJson(
              Map<String, dynamic>.from(request),
            ),
          )
          .toList(),
    );
  }
}
