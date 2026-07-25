import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app_state.dart';
import '../../core/network/api_error_handler.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';

class ActiveShiftCard extends StatefulWidget {
  const ActiveShiftCard({super.key, required this.shift});

  final MyShift shift;

  @override
  State<ActiveShiftCard> createState() => _ActiveShiftCardState();
}

class _ActiveShiftCardState extends State<ActiveShiftCard> {
  bool _acting = false;

  Future<void> _run(Future<void> Function() action) async {
    if (_acting) return;
    setState(() => _acting = true);
    try {
      await action();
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

  Future<void> _onPrimary() async {
    final shift = widget.shift;
    if (shift.status == ShiftStatus.assigned) {
      await _run(() async {
        await appState.markEnRoute(shift.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('You’re on the way — ask the shop for START OTP'),
            ),
          );
        }
      });
      return;
    }
    if (shift.status == ShiftStatus.enRoute) {
      final otp = await _askOtp(
        title: 'Enter START OTP',
        subtitle: 'Ask the shop for the 6-digit start code',
      );
      if (otp == null) return;
      await _run(() async {
        await appState.verifyStartOtp(shift.id, otp);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Checked in — shift in progress')),
          );
        }
      });
      return;
    }
    if (shift.status == ShiftStatus.checkedIn) {
      final otp = await _askOtp(
        title: 'Enter END OTP',
        subtitle: 'Ask the shop for the 6-digit end code',
      );
      if (otp == null) return;
      await _run(() async {
        await appState.verifyEndOtp(shift.id, otp);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Shift complete — payment released')),
          );
          await _askRateShop(shift.id);
        }
      });
      return;
    }
    if (shift.status == ShiftStatus.completed) {
      await _askRateShop(shift.id);
    }
  }

  Future<String?> _askOtp({
    required String title,
    required String subtitle,
  }) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(subtitle, style: const TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              maxLength: 6,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: '6-digit OTP',
                counterText: '',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final otp = controller.text.trim();
              if (otp.length == 6) Navigator.pop(context, otp);
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _askRateShop(String shiftId) async {
    var stars = 5;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text('Rate this shop'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('How was the shift?'),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final value = i + 1;
                  return IconButton(
                    onPressed: () => setLocal(() => stars = value),
                    icon: Icon(
                      value <= stars ? Icons.star_rounded : Icons.star_outline_rounded,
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
    if (confirmed != true) return;
    await _run(() async {
      await appState.rateBusiness(shiftId, stars);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Thanks for rating')),
        );
      }
    });
  }

  String get _statusLabel => switch (widget.shift.status) {
        ShiftStatus.assigned => 'Assigned — head to the shop',
        ShiftStatus.enRoute => 'En route — enter START OTP at shop',
        ShiftStatus.checkedIn => 'In progress — enter END OTP when done',
        ShiftStatus.completed => widget.shift.paymentStatus == 'RELEASED'
            ? 'Payment released — rate the shop'
            : 'Completed',
        _ => widget.shift.status.label,
      };

  String get _actionLabel => switch (widget.shift.status) {
        ShiftStatus.assigned => "I'm on my way",
        ShiftStatus.enRoute => 'Enter START OTP',
        ShiftStatus.checkedIn => 'Enter END OTP',
        ShiftStatus.completed => 'Rate shop',
        _ => 'Continue',
      };

  @override
  Widget build(BuildContext context) {
    final shift = widget.shift;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your shift',
            style: GoogleFonts.dmSans(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.accent,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${shift.roleTitle} · ${shift.businessName}',
            style: GoogleFonts.fraunces(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _statusLabel,
            style: GoogleFonts.dmSans(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
              height: 1.35,
            ),
          ),
          if (shift.paymentStatus == 'RELEASED' &&
              shift.status == ShiftStatus.completed) ...[
            const SizedBox(height: 10),
            Text(
              'Payment Released',
              style: GoogleFonts.dmSans(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.success,
              ),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _acting ? null : _onPrimary,
              child: _acting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(_actionLabel),
            ),
          ),
        ],
      ),
    );
  }
}
