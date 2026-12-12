import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/fleet.dart';
import '../models/shipment.dart';
import '../models/vehicle_type.dart';
import '../providers/auth_provider.dart';
import '../services/fleet_repository.dart';
import '../services/shipment_repository.dart';
import '../widgets/message_banner.dart';
import '../widgets/section_card.dart';

/// Driver: approval status, online switch, assigned vehicle, stats, reviews.
class DriverProfileScreen extends StatefulWidget {
  const DriverProfileScreen({super.key});

  @override
  State<DriverProfileScreen> createState() => _DriverProfileScreenState();
}

class _DriverProfileScreenState extends State<DriverProfileScreen> {
  late final Stream<DriverProfile?> _profile;
  late final Stream<List<Shipment>> _jobs;
  bool _toggling = false;

  @override
  void initState() {
    super.initState();
    final uid = context.read<AuthProvider>().user!.id;
    _profile = context.read<FleetRepository>().watchDriver(uid);
    _jobs = context.read<ShipmentRepository>().watch(driverId: uid);
  }

  Future<void> _setOnline(String uid, bool value) async {
    setState(() => _toggling = true);
    try {
      await context.read<FleetRepository>().setAvailability(uid, value);
    } on FleetException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _toggling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user!;

    return Scaffold(
      backgroundColor: VolexColors.soft,
      appBar: AppBar(
        title: const Text('Profile & vehicle'),
        backgroundColor: Colors.white,
      ),
      body: StreamBuilder<DriverProfile?>(
        stream: _profile,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting &&
              !snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final d = snap.data;
          if (d == null) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Driver profile not found. Please contact the Volex admin.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final (statusBg, statusFg) = switch (d.status) {
            DriverStatus.approved => (
                VolexColors.successSoft,
                VolexColors.success
              ),
            DriverStatus.pending => (VolexColors.accentSoft, VolexColors.accent),
            DriverStatus.suspended => (VolexColors.errorSoft, VolexColors.error),
          };

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: VolexColors.brand,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: VolexColors.accent,
                      child: Text(
                        initialsOf(d.fullName),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            d.fullName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            d.phone.isEmpty ? user.email : d.phone,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Pill(d.status.label, bg: statusBg, fg: statusFg),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (!d.isApproved) ...[
                MessageBanner(
                  kind: BannerKind.info,
                  message: d.status == DriverStatus.pending
                      ? 'Your account is waiting for admin approval. '
                          'You can accept jobs once approved.'
                      : 'Your account is suspended. Contact the Volex admin.',
                ),
                const SizedBox(height: 12),
              ],
              SectionCard(
                child: Row(
                  children: [
                    Icon(
                      Icons.circle,
                      size: 12,
                      color: d.isAvailable ? VolexColors.success : VolexColors.hint,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            d.isAvailable ? 'Online' : 'Offline',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          const Text(
                            'Go online to receive new jobs',
                            style: TextStyle(
                              fontSize: 12,
                              color: VolexColors.mute,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: d.isAvailable,
                      activeTrackColor: VolexColors.accent,
                      onChanged: _toggling
                          ? null
                          : (v) => _setOnline(d.userId, v),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: 'Assigned vehicle',
                child: d.hasVehicle
                    ? Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: VolexColors.accentSoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              (d.vehicleType ?? VehicleType.van).icon,
                              color: VolexColors.accent,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  d.vehiclePlate ?? '',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1,
                                  ),
                                ),
                                Text(
                                  '${(d.vehicleType ?? VehicleType.van).label}'
                                  ' · up to ${(d.vehicleType ?? VehicleType.van).maxWeightKg} kg',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: VolexColors.mute,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                    : const Text(
                        'No vehicle assigned yet. The admin maps a vehicle '
                        'to your account.',
                        style: TextStyle(color: VolexColors.mute),
                      ),
              ),
              const SizedBox(height: 12),
              if (d.licenseNumber.isNotEmpty) ...[
                SectionCard(
                  child: Column(
                    children: [
                      InfoRow('Licence no.', d.licenseNumber),
                      InfoRow('Email', d.email.isEmpty ? user.email : d.email),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              StreamBuilder<List<Shipment>>(
                stream: _jobs,
                builder: (context, jobsSnap) {
                  final jobs = jobsSnap.data ?? const <Shipment>[];
                  final done = jobs
                      .where((s) => s.status == ShipmentStatus.delivered)
                      .toList();
                  final rated = done.where((s) => s.rating != null).toList();
                  final avg = rated.isEmpty
                      ? null
                      : rated.fold<int>(0, (a, s) => a + s.rating!) /
                          rated.length;
                  final earnings =
                      done.fold<double>(0, (a, s) => a + s.estimatedFare);

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          _Stat('Deliveries', '${done.length}'),
                          const SizedBox(width: 8),
                          _Stat(
                            'Rating',
                            avg == null ? '—' : '${avg.toStringAsFixed(1)} ★',
                          ),
                          const SizedBox(width: 8),
                          _Stat('Earned', formatOmr(earnings)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SectionCard(
                        title: 'Recent reviews',
                        child: rated.isEmpty
                            ? const Text(
                                'No reviews yet.',
                                style: TextStyle(color: VolexColors.mute),
                              )
                            : Column(
                                children: [
                                  for (final s in rated.take(5))
                                    Padding(
                                      padding:
                                          const EdgeInsets.symmetric(vertical: 6),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              StarRating(
                                                  value: s.rating!, size: 16),
                                              const Spacer(),
                                              Text(
                                                s.code,
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  color: VolexColors.hint,
                                                ),
                                              ),
                                            ],
                                          ),
                                          if (s.reviewComment.isNotEmpty)
                                            Padding(
                                              padding:
                                                  const EdgeInsets.only(top: 4),
                                              child: Text(
                                                '“${s.reviewComment}” — ${s.customerName}',
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                      ),
                    ],
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: const TextStyle(fontSize: 11, color: VolexColors.mute),
              ),
            ],
          ),
        ),
      );
}
