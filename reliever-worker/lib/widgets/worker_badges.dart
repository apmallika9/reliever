import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme/app_theme.dart';
import '../models/models.dart';

enum WorkerBadge {
  topWorker('Top Worker', '⭐'),
  alwaysOnTime('Always On Time', '🟢'),
  jobs30('30 Jobs Completed', '🔥'),
  trustedWorker('Trusted Worker', '💎');

  const WorkerBadge(this.label, this.emoji);
  final String label;
  final String emoji;

  static WorkerBadge? fromCode(String code) => switch (code.toUpperCase()) {
        'TOP_WORKER' => WorkerBadge.topWorker,
        'ALWAYS_ON_TIME' => WorkerBadge.alwaysOnTime,
        'JOBS_30' => WorkerBadge.jobs30,
        'TRUSTED_WORKER' => WorkerBadge.trustedWorker,
        _ => null,
      };
}

List<WorkerBadge> computeWorkerBadges({
  required double ratingAvg,
  required int completedShifts,
  required bool verified,
}) {
  final badges = <WorkerBadge>[];
  if (ratingAvg >= 4.5 && completedShifts >= 10) {
    badges.add(WorkerBadge.topWorker);
  }
  if (completedShifts >= 5) {
    badges.add(WorkerBadge.alwaysOnTime);
  }
  if (completedShifts >= 30) {
    badges.add(WorkerBadge.jobs30);
  }
  if (verified || (ratingAvg >= 4.5 && completedShifts >= 20)) {
    badges.add(WorkerBadge.trustedWorker);
  }
  return badges;
}

List<WorkerBadge> badgesFromCodes(Iterable<String> codes) {
  return codes
      .map(WorkerBadge.fromCode)
      .whereType<WorkerBadge>()
      .toList();
}

List<WorkerBadge> badgesForProfile(WorkerProfile? profile, {bool? verified}) {
  if (profile == null) return const [];
  return computeWorkerBadges(
    ratingAvg: profile.ratingAvg > 0 ? profile.ratingAvg : 5.0,
    completedShifts: profile.completedShifts,
    verified: verified ?? profile.isAadhaarVerified,
  );
}

class WorkerBadgeChips extends StatelessWidget {
  const WorkerBadgeChips({
    super.key,
    required this.badges,
    this.compact = false,
  });

  final List<WorkerBadge> badges;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (badges.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: badges.map((badge) {
        return Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10 : 12,
            vertical: compact ? 6 : 8,
          ),
          decoration: BoxDecoration(
            color: AppColors.successSoft,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: AppColors.success.withValues(alpha: 0.25),
            ),
          ),
          child: Text(
            '${badge.emoji} ${badge.label}',
            style: GoogleFonts.dmSans(
              fontSize: compact ? 12 : 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        );
      }).toList(),
    );
  }
}
