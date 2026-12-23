import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../models/points.dart';
import '../providers.dart';
import '../widgets/brand_logo.dart';
import '../widgets/common.dart';

class LeaderboardScreen extends ConsumerStatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  ConsumerState<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends ConsumerState<LeaderboardScreen> {
  bool _byFaculty = true;

  @override
  Widget build(BuildContext context) {
    final leaderboard = ref.watch(leaderboardProvider(_byFaculty));
    final currentUserId = ref.watch(currentUserProvider)?.id;

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(leaderboardProvider(_byFaculty));
        await ref.read(leaderboardProvider(_byFaculty).future);
      },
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
                              'Liderlik Tablosu',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.6,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _byFaculty
                                  ? 'Fakültelerin bu ayki yeşil performansı'
                                  : 'Bu ayın en çok puan toplayan öğrencileri',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.emoji_events_rounded,
                          color: AppColors.primary,
                          size: 22,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _Segmented(
                    byFaculty: _byFaculty,
                    onChanged: (value) =>
                        setState(() => _byFaculty = value),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
          if (leaderboard.isLoading && !leaderboard.hasValue)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(60),
                child: Center(child: CircularProgressIndicator()),
              ),
            )
          else if (leaderboard.hasError && !leaderboard.hasValue)
            SliverToBoxAdapter(
              child: EmptyState(
                icon: Icons.cloud_off_rounded,
                title: 'Liderlik yüklenemedi',
                message: 'Bağlantını kontrol edip tekrar dene.',
                actionLabel: 'Tekrar dene',
                onAction: () =>
                    ref.invalidate(leaderboardProvider(_byFaculty)),
              ),
            )
          else
            ..._buildContent(
              leaderboard.value ?? const [],
              currentUserId,
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 30)),
        ],
      ),
    );
  }

  List<Widget> _buildContent(
    List<LeaderboardRow> rows,
    String? currentUserId,
  ) {
    if (rows.isEmpty) {
      return [
        const SliverToBoxAdapter(
          child: EmptyState(
            icon: Icons.emoji_events_outlined,
            title: 'Henüz sıralama yok',
            message:
                'İhbar oluşturup doğrulama yaparak bu ayın liderlik tablosuna gir.',
          ),
        ),
      ];
    }

    final top = rows.take(3).toList();
    final rest = rows.skip(3).toList();
    final maxPoints = rows.first.points == 0 ? 1 : rows.first.points;

    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: _Podium(
            first: top.isNotEmpty ? top[0] : null,
            second: top.length > 1 ? top[1] : null,
            third: top.length > 2 ? top[2] : null,
          ),
        ),
      ),
      if (rest.isNotEmpty)
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          sliver: SliverList.separated(
            itemCount: rest.length,
            separatorBuilder: (context, index) => const SizedBox(height: 9),
            itemBuilder: (context, index) {
              final row = rest[index];
              final rank = index + 4;
              return _RankRow(
                row: row,
                rank: rank,
                maxPoints: maxPoints,
                isMe: !_byFaculty && row.id == currentUserId,
              );
            },
          ),
        ),
    ];
  }
}

class _Segmented extends StatelessWidget {
  const _Segmented({required this.byFaculty, required this.onChanged});

  final bool byFaculty;
  final ValueChanged<bool> onChanged;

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
          _Segment(
            label: 'Fakülteler',
            icon: Icons.account_balance_outlined,
            selected: byFaculty,
            onTap: () => onChanged(true),
          ),
          _Segment(
            label: 'Bireysel',
            icon: Icons.person_outline_rounded,
            selected: !byFaculty,
            onTap: () => onChanged(false),
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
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
            ],
          ),
        ),
      ),
    );
  }
}

class _Podium extends StatelessWidget {
  const _Podium({this.first, this.second, this.third});

  final LeaderboardRow? first;
  final LeaderboardRow? second;
  final LeaderboardRow? third;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 20, 12, 0),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF0F8F3), Color(0xFFE3F3EA)],
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFD3E8DC)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: _PodiumItem(
              row: second,
              rank: 2,
              avatarSize: 50,
              blockHeight: 66,
              color: const Color(0xFF94A3B8),
            ),
          ),
          Expanded(
            child: _PodiumItem(
              row: first,
              rank: 1,
              avatarSize: 64,
              blockHeight: 92,
              color: const Color(0xFFF0B429),
              crowned: true,
            ),
          ),
          Expanded(
            child: _PodiumItem(
              row: third,
              rank: 3,
              avatarSize: 48,
              blockHeight: 54,
              color: const Color(0xFFC08457),
            ),
          ),
        ],
      ),
    );
  }
}

class _PodiumItem extends StatelessWidget {
  const _PodiumItem({
    required this.row,
    required this.rank,
    required this.avatarSize,
    required this.blockHeight,
    required this.color,
    this.crowned = false,
  });

  final LeaderboardRow? row;
  final int rank;
  final double avatarSize;
  final double blockHeight;
  final Color color;
  final bool crowned;

  @override
  Widget build(BuildContext context) {
    final name = row?.name ?? '—';
    final displayName = row?.isFaculty == true ? (row?.shortName ?? name) : name;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (crowned)
          const Padding(
            padding: EdgeInsets.only(bottom: 2),
            child: Icon(
              Icons.workspace_premium_rounded,
              color: Color(0xFFF0B429),
              size: 22,
            ),
          ),
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: color, width: 2.5),
              ),
              child: row == null
                  ? CircleAvatar(
                      radius: avatarSize / 2,
                      backgroundColor: const Color(0xFFE2EBE5),
                      child: const Icon(
                        Icons.person_outline,
                        color: AppColors.muted,
                      ),
                    )
                  : Padding(
                      padding: const EdgeInsets.all(2.5),
                      child: row!.isFaculty
                          ? Container(
                              width: avatarSize,
                              height: avatarSize,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                _facultyIcon(row!.icon),
                                color: AppColors.primary,
                                size: avatarSize * 0.46,
                              ),
                            )
                          : Avatar(name: name, size: avatarSize),
                    ),
            ),
            Positioned(
              bottom: -2,
              right: -2,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.6),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$rank',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        Text(
          displayName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          formatNumber(row?.points ?? 0),
          style: TextStyle(
            fontSize: 10,
            color: color == const Color(0xFFF0B429)
                ? const Color(0xFF9A6B00)
                : AppColors.muted,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        Container(
          height: blockHeight,
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [color.withValues(alpha: 0.85), color],
            ),
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(12),
            ),
          ),
          alignment: Alignment.topCenter,
          padding: const EdgeInsets.only(top: 9),
          child: Text(
            'puan',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _RankRow extends StatelessWidget {
  const _RankRow({
    required this.row,
    required this.rank,
    required this.maxPoints,
    required this.isMe,
  });

  final LeaderboardRow row;
  final int rank;
  final int maxPoints;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final ratio = (row.points / maxPoints).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 14, 11),
      decoration: BoxDecoration(
        color: isMe ? AppColors.primarySoft : Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: isMe ? AppColors.primary.withValues(alpha: 0.4) : AppColors.line,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 26,
            child: Text(
              '$rank',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.muted,
              ),
            ),
          ),
          const SizedBox(width: 8),
          row.isFaculty
              ? Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _facultyIcon(row.icon),
                    color: AppColors.primary,
                    size: 20,
                  ),
                )
              : Avatar(name: row.name, size: 38),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        row.isFaculty ? (row.shortName ?? row.name) : row.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (isMe) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'Sen',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 4,
                    backgroundColor: const Color(0xFFEDF2EE),
                    valueColor:
                        const AlwaysStoppedAnimation(AppColors.brand),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            formatNumber(row.points),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

IconData _facultyIcon(String? icon) {
  return switch (icon) {
    'engineering' => Icons.engineering_outlined,
    'medical_services' => Icons.medical_services_outlined,
    'account_balance' => Icons.account_balance_outlined,
    'menu_book' => Icons.menu_book_outlined,
    'gavel' => Icons.gavel_rounded,
    _ => Icons.school_outlined,
  };
}
