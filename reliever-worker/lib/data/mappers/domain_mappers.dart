import '../../core/validation/phone_validation.dart';
import '../../models/models.dart';

String normalizePhone(String phone) => PhoneValidation.normalize(phone);

BusinessType parseBusinessType(String value) {
  final normalized = value.toUpperCase();
  return BusinessType.values.firstWhere(
    (t) => t.name.toUpperCase() == normalized,
    orElse: () => BusinessType.grocery,
  );
}

String businessTypeToApi(BusinessType type) => type.name.toUpperCase();

HomeServiceType? parseHomeServiceType(String? value) {
  if (value == null) return null;
  final normalized = value.toUpperCase();
  return switch (normalized) {
    'COOKING' => HomeServiceType.cooking,
    'CLEANING' => HomeServiceType.cleaning,
    'ELDERLY_CARE' => HomeServiceType.elderlyCare,
    'CHILDCARE' => HomeServiceType.childcare,
    'ERRANDS' => HomeServiceType.errands,
    'PLUMBING' => HomeServiceType.plumbing,
    'ELECTRICIAN' => HomeServiceType.electrician,
    'APPLIANCE_REPAIR' => HomeServiceType.applianceRepair,
    'PEST_CONTROL' => HomeServiceType.pestControl,
    'LAUNDRY' => HomeServiceType.laundry,
    'GARDENING' => HomeServiceType.gardening,
    'SOLAR_REPAIR' => HomeServiceType.solarRepair,
    'STOVE_REPAIR' => HomeServiceType.stoveRepair,
    'SOFA_CLEANING' => HomeServiceType.sofaCleaning,
    'CAR_CLEANING' => HomeServiceType.carCleaning,
    'SUMP_TANK_CLEANING' => HomeServiceType.sumpTankCleaning,
    _ => null,
  };
}

String homeServiceTypeToApi(HomeServiceType type) => switch (type) {
      HomeServiceType.cooking => 'COOKING',
      HomeServiceType.cleaning => 'CLEANING',
      HomeServiceType.elderlyCare => 'ELDERLY_CARE',
      HomeServiceType.childcare => 'CHILDCARE',
      HomeServiceType.errands => 'ERRANDS',
      HomeServiceType.plumbing => 'PLUMBING',
      HomeServiceType.electrician => 'ELECTRICIAN',
      HomeServiceType.applianceRepair => 'APPLIANCE_REPAIR',
      HomeServiceType.pestControl => 'PEST_CONTROL',
      HomeServiceType.laundry => 'LAUNDRY',
      HomeServiceType.gardening => 'GARDENING',
      HomeServiceType.solarRepair => 'SOLAR_REPAIR',
      HomeServiceType.stoveRepair => 'STOVE_REPAIR',
      HomeServiceType.sofaCleaning => 'SOFA_CLEANING',
      HomeServiceType.carCleaning => 'CAR_CLEANING',
      HomeServiceType.sumpTankCleaning => 'SUMP_TANK_CLEANING',
    };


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

WorkerVehicle parseWorkerVehicle(String? value) {
  if (value == null) return WorkerVehicle.bike;
  final normalized = value.toUpperCase();
  return WorkerVehicle.values.firstWhere(
    (v) => v.name.toUpperCase() == normalized,
    orElse: () => WorkerVehicle.bike,
  );
}

String workerVehicleToApi(WorkerVehicle vehicle) => vehicle.name.toUpperCase();

AadhaarVerificationStatus parseAadhaarStatus(String? value) {
  return switch ((value ?? '').toUpperCase()) {
    'SUBMITTED' => AadhaarVerificationStatus.submitted,
    'VERIFIED' => AadhaarVerificationStatus.verified,
    'REJECTED' => AadhaarVerificationStatus.rejected,
    _ => AadhaarVerificationStatus.notSubmitted,
  };
}

/// Parses API LocalTime (`20:00:00` / `20:00`) to minutes from midnight.
int? parseLocalTimeMinutes(String? value) {
  if (value == null || value.isEmpty) return null;
  final parts = value.split(':');
  if (parts.length < 2) return null;
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) return null;
  return hour * 60 + minute;
}

String? localTimeMinutesToApi(int? minutes) {
  if (minutes == null) return null;
  final hour = (minutes ~/ 60).clamp(0, 23);
  final minute = (minutes % 60).clamp(0, 59);
  return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}:00';
}

String formatAvailableUntil(int? minutes) {
  if (minutes == null) return '—';
  final hour24 = minutes ~/ 60;
  final minute = minutes % 60;
  final period = hour24 >= 12 ? 'PM' : 'AM';
  final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  if (minute == 0) return '$hour12 $period';
  return '$hour12:${minute.toString().padLeft(2, '0')} $period';
}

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
      .map((e) => parseBusinessType(e as String))
      .toList();
  final homeCategories = (json['preferredHomeCategories'] as List<dynamic>? ?? [])
      .map((e) => parseHomeServiceType(e.toString()))
      .whereType<HomeServiceType>()
      .toList();
  return WorkerProfile(
    userId: json['userId'].toString(),
    fullName: json['fullName'] as String? ?? '',
    phone: json['phone'] as String? ?? '',
    skills: json['skills'] as String? ?? '',
    preferredCategories: categories,
    preferredHomeCategories: homeCategories,
    gender: parseWorkerGender(json['gender'] as String?),
    availabilityStatus: parseAvailability(
      json['availabilityStatus'] as String? ?? 'UNAVAILABLE',
    ),
    availableUntilMinutes: parseLocalTimeMinutes(json['availableUntil'] as String?),
    vehicle: parseWorkerVehicle(json['vehicle'] as String?),
    ratingAvg: (json['ratingAvg'] as num?)?.toDouble() ?? 0,
    completedShifts: json['completedShifts'] as int? ?? 0,
    workRadiusKm: json['workRadiusKm'] as int? ?? 5,
    latitude: (json['latitude'] as num?)?.toDouble(),
    longitude: (json['longitude'] as num?)?.toDouble(),
    locationLabel: json['locationLabel'] as String?,
    profilePhotoUrl: json['profilePhotoUrl'] as String?,
    hasAadhaar: json['hasAadhaar'] as bool? ?? false,
    aadhaarVerificationStatus: parseAadhaarStatus(
      json['aadhaarVerificationStatus'] as String?,
    ),
  );
}

JobCard jobCardFromJson(Map<String, dynamic> json) {
  final date = json['shiftDate'] as String;
  final businessTypeRaw = json['businessType'] as String?;
  return JobCard(
    id: json['id'].toString(),
    roleTitle: json['roleTitle'] as String,
    businessName: json['businessName'] as String,
    businessType:
        businessTypeRaw == null ? null : parseBusinessType(businessTypeRaw),
    homeServiceType: parseHomeServiceType(json['homeServiceType'] as String?),
    homeJob: json['homeJob'] as bool? ?? false,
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
    invited: json['invited'] as bool? ?? false,
  );
}

JobDetail jobDetailFromJson(Map<String, dynamic> json) {
  final date = json['shiftDate'] as String;
  final businessTypeRaw = json['businessType'] as String?;
  return JobDetail(
    id: json['id'].toString(),
    roleTitle: json['roleTitle'] as String,
    businessName: json['businessName'] as String,
    businessType:
        businessTypeRaw == null ? null : parseBusinessType(businessTypeRaw),
    homeServiceType: parseHomeServiceType(json['homeServiceType'] as String?),
    homeJob: json['homeJob'] as bool? ?? false,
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
    invited: json['invited'] as bool? ?? false,
    addressLine: json['addressLine'] as String? ?? '',
    businessLatitude: (json['businessLatitude'] as num?)?.toDouble(),
    businessLongitude: (json['businessLongitude'] as num?)?.toDouble(),
  );
}

MyShift myShiftFromJson(Map<String, dynamic> json) {
  final date = json['shiftDate'] as String;
  final businessTypeRaw = json['businessType'] as String?;
  return MyShift(
    id: json['id'].toString(),
    roleTitle: json['roleTitle'] as String,
    businessName: json['businessName'] as String,
    businessType:
        businessTypeRaw == null ? null : parseBusinessType(businessTypeRaw),
    locality: json['locality'] as String? ?? '',
    shiftDate: parseDate(date),
    startTime: parseTimeOnDate(date, json['startTime'] as String),
    endTime: parseTimeOnDate(date, json['endTime'] as String),
    payInr: json['payInr'] as int,
    urgent: json['urgent'] as bool? ?? false,
    status: parseShiftStatus(json['status'] as String),
    workerRelation: json['workerRelation'] as String? ?? 'INTERESTED',
    paymentStatus: json['paymentStatus'] as String? ?? 'PENDING',
    lateArrival: json['lateArrival'] as bool? ?? false,
    businessRatingStars: (json['businessRatingStars'] as num?)?.toInt(),
    workerRatingStars: (json['workerRatingStars'] as num?)?.toInt(),
  );
}

LiveAvailability liveAvailabilityFromJson(Map<String, dynamic> json) {
  return LiveAvailability(
    businessesSearching: json['businessesSearching'] as int? ?? 0,
    matchingYourSkills: json['matchingYourSkills'] as int? ?? 0,
    estimatedNextJobMinutes: json['estimatedNextJobMinutes'] as int? ?? 55,
  );
}
