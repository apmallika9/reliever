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

enum GenderPreference {
  any('Any'),
  male('Male'),
  female('Female');

  const GenderPreference(this.label);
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

class Shop {
  const Shop({
    required this.name,
    required this.type,
    required this.address,
    required this.locality,
    this.latitude,
    this.longitude,
  });

  final String name;
  final ShopType type;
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
  });

  final String id;
  final String name;
  final double rating;
  final int completedShifts;
  final double distanceKm;
  final bool isVerified;
  final bool hasAccepted;
}

class Shift {
  const Shift({
    required this.id,
    required this.role,
    required this.shop,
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
  });

  final String id;
  final String role;
  final Shop shop;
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

  Duration get duration => endTime.difference(startTime);

  Shift copyWith({
    ShiftStatus? status,
    String? assignedWorkerName,
    List<WorkerCandidate>? candidates,
    int? interestedWorkerCount,
  }) {
    return Shift(
      id: id,
      role: role,
      shop: shop,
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
    );
  }
}

class BusinessProfile {
  const BusinessProfile({
    required this.ownerName,
    required this.phone,
    required this.shop,
  });

  final String ownerName;
  final String phone;
  final Shop shop;
}
