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
}

enum WorkerGender {
  male('Male'),
  female('Female'),
  other('Other'),
  unspecified('Prefer not to say');

  const WorkerGender(this.label);
  final String label;
}

enum AvailabilityStatus {
  available('Available'),
  unavailable('Unavailable'),
  availableNow('Available now');

  const AvailabilityStatus(this.label);
  final String label;
}

enum WorkerVehicle {
  bike('Bike'),
  scooter('Scooter'),
  car('Car'),
  walk('Walk'),
  none('None');

  const WorkerVehicle(this.label);
  final String label;
}

enum ShiftStatus {
  posted('Posted'),
  matching('Matching'),
  assigned('Assigned'),
  enRoute('En route'),
  checkedIn('Checked in'),
  completed('Completed'),
  cancelled('Cancelled'),
  expired('Expired');

  const ShiftStatus(this.label);
  final String label;
}

enum GenderPreference {
  any('Any'),
  male('Male'),
  female('Female');

  const GenderPreference(this.label);
  final String label;
}

class WorkerProfile {
  const WorkerProfile({
    required this.userId,
    required this.fullName,
    required this.phone,
    required this.skills,
    required this.preferredCategories,
    this.preferredHomeCategories = const [],
    required this.gender,
    required this.availabilityStatus,
    required this.ratingAvg,
    required this.completedShifts,
    required this.workRadiusKm,
    this.availableUntilMinutes,
    this.vehicle = WorkerVehicle.bike,
    this.latitude,
    this.longitude,
    this.locationLabel,
    this.profilePhotoUrl,
    this.hasAadhaar = false,
    this.aadhaarVerificationStatus = AadhaarVerificationStatus.notSubmitted,
  });

  final String userId;
  final String fullName;
  final String phone;
  final String skills;
  final List<BusinessType> preferredCategories;
  final List<HomeServiceType> preferredHomeCategories;
  final WorkerGender gender;
  final AvailabilityStatus availabilityStatus;
  final double ratingAvg;
  final int completedShifts;
  final int workRadiusKm;
  /// Minutes from midnight, local; null if not set.
  final int? availableUntilMinutes;
  final WorkerVehicle vehicle;
  final double? latitude;
  final double? longitude;
  final String? locationLabel;
  final String? profilePhotoUrl;
  final bool hasAadhaar;
  final AadhaarVerificationStatus aadhaarVerificationStatus;

  bool get isAadhaarVerified =>
      aadhaarVerificationStatus == AadhaarVerificationStatus.verified;
}

enum AadhaarVerificationStatus {
  notSubmitted('Not submitted'),
  submitted('Under review'),
  verified('Verified'),
  rejected('Rejected');

  const AadhaarVerificationStatus(this.label);
  final String label;
}

class JobCard {
  const JobCard({
    required this.id,
    required this.roleTitle,
    required this.businessName,
    this.businessType,
    this.homeServiceType,
    this.homeJob = false,
    required this.locality,
    required this.shiftDate,
    required this.startTime,
    required this.endTime,
    required this.payInr,
    required this.skillsRequired,
    required this.genderPreference,
    required this.urgent,
    required this.status,
    required this.interested,
    this.invited = false,
    this.distanceKm,
  });

  final String id;
  final String roleTitle;
  final String businessName;
  final BusinessType? businessType;
  final HomeServiceType? homeServiceType;
  final bool homeJob;
  final String locality;
  final DateTime shiftDate;
  final DateTime startTime;
  final DateTime endTime;
  final int payInr;
  final String skillsRequired;
  final GenderPreference genderPreference;
  final bool urgent;
  final ShiftStatus status;
  final bool interested;
  final bool invited;
  final double? distanceKm;

  Duration get duration => endTime.difference(startTime);
}

class JobDetail extends JobCard {
  const JobDetail({
    required super.id,
    required super.roleTitle,
    required super.businessName,
    super.businessType,
    super.homeServiceType,
    super.homeJob = false,
    required super.locality,
    required super.shiftDate,
    required super.startTime,
    required super.endTime,
    required super.payInr,
    required super.skillsRequired,
    required super.genderPreference,
    required super.urgent,
    required super.status,
    required super.interested,
    super.invited = false,
    super.distanceKm,
    required this.addressLine,
    this.businessLatitude,
    this.businessLongitude,
  });

  final String addressLine;
  final double? businessLatitude;
  final double? businessLongitude;
}

class MyShift {
  const MyShift({
    required this.id,
    required this.roleTitle,
    required this.businessName,
    this.businessType,
    required this.locality,
    required this.shiftDate,
    required this.startTime,
    required this.endTime,
    required this.payInr,
    required this.urgent,
    required this.status,
    required this.workerRelation,
    this.paymentStatus = 'PENDING',
    this.lateArrival = false,
    this.businessRatingStars,
    this.workerRatingStars,
  });

  final String id;
  final String roleTitle;
  final String businessName;
  final BusinessType? businessType;
  final String locality;
  final DateTime shiftDate;
  final DateTime startTime;
  final DateTime endTime;
  final int payInr;
  final bool urgent;
  final ShiftStatus status;
  final String workerRelation;
  final String paymentStatus;
  final bool lateArrival;
  final int? businessRatingStars;
  final int? workerRatingStars;

  bool get isActiveAssignment =>
      workerRelation.toUpperCase() == 'ASSIGNED' &&
      (status == ShiftStatus.assigned ||
          status == ShiftStatus.enRoute ||
          status == ShiftStatus.checkedIn);

  bool get needsShopRating =>
      status == ShiftStatus.completed && businessRatingStars == null;

  MyShift copyWith({
    String? id,
    String? roleTitle,
    String? businessName,
    BusinessType? businessType,
    String? locality,
    DateTime? shiftDate,
    DateTime? startTime,
    DateTime? endTime,
    int? payInr,
    bool? urgent,
    ShiftStatus? status,
    String? workerRelation,
    String? paymentStatus,
    bool? lateArrival,
    int? businessRatingStars,
    int? workerRatingStars,
    bool clearBusinessRating = false,
  }) {
    return MyShift(
      id: id ?? this.id,
      roleTitle: roleTitle ?? this.roleTitle,
      businessName: businessName ?? this.businessName,
      businessType: businessType ?? this.businessType,
      locality: locality ?? this.locality,
      shiftDate: shiftDate ?? this.shiftDate,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      payInr: payInr ?? this.payInr,
      urgent: urgent ?? this.urgent,
      status: status ?? this.status,
      workerRelation: workerRelation ?? this.workerRelation,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      lateArrival: lateArrival ?? this.lateArrival,
      businessRatingStars: clearBusinessRating
          ? null
          : (businessRatingStars ?? this.businessRatingStars),
      workerRatingStars: workerRatingStars ?? this.workerRatingStars,
    );
  }
}

class JobFilters {
  const JobFilters({
    this.category,
    this.maxDistanceKm,
    this.minPay,
    this.urgentOnly = false,
  });

  final BusinessType? category;
  final int? maxDistanceKm;
  final int? minPay;
  final bool urgentOnly;

  JobFilters copyWith({
    BusinessType? category,
    int? maxDistanceKm,
    int? minPay,
    bool? urgentOnly,
    bool clearCategory = false,
    bool clearMaxDistance = false,
    bool clearMinPay = false,
  }) {
    return JobFilters(
      category: clearCategory ? null : (category ?? this.category),
      maxDistanceKm:
          clearMaxDistance ? null : (maxDistanceKm ?? this.maxDistanceKm),
      minPay: clearMinPay ? null : (minPay ?? this.minPay),
      urgentOnly: urgentOnly ?? this.urgentOnly,
    );
  }
}

class LiveAvailability {
  const LiveAvailability({
    required this.businessesSearching,
    required this.matchingYourSkills,
    required this.estimatedNextJobMinutes,
  });

  final int businessesSearching;
  final int matchingYourSkills;
  final int estimatedNextJobMinutes;
}
