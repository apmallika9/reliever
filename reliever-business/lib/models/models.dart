enum BusinessType {
  grocery('Grocery Store'),
  pharmacy('Pharmacy'),
  bakery('Bakery'),
  restaurant('Restaurant'),
  salon('Salon'),
  retail('Retail'),
  warehouse('Warehouse');

  const BusinessType(this.label);
  final String label;
}

enum GenderPreference {
  any('Any'),
  male('Male'),
  female('Female');

  const GenderPreference(this.label);
  final String label;
}

enum ExperienceRequired {
  none('No experience'),
  onePlus('1+ years'),
  twoPlus('2+ years'),
  fivePlus('5+ years');

  const ExperienceRequired(this.label);
  final String label;

  static ExperienceRequired fromStored(String? value) {
    if (value == null || value.isEmpty) {
      return ExperienceRequired.none;
    }
    for (final option in ExperienceRequired.values) {
      if (option.label == value) {
        return option;
      }
    }
    final normalized = value.trim().toLowerCase();
    return switch (normalized) {
      '1' || '1 year' || '1 years' => ExperienceRequired.onePlus,
      '2' || '2 year' || '2 years' => ExperienceRequired.twoPlus,
      '5' || '5 year' || '5 years' => ExperienceRequired.fivePlus,
      '0' || 'none' || 'no experience' => ExperienceRequired.none,
      _ => ExperienceRequired.none,
    };
  }
}

enum ShiftStatus {
  posted('Open'),
  matching('Finding nearby workers…'),
  assigned('Worker assigned'),
  enRoute('Worker en route'),
  checkedIn('Worker checked in'),
  completed('Completed'),
  cancelled('Cancelled'),
  expired('Expired');

  const ShiftStatus(this.label);
  final String label;

  /// Shorter label for compact status chips.
  String get chipLabel => switch (this) {
        ShiftStatus.matching => 'Finding workers…',
        _ => label,
      };
}

class Business {
  const Business({
    required this.name,
    required this.type,
    required this.address,
    required this.locality,
    this.latitude,
    this.longitude,
  });

  final String name;
  final BusinessType type;
  final String address;
  final String locality;
  final double? latitude;
  final double? longitude;
}

class WorkerCandidate {
  const WorkerCandidate({
    required this.id,
    required this.name,
    required this.rating,
    required this.completedShifts,
    required this.distanceKm,
    required this.isVerified,
    required this.hasAccepted,
    this.badges = const [],
    this.reliabilityScore = 0,
  });

  final String id;
  final String name;
  final double rating;
  final int completedShifts;
  final double distanceKm;
  final bool isVerified;
  final bool hasAccepted;
  final List<String> badges;
  final int reliabilityScore;
}

class Shift {
  const Shift({
    required this.id,
    required this.role,
    required this.business,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.payInr,
    required this.skills,
    required this.genderPreference,
    required this.status,
    this.isUrgent = false,
    this.assignedWorkerName,
    this.candidates = const [],
    this.interestedWorkerCount = 0,
    this.nearbyWorkerCount,
    this.expectedMatchMinutes,
    this.estimatedArrivalMinutes,
    this.startOtp,
    this.endOtp,
    this.paymentStatus = 'PENDING',
    this.lateArrival = false,
    this.workerRatingStars,
    this.businessRatingStars,
    this.businessInvite = false,
    this.invitedWorkerName,
  });

  final String id;
  final String role;
  final Business business;
  final DateTime date;
  final DateTime startTime;
  final DateTime endTime;
  final int payInr;
  final String skills;
  final GenderPreference genderPreference;
  final ShiftStatus status;
  final bool isUrgent;
  final String? assignedWorkerName;
  final List<WorkerCandidate> candidates;
  final int interestedWorkerCount;
  final int? nearbyWorkerCount;
  final int? expectedMatchMinutes;
  final int? estimatedArrivalMinutes;
  final String? startOtp;
  final String? endOtp;
  final String paymentStatus;
  final bool lateArrival;
  final int? workerRatingStars;
  final int? businessRatingStars;
  final bool businessInvite;
  final String? invitedWorkerName;

  Duration get duration => endTime.difference(startTime);

  int get totalPayInr {
    if (duration.isNegative) return 0;
    return (payInr * duration.inMinutes / 60).round();
  }

  Shift copyWith({
    ShiftStatus? status,
    String? assignedWorkerName,
    List<WorkerCandidate>? candidates,
    int? interestedWorkerCount,
    int? nearbyWorkerCount,
    int? expectedMatchMinutes,
    int? estimatedArrivalMinutes,
    String? startOtp,
    String? endOtp,
    String? paymentStatus,
    bool? lateArrival,
    int? workerRatingStars,
    int? businessRatingStars,
    bool? businessInvite,
    String? invitedWorkerName,
  }) {
    return Shift(
      id: id,
      role: role,
      business: business,
      date: date,
      startTime: startTime,
      endTime: endTime,
      payInr: payInr,
      skills: skills,
      genderPreference: genderPreference,
      status: status ?? this.status,
      isUrgent: isUrgent,
      assignedWorkerName: assignedWorkerName ?? this.assignedWorkerName,
      candidates: candidates ?? this.candidates,
      interestedWorkerCount: interestedWorkerCount ?? this.interestedWorkerCount,
      nearbyWorkerCount: nearbyWorkerCount ?? this.nearbyWorkerCount,
      expectedMatchMinutes: expectedMatchMinutes ?? this.expectedMatchMinutes,
      estimatedArrivalMinutes:
          estimatedArrivalMinutes ?? this.estimatedArrivalMinutes,
      startOtp: startOtp ?? this.startOtp,
      endOtp: endOtp ?? this.endOtp,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      lateArrival: lateArrival ?? this.lateArrival,
      workerRatingStars: workerRatingStars ?? this.workerRatingStars,
      businessRatingStars: businessRatingStars ?? this.businessRatingStars,
      businessInvite: businessInvite ?? this.businessInvite,
      invitedWorkerName: invitedWorkerName ?? this.invitedWorkerName,
    );
  }
}

class BusinessProfile {
  const BusinessProfile({
    required this.ownerName,
    required this.phone,
    required this.business,
  });

  final String ownerName;
  final String phone;
  final Business business;
}

class MatchingInsights {
  const MatchingInsights({
    this.estimatedArrivalMinutes,
    this.arrivalShiftRole,
    this.arrivalShiftId,
    this.nearbyWorkerCount = 0,
    this.likelyMatchMinutes,
    this.matchShiftRole,
    this.matchShiftId,
    this.verifiedWorkersOnline = 0,
    this.averageResponseMinutes,
    this.averageArrivalMinutes,
    this.categoryWorkersAvailable = 0,
    this.generalWorkersAvailable = 0,
    this.businessCategoryLabel = 'Worker',
    this.shiftCompletionPercent,
    this.requestAcceptPercent,
    this.nearbyInviteActive = false,
    this.nearbyInvitePendingCount = 0,
    this.nearbyInviteDeclinedCount = 0,
    this.nearbyInviteWorkerName,
  });

  final int? estimatedArrivalMinutes;
  final String? arrivalShiftRole;
  final String? arrivalShiftId;
  final int nearbyWorkerCount;
  final int? likelyMatchMinutes;
  final String? matchShiftRole;
  final String? matchShiftId;
  final int verifiedWorkersOnline;
  final int? averageResponseMinutes;
  final int? averageArrivalMinutes;
  final int categoryWorkersAvailable;
  final int generalWorkersAvailable;
  final String businessCategoryLabel;
  final int? shiftCompletionPercent;
  final int? requestAcceptPercent;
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
    required this.categoryMatch,
    this.openToAny = false,
    this.badges = const [],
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
  final bool openToAny;
  final List<String> badges;
  final bool invitePending;
  final String? inviteShiftId;
  final bool inviteDeclined;
}

class SearchProgress {
  const SearchProgress({
    required this.shiftId,
    required this.roleTitle,
    required this.status,
    this.isUrgent = false,
    this.workersNotified = 0,
    this.workersViewed = 0,
    this.workersAccepted = 0,
    this.searching = true,
  });

  final String shiftId;
  final String roleTitle;
  final ShiftStatus status;
  final bool isUrgent;
  final int workersNotified;
  final int workersViewed;
  final int workersAccepted;
  final bool searching;
}
