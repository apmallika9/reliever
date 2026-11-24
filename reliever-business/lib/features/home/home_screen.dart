import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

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
  int _listTab = 0;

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
        appState.refreshMatchingInsights(),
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
              '${shift.interestedWorkerCount} nearby worker(s) interested in ${shift.role}',
            ),
            action: SnackBarAction(
              label: 'Review',
              onPressed: () => context.push('/shifts/${shift.id}/searching'),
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

  void _openShift(Shift shift) {
    if (shift.businessInvite &&
        (shift.status == ShiftStatus.matching ||
            shift.status == ShiftStatus.posted)) {
      context.push(AppRoutes.nearbyWorkers);
      return;
    }
    if (shift.status == ShiftStatus.matching ||
        shift.status == ShiftStatus.posted) {
      context.push('/shifts/${shift.id}/searching');
    } else {
      context.push('/shifts/${shift.id}');
    }
  }

  Future<void> _confirmDelete(Shift shift) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete request?'),
        content: Text(
          'Cancel the search for “${shift.role}”? This cannot be undone.',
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
        const SnackBar(content: Text('Request cancelled')),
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
        .where((s) =>
            s.status == ShiftStatus.expired ||
            isOpenShiftExpired(s.status, s.startTime, now))
        .toList();
    final activeShifts = shifts
        .where(
          (s) => !isShiftClosedForOpenList(
            s.status,
            s.startTime,
            s.endTime,
            now,
          ),
        )
        .toList();
    final pastShifts = shifts
        .where(
          (s) =>
              s.status == ShiftStatus.completed ||
              s.status == ShiftStatus.cancelled ||
              (isShiftClosedForOpenList(
                    s.status,
                    s.startTime,
                    s.endTime,
                    now,
                  ) &&
                  s.status != ShiftStatus.expired &&
                  !isOpenShiftExpired(s.status, s.startTime, now)),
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
                profile.business.name,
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
      body: RefreshIndicator(
              onRefresh: () => _refresh(),
              child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                FadeSlideIn(
                  child: _HeroCard(
                    onFindWorker: () => context.push(AppRoutes.postShift),
                  ),
                ),
                if (appState.onboardingComplete) ...[
                  const SizedBox(height: 20),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 60),
                    child: _ShopVicinityCard(
                      insights: appState.matchingInsights,
                      onTapVerified: () =>
                          context.push(AppRoutes.nearbyWorkers),
                    ),
                  ),
                ],
                if (appState.matchingInsights?.nearbyInviteActive == true) ...[
                  const SizedBox(height: 16),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 80),
                    child: _NearbyInviteHomeCard(
                      insights: appState.matchingInsights!,
                      onTap: () => context.push(AppRoutes.nearbyWorkers),
                    ),
                  ),
                ],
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
                FadeSlideIn(
                  delay: const Duration(milliseconds: 100),
                  child: _RequestsTabBar(
                    selectedIndex: _listTab,
                    openCount: activeShifts.length,
                    expiredCount: expiredShifts.length,
                    historyCount: pastShifts.length,
                    onChanged: (index) => setState(() => _listTab = index),
                  ),
                ),
                const SizedBox(height: 16),
                if (_listTab == 0) ...[
                  if (activeShifts.isEmpty)
                    const FadeSlideIn(
                      delay: Duration(milliseconds: 140),
                      child: _EmptyState(
                        message:
                            'No open requests. Find a replacement when you need cover in 30 minutes.',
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
                                  onTap: () => _openShift(shift),
                                  onEdit: shift.status ==
                                              ShiftStatus.matching ||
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
                ] else if (_listTab == 1) ...[
                  if (expiredShifts.isEmpty)
                    const FadeSlideIn(
                      delay: Duration(milliseconds: 140),
                      child: _EmptyState(
                        message:
                            'No expired requests. Open cover that passes start time shows up here.',
                      ),
                    )
                  else
                    ...expiredShifts.asMap().entries.map(
                          (entry) {
                            final shift = entry.value;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: FadeSlideIn(
                                delay: Duration(
                                  milliseconds: 120 + entry.key * 40,
                                ),
                                child: _ShiftListTile(
                                  shift: shift,
                                  expired: true,
                                  onTap: () => _openShift(shift),
                                  onDelete: () => _confirmDelete(shift),
                                ),
                              ),
                            );
                          },
                        ),
                ] else ...[
                  if (pastShifts.isEmpty)
                    const FadeSlideIn(
                      delay: Duration(milliseconds: 140),
                      child: _EmptyState(
                        message:
                            'Completed and cancelled cover requests appear here.',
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
              ],
            ),
            ),
    );
  }
}

class _RequestsTabBar extends StatelessWidget {
  const _RequestsTabBar({
    required this.selectedIndex,
    required this.openCount,
    required this.expiredCount,
    required this.historyCount,
    required this.onChanged,
  });

  final int selectedIndex;
  final int openCount;
  final int expiredCount;
  final int historyCount;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final tabs = [
      ('Open', openCount),
      ('Expired', expiredCount),
      ('History', historyCount),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < tabs.length; i++)
            Expanded(
              child: _RequestsTab(
                label: tabs[i].$1,
                count: tabs[i].$2,
                selected: selectedIndex == i,
                onTap: () => onChanged(i),
              ),
            ),
        ],
      ),
    );
  }
}

class _RequestsTab extends StatelessWidget {
  const _RequestsTab({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : AppColors.textSecondary,
                  ),
                ),
              ),
              if (count > 0) ...[
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.2)
                        : AppColors.surface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$count',
                    style: GoogleFonts.dmSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: selected ? Colors.white : AppColors.primary,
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

class _ShopVicinityCard extends StatelessWidget {
  const _ShopVicinityCard({this.insights, this.onTapVerified});

  final MatchingInsights? insights;
  final VoidCallback? onTapVerified;

  @override
  Widget build(BuildContext context) {
    final verifiedCount = insights?.verifiedWorkersOnline ?? 0;
    final responseMinutes = insights?.averageResponseMinutes;
    final arrivalMinutes = insights?.averageArrivalMinutes;
    final categoryCount = insights?.categoryWorkersAvailable ?? 0;
    final generalCount = insights?.generalWorkersAvailable ?? 0;
    final completion = insights?.shiftCompletionPercent;
    final acceptRate = insights?.requestAcceptPercent;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.18)),
        boxShadow: [
          BoxShadow(
            color: AppColors.success.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.location_on_rounded,
                color: AppColors.success,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Around your business right now',
                  style: GoogleFonts.fraunces(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (insights == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else ...[
            InkWell(
              onTap: (verifiedCount > 0 ||
                      categoryCount > 0 ||
                      generalCount > 0)
                  ? onTapVerified
                  : null,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.success,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        (verifiedCount == 0 &&
                                categoryCount == 0 &&
                                generalCount == 0)
                            ? '0 workers online nearby'
                            : '${categoryCount + generalCount} workers online '
                                '($categoryCount matching & $generalCount open to any)',
                        style: GoogleFonts.dmSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          height: 1.35,
                          decoration: (verifiedCount > 0 ||
                                  categoryCount > 0 ||
                                  generalCount > 0)
                              ? TextDecoration.underline
                              : TextDecoration.none,
                          decorationColor: AppColors.success,
                        ),
                      ),
                    ),
                    if (verifiedCount > 0 ||
                        categoryCount > 0 ||
                        generalCount > 0)
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.success,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            _VicinityStatRow(
              text: responseMinutes != null
                  ? 'Average response time: $responseMinutes min'
                  : 'Average response time: —',
            ),
            const SizedBox(height: 12),
            _VicinityStatRow(
              text: arrivalMinutes != null
                  ? 'Average arrival time: $arrivalMinutes min'
                  : 'Average arrival time: —',
            ),
            if (completion != null) ...[
              const SizedBox(height: 12),
              _VicinityStatRow(text: '$completion% shift completion rate'),
            ] else if (acceptRate != null) ...[
              const SizedBox(height: 12),
              _VicinityStatRow(text: '$acceptRate% requests accepted'),
            ],
            if (verifiedCount == 0 &&
                categoryCount == 0 &&
                generalCount == 0) ...[
              const SizedBox(height: 14),
              Text(
                'No workers nearby yet. When workers join Reliever near you, they will show up here.',
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  height: 1.35,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _VicinityStatRow extends StatelessWidget {
  const _VicinityStatRow({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.check_circle_rounded,
          color: AppColors.success,
          size: 20,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.dmSans(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.onFindWorker});

  final VoidCallback onFindWorker;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, Color(0xFF0E5FA8), AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.32),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Need a worker?',
            style: GoogleFonts.fraunces(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.w700,
              height: 1.08,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Get one in under 30 minutes.',
            style: GoogleFonts.dmSans(
              color: Colors.white.withValues(alpha: 0.94),
              height: 1.35,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: onFindWorker,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primaryDark,
                minimumSize: const Size(double.infinity, 56),
                textStyle: GoogleFonts.dmSans(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Text('Find Worker'),
            ),
          ),
        ],
      ),
    );
  }
}

class _NearbyInviteHomeCard extends StatelessWidget {
  const _NearbyInviteHomeCard({
    required this.insights,
    required this.onTap,
  });

  final MatchingInsights insights;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pending = insights.nearbyInvitePendingCount;
    final declined = insights.nearbyInviteDeclinedCount;
    final name = insights.nearbyInviteWorkerName;
    final String title;
    final String subtitle;
    if (pending > 0) {
      title = name != null && name.isNotEmpty
          ? 'Waiting on $name'
          : 'Worker request sent';
      subtitle = declined > 0
          ? 'Tap to manage requests · $declined declined'
          : 'Tap to track response on Workers nearby';
    } else {
      title = declined == 1
          ? '1 worker declined'
          : '$declined workers declined';
      subtitle = 'Tap to request another worker nearby';
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.28),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.send_rounded,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.dmSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: GoogleFonts.dmSans(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
        ),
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
                  '${shift.interestedWorkerCount} nearby workers ready for ${shift.role}',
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
              onPressed: () => context.push('/shifts/${shift.id}/searching'),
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

  bool get _isMatching =>
      !expired &&
      (shift.status == ShiftStatus.posted ||
          shift.status == ShiftStatus.matching);

  bool get _hasAssignedWorker =>
      shift.status == ShiftStatus.assigned ||
      shift.status == ShiftStatus.enRoute ||
      shift.status == ShiftStatus.checkedIn;

  @override
  Widget build(BuildContext context) {
    final dayLabel = formatRelativeShiftDay(shift.date);
    final timeLabel =
        formatShiftTimeRange12h(shift.startTime, shift.endTime);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: expired
                  ? Colors.black.withValues(alpha: 0.06)
                  : _isMatching
                      ? AppColors.success.withValues(alpha: 0.2)
                      : Colors.black.withValues(alpha: 0.05),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            shift.role,
                            style: GoogleFonts.fraunces(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            dayLabel,
                            style: GoogleFonts.dmSans(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            timeLabel,
                            style: GoogleFonts.dmSans(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (shift.isUrgent && !expired)
                      Container(
                        margin: const EdgeInsets.only(right: 4, top: 2),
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
                const SizedBox(height: 12),
                Text(
                  '₹${shift.totalPayInr} Total',
                  style: GoogleFonts.dmSans(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
                if (_isMatching) ...[
                  const SizedBox(height: 14),
                  SoftPulse(
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.success,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Finding nearby workers…',
                          style: GoogleFonts.dmSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.success,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _ShiftMetricRow(
                    label: 'Worker expected in',
                    value: shift.expectedMatchMinutes != null
                        ? '~${shift.expectedMatchMinutes} minutes'
                        : '—',
                  ),
                  const SizedBox(height: 6),
                  _ShiftMetricRow(
                    label: 'Workers nearby',
                    value: '${shift.nearbyWorkerCount ?? 0}',
                  ),
                  if (onReviewCandidates != null) ...[
                    const SizedBox(height: 14),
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
                ] else if (_hasAssignedWorker) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: AppColors.statusRail(shift.status),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _assignedStatusLabel(),
                          style: GoogleFonts.dmSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (shift.assignedWorkerName != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      shift.assignedWorkerName!,
                      style: GoogleFonts.dmSans(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                  if (shift.status != ShiftStatus.checkedIn) ...[
                    const SizedBox(height: 12),
                    _ShiftMetricRow(
                      label: 'Starts in',
                      value: formatMinutesUntilStart(shift.startTime),
                    ),
                  ],
                ] else ...[
                  const SizedBox(height: 10),
                  ShiftStatusChip(status: shift.status, expired: expired),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _assignedStatusLabel() {
    return switch (shift.status) {
      ShiftStatus.enRoute => 'Worker en route…',
      ShiftStatus.checkedIn => 'Worker checked in',
      _ => 'Worker assigned',
    };
  }
}

class _ShiftMetricRow extends StatelessWidget {
  const _ShiftMetricRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            '$label:',
            style: GoogleFonts.dmSans(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.dmSans(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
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
