import 'package:intl/intl.dart';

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

/// e.g. `2 hr 15 min left to find a worker` or `Search window ended`.
String formatRemainingToMatch(DateTime startTime, [DateTime? now]) {
  final remaining = remainingToMatch(startTime, now);
  if (remaining.inMinutes <= 0) {
    return 'Search window ended';
  }
  return '${formatShiftDuration(remaining)} left to find a worker';
}

/// Countdown to shift start, e.g. `28 minutes` or `1 hr 10 min`.
String formatMinutesUntilStart(DateTime startTime, [DateTime? now]) {
  final remaining = remainingToMatch(startTime, now);
  final minutes = remaining.inMinutes;
  if (minutes <= 0) return 'Now';
  if (minutes == 1) return '1 minute';
  if (minutes < 60) return '$minutes minutes';
  return formatShiftDuration(remaining);
}

/// Relative day label: Today, Tomorrow, or formatted date.
String formatRelativeShiftDay(DateTime date, [DateTime? now]) {
  final today = now ?? DateTime.now();
  final shiftDay = DateTime(date.year, date.month, date.day);
  final todayDay = DateTime(today.year, today.month, today.day);
  final diff = shiftDay.difference(todayDay).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Tomorrow';
  if (diff == -1) return 'Yesterday';
  return DateFormat('EEE, d MMM').format(date);
}

/// 12-hour range e.g. `12:45–3:45 PM`.
String formatShiftTimeRange12h(DateTime start, DateTime end) {
  final startFormatted = DateFormat('h:mm a').format(start);
  final endFormatted = DateFormat('h:mm a').format(end);
  final startParts = startFormatted.split(' ');
  final endParts = endFormatted.split(' ');
  if (startParts.length == 2 &&
      endParts.length == 2 &&
      startParts[1] == endParts[1]) {
    return '${startParts[0]}–${endParts[0]} ${endParts[1]}';
  }
  return '$startFormatted–$endFormatted';
}
