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

class JobDetailScreen extends StatefulWidget {
  const JobDetailScreen({super.key, required this.shiftId});

  final String shiftId;

  @override
  State<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends State<JobDetailScreen> {
  JobDetail? _job;
  bool _loading = true;
  bool _acting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (appState.isBootstrapping) {
        await appState.bootstrap();
      }
      if (!appState.isAuthenticated || !appState.onboardingComplete) {
        if (!mounted) return;
        setState(() {
          _error = 'Please sign in to view this job';
          _loading = false;
        });
        return;
      }
      final job = await appState.loadJobDetail(widget.shiftId);
      if (!mounted) return;
      setState(() {
        _job = job;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 401 || error.statusCode == 403) {
        await appState.signOut();
        if (!mounted) return;
        context.go(AppRoutes.welcome);
        showApiError(context, error);
        return;
      }
      setState(() {
        _error = error.displayMessage;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load job';
        _loading = false;
      });
    }
  }

  Future<void> _toggleInterest() async {
    final job = _job;
    if (job == null || _acting) return;
    setState(() => _acting = true);
    try {
      final updated = job.interested
          ? await appState.withdrawInterest(job.id)
          : await appState.expressInterest(job.id);
      if (!mounted) return;
      setState(() => _job = updated);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            updated.interested
                ? 'Interest sent — the shop can assign you'
                : 'Interest withdrawn',
          ),
        ),
      );
    } on ApiException catch (error) {
      if (mounted) showApiError(context, error);
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  Future<void> _acceptInvite() async {
    final job = _job;
    if (job == null || _acting) return;
    setState(() => _acting = true);
    try {
      final updated = await appState.acceptInvite(job.id);
      if (!mounted) return;
      setState(() => _job = updated);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invite accepted — you are assigned')),
      );
    } on ApiException catch (error) {
      if (mounted) showApiError(context, error);
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  Future<void> _declineInvite() async {
    final job = _job;
    if (job == null || _acting) return;
    setState(() => _acting = true);
    try {
      await appState.declineInvite(job.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invite declined')),
      );
      context.go(AppRoutes.home);
    } on ApiException catch (error) {
      if (mounted) showApiError(context, error);
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final expired = _job != null &&
        isOpenShiftExpired(_job!.status, _job!.startTime);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Job details'),
        leading: IconButton(
          tooltip: 'Home',
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.home);
            }
          },
        ),
        actions: [
          IconButton(
            tooltip: 'Home',
            icon: const Icon(Icons.home_outlined),
            onPressed: () => context.go(AppRoutes.home),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _load,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : _buildBody(_job!, expired),
      bottomNavigationBar: _job == null ||
              expired ||
              _job!.status == ShiftStatus.assigned ||
              _job!.status == ShiftStatus.enRoute ||
              _job!.status == ShiftStatus.checkedIn ||
              _job!.status == ShiftStatus.completed
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_job!.invited) ...[
                      Text(
                        '${_job!.businessName} has invited you for this shift.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.dmSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 10),
                      FilledButton(
                        onPressed: _acting ? null : _acceptInvite,
                        child: _acting
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Accept'),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: _acting ? null : _declineInvite,
                        child: const Text('Decline'),
                      ),
                    ] else if (_job!.interested) ...[
                      Text(
                        'Shop will choose. You can withdraw until assigned.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.dmSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: _acting ? null : _toggleInterest,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textSecondary,
                          side: BorderSide(
                            color: AppColors.textSecondary.withValues(alpha: 0.45),
                          ),
                          minimumSize: const Size(double.infinity, 52),
                        ),
                        child: _acting
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('Withdraw interest'),
                      ),
                    ] else
                      FilledButton(
                        onPressed: _acting ? null : _toggleInterest,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                        ),
                        child: _acting
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Accept'),
                      ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildBody(JobDetail job, bool expired) {
    final dateFmt = DateFormat('EEEE, d MMM yyyy');
    final timeFmt = DateFormat('HH:mm');
    final distance = job.distanceKm == null
        ? 'Not available'
        : '${job.distanceKm!.toStringAsFixed(1)} km away';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                job.roleTitle,
                style: GoogleFonts.fraunces(
                  fontSize: 28,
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
        const SizedBox(height: 8),
        Text(
          '${job.businessName} · ${job.businessType?.label ?? 'Home'}',
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 15,
          ),
        ),
        if (expired) ...[
          const SizedBox(height: 12),
          Text(
            'This job’s start time has passed — it is no longer open.',
            style: TextStyle(
              color: AppColors.textSecondary.withValues(alpha: 0.95),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 20),
        _DetailRow(
          icon: Icons.currency_rupee,
          label: 'Pay',
          value: '₹${job.payInr} / hour',
        ),
        _DetailRow(
          icon: Icons.calendar_today_outlined,
          label: 'Date',
          value: dateFmt.format(job.shiftDate),
        ),
        _DetailRow(
          icon: Icons.schedule,
          label: 'Time',
          value:
              '${timeFmt.format(job.startTime)} – ${timeFmt.format(job.endTime)} '
              '(${formatShiftDuration(job.duration)})',
        ),
        _DetailRow(
          icon: Icons.place_outlined,
          label: 'Distance',
          value: distance,
        ),
        _DetailRow(
          icon: Icons.location_on_outlined,
          label: 'Location',
          value: [
            if (job.addressLine.isNotEmpty) job.addressLine,
            if (job.locality.isNotEmpty) job.locality,
          ].join(', '),
        ),
        _DetailRow(
          icon: Icons.people_outline,
          label: 'Gender preference',
          value: job.genderPreference.label,
        ),
        _DetailRow(
          icon: Icons.handyman_outlined,
          label: 'Skills required',
          value: job.skillsRequired.isEmpty ? '—' : job.skillsRequired,
        ),
        const SizedBox(height: 12),
        ShiftStatusChip(status: job.status, expired: expired),
        if (job.interested && !expired) ...[
          const SizedBox(height: 12),
          Text(
            'Interest sent — shop will choose. You can withdraw until assigned.',
            style: GoogleFonts.dmSans(
              color: AppColors.success,
              fontWeight: FontWeight.w600,
              fontSize: 14,
              height: 1.35,
            ),
          ),
        ],
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value.isEmpty ? '—' : value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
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
