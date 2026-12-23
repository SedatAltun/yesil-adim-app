import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/navigation.dart';
import 'core/theme.dart';
import 'providers.dart';
import 'screens/auth_screen.dart';
import 'screens/main_shell.dart';
import 'screens/new_report_screen.dart';
import 'screens/report_detail_screen.dart';
import 'widgets/broadcast_banner.dart';

class YesilAdimApp extends ConsumerStatefulWidget {
  const YesilAdimApp({super.key});

  @override
  ConsumerState<YesilAdimApp> createState() => _YesilAdimAppState();
}

class _YesilAdimAppState extends ConsumerState<YesilAdimApp> {
  late final _AuthWatcher _authWatcher;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _authWatcher = _AuthWatcher(_onUserChanged);
    _router = GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: '/home',
      refreshListenable: _authWatcher,
      redirect: (context, state) {
        final session = Supabase.instance.client.auth.currentSession;
        final onAuthPage = state.matchedLocation == '/auth';
        if (session == null) return onAuthPage ? null : '/auth';
        if (onAuthPage) return '/home';
        return null;
      },
      routes: [
        GoRoute(
          path: '/auth',
          builder: (context, state) => const AuthScreen(),
        ),
        GoRoute(
          path: '/home',
          builder: (context, state) => const MainShell(),
        ),
        GoRoute(
          path: '/new-report',
          parentNavigatorKey: rootNavigatorKey,
          builder: (context, state) => const NewReportScreen(),
        ),
        GoRoute(
          path: '/report/:id',
          parentNavigatorKey: rootNavigatorKey,
          builder: (context, state) => ReportDetailScreen(
            reportId: state.pathParameters['id'] ?? '',
          ),
        ),
      ],
      errorBuilder: (context, state) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.explore_off_outlined,
                  size: 48,
                  color: AppColors.muted,
                ),
                const SizedBox(height: 14),
                Text(
                  'Sayfa bulunamadı',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Aradığın ekran kaldırılmış olabilir.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppColors.muted),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () => context.go('/home'),
                  child: const Text('Ana sayfaya dön'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _router.dispose();
    _authWatcher.dispose();
    super.dispose();
  }

  void _onUserChanged(String? userId) {
    ref.invalidate(feedProvider);
    ref.invalidate(notificationsProvider);
    ref.invalidate(profileProvider);
    ref.invalidate(myStatsProvider);
    ref.invalidate(pointsHistoryProvider);
    ref.invalidate(leaderboardProvider);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Yeşil Adım',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      routerConfig: _router,
      builder: (context, child) {
        final content =
            BroadcastBannerHost(child: child ?? const SizedBox.shrink());
        final isDesktop = !kIsWeb &&
            (defaultTargetPlatform == TargetPlatform.windows ||
                defaultTargetPlatform == TargetPlatform.macOS ||
                defaultTargetPlatform == TargetPlatform.linux);
        if (!isDesktop) return content;

        return LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth <= 540) return content;
            return ColoredBox(
              color: const Color(0xFFE8EFEA),
              child: Center(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 460),
                  clipBehavior: Clip.antiAlias,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x1F000000),
                        blurRadius: 24,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: content,
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _AuthWatcher extends ChangeNotifier {
  _AuthWatcher(this._onUserChanged) {
    _lastUserId = Supabase.instance.client.auth.currentUser?.id;
    _subscription =
        Supabase.instance.client.auth.onAuthStateChange.listen(_handle);
  }

  final void Function(String? userId) _onUserChanged;
  late final StreamSubscription<AuthState> _subscription;
  String? _lastUserId;

  void _handle(AuthState state) {
    final userId = state.session?.user.id;
    if (userId == _lastUserId) return;
    _lastUserId = userId;
    _onUserChanged(userId);
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
