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

class ProviderRequestOrganizerModel {
  const ProviderRequestOrganizerModel({
    required this.id,
    required this.name,
    this.email,
    this.role,
    this.organizationType,
    this.avatar,
  });

  final String id;
  final String name;
  final String? email;
  final String? role;
  final String? organizationType;
  final String? avatar;

  factory ProviderRequestOrganizerModel.fromJson(Map<String, dynamic> json) {
    return ProviderRequestOrganizerModel(
      id: _readString(json['_id'] ?? json['id']),
      name: _readString(json['name']),
      email: json['email'] as String?,
      role: json['role'] as String?,
      organizationType: json['organizationType'] as String?,
      avatar: json['avatar'] as String?,
    );
  }
}

class ProviderRequestTripModel {
  const ProviderRequestTripModel({
    required this.id,
    required this.title,
    required this.location,
    this.description,
    this.startDate,
    this.endDate,
    this.participants = 0,
    this.needTypes = const [],
    this.bookingMode,
    this.status,
    this.image,
    this.budgetEstimate,
    this.budgetCurrency,
  });

  final String id;
  final String title;
  final String location;
  final String? description;
  final String? startDate;
  final String? endDate;
  final int participants;
  final List<String> needTypes;
  final String? bookingMode;
  final String? status;
  final String? image;
  final num? budgetEstimate;
  final String? budgetCurrency;

  factory ProviderRequestTripModel.fromJson(Map<String, dynamic> json) {
    return ProviderRequestTripModel(
      id: _readString(json['_id'] ?? json['id']),
      title: _readString(json['title']),
      location: _readString(json['location']),
      description: json['description'] as String?,
      startDate: json['startDate'] as String?,
      endDate: json['endDate'] as String?,
      participants: _readInt(json['participants']),
      needTypes: (json['needTypes'] as List<dynamic>?)
              ?.map((item) => item.toString())
              .toList() ??
          const [],
      bookingMode: json['bookingMode'] as String?,
      status: json['status'] as String?,
      image: json['image'] as String?,
      budgetEstimate: json['budgetEstimate'] is num
          ? json['budgetEstimate'] as num
          : num.tryParse(json['budgetEstimate']?.toString() ?? ''),
      budgetCurrency: json['budgetCurrency'] as String?,
    );
  }
}

class ProviderRequestOfferCountsModel {
  const ProviderRequestOfferCountsModel({
    required this.total,
    required this.submitted,
  });

  final int total;
  final int submitted;

  factory ProviderRequestOfferCountsModel.fromJson(Map<String, dynamic> json) {
    return ProviderRequestOfferCountsModel(
      total: _readInt(json['total']),
      submitted: _readInt(json['submitted']),
    );
  }
}

class ProviderRequestModel {
  const ProviderRequestModel({
    required this.id,
    required this.needType,
    required this.status,
    this.message,
    this.displayStatus,
    this.displayStatusLabel,
    this.trip,
    this.organizer,
    this.offerCounts,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String needType;
  final String status;
  final String? message;
  final String? displayStatus;
  final String? displayStatusLabel;
  final ProviderRequestTripModel? trip;
  final ProviderRequestOrganizerModel? organizer;
  final ProviderRequestOfferCountsModel? offerCounts;
  final String? createdAt;
  final String? updatedAt;

  factory ProviderRequestModel.fromJson(Map<String, dynamic> json) {
    final tripJson = json['trip'];
    final organizerJson = json['organizer'];
    final offerCountsJson = json['offerCounts'];

    return ProviderRequestModel(
      id: _readString(json['_id'] ?? json['id']),
      needType: _readString(json['needType']),
      status: _readString(json['status']),
      message: json['message'] as String?,
      displayStatus: json['displayStatus'] as String?,
      displayStatusLabel: json['displayStatusLabel'] as String?,
      createdAt: json['createdAt'] as String?,
      updatedAt: json['updatedAt'] as String?,
      trip: tripJson is Map<String, dynamic>
          ? ProviderRequestTripModel.fromJson(tripJson)
          : null,
      organizer: organizerJson is Map<String, dynamic>
          ? ProviderRequestOrganizerModel.fromJson(organizerJson)
          : null,
      offerCounts: offerCountsJson is Map<String, dynamic>
          ? ProviderRequestOfferCountsModel.fromJson(offerCountsJson)
          : null,
    );
  }
}

class ProviderRequestsListResponse {
  const ProviderRequestsListResponse({
    required this.success,
    required this.count,
    required this.requests,
  });

  final bool success;
  final int count;
  final List<ProviderRequestModel> requests;

  factory ProviderRequestsListResponse.fromJson(Map<String, dynamic> json) {
    final raw = json['requests'] ?? json['data'];

    return ProviderRequestsListResponse(
      success: json['success'] == true,
      count: _readInt(json['count']),
      requests: raw is List
          ? raw
              .whereType<Map>()
              .map(
                (item) => ProviderRequestModel.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
          : const [],
    );
  }
}
