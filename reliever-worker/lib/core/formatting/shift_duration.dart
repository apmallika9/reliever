import '../../models/models.dart';

/// Formats a shift length for display (e.g. `3 hours`, `3 hr 30 min`).
String formatShiftDuration(Duration duration) {
  if (duration.isNegative || duration.inMinutes == 0) {
    return '—';
  }

  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60);

  if (hours == 0) {
    return '$minutes min';
  }
  if (minutes == 0) {
    return hours == 1 ? '1 hour' : '$hours hours';
  }
  return '$hours hr $minutes min';
}

/// Decimal hours for pay estimates (e.g. 3.5).
double shiftDurationHours(Duration duration) {
  if (duration.isNegative) return 0;
  return duration.inMinutes / 60.0;
}

/// Time left until shift start (matching window).
Duration remainingToMatch(DateTime startTime, [DateTime? now]) {
  return startTime.difference(now ?? DateTime.now());
}

/// Open (posted/matching) shifts expire once the start time has passed.
bool isOpenShiftExpired(ShiftStatus status, DateTime startTime, [DateTime? now]) {
  if (status != ShiftStatus.posted && status != ShiftStatus.matching) {
    return false;
  }
  return !startTime.isAfter(now ?? DateTime.now());
}

/// True once the shift end time has passed.
bool isShiftPastEnd(DateTime endTime, [DateTime? now]) {
  return !endTime.isAfter(now ?? DateTime.now());
}

/// Calendar day of [date] is before today.
bool isShiftDatePast(DateTime date, [DateTime? now]) {
  final n = now ?? DateTime.now();
  final shiftDay = DateTime(date.year, date.month, date.day);
  final today = DateTime(n.year, n.month, n.day);
  return shiftDay.isBefore(today);
}

/// Shift should no longer appear under Open.
bool isShiftClosedForOpenList(
  ShiftStatus status,
  DateTime startTime,
  DateTime endTime, [
  DateTime? now,
]) {
  if (status == ShiftStatus.completed ||
      status == ShiftStatus.cancelled ||
      status == ShiftStatus.expired) {
    return true;
  }
  final n = now ?? DateTime.now();
  if (isShiftPastEnd(endTime, n) || isShiftDatePast(startTime, n)) {
    return true;
  }
  return isOpenShiftExpired(status, startTime, n);
}

/// e.g. `2 hr 15 min left to match` or `Matching window ended`.
String formatRemainingToMatch(DateTime startTime, [DateTime? now]) {
  final remaining = remainingToMatch(startTime, now);
  if (remaining.inMinutes <= 0) {
    return 'Matching window ended';
  }
  return '${formatShiftDuration(remaining)} left to match';
}

/// Compact countdown to shift start for job cards, e.g. `28 mins to start`.
String formatMinutesToStart(DateTime startTime, [DateTime? now]) {
  final remaining = remainingToMatch(startTime, now);
  final minutes = remaining.inMinutes;
  if (minutes <= 0) return 'Starting now';
  if (minutes == 1) return '1 min to start';
  if (minutes < 60) return '$minutes mins to start';
  return '${formatShiftDuration(remaining)} to start';
}
