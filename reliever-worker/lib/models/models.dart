enum ShopType {
  grocery('Grocery Store'),
  pharmacy('Pharmacy'),
  bakery('Bakery'),
  restaurant('Restaurant'),
  salon('Salon'),
  retail('Retail'),
  warehouse('Warehouse');

  const ShopType(this.label);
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
  cancelled('Cancelled');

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
  });

  final String userId;
  final String fullName;
  final String phone;
  final String skills;
  final List<ShopType> preferredCategories;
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
}

class JobCard {
  const JobCard({
    required this.id,
    required this.roleTitle,
    required this.shopName,
    required this.shopType,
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
    this.distanceKm,
  });

  final String id;
  final String roleTitle;
  final String shopName;
  final ShopType shopType;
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
  final double? distanceKm;

  Duration get duration => endTime.difference(startTime);
}

class JobDetail extends JobCard {
  const JobDetail({
    required super.id,
    required super.roleTitle,
    required super.shopName,
    required super.shopType,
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
    super.distanceKm,
    required this.addressLine,
    this.shopLatitude,
    this.shopLongitude,
  });

  final String addressLine;
  final double? shopLatitude;
  final double? shopLongitude;
}

class MyShift {
  const MyShift({
    required this.id,
    required this.roleTitle,
    required this.shopName,
    required this.shopType,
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
    this.shopRatingStars,
    this.workerRatingStars,
  });

  final String id;
  final String roleTitle;
  final String shopName;
  final ShopType shopType;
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
  final int? shopRatingStars;
  final int? workerRatingStars;

  bool get isActiveAssignment =>
      workerRelation.toUpperCase() == 'ASSIGNED' &&
      (status == ShiftStatus.assigned ||
          status == ShiftStatus.enRoute ||
          status == ShiftStatus.checkedIn ||
          (status == ShiftStatus.completed && shopRatingStars == null));
}

class JobFilters {
  const JobFilters({
    this.category,
    this.maxDistanceKm,
    this.minPay,
    this.urgentOnly = false,
  });

  final ShopType? category;
  final int? maxDistanceKm;
  final int? minPay;
  final bool urgentOnly;

  JobFilters copyWith({
    ShopType? category,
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
