import '../../models/models.dart';
import '../../core/validation/phone_validation.dart';

String normalizePhone(String phone) => PhoneValidation.normalize(phone);

ShopType parseShopType(String value) {
  return ShopType.values.firstWhere(
    (type) => type.name.toUpperCase() == value.toUpperCase(),
    orElse: () => ShopType.grocery,
  );
}

GenderPreference parseGenderPreference(String value) {
  return GenderPreference.values.firstWhere(
    (g) => g.name.toUpperCase() == value.toUpperCase(),
    orElse: () => GenderPreference.any,
  );
}

ShiftStatus parseShiftStatus(String value) {
  final normalized = value.toUpperCase();
  return ShiftStatus.values.firstWhere(
    (status) => status.name.toUpperCase() == normalized ||
        _shiftStatusAliases[status] == normalized,
    orElse: () => ShiftStatus.posted,
  );
}

const _shiftStatusAliases = {
  ShiftStatus.enRoute: 'EN_ROUTE',
  ShiftStatus.checkedIn: 'CHECKED_IN',
};

DateTime parseDate(String value) => DateTime.parse(value);

DateTime parseTimeOnDate(String date, String time) {
  final datePart = DateTime.parse(date);
  final timeParts = time.split(':');
  return DateTime(
    datePart.year,
    datePart.month,
    datePart.day,
    int.parse(timeParts[0]),
    int.parse(timeParts[1]),
  );
}

Shop shopFromJson(Map<String, dynamic> json) {
  return Shop(
    name: json['name'] as String,
    type: parseShopType(json['shopType'] as String),
    address: json['addressLine'] as String,
    locality: json['locality'] as String,
    latitude: (json['latitude'] as num?)?.toDouble(),
    longitude: (json['longitude'] as num?)?.toDouble(),
  );
}

BusinessProfile businessProfileFromShopJson(
  Map<String, dynamic> shopJson, {
  String? ownerName,
  String? phone,
}) {
  return BusinessProfile(
    ownerName: ownerName ??
        shopJson['ownerName'] as String? ??
        'Owner',
    phone: phone ?? shopJson['ownerPhone'] as String? ?? '',
    shop: shopFromJson(shopJson),
  );
}

Shift shiftFromJson(Map<String, dynamic> json) {
  final date = json['shiftDate'] as String;
  return Shift(
    id: json['id'] as String,
    role: json['roleTitle'] as String,
    shop: Shop(
      name: json['shopName'] as String,
      type: ShopType.grocery,
      address: '',
      locality: '',
    ),
    date: parseDate(date),
    startTime: parseTimeOnDate(date, json['startTime'] as String),
    endTime: parseTimeOnDate(date, json['endTime'] as String),
    payInr: json['payInr'] as int,
    skills: json['skillsRequired'] as String? ?? '',
    genderPreference: parseGenderPreference(json['genderPreference'] as String),
    status: parseShiftStatus(json['status'] as String),
    isUrgent: json['urgent'] as bool? ?? false,
    assignedWorkerName: json['assignedWorkerName'] as String?,
    interestedWorkerCount: json['interestedWorkerCount'] as int? ?? 0,
  );
}

WorkerCandidate candidateFromJson(Map<String, dynamic> json) {
  return WorkerCandidate(
    id: json['workerId'] as String,
    name: json['workerName'] as String? ?? 'Worker',
    rating: (json['rating'] as num?)?.toDouble() ?? 0,
    completedShifts: json['completedShifts'] as int? ?? 0,
    distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 0,
    isVerified: json['verified'] as bool? ?? false,
    hasAccepted: true,
  );
}

String shopTypeToApi(ShopType type) => type.name.toUpperCase();

String genderPreferenceToApi(GenderPreference gender) =>
    gender.name.toUpperCase();

String formatDateForApi(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

String formatTimeForApi(DateTime dateTime) {
  final hour = dateTime.hour.toString().padLeft(2, '0');
  final minute = dateTime.minute.toString().padLeft(2, '0');
  return '$hour:$minute:00';
}
