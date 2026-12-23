import 'package:flutter/material.dart';

class PointEntry {
  const PointEntry({
    required this.id,
    required this.amount,
    required this.reason,
    required this.createdAt,
    required this.reportTitle,
  });

  final String id;
  final int amount;
  final String reason;
  final DateTime createdAt;
  final String? reportTitle;

  factory PointEntry.fromMap(Map<String, dynamic> map) {
    return PointEntry(
      id: map['id'] as String,
      amount: (map['amount'] as num).toInt(),
      reason: map['reason'] as String? ?? '',
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
      reportTitle: map['report_title'] as String?,
    );
  }

  String get label => switch (reason) {
        'report_created' => 'İhbar oluşturdun',
        'confirmation' => 'İhbar doğruladın',
        'report_approved' => 'İhbarın onaylandı',
        'card_transfer' => 'İMÜKart aktarımı',
        _ => 'Puan hareketi',
      };

  IconData get icon => switch (reason) {
        'report_created' => Icons.add_circle_outline_rounded,
        'confirmation' => Icons.verified_outlined,
        'report_approved' => Icons.emoji_events_outlined,
        'card_transfer' => Icons.credit_card_rounded,
        _ => Icons.stars_outlined,
      };

  String get title => reportTitle ?? label;
}

class MyStats {
  const MyStats({
    required this.reportsCount,
    required this.approvedCount,
    required this.confirmationsCount,
  });

  final int reportsCount;
  final int approvedCount;
  final int confirmationsCount;

  factory MyStats.fromMap(Map<String, dynamic> map) {
    return MyStats(
      reportsCount: (map['reports_count'] as num?)?.toInt() ?? 0,
      approvedCount: (map['approved_count'] as num?)?.toInt() ?? 0,
      confirmationsCount:
          (map['confirmations_count'] as num?)?.toInt() ?? 0,
    );
  }

  static const empty =
      MyStats(reportsCount: 0, approvedCount: 0, confirmationsCount: 0);
}

class LeaderboardRow {
  const LeaderboardRow({
    required this.id,
    required this.name,
    required this.points,
    this.facultyName,
    this.shortName,
    this.icon,
    this.isFaculty = false,
  });

  final String id;
  final String name;
  final int points;
  final String? facultyName;
  final String? shortName;
  final String? icon;
  final bool isFaculty;

  factory LeaderboardRow.fromFaculty(Map<String, dynamic> map) {
    return LeaderboardRow(
      id: (map['id'] as num).toString(),
      name: map['name'] as String? ?? '',
      shortName: map['short_name'] as String? ?? '',
      icon: map['icon'] as String? ?? 'school',
      points: (map['points'] as num?)?.toInt() ?? 0,
      isFaculty: true,
    );
  }

  factory LeaderboardRow.fromIndividual(Map<String, dynamic> map) {
    return LeaderboardRow(
      id: map['id'] as String,
      name: map['full_name'] as String? ?? 'Öğrenci',
      facultyName: map['faculty_name'] as String?,
      points: (map['points'] as num?)?.toInt() ?? 0,
    );
  }
}
