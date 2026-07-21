import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:google_fonts/google_fonts.dart';

import '../../app_state.dart';
import '../../core/formatting/shift_duration.dart';
import '../../core/network/api_error_handler.dart';
import '../../core/network/api_exception.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/fade_slide_in.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  Timer? _countdownTimer;
  Timer? _pollTimer;
  final Map<String, int> _lastInterestCounts = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    appState.addListener(_onStateChanged);
    _countdownTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
    _pollTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) _refresh(silent: true);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refresh();
    });
  }

  Future<void> _refresh({bool silent = false}) async {
    if (appState.onboardingComplete) {
      await Future.wait([
        appState.refreshShifts(),
        if (appState.profile == null) appState.loadProfile(),
      ]);
      if (silent && mounted) {
        _notifyNewInterest();
      } else if (mounted) {
        _snapshotInterestCounts();
      }
    }
  }

  void _snapshotInterestCounts() {
    _lastInterestCounts
      ..clear()
      ..addEntries(
        appState.shifts.map(
          (shift) => MapEntry(shift.id, shift.interestedWorkerCount),
        ),
      );
  }

  void _notifyNewInterest() {
    for (final shift in appState.shifts) {
      final previous = _lastInterestCounts[shift.id] ?? shift.interestedWorkerCount;
      if (shift.interestedWorkerCount > previous) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${shift.interestedWorkerCount} worker(s) interested in ${shift.role}',
            ),
            action: SnackBarAction(
              label: 'Review',
              onPressed: () => context.push('/shifts/${shift.id}/candidates'),
            ),
            duration: const Duration(seconds: 6),
          ),
        );
      }
      _lastInterestCounts[shift.id] = shift.interestedWorkerCount;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _refresh(silent: true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _countdownTimer?.cancel();
    _pollTimer?.cancel();
    appState.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() {
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _confirmDelete(Shift shift) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete shift?'),
        content: Text(
          'Remove “${shift.role}” from matching? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.urgent),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await appState.deleteShift(shift.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Shift deleted')),
      );
    } on ApiException catch (error) {
      if (mounted) showApiError(context, error);
    }
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need to sign in again with OTP.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    await appState.signOut();
    if (mounted) context.go(AppRoutes.welcome);
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final profile = appState.profile;
    final shifts = appState.shifts;
    final expiredShifts = shifts
        .where((s) => isOpenShiftExpired(s.status, s.startTime, now))
        .toList();
    final activeShifts = shifts
        .where(
          (s) =>
              s.status != ShiftStatus.completed &&
              s.status != ShiftStatus.cancelled &&
              !isOpenShiftExpired(s.status, s.startTime, now),
        )
        .toList();
    final pastShifts = shifts
        .where(
          (s) =>
              s.status == ShiftStatus.completed ||
              s.status == ShiftStatus.cancelled,
        )
        .toList();
    final actionShifts = activeShifts
        .where((s) =>
            s.status == ShiftStatus.matching && s.interestedWorkerCount > 0)
        .toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Reliever',
              style: GoogleFonts.fraunces(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            if (profile != null)
              Text(
                profile.shop.name,
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Profile',
            onPressed: () => context.push(AppRoutes.profile),
            icon: const Icon(Icons.person_outline),
          ),
          IconButton(
            tooltip: 'Log out',
            onPressed: _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.postShift),
        icon: const Icon(Icons.add),
        label: const Text('Post shift'),
      ),
      body: appState.isLoading && shifts.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () => _refresh(),
              child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                FadeSlideIn(
                  child: _HeroCard(
                    onPostShift: () => context.push(AppRoutes.postShift),
                  ),
                ),
                if (actionShifts.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  const FadeSlideIn(
                    delay: Duration(milliseconds: 60),
                    child: SectionHeader(title: 'Needs your action'),
                  ),
                  const SizedBox(height: 12),
                  ...actionShifts.asMap().entries.map(
                        (entry) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: FadeSlideIn(
                            delay: Duration(milliseconds: 90 + entry.key * 40),
                            child: _ActionShiftCard(shift: entry.value),
                          ),
                        ),
                      ),
                ],
                const SizedBox(height: 24),
                const FadeSlideIn(
                  delay: Duration(milliseconds: 100),
                  child: SectionHeader(title: 'Active shifts'),
                ),
                const SizedBox(height: 12),
                if (activeShifts.isEmpty)
                  const FadeSlideIn(
                    delay: Duration(milliseconds: 140),
                    child: _EmptyState(
                      message:
                          'No active shifts. Post one when you need cover.',
                    ),
                  )
                else
                  ...activeShifts.asMap().entries.map(
                        (entry) {
                          final shift = entry.value;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: FadeSlideIn(
                              delay: Duration(
                                milliseconds: 120 + entry.key * 45,
                              ),
                              child: _ShiftListTile(
                                shift: shift,
                                onTap: () =>
                                    context.push('/shifts/${shift.id}'),
                                onEdit: shift.status == ShiftStatus.matching ||
                                        shift.status == ShiftStatus.posted
                                    ? () => context
                                        .push('/shifts/${shift.id}/edit')
                                    : null,
                                onDelete: shift.status ==
                                            ShiftStatus.matching ||
                                        shift.status == ShiftStatus.posted
                                    ? () => _confirmDelete(shift)
                                    : null,
                                onReviewCandidates: shift.status ==
                                            ShiftStatus.matching &&
                                        shift.interestedWorkerCount > 0
                                    ? () => context.push(
                                          '/shifts/${shift.id}/candidates',
                                        )
                                    : null,
                              ),
                            ),
                          );
                        },
                      ),
                if (expiredShifts.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const FadeSlideIn(
                    delay: Duration(milliseconds: 150),
                    child: SectionHeader(title: 'Expired'),
                  ),
                  const SizedBox(height: 12),
                  ...expiredShifts.asMap().entries.map(
                        (entry) {
                          final shift = entry.value;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: FadeSlideIn(
                              delay: Duration(
                                milliseconds: 160 + entry.key * 40,
                              ),
                              child: _ShiftListTile(
                                shift: shift,
                                expired: true,
                                onTap: () =>
                                    context.push('/shifts/${shift.id}'),
                                onDelete: () => _confirmDelete(shift),
                              ),
                            ),
                          );
                        },
                      ),
                ],
                const SizedBox(height: 12),
                const FadeSlideIn(
                  delay: Duration(milliseconds: 160),
                  child: SectionHeader(title: 'Recent history'),
                ),
                const SizedBox(height: 12),
                if (pastShifts.isEmpty)
                  const FadeSlideIn(
                    delay: Duration(milliseconds: 180),
                    child: _EmptyState(
                      message:
                          'Completed and cancelled shifts appear here.',
                    ),
                  )
                else
                  ...pastShifts.map(
                    (shift) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _ShiftListTile(
                        shift: shift,
                        onTap: () => context.push('/shifts/${shift.id}'),
                      ),
                    ),
                  ),
              ],
            ),
            ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.onPostShift});

  final VoidCallback onPostShift;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, Color(0xFF0E5FA8), AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Need cover today?',
            style: GoogleFonts.fraunces(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w700,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Post a shift and get matched with verified workers nearby.',
            style: GoogleFonts.dmSans(
              color: Colors.white.withValues(alpha: 0.92),
              height: 1.4,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: onPostShift,
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primaryDark,
            ),
            child: const Text('Post shift in under 60 sec'),
          ),
        ],
      ),
    );
  }
}

class _ActionShiftCard extends StatelessWidget {
  const _ActionShiftCard({required this.shift});

  final Shift shift;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.people_outline, color: AppColors.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${shift.interestedWorkerCount} workers ready for ${shift.role}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              if (shift.isUrgent)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.urgent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'URGENT',
                    style: TextStyle(
                      color: AppColors.urgent,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => context.push('/shifts/${shift.id}/candidates'),
              child: Text('Review ${shift.interestedWorkerCount} candidates'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShiftListTile extends StatelessWidget {
  const _ShiftListTile({
    required this.shift,
    required this.onTap,
    this.onEdit,
    this.onDelete,
    this.onReviewCandidates,
    this.expired = false,
  });

  final Shift shift;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onReviewCandidates;
  final bool expired;

  bool get _canManage => onEdit != null || onDelete != null;

  @override
  Widget build(BuildContext context) {
    final dateLabel = DateFormat('EEE, d MMM').format(shift.date);
    final timeLabel =
        '${DateFormat.Hm().format(shift.startTime)} – ${DateFormat.Hm().format(shift.endTime)}';
    final durationLabel = formatShiftDuration(shift.duration);
    final remainingLabel = !expired && shift.status == ShiftStatus.matching
        ? formatRemainingToMatch(shift.startTime)
        : null;
    final railColor = expired
        ? AppColors.textSecondary
        : shift.isUrgent
            ? AppColors.urgent
            : AppColors.statusRail(shift.status);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: railColor.withValues(alpha: 0.12),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(width: 5, color: railColor),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  shift.role,
                                  style: GoogleFonts.dmSans(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  ShiftStatusChip(
                                    status: shift.status,
                                    expired: expired,
                                  ),
                                  if (remainingLabel != null) ...[
                                    const SizedBox(height: 4),
                                    SoftPulse(
                                      child: Text(
                                        remainingLabel,
                                        textAlign: TextAlign.right,
                                        style: GoogleFonts.dmSans(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.matching,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              if (_canManage)
                                PopupMenuButton<String>(
                                  padding: EdgeInsets.zero,
                                  onSelected: (value) {
                                    if (value == 'edit') onEdit?.call();
                                    if (value == 'delete') onDelete?.call();
                                  },
                                  itemBuilder: (context) => [
                                    if (onEdit != null)
                                      const PopupMenuItem(
                                        value: 'edit',
                                        child: Text('Edit'),
                                      ),
                                    if (onDelete != null)
                                      const PopupMenuItem(
                                        value: 'delete',
                                        child: Text('Delete'),
                                      ),
                                  ],
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '$dateLabel · $timeLabel · $durationLabel',
                            style: GoogleFonts.dmSans(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryDark,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Text(
                                '₹${shift.payInr}/hr',
                                style: GoogleFonts.dmSans(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                              if (shift.isUrgent) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.urgentSoft,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'URGENT',
                                    style: GoogleFonts.dmSans(
                                      color: AppColors.urgent,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          if (shift.assignedWorkerName != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              'Assigned: ${shift.assignedWorkerName}',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ] else if (shift.status == ShiftStatus.matching) ...[
                            const SizedBox(height: 8),
                            Text(
                              '${shift.interestedWorkerCount} workers interested',
                              style: GoogleFonts.dmSans(
                                fontSize: 13,
                                color: shift.interestedWorkerCount > 0
                                    ? AppColors.success
                                    : AppColors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (onReviewCandidates != null) ...[
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton(
                                  onPressed: onReviewCandidates,
                                  child: Text(
                                    'Review ${shift.interestedWorkerCount} candidates',
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
      ),
      child: Text(
        message,
        style: GoogleFonts.dmSans(color: AppColors.textSecondary),
      ),
    );
  }
}
