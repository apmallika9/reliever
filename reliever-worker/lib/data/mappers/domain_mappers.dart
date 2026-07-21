import '../../core/validation/phone_validation.dart';
import '../../models/models.dart';

String normalizePhone(String phone) => PhoneValidation.normalize(phone);

ShopType parseShopType(String value) {
  final normalized = value.toUpperCase();
  return ShopType.values.firstWhere(
    (t) => t.name.toUpperCase() == normalized,
    orElse: () => ShopType.grocery,
  );
}

String shopTypeToApi(ShopType type) => type.name.toUpperCase();

WorkerGender parseWorkerGender(String? value) {
  if (value == null) return WorkerGender.unspecified;
  final normalized = value.toUpperCase();
  return WorkerGender.values.firstWhere(
    (g) => g.name.toUpperCase() == normalized,
    orElse: () => WorkerGender.unspecified,
  );
}

String workerGenderToApi(WorkerGender gender) => gender.name.toUpperCase();

AvailabilityStatus parseAvailability(String value) {
  return switch (value.toUpperCase()) {
    'AVAILABLE' => AvailabilityStatus.available,
    'AVAILABLE_NOW' => AvailabilityStatus.availableNow,
    _ => AvailabilityStatus.unavailable,
  };
}

String availabilityToApi(AvailabilityStatus status) => switch (status) {
      AvailabilityStatus.available => 'AVAILABLE',
      AvailabilityStatus.unavailable => 'UNAVAILABLE',
      AvailabilityStatus.availableNow => 'AVAILABLE_NOW',
    };

ShiftStatus parseShiftStatus(String value) {
  final normalized = value.toUpperCase();
  return ShiftStatus.values.firstWhere(
    (s) {
      final name = switch (s) {
        ShiftStatus.enRoute => 'EN_ROUTE',
        ShiftStatus.checkedIn => 'CHECKED_IN',
        _ => s.name.toUpperCase(),
      };
      return name == normalized;
    },
    orElse: () => ShiftStatus.matching,
  );
}

GenderPreference parseGenderPreference(String value) {
  final normalized = value.toUpperCase();
  return GenderPreference.values.firstWhere(
    (g) => g.name.toUpperCase() == normalized,
    orElse: () => GenderPreference.any,
  );
}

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

WorkerProfile profileFromJson(Map<String, dynamic> json) {
  final categories = (json['preferredCategories'] as List<dynamic>? ?? [])
      .map((e) => parseShopType(e as String))
      .toList();
  return WorkerProfile(
    userId: json['userId'].toString(),
    fullName: json['fullName'] as String? ?? '',
    phone: json['phone'] as String? ?? '',
    skills: json['skills'] as String? ?? '',
    preferredCategories: categories,
    gender: parseWorkerGender(json['gender'] as String?),
    availabilityStatus: parseAvailability(
      json['availabilityStatus'] as String? ?? 'UNAVAILABLE',
    ),
    ratingAvg: (json['ratingAvg'] as num?)?.toDouble() ?? 0,
    completedShifts: json['completedShifts'] as int? ?? 0,
    workRadiusKm: json['workRadiusKm'] as int? ?? 5,
    latitude: (json['latitude'] as num?)?.toDouble(),
    longitude: (json['longitude'] as num?)?.toDouble(),
    locationLabel: json['locationLabel'] as String?,
  );
}

JobCard jobCardFromJson(Map<String, dynamic> json) {
  final date = json['shiftDate'] as String;
  return JobCard(
    id: json['id'].toString(),
    roleTitle: json['roleTitle'] as String,
    shopName: json['shopName'] as String,
    shopType: parseShopType(json['shopType'] as String),
    locality: json['locality'] as String? ?? '',
    shiftDate: parseDate(date),
    startTime: parseTimeOnDate(date, json['startTime'] as String),
    endTime: parseTimeOnDate(date, json['endTime'] as String),
    payInr: json['payInr'] as int,
    skillsRequired: json['skillsRequired'] as String? ?? '',
    genderPreference: parseGenderPreference(
      json['genderPreference'] as String? ?? 'ANY',
    ),
    urgent: json['urgent'] as bool? ?? false,
    status: parseShiftStatus(json['status'] as String),
    distanceKm: (json['distanceKm'] as num?)?.toDouble(),
    interested: json['interested'] as bool? ?? false,
  );
}

JobDetail jobDetailFromJson(Map<String, dynamic> json) {
  final date = json['shiftDate'] as String;
  return JobDetail(
    id: json['id'].toString(),
    roleTitle: json['roleTitle'] as String,
    shopName: json['shopName'] as String,
    shopType: parseShopType(json['shopType'] as String),
    locality: json['locality'] as String? ?? '',
    shiftDate: parseDate(date),
    startTime: parseTimeOnDate(date, json['startTime'] as String),
    endTime: parseTimeOnDate(date, json['endTime'] as String),
    payInr: json['payInr'] as int,
    skillsRequired: json['skillsRequired'] as String? ?? '',
    genderPreference: parseGenderPreference(
      json['genderPreference'] as String? ?? 'ANY',
    ),
    urgent: json['urgent'] as bool? ?? false,
    status: parseShiftStatus(json['status'] as String),
    distanceKm: (json['distanceKm'] as num?)?.toDouble(),
    interested: json['interested'] as bool? ?? false,
    addressLine: json['addressLine'] as String? ?? '',
    shopLatitude: (json['shopLatitude'] as num?)?.toDouble(),
    shopLongitude: (json['shopLongitude'] as num?)?.toDouble(),
  );
}

MyShift myShiftFromJson(Map<String, dynamic> json) {
  final date = json['shiftDate'] as String;
  return MyShift(
    id: json['id'].toString(),
    roleTitle: json['roleTitle'] as String,
    shopName: json['shopName'] as String,
    shopType: parseShopType(json['shopType'] as String),
    locality: json['locality'] as String? ?? '',
    shiftDate: parseDate(date),
    startTime: parseTimeOnDate(date, json['startTime'] as String),
    endTime: parseTimeOnDate(date, json['endTime'] as String),
    payInr: json['payInr'] as int,
    urgent: json['urgent'] as bool? ?? false,
    status: parseShiftStatus(json['status'] as String),
    workerRelation: json['workerRelation'] as String? ?? 'INTERESTED',
  );
}
