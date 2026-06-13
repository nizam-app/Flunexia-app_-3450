int _readInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

num? _readNum(dynamic value) {
  if (value is num) return value;
  if (value is String) return num.tryParse(value);
  return null;
}

String _readString(dynamic value) {
  if (value == null) return '';
  if (value is String) return value;
  return value.toString();
}

class ProviderTripOrganizerModel {
  const ProviderTripOrganizerModel({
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

  factory ProviderTripOrganizerModel.fromJson(Map<String, dynamic> json) {
    return ProviderTripOrganizerModel(
      id: _readString(json['_id'] ?? json['id']),
      name: _readString(json['name']),
      email: json['email'] as String?,
      role: json['role'] as String?,
      organizationType: json['organizationType'] as String?,
      avatar: json['avatar'] as String?,
    );
  }
}

class ProviderTripItineraryItem {
  const ProviderTripItineraryItem({
    required this.type,
    this.date,
    this.time,
    this.pickup,
    this.destination,
    this.location,
    this.detail,
    this.durationDays,
    this.label,
  });

  final String type;
  final String? date;
  final String? time;
  final String? pickup;
  final String? destination;
  final String? location;
  final String? detail;
  final int? durationDays;
  final String? label;

  factory ProviderTripItineraryItem.fromJson(Map<String, dynamic> json) {
    return ProviderTripItineraryItem(
      type: _readString(json['type']),
      date: json['date'] as String?,
      time: json['time'] as String?,
      pickup: json['pickup'] as String?,
      destination: json['destination'] as String?,
      location: json['location'] as String?,
      detail: json['detail'] as String?,
      durationDays: json['durationDays'] != null
          ? _readInt(json['durationDays'])
          : null,
      label: json['label'] as String?,
    );
  }

  String get displayText {
    switch (type.toLowerCase()) {
      case 'transfer':
        final parts = <String>[];
        if (date != null && date!.isNotEmpty) parts.add(date!);
        if (time != null && time!.isNotEmpty) parts.add(time!);
        if (pickup != null && pickup!.isNotEmpty) {
          parts.add('$pickup → ${destination ?? ''}');
        }
        return parts.join(' · ');
      case 'stay':
        final stayLocation = location ?? '';
        final days = durationDays != null ? ' ($durationDays days)' : '';
        final stayDetail = detail != null && detail!.isNotEmpty
            ? '$detail at $stayLocation'
            : stayLocation;
        return stayDetail + days;
      case 'pickup':
      case 'destination':
        final heading = label ?? type;
        return detail != null && detail!.isNotEmpty
            ? '$heading: $detail'
            : heading;
      default:
        return detail ?? label ?? type;
    }
  }
}

class ProviderTripModel {
  const ProviderTripModel({
    required this.id,
    required this.title,
    required this.location,
    required this.status,
    this.description,
    this.startDate,
    this.endDate,
    this.participants = 0,
    this.needTypes = const [],
    this.organizer,
    this.budgetEstimate,
    this.budgetCurrency,
    this.bookingMode,
    this.image,
    this.costPerParticipant,
    this.accessibility,
    this.joinedCount,
    this.itinerary = const [],
    this.createdAt,
  });

  final String id;
  final String title;
  final String location;
  final String status;
  final String? description;
  final String? startDate;
  final String? endDate;
  final int participants;
  final List<String> needTypes;
  final ProviderTripOrganizerModel? organizer;
  final num? budgetEstimate;
  final String? budgetCurrency;
  final String? bookingMode;
  final String? image;
  final num? costPerParticipant;
  final String? accessibility;
  final int? joinedCount;
  final List<ProviderTripItineraryItem> itinerary;
  final String? createdAt;

  factory ProviderTripModel.fromJson(Map<String, dynamic> json) {
    final organizerJson = json['organizer'];
    final rawItinerary = json['itinerary'] as List<dynamic>? ?? const [];

    return ProviderTripModel(
      id: _readString(json['_id'] ?? json['id']),
      title: _readString(json['title']),
      location: _readString(json['location']),
      status: _readString(json['status']),
      description: json['description'] as String?,
      startDate: json['startDate'] as String?,
      endDate: json['endDate'] as String?,
      participants: _readInt(json['participants']),
      needTypes: (json['needTypes'] as List<dynamic>?)
              ?.map((item) => item.toString())
              .toList() ??
          const [],
      budgetEstimate: _readNum(json['budgetEstimate']),
      budgetCurrency: json['budgetCurrency'] as String?,
      bookingMode: json['bookingMode'] as String?,
      image: json['image'] as String?,
      costPerParticipant: _readNum(json['costPerParticipant']),
      accessibility: json['accessibility'] as String?,
      joinedCount: json['joinedCount'] != null
          ? _readInt(json['joinedCount'])
          : null,
      itinerary: rawItinerary
          .whereType<Map>()
          .map(
            (item) => ProviderTripItineraryItem.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(),
      createdAt: json['createdAt'] as String?,
      organizer: organizerJson is Map<String, dynamic>
          ? ProviderTripOrganizerModel.fromJson(organizerJson)
          : null,
    );
  }
}

class ProviderTripDetailResponse {
  const ProviderTripDetailResponse({
    required this.success,
    required this.trip,
  });

  final bool success;
  final ProviderTripModel trip;

  factory ProviderTripDetailResponse.fromJson(
    Map<String, dynamic> json, {
    String? tripId,
  }) {
    return ProviderTripDetailResponse(
      success: json['success'] == true,
      trip: _extractTrip(json, tripId),
    );
  }

  static ProviderTripModel _extractTrip(
    Map<String, dynamic> json,
    String? tripId,
  ) {
    final tripJson = json['trip'];
    if (tripJson is Map<String, dynamic>) {
      return ProviderTripModel.fromJson(tripJson);
    }

    final trips = json['trips'];
    if (trips is List) {
      final parsed = trips
          .whereType<Map>()
          .map(
            (item) => ProviderTripModel.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList();
      if (parsed.isEmpty) {
        throw const FormatException('No trip found in response.');
      }
      if (tripId != null && tripId.isNotEmpty) {
        return parsed.firstWhere(
          (trip) => trip.id == tripId,
          orElse: () => parsed.first,
        );
      }
      return parsed.first;
    }

    if (json['_id'] != null || json['id'] != null) {
      return ProviderTripModel.fromJson(json);
    }

    throw const FormatException('Trip data not found in response.');
  }
}

class ProviderTripsPaginationModel {
  const ProviderTripsPaginationModel({
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
    required this.hasMore,
  });

  final int page;
  final int limit;
  final int total;
  final int totalPages;
  final bool hasMore;

  factory ProviderTripsPaginationModel.fromJson(Map<String, dynamic> json) {
    return ProviderTripsPaginationModel(
      page: _readInt(json['page']),
      limit: _readInt(json['limit']),
      total: _readInt(json['total']),
      totalPages: _readInt(json['totalPages']),
      hasMore: json['hasMore'] == true,
    );
  }
}

class ProviderTripsListResponse {
  const ProviderTripsListResponse({
    required this.success,
    required this.count,
    required this.pagination,
    required this.trips,
  });

  final bool success;
  final int count;
  final ProviderTripsPaginationModel pagination;
  final List<ProviderTripModel> trips;

  factory ProviderTripsListResponse.fromJson(Map<String, dynamic> json) {
    final paginationJson = json['pagination'];
    final rawTrips = json['trips'] as List<dynamic>? ?? const [];

    return ProviderTripsListResponse(
      success: json['success'] == true,
      count: _readInt(json['count']),
      pagination: paginationJson is Map<String, dynamic>
          ? ProviderTripsPaginationModel.fromJson(paginationJson)
          : const ProviderTripsPaginationModel(
              page: 1,
              limit: 20,
              total: 0,
              totalPages: 0,
              hasMore: false,
            ),
      trips: rawTrips
          .whereType<Map>()
          .map(
            (trip) => ProviderTripModel.fromJson(
              Map<String, dynamic>.from(trip),
            ),
          )
          .toList(),
    );
  }
}
