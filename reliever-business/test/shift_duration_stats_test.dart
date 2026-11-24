import 'package:flutter_test/flutter_test.dart';
import 'package:reliever_business/core/formatting/shift_duration.dart';
import 'package:reliever_business/core/formatting/shift_stats.dart';
import 'package:reliever_business/models/models.dart';

void main() {
  group('formatShiftDuration', () {
    test('handles empty and short durations', () {
      expect(formatShiftDuration(Duration.zero), '—');
      expect(formatShiftDuration(const Duration(minutes: -5)), '—');
      expect(formatShiftDuration(const Duration(minutes: 45)), '45 min');
      expect(formatShiftDuration(const Duration(hours: 1)), '1 hour');
      expect(formatShiftDuration(const Duration(hours: 3)), '3 hours');
      expect(formatShiftDuration(const Duration(hours: 2, minutes: 15)), '2 hr 15 min');
    });
  });

  group('open-list predicates', () {
    final now = DateTime(2026, 7, 26, 12, 0);

    test('isOpenShiftExpired only for posted/matching past start', () {
      expect(
        isOpenShiftExpired(ShiftStatus.matching, DateTime(2026, 7, 26, 11, 0), now),
        isTrue,
      );
      expect(
        isOpenShiftExpired(ShiftStatus.assigned, DateTime(2026, 7, 26, 11, 0), now),
        isFalse,
      );
      expect(
        isOpenShiftExpired(ShiftStatus.posted, DateTime(2026, 7, 26, 13, 0), now),
        isFalse,
      );
    });

    test('isShiftClosedForOpenList covers completed and past end', () {
      expect(
        isShiftClosedForOpenList(
          ShiftStatus.completed,
          DateTime(2026, 7, 26, 10, 0),
          DateTime(2026, 7, 26, 14, 0),
          now,
        ),
        isTrue,
      );
      expect(
        isShiftClosedForOpenList(
          ShiftStatus.assigned,
          DateTime(2026, 7, 26, 10, 0),
          DateTime(2026, 7, 26, 11, 0),
          now,
        ),
        isTrue,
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

  group('display helpers', () {
    final now = DateTime(2026, 7, 26, 10, 0);

    test('formatRemainingToMatch and minutes until start', () {
      expect(
        formatRemainingToMatch(DateTime(2026, 7, 26, 9, 0), now),
        'Search window ended',
      );
      expect(
        formatRemainingToMatch(DateTime(2026, 7, 26, 12, 15), now),
        '2 hr 15 min left to find a worker',
      );
      expect(formatMinutesUntilStart(DateTime(2026, 7, 26, 9, 0), now), 'Started');
      expect(formatMinutesUntilStart(DateTime(2026, 7, 26, 10, 28), now), '28 minutes');
    });

    test('relative day and time range', () {
      expect(formatRelativeShiftDay(DateTime(2026, 7, 26), now), 'Today');
      expect(formatRelativeShiftDay(DateTime(2026, 7, 27), now), 'Tomorrow');
      expect(formatRelativeShiftDay(DateTime(2026, 7, 25), now), 'Yesterday');
      expect(
        formatShiftTimeRange12h(
          DateTime(2026, 7, 26, 12, 45),
          DateTime(2026, 7, 26, 15, 45),
        ),
        '12:45–3:45 PM',
      );
    });
  });

  group('computeBusinessShiftStats', () {
    test('counts only completed shifts', () {
      final business = Business(
        name: 'Corner Store',
        type: BusinessType.grocery,
        address: '1 Main',
        locality: 'Whitefield',
      );
      final shifts = [
        Shift(
          id: '1',
          role: 'Cashier',
          business: business,
          date: DateTime(2026, 7, 26),
          startTime: DateTime(2026, 7, 26, 10, 0),
          endTime: DateTime(2026, 7, 26, 12, 0),
          payInr: 100,
          skills: 'billing',
          genderPreference: GenderPreference.any,
          status: ShiftStatus.completed,
        ),
        Shift(
          id: '2',
          role: 'Helper',
          business: business,
          date: DateTime(2026, 7, 26),
          startTime: DateTime(2026, 7, 26, 10, 0),
          endTime: DateTime(2026, 7, 26, 13, 0),
          payInr: 120,
          skills: 'stock',
          genderPreference: GenderPreference.any,
          status: ShiftStatus.matching,
        ),
      ];

      final stats = computeBusinessShiftStats(shifts);
      expect(stats.completedCount, 1);
      expect(stats.totalHours, 2.0);
      expect(stats.totalInr, 200);
      expect(formatInr(200), contains('200'));
    });
  });
}
