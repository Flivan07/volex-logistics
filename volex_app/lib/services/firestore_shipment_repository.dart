import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import '../models/payment.dart';
import '../models/place.dart';
import '../models/shipment.dart';
import '../models/vehicle_type.dart';
import 'shipment_repository.dart';

/// Firestore collection `shipments` (field names follow the ERD).
/// Status history is stored as an array on the document for simplicity.
class FirestoreShipmentRepository implements ShipmentRepository {
  final CollectionReference<Map<String, dynamic>> _col =
      FirebaseFirestore.instance.collection('shipments');

  @override
  Stream<List<Shipment>> watch({
    String? customerId,
    String? driverId,
    ShipmentStatus? status,
  }) {
    Query<Map<String, dynamic>> query = _col;
    if (customerId != null) {
      query = query.where('customer_user_id', isEqualTo: customerId);
    }
    if (driverId != null) {
      query = query.where('driver_id', isEqualTo: driverId);
    }
    if (status != null) {
      query = query.where('status', isEqualTo: status.value);
    }
    return query.snapshots().map((snap) {
      final list = snap.docs.map((d) => _fromDoc(d.id, d.data())).toList();
      sortNewestFirst(list);
      return list;
    });
  }

  @override
  Stream<Shipment?> watchById(String id) {
    return _col.doc(id).snapshots().map((doc) {
      final data = doc.data();
      return data == null ? null : _fromDoc(doc.id, data);
    });
  }

  @override
  Future<Shipment> create(AppUser customer, ShipmentDraft draft) async {
    final ref = _col.doc();
    final now = DateTime.now();
    final shipment = Shipment(
      id: ref.id,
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
    try {
      await ref.set(_toMap(shipment));
    } on FirebaseException catch (e) {
      throw ShipmentException(e.message ?? 'Could not create the shipment.');
    }
    return shipment;
  }

  @override
  Future<void> acceptJob(
    String id,
    AppUser driver, {
    String? vehiclePlate,
  }) async {
    final ref = _col.doc(id);
    try {
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final snap = await tx.get(ref);
        final data = snap.data();
        if (data == null || data['status'] != ShipmentStatus.pending.value) {
          throw const ShipmentException('This job is no longer available.');
        }
        tx.update(ref, {
          'driver_id': driver.id,
          'driver_name': driver.fullName,
          'vehicle_plate': vehiclePlate,
          'status': ShipmentStatus.assigned.value,
          'updated_at': Timestamp.now(),
          'status_history': FieldValue.arrayUnion([
            _eventMap(ShipmentStatus.assigned),
          ]),
        });
      });
    } on FirebaseException catch (e) {
      throw ShipmentException(e.message ?? 'Could not accept this job.');
    }
  }

  @override
  Future<void> advanceStatus(String id, ShipmentStatus next) =>
      _setStatus(id, next);

  @override
  Future<void> cancel(String id) => _setStatus(id, ShipmentStatus.cancelled);

  @override
  Future<Shipment> pay(String id, PaymentMethod method) async {
    final ref = _col.doc(id);
    try {
      final snap = await ref.get();
      final data = snap.data();
      if (data == null) throw const ShipmentException('Shipment not found.');
      final current = _fromDoc(snap.id, data);
      if (!current.canPay) {
        throw const ShipmentException('This shipment cannot be paid.');
      }
      final now = DateTime.now();
      final txn = generateTransactionId();
      final total = current.fare.total;
      await ref.update({
        'payment_status': PaymentStatus.paid.value,
        'payment_method': method.value,
        'paid_at': Timestamp.fromDate(now),
        'amount_paid': total,
        'transaction_id': txn,
        'updated_at': Timestamp.fromDate(now),
      });
      return current.copyWith(
        paymentStatus: PaymentStatus.paid,
        paymentMethod: method,
        paidAt: now,
        amountPaid: total,
        transactionId: txn,
      );
    } on FirebaseException catch (e) {
      throw ShipmentException(e.message ?? 'Payment could not be recorded.');
    }
  }

  @override
  Future<void> submitReview(
    String id, {
    required int rating,
    required String comment,
    required List<String> tags,
  }) async {
    try {
      await _col.doc(id).update({
        'rating': rating,
        'review_comment': comment,
        'review_tags': tags,
        'reviewed_at': Timestamp.now(),
      });
    } on FirebaseException catch (e) {
      throw ShipmentException(e.message ?? 'Could not save your review.');
    }
  }

  Future<void> _setStatus(String id, ShipmentStatus status) async {
    try {
      await _col.doc(id).update({
        'status': status.value,
        'updated_at': Timestamp.now(),
        'status_history': FieldValue.arrayUnion([_eventMap(status)]),
      });
    } on FirebaseException catch (e) {
      throw ShipmentException(e.message ?? 'Could not update the shipment.');
    }
  }

  Map<String, dynamic> _eventMap(ShipmentStatus status) => {
        'status': status.value,
        'at': Timestamp.now(),
      };

  Map<String, dynamic> _toMap(Shipment s) => {
        'shipment_code': s.code,
        'customer_user_id': s.customerId,
        'customer_name': s.customerName,
        'customer_phone': s.customerPhone,
        'driver_id': s.driverId,
        'driver_name': s.driverName,
        'vehicle_type': s.vehicle.name,
        'pickup_address': s.pickup.name,
        'pickup_area': s.pickup.area,
        'pickup_lat': s.pickup.lat,
        'pickup_lng': s.pickup.lng,
        'dropoff_address': s.dropoff.name,
        'dropoff_area': s.dropoff.area,
        'dropoff_lat': s.dropoff.lat,
        'dropoff_lng': s.dropoff.lng,
        'cargo_type': s.cargoType,
        'weight_kg': s.weightKg,
        'notes': s.notes,
        'distance_km': s.distanceKm,
        'estimated_minutes': s.estimatedMinutes,
        'estimated_fare': s.estimatedFare,
        'status': s.status.value,
        'created_at': Timestamp.fromDate(s.createdAt),
        'updated_at': Timestamp.fromDate(s.createdAt),
        'status_history': [
          for (final e in s.history)
            {'status': e.status.value, 'at': Timestamp.fromDate(e.at)},
        ],
        'vehicle_plate': s.vehiclePlate,
        'payment_status': s.paymentStatus.value,
        'payment_method': s.paymentMethod?.value,
        'amount_paid': s.amountPaid,
        'transaction_id': s.transactionId,
        'rating': s.rating,
        'review_comment': s.reviewComment,
        'review_tags': s.reviewTags,
      };

  DateTime? _dateOrNull(dynamic v) => v is Timestamp ? v.toDate() : null;

  DateTime _date(dynamic v) => v is Timestamp ? v.toDate() : DateTime.now();

  double _num(dynamic v) => v is num ? v.toDouble() : 0;

  Shipment _fromDoc(String id, Map<String, dynamic> m) {
    final rawHistory = (m['status_history'] as List?) ?? const [];
    return Shipment(
      id: id,
      code: (m['shipment_code'] as String?) ?? id,
      customerId: (m['customer_user_id'] as String?) ?? '',
      customerName: (m['customer_name'] as String?) ?? '',
      customerPhone: (m['customer_phone'] as String?) ?? '',
      driverId: m['driver_id'] as String?,
      driverName: m['driver_name'] as String?,
      vehicle: VehicleType.fromValue(m['vehicle_type'] as String?),
      pickup: Place(
        (m['pickup_address'] as String?) ?? '',
        (m['pickup_area'] as String?) ?? '',
        _num(m['pickup_lat']),
        _num(m['pickup_lng']),
      ),
      dropoff: Place(
        (m['dropoff_address'] as String?) ?? '',
        (m['dropoff_area'] as String?) ?? '',
        _num(m['dropoff_lat']),
        _num(m['dropoff_lng']),
      ),
      cargoType: (m['cargo_type'] as String?) ?? '',
      weightKg: _num(m['weight_kg']),
      notes: (m['notes'] as String?) ?? '',
      distanceKm: _num(m['distance_km']),
      estimatedMinutes: (m['estimated_minutes'] as num?)?.toInt() ?? 0,
      estimatedFare: _num(m['estimated_fare']),
      status: ShipmentStatus.fromValue(m['status'] as String?),
      createdAt: _date(m['created_at']),
      vehiclePlate: m['vehicle_plate'] as String?,
      paymentStatus: PaymentStatus.fromValue(m['payment_status'] as String?),
      paymentMethod: PaymentMethod.fromValue(m['payment_method'] as String?),
      paidAt: _dateOrNull(m['paid_at']),
      amountPaid: (m['amount_paid'] as num?)?.toDouble(),
      transactionId: m['transaction_id'] as String?,
      rating: (m['rating'] as num?)?.toInt(),
      reviewComment: (m['review_comment'] as String?) ?? '',
      reviewTags: [
        for (final t in (m['review_tags'] as List?) ?? const [])
          if (t is String) t,
      ],
      reviewedAt: _dateOrNull(m['reviewed_at']),
      history: [
        for (final e in rawHistory)
          if (e is Map)
            StatusEvent(
              ShipmentStatus.fromValue(e['status'] as String?),
              _date(e['at']),
            ),
      ],
    );
  }
}
