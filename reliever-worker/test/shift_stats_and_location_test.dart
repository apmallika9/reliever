import 'package:flutter_test/flutter_test.dart';
import 'package:reliever_worker/core/formatting/shift_duration.dart';
import 'package:reliever_worker/core/formatting/shift_stats.dart';
import 'package:reliever_worker/core/location/location_label.dart';
import 'package:reliever_worker/models/models.dart';

MyShift _shift({
  required String id,
  required ShiftStatus status,
  required String relation,
  required DateTime date,
  required DateTime start,
  required DateTime end,
  int payInr = 100,
}) {
  return MyShift(
    id: id,
    roleTitle: 'Helper',
    businessName: 'Shop',
    businessType: BusinessType.grocery,
    locality: 'Whitefield',
    shiftDate: date,
    startTime: start,
    endTime: end,
    payInr: payInr,
    urgent: false,
    status: status,
    workerRelation: relation,
  );
}

void main() {
  group('shift_duration', () {
    final now = DateTime(2026, 7, 26, 12, 0);

    test('formatters and open-list rules', () {
      expect(formatShiftDuration(const Duration(hours: 1, minutes: 5)), '1 hr 5 min');
      expect(
        formatRemainingToMatch(DateTime(2026, 7, 26, 11, 0), now),
        'Matching window ended',
      );
      expect(
        formatMinutesToStart(DateTime(2026, 7, 26, 12, 28), now),
        '28 mins to start',
      );
      expect(
        isShiftClosedForOpenList(
          ShiftStatus.matching,
          DateTime(2026, 7, 26, 13, 0),
          DateTime(2026, 7, 26, 16, 0),
          now,
        ),
        isFalse,
      );
    });
  });

  group('shift_stats', () {
    test('completed earnings and reliability', () {
      final day = DateTime(2026, 7, 26);
      final shifts = [
        _shift(
          id: '1',
          status: ShiftStatus.completed,
          relation: 'ASSIGNED',
          date: day,
          start: DateTime(2026, 7, 26, 10, 0),
          end: DateTime(2026, 7, 26, 12, 0),
          payInr: 100,
        ),
        _shift(
          id: '2',
          status: ShiftStatus.cancelled,
          relation: 'ASSIGNED',
          date: day,
          start: DateTime(2026, 7, 26, 14, 0),
          end: DateTime(2026, 7, 26, 16, 0),
        ),
        _shift(
          id: '3',
          status: ShiftStatus.matching,
          relation: 'INTERESTED',
          date: day,
          start: DateTime(2026, 7, 26, 18, 0),
          end: DateTime(2026, 7, 26, 20, 0),
        ),
      ];

      final stats = computeWorkerShiftStats(shifts);
      expect(stats.completedCount, 1);
      expect(stats.totalHours, 2.0);
      expect(stats.totalInr, 200);

      expect(todayEarningsInr(shifts, DateTime(2026, 7, 26, 15)), 200);
      expect(weekEarningsInr(shifts, DateTime(2026, 7, 26, 15)), 200);

      final score = computeWorkerReliabilityScore(
        profile: const WorkerProfile(
          userId: 'u1',
          fullName: 'Asha',
          phone: '+919876543210',
          skills: 'billing',
          preferredCategories: [BusinessType.grocery],
          gender: WorkerGender.female,
          availabilityStatus: AvailabilityStatus.available,
          ratingAvg: 4.8,
          completedShifts: 10,
          workRadiusKm: 5,
        ),
        shifts: shifts,
        averageResponseMinutes: 4,
      );
      expect(score.completedJobs, 10);
      expect(score.responsePercent, 95);
      expect(score.percent, greaterThan(80));
      expect(formatInr(200), contains('200'));
    });
  });

  group('LocationLabel', () {
    test('coordinate fallback and resolve rules', () {
      expect(
        LocationLabel.coordinateFallback(12.9716, 77.5946),
        'GPS · 12.9716° N, 77.5946° E',
      );
      expect(
        LocationLabel.isLegacyGpsFallback('Current location (12.97, 77.59)'),
        isTrue,
      );
      expect(LocationLabel.shouldResolveAddress('Not set'), isTrue);
      expect(LocationLabel.shouldResolveAddress('12 MG Road'), isFalse);
      expect(
        LocationLabel.displayText(
          'Current location (12.9716, 77.5946)',
        ),
        'GPS · 12.9716° N, 77.5946° E',
      );
      expect(LocationLabel.displayText(null), 'Not set');
    });
  });
}
