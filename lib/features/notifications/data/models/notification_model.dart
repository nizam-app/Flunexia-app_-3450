class NotificationModel {
  const NotificationModel({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.read,
    this.tripId,
    this.requestId,
    this.createdAt,
  });

  final String id;
  final String title;
  final String body;
  final String type;
  final bool read;
  final String? tripId;
  final String? requestId;
  final String? createdAt;

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      read: json['read'] == true,
      tripId: json['trip']?.toString(),
      requestId: json['request']?.toString(),
      createdAt: json['createdAt']?.toString(),
    );
  }
}

class NotificationsListResponse {
  const NotificationsListResponse({
    required this.notifications,
    required this.unreadCount,
  });

  final List<NotificationModel> notifications;
  final int unreadCount;

  factory NotificationsListResponse.fromJson(Map<String, dynamic> json) {
    final raw = json['notifications'] ?? json['data'];
    return NotificationsListResponse(
      unreadCount: _readInt(json['unreadCount']),
      notifications: raw is List
          ? raw
              .whereType<Map>()
              .map(
                (item) => NotificationModel.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
          : const [],
    );
  }

  static int _readInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}
