import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../models/fleet.dart';
import '../services/fleet_repository.dart';
import '../widgets/app_button.dart';
import '../widgets/message_banner.dart';
import '../widgets/section_card.dart';

/// Admin: approve drivers and map each driver to a vehicle.
class AdminDriversScreen extends StatefulWidget {
  const AdminDriversScreen({super.key});

  @override
  State<AdminDriversScreen> createState() => _AdminDriversScreenState();
}

class _AdminDriversScreenState extends State<AdminDriversScreen> {
  late final Stream<List<DriverProfile>> _drivers;
  late final Stream<List<Vehicle>> _vehicles;

  @override
  void initState() {
    super.initState();
    final fleet = context.read<FleetRepository>();
    _drivers = fleet.watchDrivers();
    _vehicles = fleet.watchVehicles();
  }

  void _manage(DriverProfile driver, List<Vehicle> vehicles) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Provider<FleetRepository>.value(
        value: context.read<FleetRepository>(),
        child: _ManageDriverSheet(driver: driver, vehicles: vehicles),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VolexColors.soft,
      appBar: AppBar(title: const Text('Drivers'), backgroundColor: Colors.white),
      body: StreamBuilder<List<Vehicle>>(
        stream: _vehicles,
        builder: (context, vSnap) {
          final vehicles = vSnap.data ?? const <Vehicle>[];
          return StreamBuilder<List<DriverProfile>>(
            stream: _drivers,
            builder: (context, snap) {
              if (snap.hasError) {
                return const Center(child: Text('Could not load drivers.'));
              }
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final list = List.of(snap.data!)
                ..sort((a, b) {
                  // Pending approvals first.
                  final pa = a.status == DriverStatus.pending ? 0 : 1;
                  final pb = b.status == DriverStatus.pending ? 0 : 1;
                  return pa != pb ? pa - pb : a.fullName.compareTo(b.fullName);
                });
              final pending =
                  list.where((d) => d.status == DriverStatus.pending).length;

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (pending > 0) ...[
                    MessageBanner(
                      kind: BannerKind.info,
                      message: '$pending driver${pending == 1 ? '' : 's'} '
                          'waiting for approval. Tap to review.',
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (list.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 48),
                      child: Text(
                        'No drivers have signed up yet.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: VolexColors.mute),
                      ),
                    ),
                  for (final d in list)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _DriverTile(
                        driver: d,
                        onTap: () => _manage(d, vehicles),
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

(Color, Color) _statusColors(DriverStatus s) => switch (s) {
      DriverStatus.approved => (VolexColors.successSoft, VolexColors.success),
      DriverStatus.pending => (VolexColors.accentSoft, VolexColors.accent),
      DriverStatus.suspended => (VolexColors.errorSoft, VolexColors.error),
    };

class _DriverTile extends StatelessWidget {
  const _DriverTile({required this.driver, required this.onTap});
  final DriverProfile driver;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final d = driver;
    final (bg, fg) = _statusColors(d.status);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Stack(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: VolexColors.brand,
                    child: Text(
                      initialsOf(d.fullName),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: d.isAvailable
                            ? VolexColors.success
                            : VolexColors.hint,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      d.fullName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      d.hasVehicle
                          ? '${d.vehicleType?.label ?? 'Vehicle'} · ${d.vehiclePlate}'
                          : 'No vehicle assigned',
                      style: TextStyle(
                        fontSize: 12,
                        color: d.hasVehicle ? VolexColors.mute : VolexColors.accent,
                      ),
                    ),
                  ],
                ),
              ),
              Pill(
                d.status == DriverStatus.pending ? 'Pending' : d.status.label,
                bg: bg,
                fg: fg,
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right_rounded, color: VolexColors.hint),
            ],
          ),
        ),
      ),
    );
  }
}

class _ManageDriverSheet extends StatefulWidget {
  const _ManageDriverSheet({required this.driver, required this.vehicles});
  final DriverProfile driver;
  final List<Vehicle> vehicles;

  @override
  State<_ManageDriverSheet> createState() => _ManageDriverSheetState();
}

class _ManageDriverSheetState extends State<_ManageDriverSheet> {
  late DriverStatus _status = widget.driver.status;
  late String? _vehicleId = widget.driver.vehicleId;
  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    final fleet = context.read<FleetRepository>();
    final d = widget.driver;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (_status != d.status) await fleet.setDriverStatus(d.userId, _status);
      if (_vehicleId != d.vehicleId) {
        await fleet.assignVehicle(d.userId, _vehicleId);
      }
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(content: Text('${d.fullName} updated')),
      );
    } on FleetException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.driver;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              d.fullName,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            Text(
              [d.email, d.phone, if (d.licenseNumber.isNotEmpty) d.licenseNumber]
                  .where((x) => x.isNotEmpty)
                  .join(' · '),
              style: const TextStyle(fontSize: 12, color: VolexColors.mute),
            ),
            const SizedBox(height: 14),
            if (_error != null) ...[
              MessageBanner(message: _error!, kind: BannerKind.error),
              const SizedBox(height: 12),
            ],
            const Text(
              'Account status',
              style: TextStyle(fontSize: 12, color: VolexColors.mute),
            ),
            const SizedBox(height: 6),
            SegmentedButton<DriverStatus>(
              segments: const [
                ButtonSegment(
                    value: DriverStatus.pending, label: Text('Pending')),
                ButtonSegment(
                    value: DriverStatus.approved, label: Text('Approve')),
                ButtonSegment(
                    value: DriverStatus.suspended, label: Text('Suspend')),
              ],
              selected: {_status},
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                selectedBackgroundColor: VolexColors.brand,
                selectedForegroundColor: Colors.white,
              ),
              onSelectionChanged: (s) => setState(() => _status = s.first),
            ),
            const SizedBox(height: 16),
            const Text(
              'Assigned vehicle',
              style: TextStyle(fontSize: 12, color: VolexColors.mute),
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<String?>(
              // ignore: deprecated_member_use
              value: _vehicleId,
              isExpanded: true,
              decoration: const InputDecoration(),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('No vehicle'),
                ),
                for (final v in widget.vehicles)
                  DropdownMenuItem<String?>(
                    value: v.id,
                    child: Text(
                      '${v.plate} · ${v.type.label} · ${v.model}'
                      '${v.isAssigned && v.assignedDriverId != d.userId ? '  (with ${v.assignedDriverName})' : ''}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (v) => setState(() => _vehicleId = v),
            ),
            const SizedBox(height: 6),
            const Text(
              'Choosing a vehicle used by another driver moves it to this driver.',
              style: TextStyle(fontSize: 11, color: VolexColors.hint),
            ),
            const SizedBox(height: 20),
            AppButton(
              label: 'Save changes',
              style: AppButtonStyle.accent,
              loading: _saving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
