import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app.dart';
import '../../app_state.dart';
import '../../core/formatting/shift_duration.dart';
import '../../core/network/api_error_handler.dart';
import '../../core/network/api_exception.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';

class PostShiftScreen extends StatefulWidget {
  const PostShiftScreen({super.key, this.shiftId});

  final String? shiftId;

  @override
  State<PostShiftScreen> createState() => _PostShiftScreenState();
}

class _PostShiftScreenState extends State<PostShiftScreen> {
  static const _minLeadTime = Duration(hours: 2);
  static const _urgentLeadTime = Duration(minutes: 30);
  static const _minShiftLength = Duration(hours: 3);

  final _roleController = TextEditingController();
  final _skillsController = TextEditingController();
  final _payController = TextEditingController();
  late DateTime _date;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;
  GenderPreference _gender = GenderPreference.any;
  bool _isUrgent = false;
  bool _isSubmitting = false;
  String? _scheduleError;
  String? _payError;
  String? _roleError;

  /// Original start when editing — lead-time rule is skipped if start is unchanged.
  DateTime? _originalStart;

  bool get _isEditing => widget.shiftId != null;

  bool get _startUnchanged =>
      _originalStart != null && _isSameDateTime(_startDateTime, _originalStart!);

  @override
  void initState() {
    super.initState();
    final existing =
        _isEditing ? appState.shiftById(widget.shiftId!) : null;
    if (existing != null) {
      _populateFromShift(existing);
    } else {
      _applyScheduleDefaults();
    }
  }

  void _populateFromShift(Shift shift) {
    _roleController.text = shift.role;
    _skillsController.text = shift.skills;
    _payController.text = '${shift.payInr}';
    _date = DateUtils.dateOnly(shift.date);
    _startTime = TimeOfDay.fromDateTime(shift.startTime);
    _endTime = TimeOfDay.fromDateTime(shift.endTime);
    _gender = shift.genderPreference;
    _isUrgent = shift.isUrgent;
    _originalStart = DateTime(
      shift.startTime.year,
      shift.startTime.month,
      shift.startTime.day,
      shift.startTime.hour,
      shift.startTime.minute,
    );
  }

  bool _isSameDateTime(DateTime a, DateTime b) =>
      a.year == b.year &&
      a.month == b.month &&
      a.day == b.day &&
      a.hour == b.hour &&
      a.minute == b.minute;

  @override
  void dispose() {
    _roleController.dispose();
    _skillsController.dispose();
    _payController.dispose();
    super.dispose();
  }

  Duration get _leadTime => _isUrgent ? _urgentLeadTime : _minLeadTime;

  DateTime _earliestAllowedStart() => DateTime.now().add(_leadTime);

  bool _isStartInFuture(DateTime start) {
    final now = DateTime.now();
    return start.isAfter(DateTime(now.year, now.month, now.day, now.hour, now.minute));
  }

  /// Rounds up to the next 15-minute mark (keeps exact quarters as-is).
  DateTime _roundUpToQuarterHour(DateTime value) {
    final base = DateTime(
      value.year,
      value.month,
      value.day,
      value.hour,
      value.minute,
    );
    final mod = base.minute % 15;
    if (mod == 0 &&
        value.second == 0 &&
        value.millisecond == 0 &&
        value.microsecond == 0) {
      return base;
    }
    final addMinutes = mod == 0 ? 15 : 15 - mod;
    final rounded = base.add(Duration(minutes: addMinutes));
    return DateTime(
      rounded.year,
      rounded.month,
      rounded.day,
      rounded.hour,
      rounded.minute,
    );
  }

  /// Picks a same-day start/end that satisfies lead time and min length.
  void _applyScheduleDefaults() {
    var start = _roundUpToQuarterHour(_earliestAllowedStart());
    var end = start.add(_minShiftLength);

    // Same calendar day required by API (date + LocalTime).
    if (!_isSameCalendarDay(start, end)) {
      final nextDay = DateTime(start.year, start.month, start.day)
          .add(const Duration(days: 1));
      start = DateTime(nextDay.year, nextDay.month, nextDay.day, 9, 0);
      final earliest = _earliestAllowedStart();
      if (start.isBefore(earliest)) {
        start = _roundUpToQuarterHour(earliest);
      }
      end = start.add(_minShiftLength);
      if (!_isSameCalendarDay(start, end)) {
        start = DateTime(start.year, start.month, start.day, 0, 0);
        end = start.add(_minShiftLength);
      }
    }

    _date = DateTime(start.year, start.month, start.day);
    _startTime = TimeOfDay.fromDateTime(start);
    _endTime = TimeOfDay.fromDateTime(end);
  }

  bool _isSameCalendarDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  DateTime _combine(DateTime date, TimeOfDay time) {
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  DateTime get _startDateTime => _combine(_date, _startTime);

  DateTime get _endDateTime => _combine(_date, _endTime);

  DateTime get _minEndDateTime => _startDateTime.add(_minShiftLength);

  TimeOfDay _timeFrom(DateTime value) => TimeOfDay.fromDateTime(value);

  void _setEndDefaultFromStart() {
    var end = _startDateTime.add(_minShiftLength);
    if (!_isSameCalendarDay(_startDateTime, end)) {
      // Keep same day: clamp to 11:59 PM (submit still validates min length).
      end = DateTime(_date.year, _date.month, _date.day, 23, 59);
    }
    _endTime = _timeFrom(end);
  }

  bool _shouldEnforceFutureStart() => !_isEditing || !_startUnchanged;

  String? _validateSchedule() {
    if (_shouldEnforceFutureStart() && !_isStartInFuture(_startDateTime)) {
      return 'Start time must be after the current time';
    }
    if (!_endDateTime.isAfter(_startDateTime)) {
      return 'End time must be after start time';
    }
    if (_endDateTime.isBefore(_minEndDateTime)) {
      return 'End time must be at least 3 hours after start time';
    }
    return null;
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final firstDate = _isEditing && _originalStart != null
        ? DateUtils.dateOnly(_originalStart!).isBefore(today)
            ? DateUtils.dateOnly(_originalStart!)
            : today
        : today;
    final picked = await showDatePicker(
      context: context,
      firstDate: firstDate,
      lastDate: DateTime.now().add(const Duration(days: 30)),
      initialDate: _date.isBefore(firstDate) ? firstDate : _date,
    );
    if (picked == null) return;

    setState(() {
      _date = DateUtils.dateOnly(picked);
      _scheduleError = null;
      if (_shouldEnforceFutureStart() && !_isStartInFuture(_startDateTime)) {
        final now = DateTime.now();
        var adjusted = DateTime(_date.year, _date.month, _date.day, now.hour, now.minute)
            .add(const Duration(minutes: 15));
        if (!_isSameCalendarDay(adjusted, _date)) {
          adjusted = DateTime(_date.year, _date.month, _date.day, 9, 0);
        }
        _startTime = _timeFrom(_roundUpToQuarterHour(adjusted));
        _setEndDefaultFromStart();
      }
      _scheduleError = _validateSchedule();
    });
  }

  Future<void> _pickTime({required bool isStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _startTime : _endTime,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        );
      },
    );
    if (picked == null) return;

    setState(() {
      if (isStart) {
        final previousStart = _startTime;
        _startTime = picked;
        final wouldEnforceFuture = !_isEditing ||
            _originalStart == null ||
            !_isSameDateTime(_startDateTime, _originalStart!);
        if (wouldEnforceFuture && !_isStartInFuture(_startDateTime)) {
          _startTime = previousStart;
          _scheduleError = 'Start time must be after the current time';
          return;
        }
        _setEndDefaultFromStart();
      } else {
        final previousEnd = _endTime;
        _endTime = picked;
        if (_endDateTime.isBefore(_minEndDateTime)) {
          _endTime = previousEnd;
          _scheduleError =
              'End time must be at least 3 hours after start time';
          return;
        }
      }
      _scheduleError = _validateSchedule();
    });
  }

  String? _validateRole() {
    if (_roleController.text.trim().isEmpty) {
      return 'Role is required';
    }
    return null;
  }

  String? _validatePay() {
    final raw = _payController.text.trim();
    if (raw.isEmpty) {
      return 'Pay per hour is required';
    }
    final pay = int.tryParse(raw);
    if (pay == null || pay < 1) {
      return 'Enter a valid hourly pay (₹1 or more)';
    }
    return null;
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;

    final roleError = _validateRole();
    final payError = _validatePay();
    final scheduleError = _validateSchedule();
    if (roleError != null || payError != null || scheduleError != null) {
      setState(() {
        _roleError = roleError;
        _payError = payError;
        _scheduleError = scheduleError;
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _scheduleError = null;
      _payError = null;
      _roleError = null;
    });
    try {
      final pay = int.parse(_payController.text.trim());
      final roleTitle = _roleController.text.trim();
      final skills = _skillsController.text.trim();
      if (_isEditing) {
        await appState.updateShift(
          shiftId: widget.shiftId!,
          roleTitle: roleTitle,
          shiftDate: _date,
          startTime: _startDateTime,
          endTime: _endDateTime,
          payInr: pay,
          skillsRequired: skills,
          genderPreference: _gender,
          urgent: _isUrgent,
        );
      } else {
        await appState.createShift(
          roleTitle: roleTitle,
          shiftDate: _date,
          startTime: _startDateTime,
          endTime: _endDateTime,
          payInr: pay,
          skillsRequired: skills,
          genderPreference: _gender,
          urgent: _isUrgent,
        );
      }
      if (!mounted) return;
      context.go(AppRoutes.home);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final messenger = rootScaffoldMessengerKey.currentState;
        messenger?.showSnackBar(
          SnackBar(
            content: Text(
              _isEditing ? 'Job updated successfully' : 'Job posted successfully',
            ),
          ),
        );
      });
    } on ApiException catch (error) {
      if (mounted) showApiError(context, error);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateLabel = DateFormat('EEE, d MMM yyyy').format(_date);
    final duration = _endDateTime.difference(_startDateTime);
    final durationLabel = formatShiftDuration(duration);
    final hourlyPay = int.tryParse(_payController.text.trim());
    final estimatedTotal = hourlyPay != null && duration.inMinutes > 0
        ? (hourlyPay * shiftDurationHours(duration)).round()
        : null;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(_isEditing ? 'Edit shift' : 'Post shift')),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
        color: _isUrgent
            ? AppColors.urgent.withValues(alpha: 0.06)
            : Colors.transparent,
        child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: _isUrgent
                  ? AppColors.urgentSoft
                  : Colors.white.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _isUrgent
                    ? AppColors.urgent.withValues(alpha: 0.35)
                    : Colors.black.withValues(alpha: 0.05),
              ),
            ),
            child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Emergency mode',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: const Text('Need someone within 30–60 minutes'),
            value: _isUrgent,
            activeTrackColor: AppColors.urgent.withValues(alpha: 0.4),
            thumbColor: WidgetStateProperty.resolveWith(
              (states) => _isUrgent ? AppColors.urgent : null,
            ),
            onChanged: (value) {
              setState(() {
                _isUrgent = value;
                if ((!_isEditing || !_startUnchanged) &&
                    !_isStartInFuture(_startDateTime)) {
                  final start = _roundUpToQuarterHour(_earliestAllowedStart());
                  _date = DateUtils.dateOnly(start);
                  _startTime = _timeFrom(start);
                  if (_endDateTime.isBefore(_minEndDateTime)) {
                    _setEndDefaultFromStart();
                  }
                }
                _scheduleError = _validateSchedule();
              });
            },
          ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _roleController,
            textCapitalization: TextCapitalization.words,
            onChanged: (_) {
              setState(() => _roleError = null);
            },
            decoration: InputDecoration(
              labelText: 'Role *',
              hintText: 'e.g. Sales Assistant',
              helperText: _roleError == null ? 'Job title workers will see' : null,
              errorText: _roleError,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _skillsController,
            decoration: const InputDecoration(
              labelText: 'Experience / skills (optional)',
              hintText: 'e.g. billing, inventory',
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _payController,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
            ],
            onChanged: (_) {
              setState(() {
                _payError = null;
              });
            },
            decoration: InputDecoration(
              labelText: 'Pay (₹ per hour) *',
              prefixText: '₹ ',
              helperText: _payError == null ? 'Hourly rate for this shift' : null,
              errorText: _payError,
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<GenderPreference>(
            initialValue: _gender,
            decoration: const InputDecoration(labelText: 'Gender preference'),
            items: GenderPreference.values
                .map(
                  (g) => DropdownMenuItem(value: g, child: Text(g.label)),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => _gender = value);
            },
          ),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Date'),
            subtitle: Text(dateLabel),
            trailing: const Icon(Icons.calendar_today_outlined),
            onTap: _pickDate,
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Start time'),
            subtitle: Text(_startTime.format(context)),
            trailing: const Icon(Icons.schedule_outlined),
            onTap: () => _pickTime(isStart: true),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('End time'),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_endTime.format(context)),
                const SizedBox(height: 2),
                Text(
                  'Increase end time for more hours',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                ),
              ],
            ),
            isThreeLine: true,
            trailing: const Icon(Icons.schedule_outlined),
            onTap: () => _pickTime(isStart: false),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Duration'),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Text(
                    durationLabel,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  if (estimatedTotal != null) ...[
                    Text(
                      '·',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary.withValues(alpha: 0.7),
                      ),
                    ),
                    Text(
                      'est. ₹$estimatedTotal total',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            trailing: const Icon(Icons.timelapse_outlined),
          ),
          Text(
            _isUrgent
                ? 'Emergency: defaults to ~30 minutes from now. Start must be after the current time. End defaults to 3 hours after start (editable).'
                : 'Defaults to ~2 hours from now. Start must be after the current time. End defaults to 3 hours after start (editable).',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
          if (_scheduleError != null) ...[
            const SizedBox(height: 8),
            Text(
              _scheduleError!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _isSubmitting ? null : _submit,
            child: _isSubmitting
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(_isEditing ? 'Save changes' : 'Post job'),
          ),
        ],
        ),
      ),
    );
  }
}
