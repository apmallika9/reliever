import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/models.dart';
import '../core/theme/app_theme.dart';
import 'worker_badges.dart';

class ShiftStatusChip extends StatelessWidget {
  const ShiftStatusChip({
    super.key,
    required this.status,
    this.expired = false,
  });

  final ShiftStatus status;
  final bool expired;

  @override
  Widget build(BuildContext context) {
    if (expired) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFE8EEEB),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          'Expired',
          style: GoogleFonts.dmSans(
            color: AppColors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }

    final (color, background) = switch (status) {
      ShiftStatus.posted => (AppColors.textSecondary, const Color(0xFFE8EEEB)),
      ShiftStatus.matching => (AppColors.matching, AppColors.matchingSoft),
      ShiftStatus.assigned => (AppColors.success, AppColors.successSoft),
      ShiftStatus.enRoute => (AppColors.success, AppColors.successSoft),
      ShiftStatus.checkedIn => (AppColors.primaryDark, const Color(0xFFD4EBE2)),
      ShiftStatus.completed => (AppColors.primaryDark, const Color(0xFFD4EBE2)),
      ShiftStatus.cancelled => (AppColors.urgent, AppColors.urgentSoft),
      ShiftStatus.expired => (AppColors.urgent, AppColors.urgentSoft),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.chipLabel,
        style: GoogleFonts.dmSans(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class WorkerCard extends StatelessWidget {
  const WorkerCard({
    super.key,
    required this.candidate,
    this.onTap,
    this.trailing,
  });

  final WorkerCandidate candidate;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final initial = candidate.name.isNotEmpty ? candidate.name[0] : '?';

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                    child: Text(
                      initial,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                candidate.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            if (candidate.isVerified) ...[
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.verified,
                                size: 16,
                                color: AppColors.primary,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${candidate.reliabilityScore}% Reliability · '
                          '${candidate.rating.toStringAsFixed(1)} ★ · '
                          '${candidate.completedShifts} shifts · '
                          '${candidate.distanceKm.toStringAsFixed(1)} km',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                        Builder(
                          builder: (context) {
                            final badges = candidate.badges.isNotEmpty
                                ? badgesFromCodes(candidate.badges)
                                : computeWorkerBadges(
                                    ratingAvg: candidate.rating,
                                    completedShifts: candidate.completedShifts,
                                    verified: candidate.isVerified,
                                  );
                            if (badges.isEmpty) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: WorkerBadgeChips(
                                compact: true,
                                badges: badges,
                              ),
                            );
                          },
                        ),
                        if (candidate.hasAccepted) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Interested in this shift',
                            style: TextStyle(
                              color: AppColors.primary.withValues(alpha: 0.9),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              if (trailing != null) ...[
                const SizedBox(height: 12),
                SizedBox(width: double.infinity, child: trailing!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: GoogleFonts.fraunces(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(onPressed: onAction, child: Text(actionLabel!)),
      ],
    );
  }
}
