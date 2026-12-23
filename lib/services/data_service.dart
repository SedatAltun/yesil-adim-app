import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/privacy_hasher.dart';
import '../models/faculty.dart';
import '../models/notification_item.dart';
import '../models/points.dart';
import '../models/profile.dart';
import 'supabase_service.dart';

class DataService {
  DataService._();

  static SupabaseClient get _client => SupabaseService.client;

  // ---------------------------------------------------------------- profile
  static Future<Profile?> profile(String userId) async {
    final data = await _client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();
    if (data == null) return null;

    final profile = Profile.fromMap(data);
    if (profile.totalPoints > 0) return profile;

    var effectivePoints = profile.totalPoints;
    try {
      final history = await pointsHistory(limit: 200);
      final ledgerNet = history.fold<int>(0, (sum, entry) => sum + entry.amount);
      final transferred = history
          .where((e) => e.reason == 'card_transfer' || e.amount < 0)
          .fold<int>(0, (sum, e) => sum + e.amount.abs());

      if (ledgerNet > 0) {
        effectivePoints = ledgerNet;
      } else {
        final lb = await _client
            .from('individual_leaderboard')
            .select('points')
            .eq('id', userId)
            .maybeSingle();
        final lbPoints = (lb?['points'] as num?)?.toInt() ?? 0;
        if (lbPoints > 0) {
          effectivePoints = (lbPoints - transferred).clamp(0, 1 << 30);
        }
      }
    } catch (_) {}

    if (effectivePoints <= 0) return profile;
    return Profile(
      id: profile.id,
      studentNo: profile.studentNo,
      fullName: profile.fullName,
      facultyId: profile.facultyId,
      role: profile.role,
      totalPoints: effectivePoints,
    );
  }

  static Future<void> updateProfile({
    required String userId,
    required String fullName,
    required int? facultyId,
  }) async {
    await _client.from('profiles').update({
      'full_name': PrivacyHasher.maskFullName(fullName),
      'faculty_id': facultyId,
    }).eq('id', userId);
  }

  static Future<List<Faculty>> faculties() async {
    final data = await _client
        .from('faculties')
        .select('id, name, short_name, icon')
        .order('id');
    return (data as List)
        .map((row) => Faculty.fromMap(Map<String, dynamic>.from(row as Map)))
        .toList();
  }

  // ------------------------------------------------------- leaderboards
  static Future<List<LeaderboardRow>> facultyLeaderboard() async {
    final data = await _client.from('faculty_leaderboard').select();
    return (data as List)
        .map((row) =>
            LeaderboardRow.fromFaculty(Map<String, dynamic>.from(row as Map)))
        .toList();
  }

  static Future<List<LeaderboardRow>> individualLeaderboard() async {
    final data = await _client
        .from('individual_leaderboard')
        .select()
        .limit(60);
    return (data as List)
        .map((row) => LeaderboardRow.fromIndividual(
            Map<String, dynamic>.from(row as Map)))
        .toList();
  }

  // ------------------------------------------------------------ points
  static Future<List<PointEntry>> pointsHistory({int limit = 100}) async {
    final data = await _client
        .rpc('get_points_history', params: {'p_limit': limit});
    return _mapList(data, PointEntry.fromMap);
  }

  static Future<MyStats> myStats() async {
    final data = await _client.rpc('get_my_stats');
    final list = _mapList(data, MyStats.fromMap);
    return list.isEmpty ? MyStats.empty : list.first;
  }

  // ------------------------------------------------------ notifications
  static Future<List<NotificationItem>> notifications({int limit = 60}) async {
    final data = await _client
        .from('notifications')
        .select()
        .order('created_at', ascending: false)
        .limit(limit);
    return (data as List)
        .map((row) =>
            NotificationItem.fromMap(Map<String, dynamic>.from(row as Map)))
        .toList();
  }

  static Future<List<BroadcastItem>> broadcasts({int limit = 60}) async {
    final data =
        await _client.rpc('get_broadcasts', params: {'p_limit': limit});
    return _mapList(data, BroadcastItem.fromMap);
  }

  static Future<void> markNotificationRead(String id) async {
    await _client.from('notifications').update({'is_read': true}).eq('id', id);
  }

  static Future<void> markAllNotificationsRead() async {
    final userId = SupabaseService.userId;
    if (userId == null) return;
    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('user_id', userId)
        .eq('is_read', false);
  }

  static Future<void> markBroadcastRead(String id) async {
    await _client.rpc('mark_broadcast_read', params: {'p_broadcast_id': id});
  }

  static Future<void> markAllBroadcastsRead() async {
    await _client.rpc('mark_all_broadcasts_read');
  }

  static Future<({int personal, int broadcast})> unreadCounts() async {
    final data = await _client.rpc('get_unread_counts');
    final list = data is List ? data : const [];
    if (list.isEmpty) return (personal: 0, broadcast: 0);
    final row = Map<String, dynamic>.from(list.first as Map);
    return (
      personal: (row['personal_unread'] as num?)?.toInt() ?? 0,
      broadcast: (row['broadcast_unread'] as num?)?.toInt() ?? 0,
    );
  }

  static List<T> _mapList<T>(
    dynamic data,
    T Function(Map<String, dynamic>) mapper,
  ) {
    if (data is! List) return <T>[];
    return data
        .whereType<Map>()
        .map((row) => mapper(Map<String, dynamic>.from(row)))
        .toList();
  }
}
