import 'dart:async';

import '../core/geo.dart';
import '../models/app_user.dart';
import '../models/payment.dart';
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
      String customerId = _demoCustomerId,
      String customerName = 'Anika Rahman',
      String customerPhone = '+96890000002',
      String? driverId = _demoDriverId,
      String? driverName = 'Rahim Uddin',
      String? plate = '4521 AB',
      PaymentMethod? paidWith,
      int? rating,
      String review = '',
      List<String> tags = const [],
    }) {
      final km = roadDistanceKm(from, to);
      final created = now.subtract(age);
      final driven = status != ShipmentStatus.pending &&
          status != ShipmentStatus.cancelled;
      final history = <StatusEvent>[StatusEvent(ShipmentStatus.pending, created)];
      void add(ShipmentStatus st, int minutes) =>
          history.add(StatusEvent(st, created.add(Duration(minutes: minutes))));
      if (driven) add(ShipmentStatus.assigned, 6);
      if (status == ShipmentStatus.pickedUp ||
          status == ShipmentStatus.inTransit ||
          status == ShipmentStatus.delivered) {
        add(ShipmentStatus.pickedUp, 25);
      }
      if (status == ShipmentStatus.inTransit ||
          status == ShipmentStatus.delivered) {
        add(ShipmentStatus.inTransit, 30);
      }
      if (status == ShipmentStatus.delivered) {
        add(ShipmentStatus.delivered, 30 + vehicle.minutesFor(km));
      }
      if (status == ShipmentStatus.cancelled) {
        add(ShipmentStatus.cancelled, 12);
      }
      final base = Shipment(
        id: 'shp-${_nextId++}',
        code: code,
        customerId: customerId,
        customerName: customerName,
        customerPhone: customerPhone,
        driverId: driven ? driverId : null,
        driverName: driven ? driverName : null,
        vehiclePlate: driven ? plate : null,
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
        history: history,
        rating: rating,
        reviewComment: review,
        reviewTags: tags,
        reviewedAt: rating == null ? null : history.last.at,
      );
      if (paidWith == null) return base;
      return base.copyWith(
        paymentStatus: PaymentStatus.paid,
        paymentMethod: paidWith,
        paidAt: created.add(const Duration(minutes: 2)),
        amountPaid: base.fare.total,
        transactionId: 'TXN-${code.substring(code.length - 4)}DEMO',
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
        age: const Duration(days: 10),
        plate: '3302 RS',
        paidWith: PaymentMethod.card,
        rating: 5,
        review: 'Very fast, documents arrived safely.',
        tags: const ['On time', 'Careful handling'],
      ),
      make(
        code: 'VX-261202-6614',
        from: placeByName('Sultan Qaboos Port'),
        to: placeByName('Al Amerat'),
        cargo: 'Electronics',
        kg: 140,
        vehicle: VehicleType.van,
        status: ShipmentStatus.delivered,
        age: const Duration(days: 5, hours: 3),
        paidWith: PaymentMethod.wallet,
      ),
      make(
        code: 'VX-261207-2290',
        from: placeByName('Qurum'),
        to: placeByName('Muscat International Airport'),
        cargo: 'Parcel',
        kg: 35,
        vehicle: VehicleType.van,
        status: ShipmentStatus.inTransit,
        age: const Duration(minutes: 55),
        paidWith: PaymentMethod.card,
      ),
      make(
        code: 'VX-261208-5520',
        from: placeByName('Al Khuwair'),
        to: placeByName('Muttrah Corniche'),
        cargo: 'Parcel',
        kg: 25,
        vehicle: VehicleType.van,
        status: ShipmentStatus.pending,
        age: const Duration(minutes: 20),
      ),
      make(
        code: 'VX-261206-4071',
        from: placeByName('Bawshar'),
        to: placeByName('Ruwi'),
        cargo: 'Furniture',
        kg: 260,
        vehicle: VehicleType.van,
        status: ShipmentStatus.cancelled,
        age: const Duration(days: 2),
      ),
      // Other customers – visible to the admin and on the driver job board.
      make(
        code: 'VX-261208-7731',
        from: placeByName('Sohar'),
        to: placeByName('Muttrah Corniche'),
        cargo: 'Food',
        kg: 900,
        vehicle: VehicleType.truck,
        status: ShipmentStatus.pending,
        age: const Duration(minutes: 9),
        customerId: 'demo-c2',
        customerName: 'Gulf Fresh Trading',
        customerPhone: '+96892220011',
      ),
      make(
        code: 'VX-261204-1186',
        from: placeByName('Nizwa'),
        to: placeByName('Sultan Qaboos Port'),
        cargo: 'Other',
        kg: 1800,
        vehicle: VehicleType.truck,
        status: ShipmentStatus.delivered,
        age: const Duration(days: 4),
        customerId: 'demo-c3',
        customerName: 'Oasis Builders LLC',
        customerPhone: '+96892220033',
        driverId: 'drv-2',
        driverName: 'Salim Al Harthy',
        plate: '7810 MK',
        paidWith: PaymentMethod.card,
        rating: 4,
        review: 'Good service, slight delay at pickup.',
        tags: const ['Careful handling'],
      ),
      make(
        code: 'VX-261201-5408',
        from: placeByName('Muscat International Airport'),
        to: placeByName('Qurum'),
        cargo: 'Electronics',
        kg: 60,
        vehicle: VehicleType.van,
        status: ShipmentStatus.delivered,
        age: const Duration(days: 7, hours: 2),
        customerId: 'demo-c4',
        customerName: 'Al Noor Trading',
        customerPhone: '+96892220044',
        paidWith: PaymentMethod.cash,
        rating: 5,
        review: 'Driver called ahead and helped unload. Excellent.',
        tags: const ['Friendly driver', 'On time'],
      ),
      make(
        code: 'VX-261130-9952',
        from: placeByName('Seeb'),
        to: placeByName('Nizwa'),
        cargo: 'Furniture',
        kg: 1200,
        vehicle: VehicleType.truck,
        status: ShipmentStatus.delivered,
        age: const Duration(days: 8, hours: 5),
        customerId: 'demo-c3',
        customerName: 'Oasis Builders LLC',
        customerPhone: '+96892220033',
        driverId: 'drv-2',
        driverName: 'Salim Al Harthy',
        plate: '7810 MK',
        paidWith: PaymentMethod.card,
        rating: 3,
        review: 'Arrived late, but everything was intact.',
        tags: const ['Careful handling'],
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
  Future<void> acceptJob(
    String id,
    AppUser driver, {
    String? vehiclePlate,
  }) async {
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
        vehiclePlate: vehiclePlate,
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

  @override
  Future<Shipment> pay(String id, PaymentMethod method) async {
    // Simulates the round trip to a payment gateway.
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    final current = _find(id);
    if (current == null) throw const ShipmentException('Shipment not found.');
    if (!current.canPay) {
      throw const ShipmentException('This shipment cannot be paid.');
    }
    final updated = current.copyWith(
      paymentStatus: PaymentStatus.paid,
      paymentMethod: method,
      paidAt: DateTime.now(),
      amountPaid: current.fare.total,
      transactionId: generateTransactionId(),
    );
    _replace(id, (_) => updated);
    return updated;
  }

  @override
  Future<void> submitReview(
    String id, {
    required int rating,
    required String comment,
    required List<String> tags,
  }) async {
    await _latency();
    final current = _find(id);
    if (current == null || !current.canReview) {
      throw const ShipmentException('This shipment cannot be reviewed.');
    }
    _replace(
      id,
      (s) => s.copyWith(
        rating: rating,
        reviewComment: comment,
        reviewTags: tags,
        reviewedAt: DateTime.now(),
      ),
    );
  }
}
