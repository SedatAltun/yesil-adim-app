import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../core/app_config.dart';
import '../models/report_item.dart';
import 'supabase_service.dart';

class ReportService {
  ReportService._();

  static SupabaseClient get _client => SupabaseService.client;
  static const _uuid = Uuid();

  static Future<List<ReportItem>> fetchFeed({
    bool mine = false,
    int limit = 40,
    int offset = 0,
  }) async {
    final data = await _client.rpc('get_feed', params: {
      'p_limit': limit,
      'p_offset': offset,
      'p_mine': mine,
    });
    return _mapList(data);
  }

  static Future<ReportItem?> fetchDetail(String id) async {
    final data = await _client.rpc('get_report_detail', params: {'p_id': id});
    final list = _mapList(data);
    return list.isEmpty ? null : list.first;
  }

  static Future<String> createReport({
    required String category,
    required String building,
    String? floor,
    String? room,
    String? description,
    required List<Uint8List> photos,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('not_authenticated');

    final reportId = _uuid.v4();
    final paths = <String>[];

    for (var index = 0; index < photos.length; index++) {
      final path =
          '${user.id}/$reportId/${DateTime.now().millisecondsSinceEpoch}-$index.jpg';
      await _client.storage.from(AppConfig.photoBucket).uploadBinary(
            path,
            photos[index],
            fileOptions: const FileOptions(
              contentType: 'image/jpeg',
              cacheControl: '31536000',
            ),
          );
      paths.add(path);
    }

    await _client.from('reports').insert({
      'id': reportId,
      'user_id': user.id,
      'category': category,
      'building': building.trim(),
      'floor': _clean(floor),
      'room': _clean(room),
      'description': _clean(description),
    });

    if (paths.isNotEmpty) {
      try {
        await _client.from('report_photos').insert([
          for (final path in paths)
            {
              'report_id': reportId,
              'storage_path': path,
              'kind': 'before',
            }
        ]);
      } catch (_) {
        // The report itself is created; photos can be re-attached later.
      }
    }

    return reportId;
  }

  static Future<Map<String, dynamic>> confirmReport(String reportId) async {
    final data = await _client.rpc('confirm_report', params: {
      'p_report_id': reportId,
    });
    return Map<String, dynamic>.from(data as Map);
  }

  static Future<void> submitProof({
    required String reportId,
    required Uint8List photo,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('not_authenticated');

    final path =
        '${user.id}/$reportId/proof-${DateTime.now().millisecondsSinceEpoch}.jpg';
    await _client.storage.from(AppConfig.photoBucket).uploadBinary(
          path,
          photo,
          fileOptions: const FileOptions(
            contentType: 'image/jpeg',
            cacheControl: '31536000',
          ),
        );

    await _client.rpc('submit_proof', params: {
      'p_report_id': reportId,
      'p_storage_path': path,
    });
  }

  static Future<int> redeemPoints(int amount) async {
    final data = await _client.rpc('redeem_points', params: {'p_amount': amount});
    final map = Map<String, dynamic>.from(data as Map);
    return (map['remaining_points'] as num?)?.toInt() ?? 0;
  }

  static String? _clean(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  static List<ReportItem> _mapList(dynamic data) {
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((row) => ReportItem.fromMap(Map<String, dynamic>.from(row)))
        .toList();
  }
}
