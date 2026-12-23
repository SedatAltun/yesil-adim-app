import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_error.dart';
import '../core/formatters.dart';
import '../core/theme.dart';
import '../models/report_item.dart';
import '../providers.dart';
import '../services/report_service.dart';
import 'brand_logo.dart';
import 'common.dart';

class ReportCard extends ConsumerStatefulWidget {
  const ReportCard({
    super.key,
    required this.report,
    required this.onTap,
  });

  final ReportItem report;
  final VoidCallback onTap;

  @override
  ConsumerState<ReportCard> createState() => _ReportCardState();
}

class _ReportCardState extends ConsumerState<ReportCard> {
  bool _confirming = false;

  Future<void> _confirm() async {
    if (_confirming) return;
    setState(() => _confirming = true);
    try {
      await ReportService.confirmReport(widget.report.id);
      if (!mounted) return;
      ref.read(feedProvider.notifier).markConfirmed(widget.report.id);
      ref.invalidate(profileProvider);
      ref.invalidate(myStatsProvider);
      ref.invalidate(pointsHistoryProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Doğrulaman için +5 puan kazandın 🌱'),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(error))),
      );
    } finally {
      if (mounted) setState(() => _confirming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final photoUrl = report.coverPhotoUrl;
    final textTheme = Theme.of(context).textTheme;

    return Pressable(
      onTap: widget.onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.line),
          boxShadow: [
            BoxShadow(
              color: AppColors.ink.withValues(alpha: 0.04),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (photoUrl != null)
              Stack(
                children: [
                  Hero(
                    tag: 'report-photo-${report.id}',
                    child: CachedNetworkImage(
                      imageUrl: photoUrl,
                      height: 156,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        height: 156,
                        color: AppColors.primarySoft,
                        alignment: Alignment.center,
                        child: const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        ),
                      ),
                      errorWidget: (context, url, error) => Container(
                        height: 156,
                        color: AppColors.primarySoft,
                        child: const Icon(
                          Icons.image_not_supported_outlined,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.94),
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
                              color: AppColors.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: StatusChip(
                      label: report.statusLabel,
                      color: report.statusColor,
                      background: report.statusBackground,
                      compact: true,
                    ),
                  ),
                ],
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (photoUrl == null) ...[
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: report.categorySoftColor,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Icon(
                            report.categoryIcon,
                            color: report.categoryColor,
                            size: 21,
                          ),
                        ),
                        const SizedBox(width: 11),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              report.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleMedium?.copyWith(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                height: 1.25,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Row(
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 14,
                                  color: AppColors.muted,
                                ),
                                const SizedBox(width: 3),
                                Expanded(
                                  child: Text(
                                    report.location,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.bodySmall?.copyWith(
                                      color: AppColors.muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (photoUrl == null) ...[
                        const SizedBox(width: 8),
                        StatusChip(
                          label: report.statusLabel,
                          color: report.statusColor,
                          background: report.statusBackground,
                          compact: true,
                        ),
                      ],
                    ],
                  ),
                  if (report.description != null &&
                      report.description!.trim().isNotEmpty) ...[
                    const SizedBox(height: 9),
                    Text(
                      report.description!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.mutedDark,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ],
                  const SizedBox(height: 13),
                  Row(
                    children: [
                      Avatar(name: report.authorName, size: 26),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              report.authorName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              timeAgo(report.createdAt),
                              style: const TextStyle(
                                fontSize: 10.5,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _ConfirmArea(
                        report: report,
                        loading: _confirming,
                        onConfirm: _confirm,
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

class _ConfirmArea extends StatelessWidget {
  const _ConfirmArea({
    required this.report,
    required this.loading,
    required this.onConfirm,
  });

  final ReportItem report;
  final bool loading;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    if (report.canConfirm) {
      return GestureDetector(
        onTap: loading ? null : onConfirm,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.brandSoft,
            borderRadius: BorderRadius.circular(40),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (loading)
                const SizedBox(
                  width: 13,
                  height: 13,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                const Icon(
                  Icons.check_circle_outline_rounded,
                  size: 15,
                  color: AppColors.primary,
                ),
              const SizedBox(width: 5),
              Text(
                'Doğrula',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                '${report.confirmationCount}/${report.requiredConfirmations}',
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F6F4),
        borderRadius: BorderRadius.circular(40),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            report.confirmed
                ? Icons.check_circle_rounded
                : Icons.groups_outlined,
            size: 14,
            color: report.confirmed ? AppColors.brand : AppColors.muted,
          ),
          const SizedBox(width: 5),
          Text(
            report.confirmed
                ? 'Doğrulandı'
                : '${report.confirmationCount}/${report.requiredConfirmations}',
            style: TextStyle(
              color: report.confirmed ? AppColors.primary : AppColors.muted,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
