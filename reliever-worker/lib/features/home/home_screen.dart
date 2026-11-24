import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../app_state.dart';
import '../../core/formatting/shift_duration.dart';
import '../../core/formatting/shift_stats.dart';
import '../../core/network/api_error_handler.dart';
import '../../core/network/api_exception.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/fade_slide_in.dart';
import '../auth/logout.dart';
import 'active_shift_card.dart';

/// Worker home — mirrors Business brand (navy hero, sky accent).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Timer? _pollTimer;
  Timer? _countdownTimer;
  int _shiftsTab = 0;

  @override
  void initState() {
    super.initState();
    appState.addListener(_onStateChanged);
    _pollTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && appState.onboardingComplete) _refresh(silent: true);
    });
    _countdownTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && appState.onboardingComplete) {
        _refresh();
        if (appState.profile == null) appState.loadProfile();
      }
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _countdownTimer?.cancel();
    appState.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _refresh({bool silent = false}) async {
    await Future.wait([
      appState.refreshJobs(),
      appState.refreshMyShifts(),
      if (!silent && appState.profile == null) appState.loadProfile(),
    ]);
  }

  List<JobCard> get _openJobs {
    final now = DateTime.now();
    return appState.jobs
        .where(
          (j) => !isShiftClosedForOpenList(
            j.status,
            j.startTime,
            j.endTime,
            now,
          ),
        )
        .toList();
  }

  List<JobCard> get _earnNowJobs {
    final jobs = List<JobCard>.from(_openJobs)
      ..sort((a, b) {
        final da = a.distanceKm ?? double.infinity;
        final db = b.distanceKm ?? double.infinity;
        final byDistance = da.compareTo(db);
        if (byDistance != 0) return byDistance;
        return b.payInr.compareTo(a.payInr);
      });
    return jobs.take(3).toList();
  }

  List<MyShift> get _openMyShifts {
    final now = DateTime.now();
    return appState.myShifts
        .where(
          (shift) => !isShiftClosedForOpenList(
            shift.status,
            shift.startTime,
            shift.endTime,
            now,
          ),
        )
        .toList();
  }

  List<MyShift> get _completedMyShifts {
    final now = DateTime.now();
    return appState.myShifts
        .where(
          (shift) =>
              shift.status == ShiftStatus.completed ||
              (isShiftClosedForOpenList(
                    shift.status,
                    shift.startTime,
                    shift.endTime,
                    now,
                  ) &&
                  shift.status != ShiftStatus.cancelled &&
                  !isOpenShiftExpired(shift.status, shift.startTime, now)),
        )
        .toList();
  }

  int get _expectedEarningsToday {
    var best = 0;
    for (final job in _openJobs) {
      final total = (job.payInr * shiftDurationHours(job.duration)).round();
      if (total > best) best = total;
    }
    return best;
  }

  bool get _isOnline {
    final status = appState.profile?.availabilityStatus;
    return status == AvailabilityStatus.available ||
        status == AvailabilityStatus.availableNow;
  }

  @override
  Widget build(BuildContext context) {
    final earnNow = _earnNowJobs;
    final expectedToday = _expectedEarningsToday;
    final todayEarnings = todayEarningsInr(appState.myShifts);
    final online = _isOnline;
    final openMyShifts = _openMyShifts;
    final completedMyShifts = _completedMyShifts;
    final activeCandidates = appState.myShifts.where(
      (s) =>
          s.isActiveAssignment &&
          s.status != ShiftStatus.completed &&
          s.status != ShiftStatus.expired &&
          s.status != ShiftStatus.cancelled,
    );
    final activeShift =
        activeCandidates.isEmpty ? null : activeCandidates.first;
    final pendingRate = appState.myShifts
        .where((s) => s.needsShopRating)
        .toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(
          'Reliever',
          style: GoogleFonts.fraunces(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Profile',
            onPressed: () => context.push(AppRoutes.profile),
            icon: const Icon(Icons.person_outline),
          ),
          IconButton(
            tooltip: 'Log out',
            onPressed: () => confirmAndLogout(context),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            if (!online) ...[
              FadeSlideIn(
                child: _GoOnlinePrompt(
                  onTap: () => context.push(AppRoutes.editProfile),
                ),
              ),
              const SizedBox(height: 20),
            ],
            if (activeShift != null) ...[
              FadeSlideIn(child: ActiveShiftCard(shift: activeShift)),
              const SizedBox(height: 20),
            ],
            if (pendingRate.isNotEmpty) ...[
              FadeSlideIn(
                child: _PendingRateCard(shift: pendingRate.first),
              ),
              const SizedBox(height: 20),
            ],
            FadeSlideIn(
              child: _EarnNowHero(
                expectedEarningsInr: expectedToday,
              ),
            ),
            const SizedBox(height: 24),
            FadeSlideIn(
              delay: const Duration(milliseconds: 60),
              child: _NearbyJobs(
                jobs: earnNow,
                totalMatches: _openJobs.length,
                onJobTap: (job) => context.push(
                  AppRoutes.jobDetail.replaceFirst(':id', job.id),
                ),
                onSeeAll: () => context.push(AppRoutes.jobs),
              ),
            ),
            const SizedBox(height: 28),
            FadeSlideIn(
              delay: const Duration(milliseconds: 90),
              child: Text(
                'My shifts',
                style: GoogleFonts.fraunces(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 12),
            FadeSlideIn(
              delay: const Duration(milliseconds: 100),
              child: _ShiftsTabBar(
                selectedIndex: _shiftsTab,
                openCount: openMyShifts.length,
                completedCount: completedMyShifts.length,
                onChanged: (index) => setState(() => _shiftsTab = index),
              ),
            ),
            const SizedBox(height: 14),
            if (_shiftsTab == 0) ...[
              if (openMyShifts.isEmpty)
                const FadeSlideIn(
                  delay: Duration(milliseconds: 120),
                  child: _ShiftsEmptyState(
                    message:
                        'No open shifts yet. Accept a nearby job above — the shop will choose.',
                  ),
                )
              else
                ...openMyShifts.asMap().entries.map(
                      (entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: FadeSlideIn(
                          delay: Duration(milliseconds: 120 + entry.key * 40),
                          child: _MyShiftTile(
                            shift: entry.value,
                            onTap: () => context.push(
                              AppRoutes.jobDetail
                                  .replaceFirst(':id', entry.value.id),
                            ),
                          ),
                        ),
                      ),
                    ),
            ] else ...[
              if (completedMyShifts.isEmpty)
                const FadeSlideIn(
                  delay: Duration(milliseconds: 120),
                  child: _ShiftsEmptyState(
                    message: 'Completed shifts appear here after you finish.',
                  ),
                )
              else
                ...completedMyShifts.asMap().entries.map(
                      (entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: FadeSlideIn(
                          delay: Duration(milliseconds: 120 + entry.key * 40),
                          child: _MyShiftTile(
                            shift: entry.value,
                            onTap: () => context.push(
                              AppRoutes.jobDetail
                                  .replaceFirst(':id', entry.value.id),
                            ),
                          ),
                        ),
                      ),
                    ),
            ],
            const SizedBox(height: 28),
            FadeSlideIn(
              delay: const Duration(milliseconds: 140),
              child: InkWell(
                onTap: () => context.push(AppRoutes.profile),
                borderRadius: BorderRadius.circular(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Earned today',
                      style: GoogleFonts.dmSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      formatInr(todayEarnings),
                      style: GoogleFonts.fraunces(
                        fontSize: 36,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        height: 1.05,
                        letterSpacing: -1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShiftsTabBar extends StatelessWidget {
  const _ShiftsTabBar({
    required this.selectedIndex,
    required this.openCount,
    required this.completedCount,
    required this.onChanged,
  });

  final int selectedIndex;
  final int openCount;
  final int completedCount;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final tabs = [
      ('Open', openCount),
      ('Completed', completedCount),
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
              child: _ShiftsTab(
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

class _ShiftsTab extends StatelessWidget {
  const _ShiftsTab({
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
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppColors.textSecondary,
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

class _ShiftsEmptyState extends StatelessWidget {
  const _ShiftsEmptyState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
      ),
      child: Text(
        message,
        style: GoogleFonts.dmSans(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: AppColors.textSecondary,
          height: 1.4,
        ),
      ),
    );
  }
}

class _PendingRateCard extends StatefulWidget {
  const _PendingRateCard({required this.shift});

  final MyShift shift;

  @override
  State<_PendingRateCard> createState() => _PendingRateCardState();
}

class _PendingRateCardState extends State<_PendingRateCard> {
  bool _acting = false;

  Future<void> _rate() async {
    if (_acting) return;
    var stars = 5;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text('Rate this shop'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('How was ${widget.shift.businessName}?'),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final value = i + 1;
                  return IconButton(
                    onPressed: () => setLocal(() => stars = value),
                    icon: Icon(
                      value <= stars
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: const Color(0xFFFBBF24),
                    ),
                  );
                }),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Later'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _acting = true);
    try {
      await appState.rateBusiness(widget.shift.id, stars);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Thanks for rating')),
        );
      }
    } on ApiException catch (error) {
      if (mounted) showApiError(context, error);
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Rate your last shift',
            style: GoogleFonts.dmSans(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.accent,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${widget.shift.roleTitle} · ${widget.shift.businessName}',
            style: GoogleFonts.fraunces(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Completed — leave a quick rating when you can.',
            style: GoogleFonts.dmSans(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: _acting ? null : _rate,
              child: _acting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Rate shop'),
            ),
          ),
        ],
      ),
    );
  }
}

class _MyShiftTile extends StatelessWidget {
  const _MyShiftTile({required this.shift, required this.onTap});

  final MyShift shift;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final timeFmt = DateFormat.jm();
    final dateLabel = DateFormat('EEE, d MMM').format(shift.shiftDate);
    final hours = shiftDurationHours(shift.endTime.difference(shift.startTime));
    final totalInr = (shift.payInr * hours).round();
    final relation = shift.workerRelation.toUpperCase();
    final subtitle = relation == 'INTERESTED'
        ? 'Interest sent · waiting for shop'
        : '${timeFmt.format(shift.startTime)} – ${timeFmt.format(shift.endTime)}';

    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      shift.roleTitle,
                      style: GoogleFonts.dmSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${shift.businessName} · $dateLabel',
                      style: GoogleFonts.dmSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        ShiftStatusChip(status: shift.status),
                        if (relation == 'INTERESTED')
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.matchingSoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Interested',
                              style: GoogleFonts.dmSans(
                                color: AppColors.matching,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        if (shift.paymentStatus == 'RELEASED')
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.successSoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Paid',
                              style: GoogleFonts.dmSans(
                                color: AppColors.success,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatInr(totalInr),
                    style: GoogleFonts.fraunces(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryDark,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '₹${shift.payInr}/hr',
                    style: GoogleFonts.dmSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GoOnlinePrompt extends StatelessWidget {
  const _GoOnlinePrompt({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.matchingSoft,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              const Icon(Icons.wifi_off_rounded, color: AppColors.matching),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'You’re offline — tap to go available',
                  style: GoogleFonts.dmSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.matching,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.matching),
            ],
          ),
        ),
      ),
    );
  }
}

/// Same navy hero language as Business “Need a worker?”
class _EarnNowHero extends StatelessWidget {
  const _EarnNowHero({required this.expectedEarningsInr});

  final int expectedEarningsInr;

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
            'Earn Now',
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
            'Nearby shops looking for help.',
            style: GoogleFonts.dmSans(
              color: Colors.white.withValues(alpha: 0.94),
              height: 1.35,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (expectedEarningsInr > 0) ...[
            const SizedBox(height: 22),
            Text(
              'Could earn today',
              style: GoogleFonts.dmSans(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white.withValues(alpha: 0.8),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              formatInr(expectedEarningsInr),
              style: GoogleFonts.fraunces(
                fontSize: 40,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                height: 1.05,
                letterSpacing: -1,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NearbyJobs extends StatelessWidget {
  const _NearbyJobs({
    required this.jobs,
    required this.totalMatches,
    required this.onJobTap,
    required this.onSeeAll,
  });

  final List<JobCard> jobs;
  final int totalMatches;
  final ValueChanged<JobCard> onJobTap;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Matching you',
          style: GoogleFonts.fraunces(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 14),
        if (jobs.isEmpty)
          Text(
            'Stay available — offers appear here.',
            style: GoogleFonts.dmSans(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          )
        else ...[
          for (var i = 0; i < jobs.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _EarnNowRow(
              job: jobs[i],
              onTap: () => onJobTap(jobs[i]),
            ),
          ],
          if (totalMatches > jobs.length) ...[
            const SizedBox(height: 14),
            InkWell(
              onTap: onSeeAll,
              child: Text(
                'See all $totalMatches',
                style: GoogleFonts.dmSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.accent,
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _EarnNowRow extends StatefulWidget {
  const _EarnNowRow({required this.job, required this.onTap});

  final JobCard job;
  final VoidCallback onTap;

  @override
  State<_EarnNowRow> createState() => _EarnNowRowState();
}

class _EarnNowRowState extends State<_EarnNowRow> {
  bool _acting = false;

  Future<void> _accept() async {
    if (_acting) return;
    setState(() => _acting = true);
    try {
      if (widget.job.invited) {
        await appState.acceptInvite(widget.job.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Invite accepted — you are assigned to this shift.'),
            ),
          );
        }
      } else {
        await appState.expressInterest(widget.job.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Interest sent — shop will choose. Withdraw anytime until assigned.',
              ),
            ),
          );
        }
      }
    } on ApiException catch (error) {
      if (mounted) showApiError(context, error);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Something went wrong. Try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  Future<void> _decline() async {
    if (_acting) return;
    setState(() => _acting = true);
    try {
      await appState.declineJob(widget.job.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.job.invited ? 'Invite declined' : 'Offer declined',
            ),
          ),
        );
      }
    } on ApiException catch (error) {
      if (mounted) showApiError(context, error);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Something went wrong. Try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  Future<void> _toggleInterest() async {
    if (widget.job.interested) {
      await _decline();
    } else {
      await _accept();
    }
  }

  @override
  Widget build(BuildContext context) {
    final job = widget.job;
    final type = job.homeJob
        ? (job.homeServiceType?.label ?? 'Home')
        : _shortBusinessType(job.businessType);
    final distance = _formatDistance(job.distanceKm);
    final hours = shiftDurationHours(job.duration);
    final totalInr = (job.payInr * hours).round();
    final hoursLabel = formatShiftDuration(job.duration);
    final interested = job.interested;
    final invited = job.invited;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.accent,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: type,
                                style: GoogleFonts.dmSans(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              if (distance != null)
                                TextSpan(
                                  text: '  ($distance)',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '₹${job.payInr}/hr · $hoursLabel',
                          style: GoogleFonts.dmSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          formatMinutesToStart(job.startTime),
                          style: GoogleFonts.dmSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formatInr(totalInr),
                        style: GoogleFonts.fraunces(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDark,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'total',
                        style: GoogleFonts.dmSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (interested && !invited) ...[
                Text(
                  'Shop will choose. You can withdraw until assigned.',
                  style: GoogleFonts.dmSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: _acting ? null : _toggleInterest,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textSecondary,
                      side: BorderSide(
                        color:
                            AppColors.textSecondary.withValues(alpha: 0.45),
                      ),
                      minimumSize: const Size(double.infinity, 44),
                    ),
                    child: _acting
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Withdraw interest'),
                  ),
                ),
              ] else ...[
                if (invited) ...[
                  Text(
                    'Shop invited you for this shift.',
                    style: GoogleFonts.dmSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _acting ? null : _accept,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 44),
                    ),
                    child: _acting
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Accept'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: _acting ? null : _decline,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primaryDark,
                      backgroundColor: Colors.white,
                      side: const BorderSide(
                        color: AppColors.primary,
                        width: 1.5,
                      ),
                      minimumSize: const Size(double.infinity, 44),
                    ),
                    child: const Text('Decline'),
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

String _shortBusinessType(BusinessType? type) => switch (type) {
      null => 'Shop',
      BusinessType.grocery => 'Grocery',
      BusinessType.pharmacy => 'Pharmacy',
      BusinessType.bakery => 'Bakery',
      BusinessType.restaurant => 'Restaurant',
      BusinessType.salon => 'Salon',
      BusinessType.retail => 'Retail',
      BusinessType.warehouse => 'Warehouse',
    };

String? _formatDistance(double? km) {
  if (km == null) return null;
  if (km < 1) {
    final meters = (km * 1000).round();
    return '${meters}m';
  }
  final rounded = (km * 10).round() / 10;
  if (rounded == rounded.roundToDouble()) {
    return '${rounded.toInt()}km';
  }
  return '${rounded.toStringAsFixed(1)}km';
}
