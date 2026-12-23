import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_error.dart';
import '../core/formatters.dart';
import '../core/privacy_hasher.dart';
import '../core/theme.dart';
import '../models/faculty.dart';
import '../models/points.dart';
import '../models/profile.dart';
import '../providers.dart';
import '../services/auth_service.dart';
import '../services/push_service.dart';
import '../services/report_service.dart';
import '../widgets/brand_logo.dart';
import '../widgets/common.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({
    super.key,
    required this.onOpenLeaderboard,
    required this.onOpenNotifications,
  });

  final VoidCallback onOpenLeaderboard;
  final VoidCallback onOpenNotifications;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(profileProvider);
    final profile = profileAsync.value;
    final stats = ref.watch(myStatsProvider).value ?? MyStats.empty;
    final history = ref.watch(pointsHistoryProvider).value ?? const [];
    final transferredPoints = history
        .where((entry) => entry.reason == 'card_transfer' || entry.amount < 0)
        .fold<int>(0, (sum, entry) => sum + entry.amount.abs());
    final faculties = ref.watch(facultiesProvider).value ?? const [];
    final unread = ref.watch(notificationsProvider).value?.unread ?? 0;

    Faculty? faculty;
    if (profile?.facultyId != null) {
      for (final item in faculties) {
        if (item.id == profile!.facultyId) {
          faculty = item;
          break;
        }
      }
    }

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(profileProvider);
        ref.invalidate(myStatsProvider);
        ref.invalidate(pointsHistoryProvider);
        await ref.read(profileProvider.future);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(
          20,
          MediaQuery.paddingOf(context).top + 16,
          20,
          32,
        ),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Profilim',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                  ),
                ),
              ),
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.line),
                ),
                child: IconButton(
                  onPressed: () => _showAbout(context),
                  icon: const Icon(Icons.info_outline_rounded, size: 20),
                  padding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (profileAsync.hasError && profile == null)
            EmptyState(
              icon: Icons.cloud_off_rounded,
              title: 'Profil yüklenemedi',
              message: 'Bağlantını kontrol edip tekrar dene.',
              actionLabel: 'Tekrar dene',
              onAction: () {
                ref.invalidate(profileProvider);
                ref.invalidate(myStatsProvider);
                ref.invalidate(pointsHistoryProvider);
              },
            )
          else if (profile == null)
            Container(
              height: 180,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.line),
              ),
              child: const Center(child: CircularProgressIndicator()),
            )
          else ...[
            _ProfileCard(profile: profile, faculty: faculty),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    label: 'Toplam Puan',
                    value: formatNumber(profile.totalPoints),
                    icon: Icons.stars_rounded,
                    color: AppColors.primary,
                    soft: AppColors.primarySoft,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    label: 'İhbar',
                    value: '${stats.reportsCount}',
                    icon: Icons.campaign_outlined,
                    color: AppColors.water,
                    soft: AppColors.waterSoft,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    label: 'Doğrulama',
                    value: '${stats.confirmationsCount}',
                    icon: Icons.verified_outlined,
                    color: AppColors.warning,
                    soft: AppColors.warningSoft,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _ImuKart(
              points: profile.totalPoints,
              transferredPoints: transferredPoints,
              studentNo: profile.studentNo,
              onTransfer: () => _openTransfer(context, ref, profile),
            ),
            const SizedBox(height: 24),
            const SectionHeader(
              title: 'Puan Geçmişi',
              padding: EdgeInsets.only(bottom: 10),
            ),
            if (history.isEmpty)
              const EmptyState(
                icon: Icons.history_rounded,
                title: 'Henüz puan hareketi yok',
                message: 'İhbar oluşturarak veya doğrulayarak puan kazan.',
                compact: true,
              )
            else
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < history.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      _HistoryTile(entry: history[i]),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: 24),
            const SectionHeader(
              title: 'Menü',
              padding: EdgeInsets.only(bottom: 10),
            ),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.line),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  _MenuTile(
                    icon: Icons.emoji_events_outlined,
                    title: 'Liderlik Tablosu',
                    onTap: onOpenLeaderboard,
                  ),
                  const Divider(height: 1),
                  _MenuTile(
                    icon: Icons.notifications_none_rounded,
                    title: 'Bildirimler',
                    badge: unread,
                    onTap: onOpenNotifications,
                  ),
                  const Divider(height: 1),
                  _MenuTile(
                    icon: Icons.info_outline_rounded,
                    title: 'Hakkında',
                    onTap: () => _showAbout(context),
                  ),
                  const Divider(height: 1),
                  _MenuTile(
                    icon: Icons.logout_rounded,
                    title: 'Çıkış Yap',
                    danger: true,
                    onTap: () => _confirmSignOut(context, ref),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _openTransfer(
    BuildContext context,
    WidgetRef ref,
    Profile profile,
  ) async {
    if (profile.totalPoints < 50) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aktarım için en az 50 puan gerekiyor.'),
        ),
      );
      return;
    }

    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _TransferSheet(points: profile.totalPoints),
    );

    if (result == true && context.mounted) {
      ref.invalidate(profileProvider);
      ref.invalidate(pointsHistoryProvider);
      ref.invalidate(myStatsProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Puanların İMÜKart bakiyene aktarıldı.'),
        ),
      );
    }
  }

  void _showAbout(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 26, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const BrandLogo(size: 64),
              const SizedBox(height: 14),
              const Text(
                'Yeşil Adım',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 2),
              const Text(
                'İMÜ Yeşil Kampüs • v1.0.0',
                style: TextStyle(fontSize: 11, color: AppColors.muted),
              ),
              const SizedBox(height: 14),
              const Text(
                'İstanbul Medeniyet Üniversitesi kampüsünde enerji ve su israfını '
                'birlikte azaltmak için geliştirildi. İhbar oluştur, doğrula, '
                'puan kazan ve İMÜKart bakiyene aktar.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.muted,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Kapat'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Çıkış yap?'),
        content: const Text('Hesabından çıkış yapmak istediğine emin misin?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Çıkış Yap'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await PushService.signOutCleanup();
      await AuthService.signOut();
    }
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.profile, required this.faculty});

  final Profile profile;
  final Faculty? faculty;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF1F9F4), Color(0xFFE3F4EA)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFD5EADD)),
      ),
      child: Row(
        children: [
          Avatar(name: profile.fullName, size: 62, showRing: true),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    const Icon(
                      Icons.badge_outlined,
                      size: 13,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      profile.studentNo,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _Tag(
                      label: faculty?.shortName ?? 'Fakülte belirtilmedi',
                      icon: Icons.school_outlined,
                    ),
                    _Tag(
                      label: profile.isAdmin ? 'Yönetici' : 'Öğrenci',
                      icon: Icons.verified_user_outlined,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: AppColors.primary),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.soft,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color soft;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: soft,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            style: const TextStyle(fontSize: 9.5, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _ImuKart extends StatelessWidget {
  const _ImuKart({
    required this.points,
    required this.transferredPoints,
    required this.studentNo,
    required this.onTransfer,
  });

  final int points;
  final int transferredPoints;
  final String studentNo;
  final VoidCallback onTransfer;

  @override
  Widget build(BuildContext context) {
    final masked = PrivacyHasher.maskStudentNoForDisplay(studentNo);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.24),
            blurRadius: 26,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -30,
            top: -40,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.05),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'İMÜKART',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    width: 34,
                    height: 24,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFE8C87A), Color(0xFFB99347)],
                      ),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Text(
                'KULLANILABİLİR PUAN',
                style: TextStyle(
                  color: Color(0x99FFFFFF),
                  fontSize: 8.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  '${formatNumber(points)} Puan = ${formatLira(points)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.account_balance_wallet_outlined,
                      size: 13,
                      color: Color(0xFFB9F5D8),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'İMÜKart Bakiyesi: ${formatLira(transferredPoints)} (${formatNumber(transferredPoints)} Puan)',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Text(
                    masked,
                    style: const TextStyle(
                      color: Color(0xB3FFFFFF),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: onTransfer,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFB9F5D8),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.swap_horiz_rounded,
                            size: 16,
                            color: AppColors.primaryDark,
                          ),
                          SizedBox(width: 5),
                          Text(
                            'Puan Aktar',
                            style: TextStyle(
                              color: AppColors.primaryDark,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.entry});

  final PointEntry entry;

  @override
  Widget build(BuildContext context) {
    final positive = entry.amount >= 0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: positive ? AppColors.primarySoft : AppColors.warningSoft,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              entry.icon,
              size: 18,
              color: positive ? AppColors.primary : AppColors.warning,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  '${entry.label} • ${timeAgo(entry.createdAt)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${positive ? '+' : ''}${formatNumber(entry.amount)}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: positive ? AppColors.primary : AppColors.warning,
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.badge = 0,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final int badge;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? AppColors.danger : AppColors.ink;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: danger ? AppColors.dangerSoft : const Color(0xFFF2F6F3),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 17, color: color),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
            if (badge > 0)
              Container(
                margin: const EdgeInsets.only(right: 6),
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                decoration: BoxDecoration(
                  color: AppColors.danger,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$badge',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: AppColors.muted,
            ),
          ],
        ),
      ),
    );
  }
}

class _TransferSheet extends ConsumerStatefulWidget {
  const _TransferSheet({required this.points});

  final int points;

  @override
  ConsumerState<_TransferSheet> createState() => _TransferSheetState();
}

class _TransferSheetState extends ConsumerState<_TransferSheet> {
  static const _amounts = [50, 100, 200, 500];
  int _selected = 50;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _selected = _amounts.firstWhere(
      (amount) => amount <= widget.points,
      orElse: () => 50,
    );
  }

  Future<void> _confirm() async {
    if (_loading) return;
    if (_selected > widget.points) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Yeterli puanın yok.')),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      await ReportService.redeemPoints(_selected);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(error))),
      );
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        20 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4,
              margin: const EdgeInsets.only(bottom: 18),
              decoration: BoxDecoration(
                color: AppColors.line,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const Text(
            'İMÜKart’a Puan Aktar',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            '10 puan = 1,00 ₺. Aktarım sonrası puanlar İMÜKart bakiyene eklenir.',
            style: TextStyle(
              fontSize: 11.5,
              color: AppColors.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                const Text(
                  'Kullanılabilir',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Text(
                  '${formatNumber(widget.points)} puan',
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final amount in _amounts)
                _AmountChip(
                  amount: amount,
                  selected: _selected == amount,
                  enabled: amount <= widget.points,
                  onTap: () => setState(() => _selected = amount),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF6F9F7),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              children: [
                const Text(
                  'Aktarılacak',
                  style: TextStyle(fontSize: 12, color: AppColors.muted),
                ),
                const Spacer(),
                Text(
                  '${formatNumber(_selected)} Puan = ${formatLira(_selected)}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: _loading || _selected > widget.points ? null : _confirm,
            child: _loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  )
                : Text('${formatLira(_selected)} Aktar'),
          ),
        ],
      ),
    );
  }
}

class _AmountChip extends StatelessWidget {
  const _AmountChip({
    required this.amount,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final int amount;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary
              : enabled
                  ? Colors.white
                  : const Color(0xFFF3F5F4),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.line,
          ),
        ),
        child: Text(
          '${formatNumber(amount)} P',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: selected
                ? Colors.white
                : enabled
                    ? AppColors.ink
                    : AppColors.muted.withValues(alpha: 0.5),
          ),
        ),
      ),
    );
  }
}
