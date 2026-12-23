import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/faculty.dart';
import '../models/notification_item.dart';
import '../models/points.dart';
import '../models/profile.dart';
import '../models/report_item.dart';
import '../services/data_service.dart';
import '../services/report_service.dart';

final supabaseProvider =
    Provider<SupabaseClient>((ref) => Supabase.instance.client);

final authStateProvider = StreamProvider<AuthState>((ref) async* {
  final auth = ref.watch(supabaseProvider).auth;
  yield AuthState(AuthChangeEvent.initialSession, auth.currentSession);
  yield* auth.onAuthStateChange;
});

final currentUserProvider = Provider<User?>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(supabaseProvider).auth.currentUser;
});

final profileProvider = FutureProvider<Profile?>((ref) async {
  final auth = await ref.watch(authStateProvider.future);
  final user = auth.session?.user;
  if (user == null) return null;
  return DataService.profile(user.id);
});

final facultiesProvider = FutureProvider<List<Faculty>>((ref) {
  return DataService.faculties();
});

final myStatsProvider = FutureProvider<MyStats>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return MyStats.empty;
  return DataService.myStats();
});

final pointsHistoryProvider = FutureProvider<List<PointEntry>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const <PointEntry>[];
  return DataService.pointsHistory();
});

final leaderboardProvider =
    FutureProvider.family<List<LeaderboardRow>, bool>((ref, byFaculty) {
  return byFaculty
      ? DataService.facultyLeaderboard()
      : DataService.individualLeaderboard();
});

// ------------------------------------------------------------------- feed
final feedProvider =
    AsyncNotifierProvider<FeedNotifier, List<ReportItem>>(FeedNotifier.new);

class FeedNotifier extends AsyncNotifier<List<ReportItem>> {
  RealtimeChannel? _channel;
  Timer? _debounce;

  @override
  Future<List<ReportItem>> build() async {
    final client = ref.watch(supabaseProvider);
    ref.onDispose(() {
      _debounce?.cancel();
      final channel = _channel;
      if (channel != null) {
        client.removeChannel(channel);
      }
    });

    final userId = client.auth.currentUser?.id;
    if (userId == null) return const <ReportItem>[];

    _channel = client
        .channel('feed-${DateTime.now().microsecondsSinceEpoch}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'reports',
          callback: (_) => _scheduleRefresh(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'report_confirmations',
          callback: (_) => _scheduleRefresh(),
        )
        .subscribe();

    return ReportService.fetchFeed();
  }

  void _scheduleRefresh() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), refresh);
  }

  Future<void> refresh() async {
    try {
      final items = await ReportService.fetchFeed();
      state = AsyncValue.data(items);
    } catch (error, stack) {
      if (state.hasValue) return;
      state = AsyncValue.error(error, stack);
    }
  }

  void markConfirmed(String reportId) {
    final current = state.value;
    if (current == null) return;
    state = AsyncValue.data([
      for (final item in current)
        if (item.id == reportId)
          item.copyConfirmed()
        else
          item,
    ]);
  }
}

// --------------------------------------------------------- notifications
class NotificationsState {
  const NotificationsState({
    required this.broadcasts,
    required this.personal,
    required this.personalUnread,
    required this.broadcastUnread,
  });

  final List<BroadcastItem> broadcasts;
  final List<NotificationItem> personal;
  final int personalUnread;
  final int broadcastUnread;

  int get unread => personalUnread + broadcastUnread;

  static const empty = NotificationsState(
    broadcasts: <BroadcastItem>[],
    personal: <NotificationItem>[],
    personalUnread: 0,
    broadcastUnread: 0,
  );

  NotificationsState copyWith({
    List<BroadcastItem>? broadcasts,
    List<NotificationItem>? personal,
    int? personalUnread,
    int? broadcastUnread,
  }) {
    return NotificationsState(
      broadcasts: broadcasts ?? this.broadcasts,
      personal: personal ?? this.personal,
      personalUnread: personalUnread ?? this.personalUnread,
      broadcastUnread: broadcastUnread ?? this.broadcastUnread,
    );
  }
}

final notificationsProvider =
    AsyncNotifierProvider<NotificationsNotifier, NotificationsState>(
  NotificationsNotifier.new,
);

class NotificationsNotifier extends AsyncNotifier<NotificationsState> {
  RealtimeChannel? _channel;
  Timer? _debounce;

  @override
  Future<NotificationsState> build() async {
    final client = ref.watch(supabaseProvider);
    ref.onDispose(() {
      _debounce?.cancel();
      final channel = _channel;
      if (channel != null) client.removeChannel(channel);
    });

    final userId = client.auth.currentUser?.id;
    if (userId == null) return NotificationsState.empty;

    _channel = client
        .channel('notifications-${DateTime.now().microsecondsSinceEpoch}')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notifications',
          callback: (_) => _scheduleRefresh(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'broadcasts',
          callback: (_) => _scheduleRefresh(),
        )
        .subscribe();

    return _load();
  }

  Future<NotificationsState> _load() async {
    final results = await Future.wait([
      DataService.broadcasts(),
      DataService.notifications(),
      DataService.unreadCounts(),
    ]);
    final counts = results[2] as ({int personal, int broadcast});
    return NotificationsState(
      broadcasts: results[0] as List<BroadcastItem>,
      personal: results[1] as List<NotificationItem>,
      personalUnread: counts.personal,
      broadcastUnread: counts.broadcast,
    );
  }

  void _scheduleRefresh() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), refresh);
  }

  Future<void> refresh() async {
    try {
      state = AsyncValue.data(await _load());
    } catch (error, stack) {
      if (state.hasValue) return;
      state = AsyncValue.error(error, stack);
    }
  }

  Future<void> markBroadcastRead(String id) async {
    final current = state.value;
    if (current == null) return;
    BroadcastItem? target;
    for (final item in current.broadcasts) {
      if (item.id == id) {
        target = item;
        break;
      }
    }
    if (target == null || target.isRead) return;

    state = AsyncValue.data(
      current.copyWith(
        broadcasts: [
          for (final item in current.broadcasts)
            if (item.id == id) item.copyWith(isRead: true) else item,
        ],
        broadcastUnread: (current.broadcastUnread - 1).clamp(0, 9999).toInt(),
      ),
    );

    try {
      await DataService.markBroadcastRead(id);
    } catch (_) {
      await refresh();
    }
  }

  Future<void> markNotificationRead(String id) async {
    final current = state.value;
    if (current == null) return;
    NotificationItem? target;
    for (final item in current.personal) {
      if (item.id == id) {
        target = item;
        break;
      }
    }
    if (target == null || target.isRead) return;

    state = AsyncValue.data(
      current.copyWith(
        personal: [
          for (final item in current.personal)
            if (item.id == id) item.copyWith(isRead: true) else item,
        ],
        personalUnread: (current.personalUnread - 1).clamp(0, 9999).toInt(),
      ),
    );

    try {
      await DataService.markNotificationRead(id);
    } catch (_) {
      await refresh();
    }
  }

  Future<void> markAllBroadcastsRead() async {
    final current = state.value;
    if (current == null || current.broadcastUnread == 0) return;
    state = AsyncValue.data(
      current.copyWith(
        broadcasts: [
          for (final item in current.broadcasts) item.copyWith(isRead: true),
        ],
        broadcastUnread: 0,
      ),
    );
    try {
      await DataService.markAllBroadcastsRead();
    } catch (_) {
      await refresh();
    }
  }

  Future<void> markAllPersonalRead() async {
    final current = state.value;
    if (current == null || current.personalUnread == 0) return;
    state = AsyncValue.data(
      current.copyWith(
        personal: [
          for (final item in current.personal) item.copyWith(isRead: true),
        ],
        personalUnread: 0,
      ),
    );
    try {
      await DataService.markAllNotificationsRead();
    } catch (_) {
      await refresh();
    }
  }
}
