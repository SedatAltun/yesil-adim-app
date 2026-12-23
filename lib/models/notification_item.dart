class BroadcastItem {
  const BroadcastItem({
    required this.id,
    required this.reportId,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.isRead,
    required this.reportStatus,
    required this.category,
    required this.building,
    required this.reportTitle,
  });

  final String id;
  final String reportId;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool isRead;
  final String? reportStatus;
  final String? category;
  final String? building;
  final String? reportTitle;

  factory BroadcastItem.fromMap(Map<String, dynamic> map) {
    return BroadcastItem(
      id: map['id'] as String,
      reportId: map['report_id'] as String,
      title: map['title'] as String? ?? '',
      body: map['body'] as String? ?? '',
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
      isRead: map['is_read'] as bool? ?? false,
      reportStatus: map['report_status'] as String?,
      category: map['category'] as String?,
      building: map['building'] as String?,
      reportTitle: map['report_title'] as String?,
    );
  }

  BroadcastItem copyWith({bool? isRead}) {
    return BroadcastItem(
      id: id,
      reportId: reportId,
      title: title,
      body: body,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
      reportStatus: reportStatus,
      category: category,
      building: building,
      reportTitle: reportTitle,
    );
  }
}

class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.reportId,
    required this.isRead,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String body;
  final String type;
  final String? reportId;
  final bool isRead;
  final DateTime createdAt;

  factory NotificationItem.fromMap(Map<String, dynamic> map) {
    return NotificationItem(
      id: map['id'] as String,
      title: map['title'] as String? ?? '',
      body: map['body'] as String? ?? '',
      type: map['type'] as String? ?? 'info',
      reportId: map['report_id'] as String?,
      isRead: map['is_read'] as bool? ?? false,
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
    );
  }

  NotificationItem copyWith({bool? isRead}) {
    return NotificationItem(
      id: id,
      title: title,
      body: body,
      type: type,
      reportId: reportId,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }
}
