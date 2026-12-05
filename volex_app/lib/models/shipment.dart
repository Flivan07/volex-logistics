import 'dart:math' as math;

import 'place.dart';
import 'vehicle_type.dart';

/// Matches the `shipment_status` enum in the ERD.
enum ShipmentStatus {
  pending('pending', 'Pending'),
  assigned('assigned', 'Assigned'),
  pickedUp('picked_up', 'Picked up'),
  inTransit('in_transit', 'In transit'),
  delivered('delivered', 'Delivered'),
  cancelled('cancelled', 'Cancelled');

  const ShipmentStatus(this.value, this.label);

  final String value;
  final String label;

  /// Accepted by a driver and not finished yet.
  bool get isActive =>
      this == assigned || this == pickedUp || this == inTransit;

  /// The next step a driver can move the job to.
  ShipmentStatus? get next => switch (this) {
        ShipmentStatus.assigned => ShipmentStatus.pickedUp,
        ShipmentStatus.pickedUp => ShipmentStatus.inTransit,
        ShipmentStatus.inTransit => ShipmentStatus.delivered,
        _ => null,
      };

  static ShipmentStatus fromValue(String? value) =>
      ShipmentStatus.values.firstWhere(
        (s) => s.value == value,
        orElse: () => ShipmentStatus.pending,
      );
}

/// One row of `shipment_status_history`.
class StatusEvent {
  const StatusEvent(this.status, this.at);
  final ShipmentStatus status;
  final DateTime at;
}

/// What the booking form produces.
class ShipmentDraft {
  const ShipmentDraft({
    required this.pickup,
    required this.dropoff,
    required this.cargoType,
    required this.weightKg,
    required this.notes,
    required this.vehicle,
    required this.distanceKm,
    required this.estimatedMinutes,
    required this.estimatedFare,
  });

  final Place pickup;
  final Place dropoff;
  final String cargoType;
  final double weightKg;
  final String notes;
  final VehicleType vehicle;
  final double distanceKm;
  final int estimatedMinutes;
  final double estimatedFare;
}

/// Matches the `shipments` table in the ERD.
class Shipment {
  const Shipment({
    required this.id,
    required this.code,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    required this.driverId,
    required this.driverName,
    required this.vehicle,
    required this.pickup,
    required this.dropoff,
    required this.cargoType,
    required this.weightKg,
    required this.notes,
    required this.distanceKm,
    required this.estimatedMinutes,
    required this.estimatedFare,
    required this.status,
    required this.createdAt,
    required this.history,
  });

  final String id;
  final String code;
  final String customerId;
  final String customerName;
  final String customerPhone;
  final String? driverId;
  final String? driverName;
  final VehicleType vehicle;
  final Place pickup;
  final Place dropoff;
  final String cargoType;
  final double weightKg;
  final String notes;
  final double distanceKm;
  final int estimatedMinutes;
  final double estimatedFare;
  final ShipmentStatus status;
  final DateTime createdAt;
  final List<StatusEvent> history;

  Shipment copyWith({
    String? driverId,
    String? driverName,
    ShipmentStatus? status,
    List<StatusEvent>? history,
  }) =>
      Shipment(
        id: id,
        code: code,
        customerId: customerId,
        customerName: customerName,
        customerPhone: customerPhone,
        driverId: driverId ?? this.driverId,
        driverName: driverName ?? this.driverName,
        vehicle: vehicle,
        pickup: pickup,
        dropoff: dropoff,
        cargoType: cargoType,
        weightKg: weightKg,
        notes: notes,
        distanceKm: distanceKm,
        estimatedMinutes: estimatedMinutes,
        estimatedFare: estimatedFare,
        status: status ?? this.status,
        createdAt: createdAt,
        history: history ?? this.history,
      );
}

/// e.g. VX-261205-4821
String generateShipmentCode(DateTime now) {
  final yy = (now.year % 100).toString().padLeft(2, '0');
  final mm = now.month.toString().padLeft(2, '0');
  final dd = now.day.toString().padLeft(2, '0');
  final rand = (1000 + math.Random().nextInt(9000)).toString();
  return 'VX-$yy$mm$dd-$rand';
}

void sortNewestFirst(List<Shipment> list) =>
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
