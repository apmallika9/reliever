import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../models/models.dart';

class RequestWorkerDraft {
  const RequestWorkerDraft({
    required this.payInr,
    required this.shiftDate,
    required this.startTime,
    required this.endTime,
    required this.notes,
  });

  final int payInr;
  final DateTime shiftDate;
  final DateTime startTime;
  final DateTime endTime;
  final String notes;
}

class RequestWorkerSheet extends StatefulWidget {
  const RequestWorkerSheet({super.key, required this.worker});

  final NearbyWorker worker;

  @override
  State<RequestWorkerSheet> createState() => _RequestWorkerSheetState();
}

class _RequestWorkerSheetState extends State<RequestWorkerSheet> {
  final _formKey = GlobalKey<FormState>();
  final _payController = TextEditingController();
  final _notesController = TextEditingController();
  static const _defaultShiftLength = Duration(hours: 3);
  late DateTime _start;
  late DateTime _end;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _start = DateTime(now.year, now.month, now.day, now.hour + 1, 0);
    _end = _endFromStart(_start);
  }

  DateTime _endFromStart(DateTime start) {
    var end = start.add(_defaultShiftLength);
    // Keep same calendar day so LocalTime end stays after start for the API.
    if (end.year != start.year ||
        end.month != start.month ||
        end.day != start.day) {
      end = DateTime(start.year, start.month, start.day, 23, 59);
    }
    return end;
  }

  @override
  void dispose() {
    _payController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickTime({required bool isStart}) async {
    final initial = isStart ? _start : _end;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (picked == null) return;
    setState(() {
      final base = isStart ? _start : _end;
      final next = DateTime(
        base.year,
        base.month,
        base.day,
        picked.hour,
        picked.minute,
      );
      if (isStart) {
        _start = next;
        if (!_end.isAfter(_start) ||
            _end.difference(_start) > const Duration(hours: 12)) {
          _end = _endFromStart(_start);
        }
      } else {
        _end = DateTime(
          _start.year,
          _start.month,
          _start.day,
          picked.hour,
          picked.minute,
        );
      }
    });
  }

  void _confirm() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final pay = int.tryParse(_payController.text.trim());
    if (pay == null || pay < 1) {
      return;
    }
    if (!_end.isAfter(_start)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('End time must be after start time')),
      );
      return;
    }

    Navigator.of(context).pop(
      RequestWorkerDraft(
        payInr: pay,
        shiftDate: _start,
        startTime: _start,
        endTime: _end,
        notes: _notesController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final timeFmt = DateFormat('h:mm a');
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottom),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.black26,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Request Shift',
                style: GoogleFonts.fraunces(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Worker',
                style: GoogleFonts.dmSans(color: AppColors.textSecondary),
              ),
              Text(
                widget.worker.fullName,
                style: GoogleFonts.dmSans(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _payController,
                keyboardType: TextInputType.number,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                decoration: const InputDecoration(
                  labelText: 'Hourly Pay',
                  hintText: 'Enter amount',
                  prefixText: '₹ ',
                ),
                validator: (value) {
                  final raw = value?.trim() ?? '';
                  if (raw.isEmpty) {
                    return 'Hourly pay is required';
                  }
                  final pay = int.tryParse(raw);
                  if (pay == null || pay < 1) {
                    return 'Enter a valid hourly pay';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Start Time'),
                subtitle: Text(timeFmt.format(_start)),
                trailing: const Icon(Icons.schedule),
                onTap: () => _pickTime(isStart: true),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('End Time'),
                subtitle: Text(timeFmt.format(_end)),
                trailing: const Icon(Icons.schedule),
                onTap: () => _pickTime(isStart: false),
              ),
              TextFormField(
                controller: _notesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Notes (Optional)',
                  hintText: 'Cash counter only',
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _confirm,
                  child: const Text('Send Request'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
