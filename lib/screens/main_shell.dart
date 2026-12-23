import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/shell_controller.dart';
import '../core/theme.dart';
import '../providers.dart';
import '../services/push_service.dart';
import 'home_screen.dart';
import 'leaderboard_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    ShellController.notificationsRequests.addListener(_openNotificationsTab);
    PushService.openRequests.addListener(_openNotificationsTab);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      PushService.registerForUser();
    });
  }

  @override
  void dispose() {
    ShellController.notificationsRequests.removeListener(_openNotificationsTab);
    PushService.openRequests.removeListener(_openNotificationsTab);
    super.dispose();
  }

  void _openNotificationsTab() {
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    setState(() => _index = 3);
  }

  void _select(int index) {
    if (index == 2) {
      _createReport();
      return;
    }
    if (index == 4) {
      ref.invalidate(profileProvider);
      ref.invalidate(pointsHistoryProvider);
      ref.invalidate(myStatsProvider);
    }
    setState(() => _index = index);
  }

  void _createReport() {
    context.push('/new-report');
  }

  @override
  Widget build(BuildContext context) {
    final unread = ref.watch(notificationsProvider).value?.unread ?? 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _index,
        children: [
          HomeScreen(
            onOpenNotifications: () => _select(3),
            onOpenProfile: () => _select(4),
            onCreateReport: _createReport,
          ),
          const LeaderboardScreen(),
          const SizedBox.shrink(),
          const NotificationsScreen(),
          ProfileScreen(
            onOpenLeaderboard: () => _select(1),
            onOpenNotifications: () => _select(3),
          ),
        ],
      ),
      bottomNavigationBar: _BottomBar(
        index: _index,
        unread: unread,
        onSelect: _select,
        onCreate: _createReport,
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.index,
    required this.unread,
    required this.onSelect,
    required this.onCreate,
  });

  final int index;
  final int unread;
  final ValueChanged<int> onSelect;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Container(
      height: 66 + bottomInset,
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: AppColors.line)),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(8, 8, 8, 8 + bottomInset),
      child: Row(
        children: [
          Expanded(
            child: _NavItem(
              icon: Icons.home_outlined,
              activeIcon: Icons.home_rounded,
              label: 'Ana Akış',
              selected: index == 0,
              onTap: () => onSelect(0),
            ),
          ),
          Expanded(
            child: _NavItem(
              icon: Icons.emoji_events_outlined,
              activeIcon: Icons.emoji_events_rounded,
              label: 'Liderlik',
              selected: index == 1,
              onTap: () => onSelect(1),
            ),
          ),
          Expanded(
            child: Center(
              child: GestureDetector(
                onTap: onCreate,
                child: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: AppColors.heroGradient,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.36),
                        blurRadius: 16,
                        offset: const Offset(0, 7),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: _NavItem(
              icon: Icons.notifications_none_rounded,
              activeIcon: Icons.notifications_rounded,
              label: 'Bildirim',
              selected: index == 3,
              badge: unread,
              onTap: () => onSelect(3),
            ),
          ),
          Expanded(
            child: _NavItem(
              icon: Icons.person_outline_rounded,
              activeIcon: Icons.person_rounded,
              label: 'Profil',
              selected: index == 4,
              onTap: () => onSelect(4),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.muted;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 26,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(selected ? activeIcon : icon, size: 24, color: color),
                if (badge > 0)
                  Positioned(
                    right: -8,
                    top: -5,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1.5,
                      ),
                      constraints: const BoxConstraints(minWidth: 16),
                      decoration: BoxDecoration(
                        color: AppColors.danger,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        badge > 9 ? '9+' : '$badge',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
