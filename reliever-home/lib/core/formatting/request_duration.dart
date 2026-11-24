import 'package:intl/intl.dart';

import '../../models/models.dart';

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

bool isOpenRequestExpired(
  RequestStatus status,
  DateTime startTime, [
  DateTime? now,
]) {
  if (status != RequestStatus.posted && status != RequestStatus.matching) {
    return false;
  }
  return !startTime.isAfter(now ?? DateTime.now());
}

bool isRequestPastEnd(DateTime endTime, [DateTime? now]) {
  return !endTime.isAfter(now ?? DateTime.now());
}

bool isRequestDatePast(DateTime date, [DateTime? now]) {
  final n = now ?? DateTime.now();
  final requestDay = DateTime(date.year, date.month, date.day);
  final today = DateTime(n.year, n.month, n.day);
  return requestDay.isBefore(today);
}

bool isRequestClosedForOpenList(
  RequestStatus status,
  DateTime startTime,
  DateTime endTime, [
  DateTime? now,
]) {
  if (status == RequestStatus.completed ||
      status == RequestStatus.cancelled ||
      status == RequestStatus.expired) {
    return true;
  }
  final n = now ?? DateTime.now();
  if (isRequestPastEnd(endTime, n) || isRequestDatePast(startTime, n)) {
    return true;
  }
  return isOpenRequestExpired(status, startTime, n);
}

String formatRelativeRequestDay(DateTime date, [DateTime? now]) {
  final today = now ?? DateTime.now();
  final requestDay = DateTime(date.year, date.month, date.day);
  final todayDay = DateTime(today.year, today.month, today.day);
  final diff = requestDay.difference(todayDay).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Tomorrow';
  if (diff == -1) return 'Yesterday';
  return DateFormat('EEE, d MMM').format(date);
}

String formatRequestTimeRange12h(DateTime start, DateTime end) {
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
