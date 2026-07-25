import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app_state.dart';
import '../../core/formatting/shift_duration.dart';
import '../../core/network/api_error_handler.dart';
import '../../core/network/api_exception.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';
import '../../widgets/common_widgets.dart';

class ShiftDetailScreen extends StatefulWidget {
  const ShiftDetailScreen({super.key, required this.shiftId});

  final String shiftId;

  @override
  State<ShiftDetailScreen> createState() => _ShiftDetailScreenState();
}

class _ShiftDetailScreenState extends State<ShiftDetailScreen> {
  Timer? _countdownTimer;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    appState.addListener(_onStateChanged);
    _countdownTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      unawaited(appState.refreshShifts());
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _pollTimer?.cancel();
    appState.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() => setState(() {});

  bool _isOpen(Shift shift) =>
      shift.status == ShiftStatus.matching ||
      shift.status == ShiftStatus.posted;

  Future<void> _rateWorker(Shift shift) async {
    var stars = 5;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text('Rate worker'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(shift.assignedWorkerName ?? 'Worker'),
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
    try {
      await appState.rateWorker(shift.id, stars);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Thanks for rating')),
        );
      }
    } on ApiException catch (error) {
      if (mounted) showApiError(context, error);
    }
  }

  Future<void> _deleteShift(Shift shift) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel request?'),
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
      context.go(AppRoutes.home);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Request cancelled')),
      );
    } on ApiException catch (error) {
      if (mounted) showApiError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shift = appState.shiftById(widget.shiftId);
    if (shift == null) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => context.go(AppRoutes.home),
          ),
        ),
        body: const Center(child: Text('Request not found')),
      );
    }

    final dateLabel = DateFormat('EEE, d MMM yyyy').format(shift.date);
    final timeLabel =
        '${DateFormat.Hm().format(shift.startTime)} – ${DateFormat.Hm().format(shift.endTime)}';
    final canManage = _isOpen(shift);

    return Scaffold(
      appBar: AppBar(
        title: Text(shift.role),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go(AppRoutes.home),
        ),
        actions: [
          if (canManage) ...[
            IconButton(
              tooltip: 'Edit',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => context.push('/shifts/${shift.id}/edit'),
            ),
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _deleteShift(shift),
            ),
          ],
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (shift.status == ShiftStatus.matching && shift.interestedWorkerCount > 0)
            Card(
              color: AppColors.accent.withValues(alpha: 0.1),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${shift.interestedWorkerCount} nearby workers interested',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Review profiles and choose who arrives in ~30 minutes.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () =>
                            context.push('/shifts/${shift.id}/candidates'),
                        child: Text(
                          'Review ${shift.interestedWorkerCount} candidates',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (shift.status == ShiftStatus.matching && shift.interestedWorkerCount > 0)
            const SizedBox(height: 20),
          Row(
            children: [
              ShiftStatusChip(status: shift.status),
              if (shift.isUrgent) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.urgent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'URGENT',
                    style: TextStyle(
                      color: AppColors.urgent,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (shift.status == ShiftStatus.matching) ...[
            const SizedBox(height: 8),
            Text(
              formatRemainingToMatch(shift.startTime),
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.accent,
              ),
            ),
          ],
          const SizedBox(height: 20),
          _DetailRow(label: 'Business', value: shift.business.name),
          _DetailRow(label: 'Date', value: dateLabel),
          _DetailRow(label: 'Time', value: timeLabel),
          _DetailRow(
            label: 'Duration',
            value: formatShiftDuration(shift.duration),
          ),
          _DetailRow(label: 'Pay', value: '₹${shift.payInr}/hr'),
          _DetailRow(
            label: 'Experience required',
            value: ExperienceRequired.fromStored(shift.skills).label,
          ),
          _DetailRow(label: 'Gender', value: shift.genderPreference.label),
          if (shift.assignedWorkerName != null) ...[
            const SizedBox(height: 16),
            _DetailRow(label: 'Assigned worker', value: shift.assignedWorkerName!),
          ],
          if (shift.status == ShiftStatus.assigned ||
              shift.status == ShiftStatus.enRoute) ...[
            const SizedBox(height: 24),
            _OtpPanel(
              title: 'START OTP',
              subtitle: 'Tell the worker this code when they arrive',
              otp: shift.startOtp,
            ),
          ],
          if (shift.status == ShiftStatus.checkedIn) ...[
            const SizedBox(height: 24),
            _OtpPanel(
              title: 'END OTP',
              subtitle: 'Tell the worker this code when the shift ends',
              otp: shift.endOtp,
            ),
          ],
          if (shift.status == ShiftStatus.completed) ...[
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.successSoft,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                shift.paymentStatus == 'RELEASED'
                    ? 'Payment Released'
                    : 'Completed',
                style: const TextStyle(
                  color: AppColors.success,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
            ),
            if (shift.workerRatingStars == null) ...[
              const SizedBox(height: 16),
              FilledButton(
                onPressed: appState.isLoading ? null : () => _rateWorker(shift),
                child: const Text('Rate worker'),
              ),
            ] else
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  'You rated ${shift.workerRatingStars} ★',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ),
          ],
          if (canManage) ...[
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => context.push('/shifts/${shift.id}/edit'),
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _deleteShift(shift),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Delete'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.urgent,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _OtpPanel extends StatelessWidget {
  const _OtpPanel({
    required this.title,
    required this.subtitle,
    required this.otp,
  });

  final String title;
  final String subtitle;
  final String? otp;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, Color(0xFF0E5FA8), AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white70,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            otp ?? '——————',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 40,
              fontWeight: FontWeight.w800,
              letterSpacing: 8,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontWeight: FontWeight.w500,
              height: 1.35,
            ),
          ),
        ],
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
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
