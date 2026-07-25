import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app_state.dart';
import '../../core/network/api_exception.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';
import '../../widgets/fade_slide_in.dart';

class SearchProgressScreen extends StatefulWidget {
  const SearchProgressScreen({super.key, required this.shiftId});

  final String shiftId;

  @override
  State<SearchProgressScreen> createState() => _SearchProgressScreenState();
}

class _SearchProgressScreenState extends State<SearchProgressScreen> {
  SearchProgress? _progress;
  bool _loading = true;
  String? _error;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    appState.addListener(_onStateChanged);
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) => _load(silent: true));
    _load();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    appState.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() {
    if (!mounted) return;
    final shift = appState.shiftById(widget.shiftId);
    if (shift != null && _progress != null) {
      setState(() {
        _progress = SearchProgress(
          shiftId: _progress!.shiftId,
          roleTitle: shift.role,
          status: shift.status,
          isUrgent: shift.isUrgent,
          workersNotified: _progress!.workersNotified,
          workersViewed: _progress!.workersViewed,
          workersAccepted: shift.interestedWorkerCount,
          searching: _isSearching(shift.status),
        );
      });
    }
  }

  bool _isSearching(ShiftStatus status) {
    return status == ShiftStatus.posted || status == ShiftStatus.matching;
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      await appState.refreshShifts();
      final progress = await appState.loadSearchProgress(widget.shiftId);
      if (!mounted) return;
      setState(() {
        _progress = progress;
        _error = null;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      if (!silent) setState(() => _error = error.displayMessage);
    } catch (_) {
      if (!mounted || silent) return;
      setState(() => _error = 'Could not load search progress');
    } finally {
      if (mounted && !silent) setState(() => _loading = false);
    }
  }

  void _assignWorker() {
    context.push('/shifts/${widget.shiftId}/candidates');
  }

  @override
  Widget build(BuildContext context) {
    final progress = _progress;
    final searching = progress?.searching ?? true;
    final canAssign = (progress?.workersAccepted ?? 0) > 0;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(progress?.roleTitle ?? 'Searching…'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go(AppRoutes.home),
        ),
      ),
      body: _loading && progress == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null && progress == null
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
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                    children: [
                      FadeSlideIn(
                        child: _SearchingHero(
                          searching: searching,
                          isUrgent: progress?.isUrgent ?? false,
                        ),
                      ),
                      const SizedBox(height: 24),
                      if (progress != null) ...[
                        FadeSlideIn(
                          delay: const Duration(milliseconds: 80),
                          child: _ProgressStatCard(
                            icon: Icons.notifications_active_outlined,
                            iconColor: AppColors.emergencyOrange,
                            label: 'workers notified',
                            value: progress.workersNotified,
                          ),
                        ),
                        const SizedBox(height: 12),
                        FadeSlideIn(
                          delay: const Duration(milliseconds: 120),
                          child: _ProgressStatCard(
                            icon: Icons.visibility_outlined,
                            iconColor: AppColors.primary,
                            label: 'viewed',
                            value: progress.workersViewed,
                          ),
                        ),
                        const SizedBox(height: 12),
                        FadeSlideIn(
                          delay: const Duration(milliseconds: 160),
                          child: _ProgressStatCard(
                            icon: Icons.check_circle_outline,
                            iconColor: AppColors.success,
                            label: 'accepted',
                            value: progress.workersAccepted,
                            highlight: progress.workersAccepted > 0,
                          ),
                        ),
                      ],
                      const SizedBox(height: 28),
                      FadeSlideIn(
                        delay: const Duration(milliseconds: 200),
                        child: FilledButton(
                          onPressed: canAssign ? _assignWorker : null,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(double.infinity, 56),
                            backgroundColor: canAssign
                                ? AppColors.success
                                : AppColors.textSecondary.withValues(alpha: 0.3),
                          ),
                          child: Text(
                            canAssign
                                ? 'Assign Worker'
                                : 'Waiting for workers to accept…',
                          ),
                        ),
                      ),
                      if (!canAssign && searching) ...[
                        const SizedBox(height: 16),
                        Text(
                          'Nearby workers are being alerted now. '
                          'This usually takes a few minutes.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.dmSans(
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
    );
  }
}

class _SearchingHero extends StatelessWidget {
  const _SearchingHero({
    required this.searching,
    required this.isUrgent,
  });

  final bool searching;
  final bool isUrgent;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: isUrgent
            ? const LinearGradient(
                colors: [AppColors.emergencyOrangeSoft, Colors.white],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: isUrgent ? null : AppColors.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: searching
              ? AppColors.success.withValues(alpha: 0.35)
              : Colors.black.withValues(alpha: 0.06),
          width: searching ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          if (searching)
            SizedBox(
              width: 56,
              height: 56,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: isUrgent ? AppColors.emergencyOrange : AppColors.success,
              ),
            )
          else
            const Icon(
              Icons.check_circle_rounded,
              size: 56,
              color: AppColors.success,
            ),
          const SizedBox(height: 20),
          Text(
            searching ? 'Searching…' : 'Search complete',
            style: GoogleFonts.fraunces(
              fontSize: 32,
              fontWeight: FontWeight.w700,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            searching
                ? 'Searching nearby workers…'
                : 'Review workers who accepted your request.',
            textAlign: TextAlign.center,
            style: GoogleFonts.dmSans(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );

    if (searching) {
      return SoftPulse(child: content);
    }
    return content;
  }
}

class _ProgressStatCard extends StatelessWidget {
  const _ProgressStatCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final int value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: highlight
            ? AppColors.successSoft.withValues(alpha: 0.5)
            : AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: highlight
              ? AppColors.success.withValues(alpha: 0.35)
              : Colors.black.withValues(alpha: 0.06),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 16),
          Text(
            '$value',
            style: GoogleFonts.fraunces(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: highlight ? AppColors.success : AppColors.textPrimary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.dmSans(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
