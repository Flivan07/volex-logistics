import 'dart:math' as math;

import '../models/app_user.dart';
import '../models/payment.dart';
import '../models/shipment.dart';

class ShipmentException implements Exception {
  const ShipmentException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// All shipment data goes through this interface so the screens work the same
/// with Firestore or the in-memory demo data.
abstract class ShipmentRepository {
  /// Live list, newest first. Filters are combined (all optional).
  Stream<List<Shipment>> watch({
    String? customerId,
    String? driverId,
    ShipmentStatus? status,
  });

  Stream<Shipment?> watchById(String id);

  Future<Shipment> create(AppUser customer, ShipmentDraft draft);

  /// Driver takes an open (pending) job -> status becomes `assigned`.
  /// [vehiclePlate] records which fleet vehicle carries the shipment.
  Future<void> acceptJob(String id, AppUser driver, {String? vehiclePlate});

  /// Driver moves the job forward (picked up -> in transit -> delivered).
  Future<void> advanceStatus(String id, ShipmentStatus next);

  Future<void> cancel(String id);

  /// Records a (test mode) payment and returns the updated shipment.
  Future<Shipment> pay(String id, PaymentMethod method);

  /// Customer rates a delivered shipment (1–5 stars) with optional feedback.
  Future<void> submitReview(
    String id, {
    required int rating,
    required String comment,
    required List<String> tags,
  });
}

/// e.g. TXN-8F3K2Q9D (mock gateway reference).
String generateTransactionId() {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final rnd = math.Random();
  final code =
      List.generate(8, (_) => chars[rnd.nextInt(chars.length)]).join();
  return 'TXN-$code';
}
