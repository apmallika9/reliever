import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme/app_theme.dart';
import '../models/models.dart';
import 'worker_badges.dart';

/// Shared preview model for Nearby workers and Candidates.
class WorkerDetailsView {
  const WorkerDetailsView({
    required this.name,
    required this.rating,
    required this.completedShifts,
    required this.distanceKm,
    required this.reliabilityPercent,
    required this.verified,
    this.matchLabel,
    this.categoryMatch,
    this.skillsSummary,
    this.etaMinutes,
    this.hasAccepted = false,
    this.invitePending = false,
    this.inviteDeclined = false,
    this.badges = const [],
  });

  factory WorkerDetailsView.fromNearby(NearbyWorker worker) {
    return WorkerDetailsView(
      name: worker.fullName,
      rating: worker.ratingAvg,
      completedShifts: worker.completedShifts,
      distanceKm: worker.distanceKm,
      reliabilityPercent: worker.reliabilityPercent,
      verified: worker.verified,
      matchLabel: worker.roleHeadline,
      categoryMatch: worker.categoryMatch,
      skillsSummary: worker.skillsSummary,
      etaMinutes: worker.etaMinutes,
      invitePending: worker.invitePending,
      inviteDeclined: worker.inviteDeclined,
      badges: worker.badges,
    );
  }

  factory WorkerDetailsView.fromCandidate(WorkerCandidate candidate) {
    return WorkerDetailsView(
      name: candidate.name,
      rating: candidate.rating,
      completedShifts: candidate.completedShifts,
      distanceKm: candidate.distanceKm,
      reliabilityPercent: candidate.reliabilityScore,
      verified: candidate.isVerified,
      hasAccepted: candidate.hasAccepted,
      badges: candidate.badges,
    );
  }

  final String name;
  final double rating;
  final int completedShifts;
  final double distanceKm;
  final int reliabilityPercent;
  final bool verified;
  final String? matchLabel;
  final bool? categoryMatch;
  final String? skillsSummary;
  final int? etaMinutes;
  final bool hasAccepted;
  final bool invitePending;
  final bool inviteDeclined;
  final List<String> badges;
}

Future<void> showWorkerDetailsSheet({
  required BuildContext context,
  required WorkerDetailsView worker,
  required String actionLabel,
  required VoidCallback onAction,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => WorkerDetailsSheet(
      worker: worker,
      actionLabel: actionLabel,
      onAction: () {
        Navigator.of(context).pop();
        WidgetsBinding.instance.addPostFrameCallback((_) => onAction());
      },
    ),
  );
}

class WorkerDetailsSheet extends StatelessWidget {
  const WorkerDetailsSheet({
    super.key,
    required this.worker,
    required this.actionLabel,
    required this.onAction,
  });

  final WorkerDetailsView worker;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final initial = worker.name.isNotEmpty ? worker.name[0].toUpperCase() : '?';
    final filled = worker.rating.round().clamp(0, 5);
    final badgeList = worker.badges.isNotEmpty
        ? badgesFromCodes(worker.badges)
        : computeWorkerBadges(
            ratingAvg: worker.rating,
            completedShifts: worker.completedShifts,
            verified: worker.verified,
          );
    final matchColor = worker.categoryMatch == true
        ? AppColors.success
        : AppColors.textSecondary;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + bottom),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                    child: Text(
                      initial,
                      style: GoogleFonts.dmSans(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 22,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 6,
                          children: [
                            Text(
                              worker.name,
                              style: GoogleFonts.fraunces(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (worker.verified)
                              const Icon(
                                Icons.verified,
                                size: 18,
                                color: AppColors.primary,
                              ),
                          ],
                        ),
                        if (worker.matchLabel != null &&
                            worker.matchLabel!.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: matchColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              worker.matchLabel!,
                              style: GoogleFonts.dmSans(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: matchColor,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _DetailRow(
                label: 'Distance',
                value: worker.etaMinutes != null
                    ? '${worker.distanceKm.toStringAsFixed(1)} km · ETA ${worker.etaMinutes} min'
                    : '${worker.distanceKm.toStringAsFixed(1)} km away',
              ),
              _DetailRow(
                label: 'Rating',
                value:
                    '${'★' * filled}${'☆' * (5 - filled)} ${worker.rating.toStringAsFixed(1)}',
              ),
              _DetailRow(
                label: 'Completed shifts',
                value: '${worker.completedShifts}',
              ),
              _DetailRow(
                label: 'Reliability',
                value: '${worker.reliabilityPercent}%',
              ),
              if (worker.skillsSummary != null &&
                  worker.skillsSummary!.trim().isNotEmpty)
                _DetailRow(
                  label: 'Skills',
                  value: worker.skillsSummary!,
                ),
              if (worker.categoryMatch != null)
                _DetailRow(
                  label: 'Business types',
                  value: worker.categoryMatch == true
                      ? 'Prefers your business type'
                      : 'Open to any business type',
                ),
              if (worker.hasAccepted)
                const _DetailRow(
                  label: 'Interest',
                  value: 'Accepted your shift request',
                ),
              if (worker.invitePending)
                const _DetailRow(
                  label: 'Request',
                  value: 'Invite sent — waiting for response',
                ),
              if (worker.inviteDeclined)
                const _DetailRow(
                  label: 'Request',
                  value: 'Declined',
                ),
              if (badgeList.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Badges',
                  style: GoogleFonts.dmSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                WorkerBadgeChips(badges: badgeList),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: worker.inviteDeclined ? null : onAction,
                child: Text(actionLabel),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: GoogleFonts.dmSans(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.dmSans(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
