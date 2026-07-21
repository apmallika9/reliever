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

  @override
  void initState() {
    super.initState();
    appState.addListener(_onStateChanged);
    _countdownTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    appState.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() => setState(() {});

  bool _isOpen(Shift shift) =>
      shift.status == ShiftStatus.matching ||
      shift.status == ShiftStatus.posted;

  Future<void> _completeShift(Shift shift) async {
    try {
      await appState.completeShift(shift.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Shift marked completed')),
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
      context.go(AppRoutes.home);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Shift deleted')),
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
        body: const Center(child: Text('Shift not found')),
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
                      '${shift.interestedWorkerCount} workers are interested',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Review profiles and choose who to assign.',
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
          _DetailRow(label: 'Shop', value: shift.shop.name),
          _DetailRow(label: 'Date', value: dateLabel),
          _DetailRow(label: 'Time', value: timeLabel),
          _DetailRow(
            label: 'Duration',
            value: formatShiftDuration(shift.duration),
          ),
          _DetailRow(label: 'Pay', value: '₹${shift.payInr}/hr'),
          _DetailRow(label: 'Skills', value: shift.skills),
          _DetailRow(label: 'Gender', value: shift.genderPreference.label),
          if (shift.assignedWorkerName != null) ...[
            const SizedBox(height: 16),
            _DetailRow(label: 'Assigned worker', value: shift.assignedWorkerName!),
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
          if (shift.status == ShiftStatus.assigned) ...[
            const SizedBox(height: 24),
            OutlinedButton(
              onPressed: appState.isLoading ? null : () => _completeShift(shift),
              child: const Text('Mark shift completed'),
            ),
          ],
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
