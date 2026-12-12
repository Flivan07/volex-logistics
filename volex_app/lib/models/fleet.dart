import 'vehicle_type.dart';

/// Matches the `vehicles` table in the ERD.
class Vehicle {
  const Vehicle({
    required this.id,
    required this.plate,
    required this.model,
    required this.type,
    this.assignedDriverId,
    this.assignedDriverName,
    this.isActive = true,
  });

  final String id;
  final String plate;
  final String model;
  final VehicleType type;
  final String? assignedDriverId;
  final String? assignedDriverName;
  final bool isActive;

  bool get isAssigned => assignedDriverId != null;

  Map<String, dynamic> toMap() => {
        'plate_number': plate,
        'model': model,
        'vehicle_type': type.name,
        'assigned_driver_id': assignedDriverId,
        'assigned_driver_name': assignedDriverName,
        'is_active': isActive,
      };

  factory Vehicle.fromMap(String id, Map<String, dynamic> m) => Vehicle(
        id: id,
        plate: (m['plate_number'] as String?) ?? '',
        model: (m['model'] as String?) ?? '',
        type: VehicleType.fromValue(m['vehicle_type'] as String?),
        assignedDriverId: m['assigned_driver_id'] as String?,
        assignedDriverName: m['assigned_driver_name'] as String?,
        isActive: (m['is_active'] as bool?) ?? true,
      );

  Vehicle copyWith({
    String? assignedDriverId,
    String? assignedDriverName,
    bool clearDriver = false,
  }) =>
      Vehicle(
        id: id,
        plate: plate,
        model: model,
        type: type,
        assignedDriverId:
            clearDriver ? null : (assignedDriverId ?? this.assignedDriverId),
        assignedDriverName: clearDriver
            ? null
            : (assignedDriverName ?? this.assignedDriverName),
        isActive: isActive,
      );
}

/// Matches `driver_profiles.status` in the ERD.
enum DriverStatus {
  pending('pending', 'Pending approval'),
  approved('approved', 'Approved'),
  suspended('suspended', 'Suspended');

  const DriverStatus(this.value, this.label);
  final String value;
  final String label;

  static DriverStatus fromValue(String? v) => DriverStatus.values.firstWhere(
        (s) => s.value == v,
        orElse: () => DriverStatus.pending,
      );
}

/// Matches the `driver_profiles` table in the ERD.
class DriverProfile {
  const DriverProfile({
    required this.userId,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.status,
    required this.isAvailable,
    this.licenseNumber = '',
    this.vehicleId,
    this.vehiclePlate,
    this.vehicleType,
  });

  final String userId;
  final String fullName;
  final String email;
  final String phone;
  final DriverStatus status;
  final bool isAvailable;
  final String licenseNumber;
  final String? vehicleId;
  final String? vehiclePlate;
  final VehicleType? vehicleType;

  bool get isApproved => status == DriverStatus.approved;
  bool get hasVehicle => vehicleId != null;

  factory DriverProfile.fromMap(String id, Map<String, dynamic> m) =>
      DriverProfile(
        userId: id,
        fullName: (m['full_name'] as String?) ?? 'Driver',
        email: (m['email'] as String?) ?? '',
        phone: (m['phone'] as String?) ?? '',
        status: DriverStatus.fromValue(m['status'] as String?),
        isAvailable: (m['is_available'] as bool?) ?? false,
        licenseNumber: (m['license_number'] as String?) ?? '',
        vehicleId: m['vehicle_id'] as String?,
        vehiclePlate: m['vehicle_plate'] as String?,
        vehicleType: m['vehicle_type'] == null
            ? null
            : VehicleType.fromValue(m['vehicle_type'] as String?),
      );

  DriverProfile copyWith({
    DriverStatus? status,
    bool? isAvailable,
    String? vehicleId,
    String? vehiclePlate,
    VehicleType? vehicleType,
    bool clearVehicle = false,
  }) =>
      DriverProfile(
        userId: userId,
        fullName: fullName,
        email: email,
        phone: phone,
        status: status ?? this.status,
        isAvailable: isAvailable ?? this.isAvailable,
        licenseNumber: licenseNumber,
        vehicleId: clearVehicle ? null : (vehicleId ?? this.vehicleId),
        vehiclePlate: clearVehicle ? null : (vehiclePlate ?? this.vehiclePlate),
        vehicleType: clearVehicle ? null : (vehicleType ?? this.vehicleType),
      );
}
