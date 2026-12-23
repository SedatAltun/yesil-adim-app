import 'package:flutter/material.dart';

import '../core/app_config.dart';
import '../core/theme.dart';

class ReportItem {
  const ReportItem({
    required this.id,
    required this.userId,
    required this.category,
    required this.title,
    required this.description,
    required this.building,
    required this.floor,
    required this.room,
    required this.status,
    required this.proofPhotoPath,
    required this.confirmationCount,
    required this.requiredConfirmations,
    required this.pointsAwarded,
    required this.createdAt,
    required this.updatedAt,
    required this.resolvedAt,
    required this.authorName,
    required this.facultyName,
    required this.facultyShort,
    required this.photoPaths,
    required this.confirmed,
    required this.isMine,
  });

  final String id;
  final String userId;
  final String category;
  final String title;
  final String? description;
  final String building;
  final String? floor;
  final String? room;
  final String status;
  final String? proofPhotoPath;
  final int confirmationCount;
  final int requiredConfirmations;
  final int pointsAwarded;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? resolvedAt;
  final String authorName;
  final String? facultyName;
  final String? facultyShort;
  final List<String> photoPaths;
  final bool confirmed;
  final bool isMine;

  factory ReportItem.fromMap(Map<String, dynamic> map) {
    return ReportItem(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      category: map['category'] as String? ?? 'other',
      title: map['title'] as String? ?? '',
      description: map['description'] as String?,
      building: map['building'] as String? ?? '',
      floor: map['floor'] as String?,
      room: map['room'] as String?,
      status: map['status'] as String? ?? 'open',
      proofPhotoPath: map['proof_photo_path'] as String?,
      confirmationCount: (map['confirmation_count'] as num?)?.toInt() ?? 0,
      requiredConfirmations:
          (map['required_confirmations'] as num?)?.toInt() ?? 3,
      pointsAwarded: (map['points_awarded'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
      updatedAt: DateTime.parse(
        (map['updated_at'] as String?) ?? (map['created_at'] as String),
      ).toLocal(),
      resolvedAt: map['resolved_at'] == null
          ? null
          : DateTime.parse(map['resolved_at'] as String).toLocal(),
      authorName: map['author_name'] as String? ?? 'Öğrenci',
      facultyName: map['faculty_name'] as String?,
      facultyShort: map['faculty_short'] as String?,
      photoPaths: ((map['photo_paths'] as List?) ?? const [])
          .map((item) => item.toString())
          .toList(),
      confirmed: map['confirmed'] as bool? ?? false,
      isMine: map['is_mine'] as bool? ?? false,
    );
  }

  ReportItem copyConfirmed() {
    return ReportItem(
      id: id,
      userId: userId,
      category: category,
      title: title,
      description: description,
      building: building,
      floor: floor,
      room: room,
      status: status == 'open' ? 'pending' : status,
      proofPhotoPath: proofPhotoPath,
      confirmationCount: confirmationCount + 1,
      requiredConfirmations: requiredConfirmations,
      pointsAwarded: pointsAwarded,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
      resolvedAt: resolvedAt,
      authorName: authorName,
      facultyName: facultyName,
      facultyShort: facultyShort,
      photoPaths: photoPaths,
      confirmed: true,
      isMine: isMine,
    );
  }

  bool get isActive => status != 'resolved' && status != 'rejected';

  bool get canConfirm =>
      !isMine &&
      !confirmed &&
      (status == 'open' || status == 'pending');

  int get confirmationsLeft =>
      (requiredConfirmations - confirmationCount).clamp(0, requiredConfirmations);

  String? get coverPhotoPath =>
      photoPaths.isNotEmpty ? photoPaths.first : null;

  String? get coverPhotoUrl {
    final path = coverPhotoPath;
    return path == null ? null : AppConfig.publicPhotoUrl(path);
  }

  String? get proofPhotoUrl {
    final path = proofPhotoPath;
    return path == null ? null : AppConfig.publicPhotoUrl(path);
  }

  String get location {
    final parts = [
      building,
      if (floor != null && floor!.trim().isNotEmpty) floor!.trim(),
      if (room != null && room!.trim().isNotEmpty) room!.trim(),
    ];
    return parts.join(' • ');
  }

  String get categoryLabel => switch (category) {
        'light' => 'Aydınlatma',
        'water' => 'Su',
        'technical' => 'Teknik Arıza',
        _ => 'Diğer',
      };

  String get statusLabel => switch (status) {
        'open' => 'Açık',
        'pending' => 'Doğrulanıyor',
        'approved' => 'Onaylandı',
        'forwarded' => "İMÜ'ye İletildi",
        'resolved' => 'Çözüldü',
        'rejected' => 'Reddedildi',
        _ => 'Bilinmiyor',
      };

  Color get statusColor => switch (status) {
        'open' => AppColors.warning,
        'pending' => AppColors.water,
        'approved' => AppColors.brand,
        'forwarded' => AppColors.primary,
        'resolved' => AppColors.primaryDark,
        'rejected' => AppColors.danger,
        _ => AppColors.muted,
      };

  Color get statusBackground => switch (status) {
        'open' => AppColors.warningSoft,
        'pending' => AppColors.waterSoft,
        'approved' => AppColors.brandSoft,
        'forwarded' => AppColors.primarySoft,
        'resolved' => AppColors.primarySoft,
        'rejected' => AppColors.dangerSoft,
        _ => const Color(0xFFF1F5F3),
      };

  IconData get categoryIcon => switch (category) {
        'light' => Icons.lightbulb_outline_rounded,
        'water' => Icons.water_drop_outlined,
        'technical' => Icons.build_circle_outlined,
        _ => Icons.eco_outlined,
      };

  Color get categoryColor => switch (category) {
        'light' => AppColors.warning,
        'water' => AppColors.water,
        'technical' => AppColors.primary,
        _ => AppColors.brand,
      };

  Color get categorySoftColor => switch (category) {
        'light' => AppColors.warningSoft,
        'water' => AppColors.waterSoft,
        'technical' => AppColors.primarySoft,
        _ => AppColors.brandSoft,
      };
}
