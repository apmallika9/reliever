import 'package:intl/intl.dart';

import '../../models/models.dart';
import 'shift_duration.dart';

class ShiftWorkStats {
  const ShiftWorkStats({
    required this.completedCount,
    required this.totalHours,
    required this.totalInr,
  });

  final int completedCount;
  final double totalHours;
  final int totalInr;

  String get hoursLabel => formatShiftDuration(
        Duration(minutes: (totalHours * 60).round()),
      );

  String get inrLabel => formatInr(totalInr);
}

/// Reputation built from on-time arrival, completion, ratings,
/// low cancellations, and quick response to requests.
class WorkerReliabilityScore {
  const WorkerReliabilityScore({
    required this.percent,
    required this.starRating,
    required this.completedJobs,
    required this.onTimePercent,
    required this.completionPercent,
    required this.ratingPercent,
    required this.lowCancellationPercent,
    required this.responsePercent,
    required this.cancellationPercent,
    required this.lateArrivals,
    this.averageResponseMinutes,
  });

  final int percent;
  final double starRating;
  final int completedJobs;
  final int onTimePercent;
  final int completionPercent;
  final int ratingPercent;
  final int lowCancellationPercent;
  final int responsePercent;
  final double cancellationPercent;
  final int lateArrivals;
  final int? averageResponseMinutes;

  String get cancellationLabel {
    if (cancellationPercent == 0) return '0%';
    return '${cancellationPercent.toStringAsFixed(1)}%';
  }

  String get responseLabel {
    final minutes = averageResponseMinutes;
    if (minutes == null) {
      return responsePercent >= 90 ? 'Fast' : 'Building';
    }
    if (minutes <= 1) return 'Under 1 min';
    return 'Avg $minutes min';
  }

  String get onTimeLabel {
    if (lateArrivals == 0) return 'Always on time';
    return '$lateArrivals late';
  }
}

/// @Deprecated Use [WorkerReliabilityScore].
typedef WorkerTrustScore = WorkerReliabilityScore;

ShiftWorkStats computeWorkerShiftStats(Iterable<MyShift> shifts) {
  var totalHours = 0.0;
  var totalInr = 0;
  var count = 0;

  for (final shift in shifts) {
    if (shift.status != ShiftStatus.completed) continue;
    if (shift.workerRelation.toUpperCase() != 'ASSIGNED' &&
        shift.workerRelation.toUpperCase() != 'COMPLETED') {
      continue;
    }
    final duration = shift.endTime.difference(shift.startTime);
    final hours = shiftDurationHours(duration);
    totalHours += hours;
    totalInr += (shift.payInr * hours).round();
    count++;
  }

  return ShiftWorkStats(
    completedCount: count,
    totalHours: totalHours,
    totalInr: totalInr,
  );
}

WorkerReliabilityScore computeWorkerReliabilityScore({
  required WorkerProfile? profile,
  required Iterable<MyShift> shifts,
  int? averageResponseMinutes,
}) {
  final fromHistory = computeWorkerShiftStats(shifts).completedCount;
  final profileCompleted = profile?.completedShifts ?? 0;
  final completedJobs =
      profileCompleted > fromHistory ? profileCompleted : fromHistory;

  var cancelled = 0;
  for (final shift in shifts) {
    if (shift.status == ShiftStatus.cancelled &&
        (shift.workerRelation.toUpperCase() == 'ASSIGNED' ||
            shift.workerRelation.toUpperCase() == 'COMPLETED')) {
      cancelled++;
    }
  }

  final closed = completedJobs + cancelled;
  final cancellationPercent =
      closed == 0 ? 0.0 : (cancelled / closed) * 100.0;

  // Late check-ins not tracked yet — show clean on-time until attendance exists.
  const lateArrivals = 0;

  final ratingAvg = profile?.ratingAvg ?? 0;
  final effectiveRating = ratingAvg > 0
      ? ratingAvg
      : (completedJobs == 0 ? 5.0 : 4.5);

  final onTimePercent = (100 - (lateArrivals * 15)).clamp(0, 100);
  final completionPercent =
      closed == 0 ? 100 : ((completedJobs * 100) / closed).round().clamp(0, 100);
  final ratingPercent = ((effectiveRating / 5.0) * 100).round().clamp(0, 100);
  final lowCancellationPercent =
      (100.0 - cancellationPercent).round().clamp(0, 100);
  final responsePercent = _responsePercent(
    averageResponseMinutes,
    completedJobs,
  );

  final percent = ((onTimePercent +
              completionPercent +
              ratingPercent +
              lowCancellationPercent +
              responsePercent) /
          5)
      .round()
      .clamp(0, 100);

  return WorkerReliabilityScore(
    percent: percent,
    starRating: effectiveRating.clamp(0, 5),
    completedJobs: completedJobs,
    onTimePercent: onTimePercent,
    completionPercent: completionPercent,
    ratingPercent: ratingPercent,
    lowCancellationPercent: lowCancellationPercent,
    responsePercent: responsePercent,
    cancellationPercent: cancellationPercent,
    lateArrivals: lateArrivals,
    averageResponseMinutes: averageResponseMinutes,
  );
}

int _responsePercent(int? averageResponseMinutes, int completedJobs) {
  if (averageResponseMinutes == null) {
    return completedJobs == 0 ? 100 : 92;
  }
  final minutes = averageResponseMinutes;
  if (minutes <= 2) return 100;
  if (minutes <= 5) return 95;
  if (minutes <= 10) return 85;
  if (minutes <= 20) return 70;
  return 55;
}

/// Back-compat alias.
WorkerReliabilityScore computeWorkerTrustScore({
  required WorkerProfile? profile,
  required Iterable<MyShift> shifts,
}) =>
    computeWorkerReliabilityScore(profile: profile, shifts: shifts);

String formatInr(int amount) {
  return NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  ).format(amount);
}

int earningsForCompletedShifts(
  Iterable<MyShift> shifts, {
  required DateTime fromInclusive,
  required DateTime toExclusive,
}) {
  var total = 0;
  for (final shift in shifts) {
    if (shift.status != ShiftStatus.completed) continue;
    final relation = shift.workerRelation.toUpperCase();
    if (relation != 'ASSIGNED' && relation != 'COMPLETED') continue;
    final day = DateTime(
      shift.shiftDate.year,
      shift.shiftDate.month,
      shift.shiftDate.day,
    );
    if (day.isBefore(fromInclusive) || !day.isBefore(toExclusive)) continue;
    final hours = shiftDurationHours(shift.endTime.difference(shift.startTime));
    total += (shift.payInr * hours).round();
  }
  return total;
}

int todayEarningsInr(Iterable<MyShift> shifts, [DateTime? now]) {
  final n = now ?? DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  return earningsForCompletedShifts(
    shifts,
    fromInclusive: today,
    toExclusive: today.add(const Duration(days: 1)),
  );
}

int weekEarningsInr(Iterable<MyShift> shifts, [DateTime? now]) {
  final n = now ?? DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  // Monday-start week.
  final weekStart = today.subtract(Duration(days: today.weekday - 1));
  return earningsForCompletedShifts(
    shifts,
    fromInclusive: weekStart,
    toExclusive: weekStart.add(const Duration(days: 7)),
  );
}
