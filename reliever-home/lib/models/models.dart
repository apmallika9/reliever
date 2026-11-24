enum HomeServiceType {
  cooking('Cooking'),
  cleaning('Cleaning'),
  elderlyCare('Elderly care'),
  childcare('Childcare'),
  errands('Errands'),
  plumbing('Plumbing'),
  electrician('Electrician'),
  applianceRepair('Appliance repair'),
  pestControl('Pest control'),
  laundry('Laundry'),
  gardening('Gardening'),
  solarRepair('Solar repair'),
  stoveRepair('Stove repair'),
  sofaCleaning('Sofa cleaning'),
  carCleaning('Car cleaning'),
  sumpTankCleaning('Sump & tank cleaning');

  const HomeServiceType(this.label);
  final String label;

  static HomeServiceType? tryParse(String? value) {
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

  String get apiValue => switch (this) {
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
}

class HomeProfile {
  const HomeProfile({
    required this.id,
    required this.displayName,
    required this.addressLine,
    required this.locality,
    required this.fullName,
    required this.phone,
    this.latitude,
    this.longitude,
  });

  final String id;
  final String displayName;
  final String addressLine;
  final String locality;
  final String fullName;
  final String phone;
  final double? latitude;
  final double? longitude;
}

class HomeMatchingInsights {
  const HomeMatchingInsights({
    this.verifiedWorkersOnline = 0,
    this.averageResponseMinutes,
    this.averageArrivalMinutes,
    this.homeWorkersAvailable = 0,
    this.nearbyInviteActive = false,
    this.nearbyInvitePendingCount = 0,
    this.nearbyInviteDeclinedCount = 0,
    this.nearbyInviteWorkerName,
  });

  final int verifiedWorkersOnline;
  final int? averageResponseMinutes;
  final int? averageArrivalMinutes;
  final int homeWorkersAvailable;
  final bool nearbyInviteActive;
  final int nearbyInvitePendingCount;
  final int nearbyInviteDeclinedCount;
  final String? nearbyInviteWorkerName;
}

class NearbyWorker {
  const NearbyWorker({
    required this.workerId,
    required this.fullName,
    required this.roleHeadline,
    this.skillsSummary = '',
    required this.distanceKm,
    required this.etaMinutes,
    required this.ratingAvg,
    required this.completedShifts,
    required this.reliabilityPercent,
    required this.verified,
    this.categoryMatch = true,
    this.badges = const [],
    this.homeCategories = const [],
    this.invitePending = false,
    this.inviteShiftId,
    this.inviteDeclined = false,
  });

  final String workerId;
  final String fullName;
  final String roleHeadline;
  final String skillsSummary;
  final double distanceKm;
  final int etaMinutes;
  final double ratingAvg;
  final int completedShifts;
  final int reliabilityPercent;
  final bool verified;
  final bool categoryMatch;
  final List<String> badges;
  final List<HomeServiceType> homeCategories;
  final bool invitePending;
  final String? inviteShiftId;
  final bool inviteDeclined;
}

enum RequestStatus {
  posted('Open'),
  matching('Finding worker…'),
  assigned('Worker assigned'),
  enRoute('Worker en route'),
  checkedIn('Worker checked in'),
  completed('Completed'),
  cancelled('Cancelled'),
  expired('Expired');

  const RequestStatus(this.label);
  final String label;

  static RequestStatus? tryParse(String? value) {
    if (value == null) return null;
    return switch (value.toUpperCase()) {
      'POSTED' => RequestStatus.posted,
      'MATCHING' => RequestStatus.matching,
      'ASSIGNED' => RequestStatus.assigned,
      'EN_ROUTE' => RequestStatus.enRoute,
      'CHECKED_IN' => RequestStatus.checkedIn,
      'COMPLETED' => RequestStatus.completed,
      'CANCELLED' => RequestStatus.cancelled,
      'EXPIRED' => RequestStatus.expired,
      _ => null,
    };
  }
}

class HomeRequest {
  const HomeRequest({
    required this.id,
    this.serviceType,
    required this.roleTitle,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.payInr,
    required this.status,
    this.assignedWorkerId,
    this.assignedWorkerName,
    this.homeInvite = false,
    this.invitedWorkerName,
  });

  final String id;
  final HomeServiceType? serviceType;
  final String roleTitle;
  final DateTime date;
  final DateTime startTime;
  final DateTime endTime;
  final int payInr;
  final RequestStatus status;
  final String? assignedWorkerId;
  final String? assignedWorkerName;
  final bool homeInvite;
  final String? invitedWorkerName;

  String get role => roleTitle;
}
