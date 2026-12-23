import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../models/notification_item.dart';
import '../providers.dart';
import '../widgets/common.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  int _tab = 0;

  Future<void> _refresh() async {
    await ref.read(notificationsProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final asyncState = ref.watch(notificationsProvider);
    final data = asyncState.value ?? NotificationsState.empty;

    if (_tab == 0) {
      final unread = data.broadcastUnread;
      return _buildScaffold(
        unreadTotal: data.unread,
        broadcastUnread: data.broadcastUnread,
        personalUnread: data.personalUnread,
        onMarkAll: unread == 0
            ? null
            : () => ref.read(notificationsProvider.notifier).markAllBroadcastsRead(),
        asyncState: asyncState,
        children: _buildBroadcastList(data),
      );
    }

    return _buildScaffold(
      unreadTotal: data.unread,
      broadcastUnread: data.broadcastUnread,
      personalUnread: data.personalUnread,
      onMarkAll: data.personalUnread == 0
          ? null
          : () => ref.read(notificationsProvider.notifier).markAllPersonalRead(),
      asyncState: asyncState,
      children: _buildPersonalList(data),
    );
  }

  Widget _buildScaffold({
    required int unreadTotal,
    required int broadcastUnread,
    required int personalUnread,
    required AsyncValue<NotificationsState> asyncState,
    required VoidCallback? onMarkAll,
    required List<Widget> children,
  }) {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                MediaQuery.paddingOf(context).top + 16,
                20,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Bildirimler',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.6,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              unreadTotal > 0
                                  ? '$unreadTotal okunmamış bildirim'
                                  : 'Her şey güncel görünüyor',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (onMarkAll != null)
                        TextButton(
                          onPressed: onMarkAll,
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                            ),
                          ),
                          child: const Text(
                            'Tümünü oku',
                            style: TextStyle(fontSize: 11.5),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _Tabs(
                    index: _tab,
                    broadcastUnread: broadcastUnread,
                    personalUnread: personalUnread,
                    onChanged: (value) => setState(() => _tab = value),
                  ),
                ],
              ),
            ),
          ),
          if (asyncState.isLoading && !asyncState.hasValue)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(64),
                child: Center(child: CircularProgressIndicator()),
              ),
            )
          else if (asyncState.hasError && !asyncState.hasValue)
            SliverToBoxAdapter(
              child: EmptyState(
                icon: Icons.cloud_off_rounded,
                title: 'Bildirimler yüklenemedi',
                actionLabel: 'Tekrar dene',
                onAction: _refresh,
              ),
            )
          else
            ...children,
          const SliverToBoxAdapter(child: SizedBox(height: 28)),
        ],
      ),
    );
  }

  List<Widget> _buildBroadcastList(NotificationsState data) {
    if (data.broadcasts.isEmpty) {
      return [
        const SliverToBoxAdapter(
          child: EmptyState(
            icon: Icons.campaign_outlined,
            title: 'Henüz duyuru yok',
            message:
                'Yeni bir ihbar paylaşıldığında burada ve anlık bildirim olarak görünecek.',
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        sliver: SliverList.separated(
          itemCount: data.broadcasts.length,
          separatorBuilder: (context, index) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final item = data.broadcasts[index];
            return _BroadcastTile(
              item: item,
              onTap: () {
                ref
                    .read(notificationsProvider.notifier)
                    .markBroadcastRead(item.id);
                context.push('/report/${item.reportId}');
              },
            );
          },
        ),
      ),
    ];
  }

  List<Widget> _buildPersonalList(NotificationsState data) {
    if (data.personal.isEmpty) {
      return [
        const SliverToBoxAdapter(
          child: EmptyState(
            icon: Icons.notifications_none_rounded,
            title: 'Henüz bildirim yok',
            message:
                'İhbarın onaylandığında veya puan kazandığında burada göreceksin.',
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        sliver: SliverList.separated(
          itemCount: data.personal.length,
          separatorBuilder: (context, index) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final item = data.personal[index];
            return _NotificationTile(
              item: item,
              onTap: () {
                ref
                    .read(notificationsProvider.notifier)
                    .markNotificationRead(item.id);
                if (item.reportId != null) {
                  context.push('/report/${item.reportId}');
                }
              },
            );
          },
        ),
      ),
    ];
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({
    required this.index,
    required this.broadcastUnread,
    required this.personalUnread,
    required this.onChanged,
  });

  final int index;
  final int broadcastUnread;
  final int personalUnread;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F4F1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _Tab(
            label: 'Duyurular',
            icon: Icons.campaign_outlined,
            unread: broadcastUnread,
            selected: index == 0,
            onTap: () => onChanged(0),
          ),
          _Tab(
            label: 'Bildirimler',
            icon: Icons.notifications_none_rounded,
            unread: personalUnread,
            selected: index == 1,
            onTap: () => onChanged(1),
          ),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.label,
    required this.icon,
    required this.unread,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final int unread;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(13),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppColors.ink.withValues(alpha: 0.06),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? AppColors.primary : AppColors.muted,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? AppColors.primary : AppColors.muted,
                ),
              ),
              if (unread > 0) ...[
                const SizedBox(width: 5),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.danger,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    unread > 9 ? '9+' : '$unread',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _BroadcastTile extends StatelessWidget {
  const _BroadcastTile({required this.item, required this.onTap});

  final BroadcastItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = switch (item.category) {
      'light' => Icons.lightbulb_outline_rounded,
      'water' => Icons.water_drop_outlined,
      'technical' => Icons.build_circle_outlined,
      _ => Icons.eco_outlined,
    };
    final color = switch (item.category) {
      'light' => AppColors.warning,
      'water' => AppColors.water,
      'technical' => AppColors.primary,
      _ => AppColors.brand,
    };

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: item.isRead ? Colors.white : const Color(0xFFF3FBF6),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: item.isRead
                ? AppColors.line
                : AppColors.primary.withValues(alpha: 0.28),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: color, size: 21),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            height: 1.3,
                          ),
                        ),
                      ),
                      if (!item.isRead)
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(left: 8, top: 4),
                          decoration: const BoxDecoration(
                            color: AppColors.brand,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  if (item.body.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      item.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.muted,
                        height: 1.4,
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        timeAgo(item.createdAt),
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.muted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      const Text(
                        'İhbarı gör',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 15,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item, required this.onTap});

  final NotificationItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (item.type) {
      'report_approved' => (
          Icons.verified_rounded,
          AppColors.brand,
        ),
      'card_transfer' => (Icons.credit_card_rounded, AppColors.primary),
      _ => (Icons.notifications_active_outlined, AppColors.primary),
    };

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: item.isRead ? Colors.white : AppColors.primarySoft,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: item.isRead
                ? AppColors.line
                : AppColors.primary.withValues(alpha: 0.28),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: color, size: 21),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                    ),
                  ),
                  if (item.body.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      item.body,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.muted,
                        height: 1.4,
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    timeAgo(item.createdAt),
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            if (!item.isRead)
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(left: 6, top: 4),
                decoration: const BoxDecoration(
                  color: AppColors.brand,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
