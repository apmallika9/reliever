import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../app_state.dart';
import '../../core/formatting/shift_duration.dart';
import '../../core/network/api_error_handler.dart';
import '../../core/network/api_exception.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/fade_slide_in.dart';
import '../auth/logout.dart';
import 'job_filters_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    appState.addListener(_onStateChanged);
    _ticker = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && appState.onboardingComplete) {
        appState.refreshJobs();
        if (appState.profile == null) appState.loadProfile();
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    appState.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  bool get _hasActiveFilters {
    final f = appState.filters;
    return f.category != null ||
        f.maxDistanceKm != null ||
        f.minPay != null ||
        f.urgentOnly;
  }

  Future<void> _openFilters() async {
    final result = await showJobFiltersSheet(
      context,
      initial: appState.filters,
    );
    if (result == null || !mounted) return;
    try {
      await appState.setFilters(result);
    } on ApiException catch (error) {
      if (mounted) showApiError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final openJobs = appState.jobs
        .where((j) => !isOpenShiftExpired(j.status, j.startTime, now))
        .toList();
    final expiredJobs = appState.jobs
        .where((j) => isOpenShiftExpired(j.status, j.startTime, now))
        .toList();
    final name = appState.profile?.fullName.split(' ').first ?? 'there';
    final isEmpty = openJobs.isEmpty && expiredJobs.isEmpty;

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
            Text(
              'Hi $name — jobs near you',
              style: GoogleFonts.dmSans(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Filters',
            onPressed: _openFilters,
            icon: Badge(
              isLabelVisible: _hasActiveFilters,
              smallSize: 8,
              backgroundColor: AppColors.accent,
              child: const Icon(Icons.tune),
            ),
          ),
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
        color: AppColors.accent,
        onRefresh: () => appState.refreshJobs(),
        child: appState.isLoading && isEmpty
            ? ListView(
                children: const [
                  SizedBox(height: 120),
                  Center(child: CircularProgressIndicator()),
                ],
              )
            : isEmpty
                ? ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      const SizedBox(height: 48),
                      Icon(
                        Icons.work_outline,
                        size: 56,
                        color: AppColors.primary.withValues(alpha: 0.35),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _hasActiveFilters
                            ? 'No jobs match your filters'
                            : 'No open jobs nearby yet',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.fraunces(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _hasActiveFilters
                            ? 'Try widening distance or clearing filters.'
                            : 'When shops post shifts in your categories, they will show up here.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                      if (_hasActiveFilters) ...[
                        const SizedBox(height: 20),
                        Center(
                          child: OutlinedButton(
                            onPressed: () =>
                                appState.setFilters(const JobFilters()),
                            child: const Text('Clear filters'),
                          ),
                        ),
                      ],
                    ],
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      if (openJobs.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12, left: 4),
                          child: Text(
                            '${openJobs.length} open ${openJobs.length == 1 ? 'job' : 'jobs'}',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        ...openJobs.asMap().entries.map((entry) {
                          final job = entry.value;
                          return FadeSlideIn(
                            delay: Duration(
                              milliseconds: 40 * entry.key.clamp(0, 8),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: JobListCard(
                                job: job,
                                onTap: () => context.push(
                                  AppRoutes.jobDetail
                                      .replaceFirst(':id', job.id),
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                      if (expiredJobs.isNotEmpty) ...[
                        const Padding(
                          padding: EdgeInsets.fromLTRB(4, 8, 4, 12),
                          child: SectionHeader(title: 'Expired'),
                        ),
                        ...expiredJobs.asMap().entries.map((entry) {
                          final job = entry.value;
                          return FadeSlideIn(
                            delay: Duration(
                              milliseconds: 40 * entry.key.clamp(0, 8),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: JobListCard(
                                job: job,
                                expired: true,
                                onTap: () => context.push(
                                  AppRoutes.jobDetail
                                      .replaceFirst(':id', job.id),
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ],
                  ),
      ),
    );
  }
}

class JobListCard extends StatelessWidget {
  const JobListCard({
    super.key,
    required this.job,
    this.onTap,
    this.expired = false,
  });

  final JobCard job;
  final VoidCallback? onTap;
  final bool expired;

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('EEE d MMM');
    final timeFmt = DateFormat('HH:mm');
    final distance = job.distanceKm == null
        ? 'Distance n/a'
        : '${job.distanceKm!.toStringAsFixed(1)} km';
    final railColor = expired
        ? AppColors.textSecondary
        : job.urgent
            ? AppColors.urgent
            : AppColors.statusRail(job.status);

    return Material(
      color: Colors.white.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: expired
                  ? Colors.black.withValues(alpha: 0.06)
                  : job.urgent
                      ? AppColors.urgent.withValues(alpha: 0.45)
                      : Colors.black.withValues(alpha: 0.06),
              width: !expired && job.urgent ? 1.5 : 1,
            ),
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 5,
                  decoration: BoxDecoration(
                    color: railColor,
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(15),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                job.roleTitle,
                                style: GoogleFonts.dmSans(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            if (expired)
                              const ShiftStatusChip(
                                status: ShiftStatus.matching,
                                expired: true,
                              )
                            else if (job.urgent)
                              const UrgentBadge(),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${job.shopType.label} · ${job.shopName}',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 12,
                          runSpacing: 6,
                          children: [
                            _Meta(
                              icon: Icons.currency_rupee,
                              label: '₹${job.payInr}/hr',
                              emphasize: true,
                            ),
                            _Meta(
                              icon: Icons.schedule,
                              label:
                                  '${timeFmt.format(job.startTime)}–${timeFmt.format(job.endTime)}',
                            ),
                            _Meta(
                              icon: Icons.timelapse,
                              label: formatShiftDuration(job.duration),
                            ),
                            _Meta(
                              icon: Icons.place_outlined,
                              label: distance,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${dateFmt.format(job.shiftDate)} · ${job.locality}',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        if (job.interested && !expired) ...[
                          const SizedBox(height: 8),
                          Text(
                            'You expressed interest',
                            style: TextStyle(
                              color: AppColors.accent.withValues(alpha: 0.95),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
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
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({
    required this.icon,
    required this.label,
    this.emphasize = false,
  });

  final IconData icon;
  final String label;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 14,
          color: emphasize ? AppColors.accent : AppColors.textSecondary,
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: emphasize ? FontWeight.w700 : FontWeight.w500,
            color: emphasize ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
