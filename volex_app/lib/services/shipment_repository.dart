import '../models/app_user.dart';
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
  Future<void> acceptJob(String id, AppUser driver);

  /// Driver moves the job forward (picked up -> in transit -> delivered).
  Future<void> advanceStatus(String id, ShipmentStatus next);

  Future<void> cancel(String id);
}
