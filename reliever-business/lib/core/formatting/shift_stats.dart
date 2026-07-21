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

ShiftWorkStats computeBusinessShiftStats(Iterable<Shift> shifts) {
  var totalHours = 0.0;
  var totalInr = 0;
  var count = 0;

  for (final shift in shifts) {
    if (shift.status != ShiftStatus.completed) continue;
    final hours = shiftDurationHours(shift.duration);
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

String formatInr(int amount) {
  return NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  ).format(amount);
}
