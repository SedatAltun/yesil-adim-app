import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../core/app_error.dart';
import '../core/formatters.dart';
import '../core/theme.dart';
import '../models/report_item.dart';
import '../providers.dart';
import '../services/image_service.dart';
import '../services/report_service.dart';
import '../widgets/brand_logo.dart';
import '../widgets/common.dart';

final reportDetailProvider =
    FutureProvider.autoDispose.family<ReportItem?, String>((ref, id) {
  return ReportService.fetchDetail(id);
});

class ReportDetailScreen extends ConsumerStatefulWidget {
  const ReportDetailScreen({super.key, required this.reportId});

  final String reportId;

  @override
  ConsumerState<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends ConsumerState<ReportDetailScreen> {
  bool _working = false;

  void _refresh() {
    ref.invalidate(reportDetailProvider(widget.reportId));
    ref.invalidate(profileProvider);
    ref.invalidate(myStatsProvider);
    ref.invalidate(pointsHistoryProvider);
    ref.invalidate(feedProvider);
  }

  Future<void> _confirm(ReportItem report) async {
    if (_working) return;
    setState(() => _working = true);
    try {
      await ReportService.confirmReport(report.id);
      ref.invalidate(reportDetailProvider(report.id));
      ref.invalidate(profileProvider);
      ref.invalidate(myStatsProvider);
      ref.invalidate(pointsHistoryProvider);
      ref.read(feedProvider.notifier).markConfirmed(report.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Doğrulaman için +5 puan kazandın 🌱')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(error))),
      );
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _addProof(ReportItem report) async {
    if (_working) return;
    final photo = await ImageService.pick(ImageSource.gallery);
    if (photo == null) return;

    setState(() => _working = true);
    try {
      await ReportService.submitProof(reportId: report.id, photo: photo.bytes);
      _refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Çözüm fotoğrafı eklendi.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(error))),
      );
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncReport = ref.watch(reportDetailProvider(widget.reportId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('İhbar Detayı'),
      ),
      body: asyncReport.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'İhbar yüklenemedi',
          message: friendlyError(error),
          actionLabel: 'Tekrar dene',
          onAction: () =>
              ref.invalidate(reportDetailProvider(widget.reportId)),
        ),
        data: (report) {
          if (report == null) {
            return const EmptyState(
              icon: Icons.search_off_rounded,
              title: 'İhbar bulunamadı',
              message: 'Bu ihbar kaldırılmış olabilir.',
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(reportDetailProvider(widget.reportId));
              await ref.read(reportDetailProvider(widget.reportId).future);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: EdgeInsets.zero,
              children: [
                _PhotoHeader(report: report),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          StatusChip(
                            label: report.statusLabel,
                            color: report.statusColor,
                            background: report.statusBackground,
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(40),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  report.categoryIcon,
                                  size: 14,
                                  color: report.categoryColor,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  report.categoryLabel,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        report.title,
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 16,
                            color: AppColors.muted,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              report.location,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.muted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            timeAgo(report.createdAt),
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                      if (report.description != null &&
                          report.description!.trim().isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.line),
                          ),
                          child: Text(
                            report.description!,
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.5,
                              color: AppColors.mutedDark,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      _StatusTimeline(report: report),
                      const SizedBox(height: 18),
                      _ReporterCard(report: report),
                      if (report.isMine &&
                          report.status != 'resolved' &&
                          report.status != 'rejected') ...[
                        const SizedBox(height: 14),
                        _OwnerNotice(report: report),
                      ],
                      if (report.isMine &&
                          report.proofPhotoPath == null &&
                          (report.status == 'approved' ||
                              report.status == 'forwarded')) ...[
                        const SizedBox(height: 14),
                        OutlinedButton.icon(
                          onPressed:
                              _working ? null : () => _addProof(report),
                          icon: _working
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  Icons.add_a_photo_outlined,
                                  size: 18,
                                ),
                          label: const Text('Çözüm Fotoğrafı Ekle'),
                        ),
                      ],
                      const SizedBox(height: 20),
                      _confirmSection(report),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _confirmSection(ReportItem report) {
    if (report.canConfirm) {
      return SizedBox(
        height: 54,
        child: FilledButton.icon(
          onPressed: _working ? null : () => _confirm(report),
          icon: _working
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.check_circle_outline_rounded, size: 20),
          label: Text(
            '${report.confirmationCount}/${report.requiredConfirmations} doğrulama • Ben de doğruladım',
            style: const TextStyle(fontSize: 13.5),
          ),
        ),
      );
    }

    if (report.isMine) {
      return const InfoBanner(
        icon: Icons.person_outline_rounded,
        text:
            'Bu ihbar sana ait. Diğer öğrenciler doğruladıkça +15 puan kazanacaksın.',
      );
    }

    if (report.confirmed) {
      return const InfoBanner(
        icon: Icons.verified_rounded,
        text: 'Bu ihbarı doğruladın. Katkın için teşekkürler!',
      );
    }

    if (!report.isActive) {
      return InfoBanner(
        icon: Icons.flag_outlined,
        text: 'Bu ihbar ${report.statusLabel.toLowerCase()} durumunda.',
        color: report.statusColor,
        background: report.statusBackground,
      );
    }

    return const SizedBox.shrink();
  }
}

class _PhotoHeader extends StatelessWidget {
  const _PhotoHeader({required this.report});

  final ReportItem report;

  @override
  Widget build(BuildContext context) {
    final url = report.coverPhotoUrl;
    if (url == null) {
      return Container(
        height: 120,
        margin: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          gradient: AppColors.heroGradient,
          borderRadius: BorderRadius.circular(22),
        ),
        alignment: Alignment.center,
        child: Icon(report.categoryIcon, color: Colors.white, size: 44),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Hero(
        tag: 'report-photo-${report.id}',
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: CachedNetworkImage(
            imageUrl: url,
            height: 250,
            width: double.infinity,
            fit: BoxFit.cover,
            placeholder: (context, url) => Container(
              height: 250,
              color: AppColors.primarySoft,
              child: const Center(child: CircularProgressIndicator()),
            ),
            errorWidget: (context, url, error) => Container(
              height: 250,
              color: AppColors.primarySoft,
              child: const Icon(
                Icons.image_not_supported_outlined,
                color: AppColors.primary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusTimeline extends StatelessWidget {
  const _StatusTimeline({required this.report});

  final ReportItem report;

  @override
  Widget build(BuildContext context) {
    final confirmed = report.confirmationCount;
    final required = report.requiredConfirmations;
    final communityDone = report.status == 'approved' ||
        report.status == 'forwarded' ||
        report.status == 'resolved';
    final resolved = report.status == 'resolved';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'İhbar Durumu',
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          _TimelineRow(
            icon: Icons.add_circle_outline_rounded,
            title: 'İhbar oluşturuldu',
            subtitle: formatDate(report.createdAt),
            completed: true,
            last: false,
          ),
          _TimelineRow(
            icon: Icons.groups_outlined,
            title: 'Topluluk doğrulaması',
            subtitle: communityDone
                ? 'Yeterli doğrulama alındı'
                : '$confirmed / $required doğrulama',
            completed: communityDone,
            last: false,
            progress: (confirmed / required).clamp(0.0, 1.0),
          ),
          _TimelineRow(
            icon: Icons.verified_outlined,
            title: "İMÜ'ye iletim",
            subtitle: report.status == 'forwarded' || resolved
                ? 'İlgili birime iletildi'
                : 'Doğrulama sonrası iletilecek',
            completed: report.status == 'forwarded' || resolved,
            last: false,
          ),
          _TimelineRow(
            icon: Icons.eco_rounded,
            title: 'Çözüm',
            subtitle: resolved
                ? 'Sorun çözüldü'
                : 'Çözüm bekleniyor',
            completed: resolved,
            last: true,
          ),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.completed,
    required this.last,
    this.progress,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool completed;
  final bool last;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final color = completed ? AppColors.primary : AppColors.muted;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: completed ? AppColors.primarySoft : const Color(0xFFF2F5F3),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  completed ? Icons.check_rounded : icon,
                  size: 15,
                  color: color,
                ),
              ),
              if (!last)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 3),
                    color: completed
                        ? AppColors.brand.withValues(alpha: 0.4)
                        : AppColors.line,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 14, top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: completed ? AppColors.ink : AppColors.mutedDark,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.muted,
                    ),
                  ),
                  if (progress != null && !completed) ...[
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 4,
                        backgroundColor: const Color(0xFFEDF2EE),
                        valueColor: const AlwaysStoppedAnimation(
                          AppColors.brand,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReporterCard extends StatelessWidget {
  const _ReporterCard({required this.report});

  final ReportItem report;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          Avatar(name: report.authorName, size: 38),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  report.authorName,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  report.facultyName ?? 'İMÜ öğrencisi',
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.stars_rounded,
                  size: 13,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 4),
                Text(
                  '${report.pointsAwarded > 0 ? report.pointsAwarded : 10} puan',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OwnerNotice extends StatelessWidget {
  const _OwnerNotice({required this.report});

  final ReportItem report;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F8F5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.tips_and_updates_outlined,
            size: 18,
            color: AppColors.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              report.status == 'resolved'
                  ? 'Bu ihbar çözüldü. Katkın için teşekkürler!'
                  : 'İhbarın akışta yayınlandı. Arkadaşların doğruladıkça puan kazanacaksın.',
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.primaryDark,
                height: 1.4,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
