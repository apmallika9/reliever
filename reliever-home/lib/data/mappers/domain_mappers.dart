import '../../models/models.dart';

String normalizePhone(String phone) {
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  if (digits.length == 10) return '+91$digits';
  if (digits.startsWith('91') && digits.length == 12) return '+$digits';
  if (phone.trim().startsWith('+')) return phone.trim();
  return phone.trim();
}

HomeProfile homeProfileFromJson(Map<String, dynamic> json) {
  return HomeProfile(
    id: json['id'].toString(),
    displayName: json['displayName'] as String? ?? 'Home',
    addressLine: json['addressLine'] as String? ?? '',
    locality: json['locality'] as String? ?? '',
    fullName: json['fullName'] as String? ?? '',
    phone: json['phone'] as String? ?? '',
    latitude: (json['latitude'] as num?)?.toDouble(),
    longitude: (json['longitude'] as num?)?.toDouble(),
  );
}

HomeMatchingInsights matchingInsightsFromJson(Map<String, dynamic> json) {
  int? asInt(dynamic value) => (value as num?)?.toInt();
  return HomeMatchingInsights(
    verifiedWorkersOnline: asInt(json['verifiedWorkersOnline']) ?? 0,
    averageResponseMinutes: asInt(json['averageResponseMinutes']),
    averageArrivalMinutes: asInt(json['averageArrivalMinutes']),
    homeWorkersAvailable: asInt(json['homeWorkersAvailable']) ?? 0,
    nearbyInviteActive: json['nearbyInviteActive'] as bool? ?? false,
    nearbyInvitePendingCount: asInt(json['nearbyInvitePendingCount']) ?? 0,
    nearbyInviteDeclinedCount: asInt(json['nearbyInviteDeclinedCount']) ?? 0,
    nearbyInviteWorkerName: json['nearbyInviteWorkerName']?.toString(),
  );
}

NearbyWorker nearbyWorkerFromJson(Map<String, dynamic> json) {
  final cats = (json['homeCategories'] as List<dynamic>? ?? [])
      .map((e) => HomeServiceType.tryParse(e.toString()))
      .whereType<HomeServiceType>()
      .toList();
  return NearbyWorker(
    workerId: json['workerId'].toString(),
    fullName: json['fullName'] as String? ?? 'Worker',
    roleHeadline: json['roleHeadline'] as String? ?? 'Home help',
    skillsSummary: json['skillsSummary'] as String? ?? '',
    distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 0,
    etaMinutes: (json['etaMinutes'] as num?)?.toInt() ?? 0,
    ratingAvg: (json['ratingAvg'] as num?)?.toDouble() ?? 0,
    completedShifts: (json['completedShifts'] as num?)?.toInt() ?? 0,
    reliabilityPercent: (json['reliabilityPercent'] as num?)?.toInt() ?? 0,
    verified: json['verified'] as bool? ?? false,
    categoryMatch: json['categoryMatch'] as bool? ?? true,
    badges: (json['badges'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toList(),
    homeCategories: cats,
    invitePending: json['invitePending'] as bool? ?? false,
    inviteShiftId: json['inviteShiftId']?.toString(),
    inviteDeclined: json['inviteDeclined'] as bool? ?? false,
  );
}

HomeRequest homeRequestFromJson(Map<String, dynamic> json) {
  final shiftDate = json['shiftDate'] as String? ?? '';
  final startRaw = json['startTime'] as String? ?? '00:00';
  final endRaw = json['endTime'] as String? ?? '00:00';
  final dateParts = shiftDate.split('-');
  final startParts = startRaw.split(':');
  final endParts = endRaw.split(':');
  final year = int.tryParse(dateParts.elementAtOrNull(0) ?? '') ?? 1970;
  final month = int.tryParse(dateParts.elementAtOrNull(1) ?? '') ?? 1;
  final day = int.tryParse(dateParts.elementAtOrNull(2) ?? '') ?? 1;
  final startHour = int.tryParse(startParts.elementAtOrNull(0) ?? '') ?? 0;
  final startMinute = int.tryParse(startParts.elementAtOrNull(1) ?? '') ?? 0;
  final endHour = int.tryParse(endParts.elementAtOrNull(0) ?? '') ?? 0;
  final endMinute = int.tryParse(endParts.elementAtOrNull(1) ?? '') ?? 0;
  final date = DateTime(year, month, day);
  final startTime = DateTime(year, month, day, startHour, startMinute);
  final endTime = DateTime(year, month, day, endHour, endMinute);

  return HomeRequest(
    id: json['id'].toString(),
    serviceType: HomeServiceType.tryParse(json['serviceType']?.toString()),
    roleTitle: json['roleTitle'] as String? ?? 'Home help',
    date: date,
    startTime: startTime,
    endTime: endTime,
    payInr: (json['payInr'] as num?)?.toInt() ?? 0,
    status: RequestStatus.tryParse(json['status']?.toString()) ??
        RequestStatus.matching,
    assignedWorkerId: json['assignedWorkerId']?.toString(),
    assignedWorkerName: json['assignedWorkerName']?.toString(),
    homeInvite: json['homeInvite'] as bool? ?? false,
    invitedWorkerName: json['invitedWorkerName']?.toString(),
  );
}

String formatDateForApi(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

String formatTimeForApi(DateTime value) =>
    '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
