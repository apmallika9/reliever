import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme/app_theme.dart';
import '../models/models.dart';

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
        status.label,
        style: GoogleFonts.dmSans(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class UrgentBadge extends StatelessWidget {
  const UrgentBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.urgentSoft,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.urgent.withValues(alpha: 0.35)),
      ),
      child: Text(
        'URGENT',
        style: GoogleFonts.dmSans(
          color: AppColors.urgent,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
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
