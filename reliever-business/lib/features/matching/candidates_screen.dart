import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app_state.dart';
import '../../core/network/api_error_handler.dart';
import '../../core/network/api_exception.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';
import '../../widgets/worker_badges.dart';
import '../../widgets/worker_details_sheet.dart';

ButtonStyle get _assignButtonStyle => FilledButton.styleFrom(
      minimumSize: const Size(0, 48),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );

class CandidatesScreen extends StatefulWidget {
  const CandidatesScreen({super.key, required this.shiftId});

  final String shiftId;

  @override
  State<CandidatesScreen> createState() => _CandidatesScreenState();
}

class _CandidatesScreenState extends State<CandidatesScreen> {
  List<WorkerCandidate> _candidates = [];
  bool _loading = true;
  String? _error;
  Shift? _shift;

  @override
  void initState() {
    super.initState();
    appState.addListener(_onStateChanged);
    _load();
  }

  @override
  void dispose() {
    appState.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() {
    _shift = appState.shiftById(widget.shiftId);
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      _shift = appState.shiftById(widget.shiftId);
      _candidates = await appState.loadCandidates(widget.shiftId);
    } on ApiException catch (error) {
      _error = error.displayMessage;
    } catch (_) {
      _error = 'Failed to load candidates';
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _openDetails(WorkerCandidate worker) {
    return showWorkerDetailsSheet(
      context: context,
      worker: WorkerDetailsView.fromCandidate(worker),
      actionLabel: 'Assign',
      onAction: () => _assign(worker),
    );
  }

  Future<void> _assign(WorkerCandidate worker) async {
    final shift = _shift ?? appState.shiftById(widget.shiftId);
    if (shift == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Assign ${worker.name}?'),
        content: Text(
          '${worker.rating} ★ · ${worker.completedShifts} completed shifts · '
          '${worker.distanceKm.toStringAsFixed(1)} km away',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: _assignButtonStyle,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await appState.assignWorker(shift.id, worker);
      if (!mounted) return;
      context.go('/shifts/${shift.id}');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${worker.name} assigned to shift')),
      );
    } on ApiException catch (error) {
      if (mounted) showApiError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shift = _shift ?? appState.shiftById(widget.shiftId);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nearby workers'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go(AppRoutes.home),
        ),
      ),
      body: SafeArea(
        child: _loading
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
                : LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minWidth: constraints.maxWidth,
                            maxWidth: constraints.maxWidth,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (shift != null)
                                Text(
                                  shift.isUrgent
                                      ? 'Urgent shift · ${shift.role}'
                                      : shift.role,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              const SizedBox(height: 8),
                              const Text(
                                'Workers nearby who accepted your request. '
                                'Check Reliability Score before you assign — '
                                'not first-come-first-served.',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 20),
                              if (_candidates.isEmpty)
                                const Card(
                                  child: Padding(
                                    padding: EdgeInsets.all(20),
                                    child: Text(
                                      'No workers nearby yet. '
                                      'We will notify you when someone responds.',
                                    ),
                                  ),
                                )
                              else
                                ..._candidates.map(
                                  (candidate) => Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: _CandidateTile(
                                      candidate: candidate,
                                      onOpenDetails: () =>
                                          _openDetails(candidate),
                                      onAssign: () => _assign(candidate),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}

class _CandidateTile extends StatelessWidget {
  const _CandidateTile({
    required this.candidate,
    required this.onOpenDetails,
    required this.onAssign,
  });

  final WorkerCandidate candidate;
  final VoidCallback onOpenDetails;
  final VoidCallback onAssign;

  @override
  Widget build(BuildContext context) {
    final initial = candidate.name.isNotEmpty ? candidate.name[0] : '?';
    final score = candidate.reliabilityScore;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpenDetails,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 6,
                          children: [
                            Text(
                              candidate.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                              ),
                            ),
                            if (candidate.isVerified)
                              const Icon(
                                Icons.verified,
                                size: 16,
                                color: AppColors.primary,
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${candidate.rating.toStringAsFixed(1)} ★ · '
                          '${candidate.completedShifts} shifts · '
                          '${candidate.distanceKm.toStringAsFixed(1)} km',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                        if (candidate.badges.isNotEmpty ||
                            candidate.completedShifts > 0) ...[
                          const SizedBox(height: 8),
                          WorkerBadgeChips(
                            compact: true,
                            badges: candidate.badges.isNotEmpty
                                ? badgesFromCodes(candidate.badges)
                                : computeWorkerBadges(
                                    ratingAvg: candidate.rating,
                                    completedShifts: candidate.completedShifts,
                                    verified: candidate.isVerified,
                                  ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    color: AppColors.textSecondary.withValues(alpha: 0.7),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _ReliabilityBadge(score: score),
              const SizedBox(height: 14),
              FilledButton(
                style: _assignButtonStyle,
                onPressed: onAssign,
                child: const Text('Assign'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReliabilityBadge extends StatelessWidget {
  const _ReliabilityBadge({required this.score});

  final int score;

  Color get _tone {
    if (score >= 90) return AppColors.success;
    if (score >= 75) return AppColors.primary;
    if (score >= 60) return AppColors.matching;
    return AppColors.urgent;
  }

  String get _label {
    if (score >= 90) return 'Excellent';
    if (score >= 75) return 'Strong';
    if (score >= 60) return 'Fair';
    return 'Building';
  }

  @override
  Widget build(BuildContext context) {
    final tone = _tone;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tone.withValues(alpha: 0.28)),
      ),
      child: Row(
        children: [
          Icon(Icons.verified_user_outlined, color: tone, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Reliability Score',
                  style: GoogleFonts.dmSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$score% · $_label',
                  style: GoogleFonts.fraunces(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: tone,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
          Text(
            'On-time · Completion · Ratings',
            textAlign: TextAlign.right,
            style: GoogleFonts.dmSans(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}
