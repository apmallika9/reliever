import 'package:flutter_test/flutter_test.dart';
import 'package:reliever_business/core/validation/phone_validation.dart';
import 'package:reliever_business/data/mappers/domain_mappers.dart';
import 'package:reliever_business/models/models.dart';

void main() {
  group('PhoneValidation', () {
    test('normalizes Indian formats', () {
      expect(PhoneValidation.normalize('9876543210'), '+919876543210');
      expect(PhoneValidation.normalize('91 98765 43210'), '+919876543210');
      expect(PhoneValidation.normalize('00919876543210'), '+919876543210');
    });

    test('validate accepts good and rejects bad numbers', () {
      expect(PhoneValidation.validate('+919876543210'), isNull);
      expect(PhoneValidation.validate(''), isNotNull);
      expect(PhoneValidation.validate('9876543210'), isNull);
      expect(PhoneValidation.validate('+911234567890'), isNotNull);
      expect(PhoneValidation.isValid('+919876543210'), isTrue);
    });
  });

  group('domain mappers', () {
    test('parseShiftStatus aliases', () {
      expect(parseShiftStatus('EN_ROUTE'), ShiftStatus.enRoute);
      expect(parseShiftStatus('CHECKED_IN'), ShiftStatus.checkedIn);
      expect(parseShiftStatus('MATCHING'), ShiftStatus.matching);
      expect(parseShiftStatus('unknown'), ShiftStatus.posted);
    });

    test('matchingInsightsFromJson is resilient', () {
      final insights = matchingInsightsFromJson({
        'verifiedWorkersOnline': 2,
        'categoryWorkersAvailable': 1,
        'generalWorkersAvailable': 0,
        'businessCategoryLabel': 'Pharmacy',
        'arrivalShiftId': 'a1b2c3d4-e5f6-7890-abcd-ef1234567890',
        'averageResponseMinutes': 4,
      });
      expect(insights.verifiedWorkersOnline, 2);
      expect(insights.categoryWorkersAvailable, 1);
      expect(insights.businessCategoryLabel, 'Pharmacy');
      expect(insights.arrivalShiftId, 'a1b2c3d4-e5f6-7890-abcd-ef1234567890');
      expect(insights.averageResponseMinutes, 4);
      expect(insights.nearbyWorkerCount, 0);
    });

    test('shiftFromJson maps core fields', () {
      final shift = shiftFromJson({
        'id': 'shift-1',
        'roleTitle': 'Cashier',
        'businessName': 'MedPlus',
        'businessType': 'PHARMACY',
        'addressLine': '100 MG Road',
        'locality': 'Indiranagar',
        'shiftDate': '2026-07-26',
        'startTime': '10:00:00',
        'endTime': '13:00:00',
        'payInr': 150,
        'skillsRequired': 'billing',
        'genderPreference': 'ANY',
        'status': 'MATCHING',
        'urgent': true,
        'interestedWorkerCount': 2,
        'nearbyWorkerCount': 5,
      });
      expect(shift.id, 'shift-1');
      expect(shift.role, 'Cashier');
      expect(shift.business.type, BusinessType.grocery);
      expect(shift.status, ShiftStatus.matching);
      expect(shift.isUrgent, isTrue);
      expect(shift.interestedWorkerCount, 2);
      expect(shift.nearbyWorkerCount, 5);
      expect(shift.duration, const Duration(hours: 3));
    });
  });
}
