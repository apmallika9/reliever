import '../../models/models.dart';
import '../../core/validation/phone_validation.dart';

String normalizePhone(String phone) => PhoneValidation.normalize(phone);

BusinessType parseBusinessType(String value) {
  return BusinessType.values.firstWhere(
    (type) => type.name.toUpperCase() == value.toUpperCase(),
    orElse: () => BusinessType.grocery,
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

Business businessFromJson(Map<String, dynamic> json) {
  return Business(
    name: json['name'] as String,
    type: parseBusinessType(json['businessType'] as String),
    address: json['addressLine'] as String,
    locality: json['locality'] as String,
    latitude: (json['latitude'] as num?)?.toDouble(),
    longitude: (json['longitude'] as num?)?.toDouble(),
  );
}

BusinessProfile businessProfileFromJson(
  Map<String, dynamic> shopJson, {
  String? ownerName,
  String? phone,
}) {
  return BusinessProfile(
    ownerName: ownerName ??
        shopJson['ownerName'] as String? ??
        'Owner',
    phone: phone ?? shopJson['ownerPhone'] as String? ?? '',
    business: businessFromJson(shopJson),
  );
}

Shift shiftFromJson(Map<String, dynamic> json) {
  final date = json['shiftDate'] as String;
  return Shift(
    id: json['id'] as String,
    role: json['roleTitle'] as String,
    business: Business(
      name: json['businessName'] as String,
      type: BusinessType.grocery,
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
    nearbyWorkerCount: json['nearbyWorkerCount'] as int?,
    expectedMatchMinutes: json['expectedMatchMinutes'] as int?,
    estimatedArrivalMinutes: json['estimatedArrivalMinutes'] as int?,
    startOtp: json['startOtp'] as String?,
    endOtp: json['endOtp'] as String?,
    paymentStatus: json['paymentStatus'] as String? ?? 'PENDING',
    lateArrival: json['lateArrival'] as bool? ?? false,
    workerRatingStars: json['workerRatingStars'] as int?,
    businessRatingStars: json['businessRatingStars'] as int?,
    businessInvite: json['businessInvite'] as bool? ?? false,
    invitedWorkerName: json['invitedWorkerName'] as String?,
  );
}

MatchingInsights matchingInsightsFromJson(Map<String, dynamic> json) {
  int? asInt(dynamic value) => (value as num?)?.toInt();
  String? asString(dynamic value) => value?.toString();

  return MatchingInsights(
    estimatedArrivalMinutes: asInt(json['estimatedArrivalMinutes']),
    arrivalShiftRole: asString(json['arrivalShiftRole']),
    arrivalShiftId: asString(json['arrivalShiftId']),
    nearbyWorkerCount: asInt(json['nearbyWorkerCount']) ?? 0,
    likelyMatchMinutes: asInt(json['likelyMatchMinutes']),
    matchShiftRole: asString(json['matchShiftRole']),
    matchShiftId: asString(json['matchShiftId']),
    verifiedWorkersOnline: asInt(json['verifiedWorkersOnline']) ?? 0,
    averageResponseMinutes: asInt(json['averageResponseMinutes']),
    averageArrivalMinutes: asInt(json['averageArrivalMinutes']),
    categoryWorkersAvailable: asInt(json['categoryWorkersAvailable']) ?? 0,
    generalWorkersAvailable: asInt(json['generalWorkersAvailable']) ?? 0,
    businessCategoryLabel: asString(json['businessCategoryLabel']) ?? 'Worker',
    shiftCompletionPercent: asInt(json['shiftCompletionPercent']),
    requestAcceptPercent: asInt(json['requestAcceptPercent']),
    nearbyInviteActive: json['nearbyInviteActive'] as bool? ?? false,
    nearbyInvitePendingCount: asInt(json['nearbyInvitePendingCount']) ?? 0,
    nearbyInviteDeclinedCount: asInt(json['nearbyInviteDeclinedCount']) ?? 0,
    nearbyInviteWorkerName: asString(json['nearbyInviteWorkerName']),
  );
}

NearbyWorker nearbyWorkerFromJson(Map<String, dynamic> json) {
  return NearbyWorker(
    workerId: json['workerId'].toString(),
    fullName: json['fullName'] as String? ?? 'Worker',
    roleHeadline: json['roleHeadline'] as String? ?? 'Worker',
    skillsSummary: json['skillsSummary'] as String? ?? '',
    distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 0,
    etaMinutes: (json['etaMinutes'] as num?)?.toInt() ?? 0,
    ratingAvg: (json['ratingAvg'] as num?)?.toDouble() ?? 0,
    completedShifts: (json['completedShifts'] as num?)?.toInt() ?? 0,
    reliabilityPercent: (json['reliabilityPercent'] as num?)?.toInt() ?? 0,
    verified: json['verified'] as bool? ?? false,
    categoryMatch: json['categoryMatch'] as bool? ?? false,
    openToAny: json['openToAny'] as bool? ?? false,
    badges: (json['badges'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toList(),
    invitePending: json['invitePending'] as bool? ?? false,
    inviteShiftId: json['inviteShiftId']?.toString(),
    inviteDeclined: json['inviteDeclined'] as bool? ?? false,
  );
}

SearchProgress searchProgressFromJson(Map<String, dynamic> json) {
  return SearchProgress(
    shiftId: json['shiftId'] as String,
    roleTitle: json['roleTitle'] as String,
    status: parseShiftStatus(json['status'] as String),
    isUrgent: json['urgent'] as bool? ?? false,
    workersNotified: json['workersNotified'] as int? ?? 0,
    workersViewed: json['workersViewed'] as int? ?? 0,
    workersAccepted: json['workersAccepted'] as int? ?? 0,
    searching: json['searching'] as bool? ?? true,
  );
}

WorkerCandidate candidateFromJson(Map<String, dynamic> json) {
  final rating = (json['rating'] as num?)?.toDouble() ?? 0;
  final completed = json['completedShifts'] as int? ?? 0;
  final verified = json['verified'] as bool? ?? false;
  final rawBadges = (json['badges'] as List<dynamic>? ?? [])
      .map((e) => e.toString())
      .toList();
  return WorkerCandidate(
    id: json['workerId'] as String,
    name: json['workerName'] as String? ?? 'Worker',
    rating: rating,
    completedShifts: completed,
    distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 0,
    isVerified: verified,
    hasAccepted: true,
    badges: rawBadges,
    reliabilityScore: json['reliabilityScore'] as int? ??
        _estimateReliability(rating, completed),
  );
}

int _estimateReliability(double rating, int completed) {
  final effective = rating > 0 ? rating : (completed == 0 ? 5.0 : 4.5);
  final ratingPct = (effective / 5.0) * 100;
  final onTime = 100;
  final completion = 100;
  final lowCancel = 100;
  final response = completed == 0 ? 100 : 92;
  return ((onTime + completion + ratingPct + lowCancel + response) / 5)
      .round()
      .clamp(0, 100);
}

String businessTypeToApi(BusinessType type) => type.name.toUpperCase();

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
