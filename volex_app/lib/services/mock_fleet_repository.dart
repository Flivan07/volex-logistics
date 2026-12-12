import 'dart:async';

import '../models/app_user.dart';
import '../models/fleet.dart';
import '../models/vehicle_type.dart';
import 'fleet_repository.dart';

/// In-memory fleet for demo mode (resets when the app restarts).
class MockFleetRepository implements FleetRepository {
  MockFleetRepository() {
    _seed();
  }

  final List<Vehicle> _vehicles = [];
  final List<DriverProfile> _drivers = [];
  final StreamController<void> _changes = StreamController<void>.broadcast();
  int _nextVehicleId = 1;

  void _seed() {
    _vehicles.addAll([
      Vehicle(
        id: 'veh-${_nextVehicleId++}',
        plate: '4521 AB',
        model: 'Toyota Hiace',
        type: VehicleType.van,
        assignedDriverId: 'demo-3',
        assignedDriverName: 'Rahim Uddin',
      ),
      Vehicle(
        id: 'veh-${_nextVehicleId++}',
        plate: '7810 MK',
        model: 'Isuzu NPR',
        type: VehicleType.truck,
        assignedDriverId: 'drv-2',
        assignedDriverName: 'Salim Al Harthy',
      ),
      Vehicle(
        id: 'veh-${_nextVehicleId++}',
        plate: '3302 RS',
        model: 'Honda CB150',
        type: VehicleType.bike,
      ),
      Vehicle(
        id: 'veh-${_nextVehicleId++}',
        plate: '9054 TQ',
        model: 'Nissan Urvan',
        type: VehicleType.van,
      ),
    ]);
    _drivers.addAll(const [
      DriverProfile(
        userId: 'demo-3',
        fullName: 'Rahim Uddin',
        email: 'driver@volex.com',
        phone: '+96890000003',
        status: DriverStatus.approved,
        isAvailable: true,
        licenseNumber: 'OM-DL-118204',
        vehicleId: 'veh-1',
        vehiclePlate: '4521 AB',
        vehicleType: VehicleType.van,
      ),
      DriverProfile(
        userId: 'drv-2',
        fullName: 'Salim Al Harthy',
        email: 'salim@volex.com',
        phone: '+96890000011',
        status: DriverStatus.approved,
        isAvailable: false,
        licenseNumber: 'OM-DL-207731',
        vehicleId: 'veh-2',
        vehiclePlate: '7810 MK',
        vehicleType: VehicleType.truck,
      ),
      DriverProfile(
        userId: 'drv-3',
        fullName: 'Arjun Nair',
        email: 'arjun@volex.com',
        phone: '+96890000012',
        status: DriverStatus.pending,
        isAvailable: false,
        licenseNumber: 'OM-DL-330915',
      ),
    ]);
  }

  /// Called by the demo auth service when someone signs up as a driver.
  void registerDriver(AppUser user) {
    if (_drivers.any((d) => d.userId == user.id)) return;
    _drivers.add(DriverProfile(
      userId: user.id,
      fullName: user.fullName,
      email: user.email,
      phone: user.phone,
      status: DriverStatus.pending,
      isAvailable: false,
    ));
    _changes.add(null);
  }

  Stream<T> _live<T>(T Function() read) async* {
    yield read();
    await for (final _ in _changes.stream) {
      yield read();
    }
  }

  Future<void> _latency() =>
      Future<void>.delayed(const Duration(milliseconds: 350));

  DriverProfile? _driver(String id) {
    for (final d in _drivers) {
      if (d.userId == id) return d;
    }
    return null;
  }

  void _putDriver(DriverProfile d) {
    final i = _drivers.indexWhere((x) => x.userId == d.userId);
    if (i == -1) throw const FleetException('Driver not found.');
    _drivers[i] = d;
  }

  @override
  Stream<List<Vehicle>> watchVehicles() => _live(() => List.of(_vehicles));

  @override
  Stream<List<DriverProfile>> watchDrivers() => _live(() => List.of(_drivers));

  @override
  Stream<DriverProfile?> watchDriver(String userId) =>
      _live(() => _driver(userId));

  @override
  Future<DriverProfile?> getDriver(String userId) async => _driver(userId);

  @override
  Future<void> addVehicle({
    required String plate,
    required String model,
    required VehicleType type,
  }) async {
    await _latency();
    final p = plate.trim().toUpperCase();
    if (_vehicles.any((v) => v.plate.toUpperCase() == p)) {
      throw const FleetException('A vehicle with this plate already exists.');
    }
    _vehicles.add(Vehicle(
      id: 'veh-${_nextVehicleId++}',
      plate: p,
      model: model.trim(),
      type: type,
    ));
    _changes.add(null);
  }

  @override
  Future<void> setDriverStatus(String userId, DriverStatus status) async {
    await _latency();
    final d = _driver(userId);
    if (d == null) throw const FleetException('Driver not found.');
    _putDriver(d.copyWith(
      status: status,
      isAvailable: status == DriverStatus.approved ? d.isAvailable : false,
    ));
    _changes.add(null);
  }

  @override
  Future<void> assignVehicle(String userId, String? vehicleId) async {
    await _latency();
    final d = _driver(userId);
    if (d == null) throw const FleetException('Driver not found.');

    // Free the driver's current vehicle.
    for (var i = 0; i < _vehicles.length; i++) {
      if (_vehicles[i].assignedDriverId == userId) {
        _vehicles[i] = _vehicles[i].copyWith(clearDriver: true);
      }
    }

    if (vehicleId == null) {
      _putDriver(d.copyWith(clearVehicle: true));
      _changes.add(null);
      return;
    }

    final vi = _vehicles.indexWhere((v) => v.id == vehicleId);
    if (vi == -1) throw const FleetException('Vehicle not found.');
    final v = _vehicles[vi];
    final otherId = v.assignedDriverId;
    if (otherId != null && otherId != userId) {
      // Take the vehicle away from its previous driver.
      final other = _driver(otherId);
      if (other != null) _putDriver(other.copyWith(clearVehicle: true));
    }
    _vehicles[vi] = v.copyWith(
      assignedDriverId: userId,
      assignedDriverName: d.fullName,
    );
    _putDriver(d.copyWith(
      vehicleId: v.id,
      vehiclePlate: v.plate,
      vehicleType: v.type,
    ));
    _changes.add(null);
  }

  @override
  Future<void> setAvailability(String userId, bool available) async {
    await _latency();
    final d = _driver(userId);
    if (d == null) throw const FleetException('Driver not found.');
    if (available && !d.isApproved) {
      throw const FleetException(
        'Your account must be approved by an admin before going online.',
      );
    }
    _putDriver(d.copyWith(isAvailable: available));
    _changes.add(null);
  }
}
