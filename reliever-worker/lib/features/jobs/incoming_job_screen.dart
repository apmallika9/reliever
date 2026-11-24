import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app_state.dart';
import '../../core/formatting/shift_duration.dart';
import '../../core/network/api_error_handler.dart';
import '../../core/network/api_exception.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';
import '../../widgets/fade_slide_in.dart';

/// High-urgency accept screen for a newly matched nearby job.
class IncomingJobScreen extends StatefulWidget {
  const IncomingJobScreen({
    super.key,
    required this.shiftId,
    this.acceptWindow = const Duration(seconds: 15),
  });

  final String shiftId;
  final Duration acceptWindow;

  @override
  State<IncomingJobScreen> createState() => _IncomingJobScreenState();
}

class _IncomingJobScreenState extends State<IncomingJobScreen>
    with TickerProviderStateMixin {
  JobDetail? _job;
  bool _loading = true;
  bool _acting = false;
  bool _expired = false;
  String? _error;
  late int _secondsLeft;
  Timer? _countdown;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _secondsLeft = widget.acceptWindow.inSeconds;
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _load();
  }

  @override
  void dispose() {
    _countdown?.cancel();
    _pulse.dispose();
    super.dispose();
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
      if (job.interested || job.status == ShiftStatus.assigned) {
        context.go('/jobs/${job.id}');
        return;
      }
      setState(() {
        _job = job;
        _loading = false;
      });
      HapticFeedback.heavyImpact();
      _startCountdown();
    } on ApiException catch (error) {
      if (!mounted) return;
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

  void _startCountdown() {
    _countdown?.cancel();
    _countdown = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        timer.cancel();
        setState(() {
          _secondsLeft = 0;
          _expired = true;
        });
        HapticFeedback.mediumImpact();
        return;
      }
      setState(() => _secondsLeft -= 1);
      if (_secondsLeft <= 5) {
        HapticFeedback.selectionClick();
      }
    });
  }

  Future<void> _accept() async {
    final job = _job;
    if (job == null || _acting || _expired) return;
    setState(() => _acting = true);
    _countdown?.cancel();
    try {
      final updated = job.invited
          ? await appState.acceptInvite(job.id)
          : await appState.expressInterest(job.id);
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            job.invited
                ? 'Invite accepted — you are assigned to this shift.'
                : 'Interest sent — shop will choose. Withdraw anytime until assigned.',
          ),
        ),
      );
      context.go('/jobs/${updated.id}');
    } on ApiException catch (error) {
      if (mounted) {
        showApiError(context, error);
        setState(() => _acting = false);
        if (!_expired) _startCountdown();
      }
    } catch (_) {
      if (mounted) setState(() => _acting = false);
    }
  }

  Future<void> _dismiss() async {
    final job = _job;
    _countdown?.cancel();
    if (job != null && job.invited) {
      try {
        await appState.declineInvite(job.id);
      } catch (_) {
        // Still leave the screen.
      }
    }
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  String _formatDistance(double? km) {
    if (km == null) return '—';
    if (km < 1) return '${(km * 1000).round()}m';
    return '${km.toStringAsFixed(1)} km';
  }

  String _startsInLabel(DateTime start) {
    final remaining = start.difference(DateTime.now());
    if (remaining.inMinutes <= 0) return 'Now';
    if (remaining.inMinutes < 60) return '${remaining.inMinutes} mins';
    return formatShiftDuration(remaining);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF7F1D1D),
              Color(0xFFB91C1C),
              Color(0xFF0A4D8C),
              Color(0xFF073A6B),
            ],
            stops: [0.0, 0.28, 0.72, 1.0],
          ),
        ),
        child: SafeArea(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                )
              : _error != null
                  ? _ErrorBody(message: _error!, onClose: _dismiss)
                  : _buildContent(),
        ),
      ),
    );
  }

  Widget _buildContent() {
    final job = _job!;
    final duration = formatShiftDuration(job.duration);

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.topRight,
            child: IconButton(
              onPressed: _dismiss,
              icon: const Icon(Icons.close, color: Colors.white70),
            ),
          ),
          const Spacer(flex: 1),
          FadeSlideIn(
            child: ScaleTransition(
              scale: Tween(begin: 0.96, end: 1.04).animate(
                CurvedAnimation(parent: _pulse, curve: Curves.easeInOut),
              ),
              child: SoftPulse(
                child: Text(
                  '🚨 NEW JOB',
                  style: GoogleFonts.fraunces(
                    fontSize: 36,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: -0.5,
                    height: 1.05,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 28),
          FadeSlideIn(
            delay: const Duration(milliseconds: 80),
            child: Text(
              (job.businessType?.label ?? 'Home').replaceAll(' Store', ''),
              style: GoogleFonts.dmSans(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: Colors.white.withValues(alpha: 0.95),
              ),
            ),
          ),
          const SizedBox(height: 8),
          FadeSlideIn(
            delay: const Duration(milliseconds: 120),
            child: Text(
              _formatDistance(job.distanceKm),
              style: GoogleFonts.fraunces(
                fontSize: 42,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                height: 1.05,
              ),
            ),
          ),
          const SizedBox(height: 8),
          FadeSlideIn(
            delay: const Duration(milliseconds: 160),
            child: Text(
              '₹${job.payInr}/hr',
              style: GoogleFonts.fraunces(
                fontSize: 42,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                height: 1.05,
              ),
            ),
          ),
          const SizedBox(height: 32),
          FadeSlideIn(
            delay: const Duration(milliseconds: 200),
            child: Row(
              children: [
                Expanded(
                  child: _Metric(
                    label: 'Duration',
                    value: duration,
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: _Metric(
                    label: 'Starts in',
                    value: _startsInLabel(job.startTime),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(flex: 2),
          FadeSlideIn(
            delay: const Duration(milliseconds: 240),
            child: Text(
              _expired ? 'Time’s up' : 'Accept?',
              style: GoogleFonts.fraunces(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 16),
          FadeSlideIn(
            delay: const Duration(milliseconds: 280),
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _expired || _acting ? null : _accept,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF7F1D1D),
                      disabledBackgroundColor: Colors.white24,
                      disabledForegroundColor: Colors.white54,
                      minimumSize: const Size(double.infinity, 56),
                      textStyle: GoogleFonts.dmSans(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                      ),
                    ),
                    child: _acting
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          )
                        : Text(_expired ? 'MISSED' : 'Accept'),
                  ),
                ),
                if (!_expired) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: _acting ? null : _dismiss,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        disabledForegroundColor: Colors.white54,
                        side: const BorderSide(color: Colors.white70, width: 1.5),
                        minimumSize: const Size(double.infinity, 52),
                        textStyle: GoogleFonts.dmSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: const Text('Decline'),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          FadeSlideIn(
            delay: const Duration(milliseconds: 320),
            child: Center(
              child: Text(
                _expired
                    ? 'Offer expired'
                    : '$_secondsLeft seconds remaining...',
                style: GoogleFonts.dmSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: _secondsLeft <= 5 && !_expired
                      ? const Color(0xFFFECACA)
                      : Colors.white.withValues(alpha: 0.85),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.dmSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.white.withValues(alpha: 0.72),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: GoogleFonts.fraunces(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            height: 1.1,
          ),
        ),
      ],
    );
  }
}

class _ErrorBody extends StatelessWidget {
  const _ErrorBody({required this.message, required this.onClose});

  final String message;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: GoogleFonts.dmSans(color: Colors.white, fontSize: 16),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: onClose,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primaryDark,
              ),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }
}
