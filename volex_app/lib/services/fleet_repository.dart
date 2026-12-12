import '../models/fleet.dart';
import '../models/vehicle_type.dart';

class FleetException implements Exception {
  const FleetException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Vehicles, drivers and the vehicle ↔ driver mapping (admin feature).
abstract class FleetRepository {
  Stream<List<Vehicle>> watchVehicles();

  Stream<List<DriverProfile>> watchDrivers();

  Stream<DriverProfile?> watchDriver(String userId);

  Future<DriverProfile?> getDriver(String userId);

  Future<void> addVehicle({
    required String plate,
    required String model,
    required VehicleType type,
  });

  /// Admin approves / suspends a driver.
  Future<void> setDriverStatus(String userId, DriverStatus status);

  /// Maps a vehicle to a driver. Pass `null` to unassign.
  /// A vehicle can only belong to one driver at a time.
  Future<void> assignVehicle(String userId, String? vehicleId);

  /// Driver goes online / offline.
  Future<void> setAvailability(String userId, bool available);
}
