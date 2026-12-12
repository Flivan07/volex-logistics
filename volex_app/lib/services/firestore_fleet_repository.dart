import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/fleet.dart';
import '../models/vehicle_type.dart';
import 'fleet_repository.dart';

/// Firestore collections:
///   vehicles/{id}          plate_number, model, vehicle_type,
///                          assigned_driver_id, assigned_driver_name, is_active
///   driver_profiles/{uid}  full_name, email, phone, status, is_available,
///                          license_number, vehicle_id, vehicle_plate,
///                          vehicle_type
class FirestoreFleetRepository implements FleetRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _vehicles =>
      _db.collection('vehicles');
  CollectionReference<Map<String, dynamic>> get _drivers =>
      _db.collection('driver_profiles');

  @override
  Stream<List<Vehicle>> watchVehicles() => _vehicles.snapshots().map((snap) {
        final list =
            snap.docs.map((d) => Vehicle.fromMap(d.id, d.data())).toList();
        list.sort((a, b) => a.plate.compareTo(b.plate));
        return list;
      });

  @override
  Stream<List<DriverProfile>> watchDrivers() =>
      _drivers.snapshots().map((snap) {
        final list = snap.docs
            .map((d) => DriverProfile.fromMap(d.id, d.data()))
            .toList();
        list.sort((a, b) => a.fullName.compareTo(b.fullName));
        return list;
      });

  @override
  Stream<DriverProfile?> watchDriver(String userId) =>
      _drivers.doc(userId).snapshots().map((doc) {
        final data = doc.data();
        return data == null ? null : DriverProfile.fromMap(doc.id, data);
      });

  @override
  Future<DriverProfile?> getDriver(String userId) async {
    try {
      final doc = await _drivers.doc(userId).get();
      final data = doc.data();
      return data == null ? null : DriverProfile.fromMap(doc.id, data);
    } on FirebaseException catch (e) {
      throw FleetException(e.message ?? 'Could not load driver profile.');
    }
  }

  @override
  Future<void> addVehicle({
    required String plate,
    required String model,
    required VehicleType type,
  }) async {
    final p = plate.trim().toUpperCase();
    try {
      final dupe =
          await _vehicles.where('plate_number', isEqualTo: p).limit(1).get();
      if (dupe.docs.isNotEmpty) {
        throw const FleetException('A vehicle with this plate already exists.');
      }
      await _vehicles.add({
        ...Vehicle(id: '', plate: p, model: model.trim(), type: type).toMap(),
        'created_at': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw FleetException(e.message ?? 'Could not add the vehicle.');
    }
  }

  @override
  Future<void> setDriverStatus(String userId, DriverStatus status) async {
    try {
      await _drivers.doc(userId).update({
        'status': status.value,
        if (status != DriverStatus.approved) 'is_available': false,
        'updated_at': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw FleetException(e.message ?? 'Could not update the driver.');
    }
  }

  @override
  Future<void> assignVehicle(String userId, String? vehicleId) async {
    try {
      await _db.runTransaction((tx) async {
        final driverRef = _drivers.doc(userId);
        final driverSnap = await tx.get(driverRef);
        final driverData = driverSnap.data();
        if (driverData == null) {
          throw const FleetException('Driver not found.');
        }
        final driver = DriverProfile.fromMap(userId, driverData);

        DocumentSnapshot<Map<String, dynamic>>? newSnap;
        if (vehicleId != null) {
          newSnap = await tx.get(_vehicles.doc(vehicleId));
          if (newSnap.data() == null) {
            throw const FleetException('Vehicle not found.');
          }
        }
        final newVehicle = newSnap == null
            ? null
            : Vehicle.fromMap(newSnap.id, newSnap.data()!);
        final previousOwner = newVehicle?.assignedDriverId;

        // All reads are done; now the writes.
        final oldId = driver.vehicleId;
        if (oldId != null && oldId != vehicleId) {
          tx.update(_vehicles.doc(oldId), {
            'assigned_driver_id': null,
            'assigned_driver_name': null,
          });
        }
        if (previousOwner != null && previousOwner != userId) {
          tx.update(_drivers.doc(previousOwner), {
            'vehicle_id': null,
            'vehicle_plate': null,
            'vehicle_type': null,
          });
        }
        if (newVehicle == null) {
          tx.update(driverRef, {
            'vehicle_id': null,
            'vehicle_plate': null,
            'vehicle_type': null,
          });
        } else {
          tx.update(_vehicles.doc(newVehicle.id), {
            'assigned_driver_id': userId,
            'assigned_driver_name': driver.fullName,
          });
          tx.update(driverRef, {
            'vehicle_id': newVehicle.id,
            'vehicle_plate': newVehicle.plate,
            'vehicle_type': newVehicle.type.name,
          });
        }
      });
    } on FirebaseException catch (e) {
      throw FleetException(e.message ?? 'Could not assign the vehicle.');
    }
  }

  @override
  Future<void> setAvailability(String userId, bool available) async {
    try {
      final d = await getDriver(userId);
      if (available && (d == null || !d.isApproved)) {
        throw const FleetException(
          'Your account must be approved by an admin before going online.',
        );
      }
      await _drivers.doc(userId).update({'is_available': available});
    } on FirebaseException catch (e) {
      throw FleetException(e.message ?? 'Could not update availability.');
    }
  }
}
