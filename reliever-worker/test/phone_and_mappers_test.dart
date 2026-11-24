import 'package:flutter_test/flutter_test.dart';
import 'package:reliever_worker/core/validation/phone_validation.dart';
import 'package:reliever_worker/data/mappers/domain_mappers.dart';
import 'package:reliever_worker/models/models.dart';

void main() {
  group('PhoneValidation', () {
    test('normalizes and validates', () {
      expect(PhoneValidation.normalize('9876543210'), '+919876543210');
      expect(PhoneValidation.isValid('+919876543210'), isTrue);
      expect(PhoneValidation.validate('+911234567890'), isNotNull);
    });
  });

  group('domain mappers', () {
    test('parseShiftStatus aliases', () {
      expect(parseShiftStatus('EN_ROUTE'), ShiftStatus.enRoute);
      expect(parseShiftStatus('CHECKED_IN'), ShiftStatus.checkedIn);
      expect(parseShiftStatus('bogus'), ShiftStatus.matching);
    });

    test('myShiftFromJson and jobCardFromJson', () {
      final myShift = myShiftFromJson({
        'id': 's1',
        'roleTitle': 'Cashier',
        'businessName': 'MedPlus',
        'businessType': 'PHARMACY',
        'locality': 'Indiranagar',
        'shiftDate': '2026-07-26',
        'startTime': '10:00:00',
        'endTime': '13:00:00',
        'payInr': 150,
        'urgent': false,
        'status': 'COMPLETED',
        'workerRelation': 'ASSIGNED',
      });
      expect(myShift.id, 's1');
      expect(myShift.status, ShiftStatus.completed);
      expect(myShift.workerRelation, 'ASSIGNED');
      expect(myShift.businessType, BusinessType.pharmacy);

      final card = jobCardFromJson({
        'id': 'j1',
        'roleTitle': 'Helper',
        'businessName': 'Store',
        'businessType': 'GROCERY',
        'locality': 'Whitefield',
        'shiftDate': '2026-07-26',
        'startTime': '09:00:00',
        'endTime': '12:00:00',
        'payInr': 120,
        'urgent': true,
        'status': 'MATCHING',
        'distanceKm': 1.5,
        'interested': false,
      });
      expect(card.id, 'j1');
      expect(card.urgent, isTrue);
      expect(card.distanceKm, 1.5);
      expect(card.status, ShiftStatus.matching);
    });
  });
}
