import 'package:flutter/material.dart';

/// Matches `vehicle_types` in the ERD (base_fare, per_km_rate, max_weight_kg).
/// Rates are in OMR.
enum VehicleType {
  bike('Bike', Icons.two_wheeler_rounded, 0.5, 0.15, 20, 30),
  van('Van', Icons.airport_shuttle_rounded, 2.0, 0.35, 800, 35),
  truck('Truck', Icons.local_shipping_rounded, 5.0, 0.70, 3000, 30);

  const VehicleType(
    this.label,
    this.icon,
    this.baseFare,
    this.perKmRate,
    this.maxWeightKg,
    this.speedKmh,
  );

  final String label;
  final IconData icon;
  final double baseFare;
  final double perKmRate;
  final int maxWeightKg;
  final int speedKmh;

  /// Fare = base fare + distance x per-km rate (rounded to baisa).
  double fareFor(double distanceKm) =>
      ((baseFare + distanceKm * perKmRate) * 1000).round() / 1000;

  int minutesFor(double distanceKm) =>
      (distanceKm / speedKmh * 60).round() + 10;

  static VehicleType fromValue(String? value) => VehicleType.values.firstWhere(
        (v) => v.name == value,
        orElse: () => VehicleType.van,
      );
}
