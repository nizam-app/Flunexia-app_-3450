import 'request_model.dart';

export 'request_model.dart' show
    BookingRequestModel,
    RequestOfferSummaryModel,
    RequestProviderModel,
    RequestTripModel,
    RequestsListResponse;

class RequestMessageModel {
  const RequestMessageModel({
    required this.id,
    required this.body,
    required this.authorName,
    required this.authorRole,
    this.createdAt,
  });

  final String id;
  final String body;
  final String authorName;
  final String authorRole;
  final String? createdAt;

  factory RequestMessageModel.fromJson(Map<String, dynamic> json) {
    final author = json['author'];
    String name = 'User';
    String role = '';
    if (author is Map<String, dynamic>) {
      name = author['name']?.toString() ?? name;
      role = author['role']?.toString() ?? '';
    }
    return RequestMessageModel(
      id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      authorName: name,
      authorRole: role,
      createdAt: json['createdAt']?.toString(),
    );
  }
}

class RequestHistoryEntryModel {
  const RequestHistoryEntryModel({
    required this.id,
    required this.action,
    required this.summary,
    this.actorName,
    this.createdAt,
  });

  final String id;
  final String action;
  final String summary;
  final String? actorName;
  final String? createdAt;

  factory RequestHistoryEntryModel.fromJson(Map<String, dynamic> json) {
    final actor = json['actor'];
    return RequestHistoryEntryModel(
      id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
      action: json['action']?.toString() ?? '',
      summary: json['summary']?.toString() ?? '',
      actorName: actor is Map ? actor['name']?.toString() : null,
      createdAt: json['createdAt']?.toString(),
    );
  }
}

class RequestDetailModel extends BookingRequestModel {
  const RequestDetailModel({
    required super.id,
    required super.needType,
    required super.message,
    required super.status,
    super.trip,
    super.provider,
    super.acceptedOffer,
    this.displayStatus,
    this.displayStatusLabel,
    this.messages = const [],
    this.offerCountsTotal = 0,
  });

  final String? displayStatus;
  final String? displayStatusLabel;
  final List<RequestMessageModel> messages;
  final int offerCountsTotal;

  factory RequestDetailModel.fromJson(Map<String, dynamic> json) {
    final base = BookingRequestModel.fromJson(json);
    final messagesRaw = json['messages'];
    final offerCounts = json['offerCounts'];

    return RequestDetailModel(
      id: base.id,
      needType: base.needType,
      message: base.message,
      status: base.status,
      trip: base.trip,
      provider: base.provider,
      acceptedOffer: base.acceptedOffer,
      displayStatus: json['displayStatus']?.toString(),
      displayStatusLabel: json['displayStatusLabel']?.toString(),
      messages: messagesRaw is List
          ? messagesRaw
              .whereType<Map>()
              .map(
                (item) => RequestMessageModel.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
          : const [],
      offerCountsTotal: offerCounts is Map
          ? (offerCounts['total'] as num?)?.toInt() ?? 0
          : 0,
    );
  }
}
