import 'dart:async';

import '../core/geo.dart';
import '../models/app_user.dart';
import '../models/place.dart';
import '../models/shipment.dart';
import '../models/vehicle_type.dart';
import 'shipment_repository.dart';

/// In-memory demo data (resets when the app restarts).
class MockShipmentRepository implements ShipmentRepository {
  MockShipmentRepository() {
    _seed();
  }

  final List<Shipment> _items = [];
  final StreamController<void> _changes = StreamController<void>.broadcast();
  int _nextId = 1;

  // Ids of the seeded demo accounts in MockAuthService.
  static const _demoCustomerId = 'demo-2';
  static const _demoDriverId = 'demo-3';

  void _seed() {
    final now = DateTime.now();
    Shipment make({
      required String code,
      required Place from,
      required Place to,
      required String cargo,
      required double kg,
      required VehicleType vehicle,
      required ShipmentStatus status,
      required Duration age,
    }) {
      final km = roadDistanceKm(from, to);
      final created = now.subtract(age);
      final driven = status != ShipmentStatus.pending;
      return Shipment(
        id: 'shp-${_nextId++}',
        code: code,
        customerId: _demoCustomerId,
        customerName: 'Anika Rahman',
        customerPhone: '+96890000002',
        driverId: driven ? _demoDriverId : null,
        driverName: driven ? 'Rahim Uddin' : null,
        vehicle: vehicle,
        pickup: from,
        dropoff: to,
        cargoType: cargo,
        weightKg: kg,
        notes: '',
        distanceKm: km,
        estimatedMinutes: vehicle.minutesFor(km),
        estimatedFare: vehicle.fareFor(km),
        status: status,
        createdAt: created,
        history: [
          StatusEvent(ShipmentStatus.pending, created),
          if (driven)
            StatusEvent(
                ShipmentStatus.assigned, created.add(const Duration(minutes: 8))),
          if (status == ShipmentStatus.delivered) ...[
            StatusEvent(ShipmentStatus.pickedUp,
                created.add(const Duration(minutes: 35))),
            StatusEvent(ShipmentStatus.inTransit,
                created.add(const Duration(minutes: 40))),
            StatusEvent(ShipmentStatus.delivered,
                created.add(const Duration(minutes: 85))),
          ],
        ],
      );
    }

    _items.addAll([
      make(
        code: 'VX-261128-3107',
        from: placeByName('Ruwi'),
        to: placeByName('Seeb'),
        cargo: 'Documents',
        kg: 2,
        vehicle: VehicleType.bike,
        status: ShipmentStatus.delivered,
        age: const Duration(days: 7),
      ),
      make(
        code: 'VX-261205-5520',
        from: placeByName('Al Khuwair'),
        to: placeByName('Muttrah Corniche'),
        cargo: 'Parcel',
        kg: 25,
        vehicle: VehicleType.van,
        status: ShipmentStatus.pending,
        age: const Duration(minutes: 20),
      ),
    ]);
  }

  List<Shipment> _query({
    String? customerId,
    String? driverId,
    ShipmentStatus? status,
  }) {
    final result = _items.where((s) {
      if (customerId != null && s.customerId != customerId) return false;
      if (driverId != null && s.driverId != driverId) return false;
      if (status != null && s.status != status) return false;
      return true;
    }).toList();
    sortNewestFirst(result);
    return result;
  }

  @override
  Stream<List<Shipment>> watch({
    String? customerId,
    String? driverId,
    ShipmentStatus? status,
  }) async* {
    yield _query(customerId: customerId, driverId: driverId, status: status);
    await for (final _ in _changes.stream) {
      yield _query(customerId: customerId, driverId: driverId, status: status);
    }
  }

  Shipment? _find(String id) {
    for (final s in _items) {
      if (s.id == id) return s;
    }
    return null;
  }

  @override
  Stream<Shipment?> watchById(String id) async* {
    yield _find(id);
    await for (final _ in _changes.stream) {
      yield _find(id);
    }
  }

  Future<void> _latency() =>
      Future<void>.delayed(const Duration(milliseconds: 400));

  void _replace(String id, Shipment Function(Shipment) update) {
    final i = _items.indexWhere((s) => s.id == id);
    if (i == -1) throw const ShipmentException('Shipment not found.');
    _items[i] = update(_items[i]);
    _changes.add(null);
  }

  @override
  Future<Shipment> create(AppUser customer, ShipmentDraft draft) async {
    await _latency();
    final now = DateTime.now();
    final shipment = Shipment(
      id: 'shp-${_nextId++}',
      code: generateShipmentCode(now),
      customerId: customer.id,
      customerName: customer.fullName,
      customerPhone: customer.phone,
      driverId: null,
      driverName: null,
      vehicle: draft.vehicle,
      pickup: draft.pickup,
      dropoff: draft.dropoff,
      cargoType: draft.cargoType,
      weightKg: draft.weightKg,
      notes: draft.notes,
      distanceKm: draft.distanceKm,
      estimatedMinutes: draft.estimatedMinutes,
      estimatedFare: draft.estimatedFare,
      status: ShipmentStatus.pending,
      createdAt: now,
      history: [StatusEvent(ShipmentStatus.pending, now)],
    );
    _items.add(shipment);
    _changes.add(null);
    return shipment;
  }

  @override
  Future<void> acceptJob(String id, AppUser driver) async {
    await _latency();
    final current = _find(id);
    if (current == null || current.status != ShipmentStatus.pending) {
      throw const ShipmentException('This job is no longer available.');
    }
    _replace(
      id,
      (s) => s.copyWith(
        driverId: driver.id,
        driverName: driver.fullName,
        status: ShipmentStatus.assigned,
        history: [...s.history, StatusEvent(ShipmentStatus.assigned, DateTime.now())],
      ),
    );
  }

  @override
  Future<void> advanceStatus(String id, ShipmentStatus next) async {
    await _latency();
    _replace(
      id,
      (s) => s.copyWith(
        status: next,
        history: [...s.history, StatusEvent(next, DateTime.now())],
      ),
    );
  }

  @override
  Future<void> cancel(String id) async {
    await _latency();
    final current = _find(id);
    if (current == null ||
        !(current.status == ShipmentStatus.pending ||
            current.status == ShipmentStatus.assigned)) {
      throw const ShipmentException(
        'This shipment can no longer be cancelled.',
      );
    }
    _replace(
      id,
      (s) => s.copyWith(
        status: ShipmentStatus.cancelled,
        history: [
          ...s.history,
          StatusEvent(ShipmentStatus.cancelled, DateTime.now()),
        ],
      ),
    );
  }
}
