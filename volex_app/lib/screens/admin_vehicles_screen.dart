import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../models/fleet.dart';
import '../models/vehicle_type.dart';
import '../services/fleet_repository.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';
import '../widgets/message_banner.dart';
import '../widgets/section_card.dart';

/// Admin: register vehicles and see which driver each one is mapped to.
class AdminVehiclesScreen extends StatefulWidget {
  const AdminVehiclesScreen({super.key});

  @override
  State<AdminVehiclesScreen> createState() => _AdminVehiclesScreenState();
}

class _AdminVehiclesScreenState extends State<AdminVehiclesScreen> {
  late final Stream<List<Vehicle>> _stream;

  @override
  void initState() {
    super.initState();
    _stream = context.read<FleetRepository>().watchVehicles();
  }

  void _addVehicle() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Provider<FleetRepository>.value(
        value: context.read<FleetRepository>(),
        child: const _AddVehicleSheet(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VolexColors.soft,
      appBar: AppBar(title: const Text('Vehicles'), backgroundColor: Colors.white),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addVehicle,
        backgroundColor: VolexColors.accent,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add vehicle'),
      ),
      body: StreamBuilder<List<Vehicle>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(child: Text('Could not load vehicles.'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final list = snap.data!;
          final free = list.where((v) => !v.isAssigned).length;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              Text(
                '${list.length} vehicles · $free unassigned',
                style: const TextStyle(fontSize: 12, color: VolexColors.mute),
              ),
              const SizedBox(height: 10),
              if (list.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 48),
                  child: Text(
                    'No vehicles yet. Tap "Add vehicle" to register one.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: VolexColors.mute),
                  ),
                ),
              for (final v in list)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _VehicleTile(vehicle: v),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _VehicleTile extends StatelessWidget {
  const _VehicleTile({required this.vehicle});
  final Vehicle vehicle;

  @override
  Widget build(BuildContext context) {
    final v = vehicle;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: VolexColors.brand,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(v.type.icon, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  v.plate,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    letterSpacing: 1,
                  ),
                ),
                Text(
                  '${v.model} · ${v.type.label} · ${v.type.maxWeightKg} kg',
                  style: const TextStyle(fontSize: 12, color: VolexColors.mute),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.person_rounded,
                      size: 14,
                      color: v.isAssigned ? VolexColors.ink : VolexColors.hint,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      v.assignedDriverName ?? 'Not assigned',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: v.isAssigned ? VolexColors.ink : VolexColors.hint,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          v.isAssigned
              ? const Pill('In use',
                  bg: VolexColors.successSoft, fg: VolexColors.success)
              : const Pill('Free', bg: VolexColors.soft, fg: VolexColors.mute),
        ],
      ),
    );
  }
}

class _AddVehicleSheet extends StatefulWidget {
  const _AddVehicleSheet();

  @override
  State<_AddVehicleSheet> createState() => _AddVehicleSheetState();
}

class _AddVehicleSheetState extends State<_AddVehicleSheet> {
  final _formKey = GlobalKey<FormState>();
  final _plate = TextEditingController();
  final _model = TextEditingController();
  VehicleType _type = VehicleType.van;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _plate.dispose();
    _model.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context.read<FleetRepository>().addVehicle(
            plate: _plate.text,
            model: _model.text,
            type: _type,
          );
      if (mounted) Navigator.of(context).pop();
    } on FleetException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Register vehicle',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            if (_error != null) ...[
              MessageBanner(message: _error!, kind: BannerKind.error),
              const SizedBox(height: 12),
            ],
            AppTextField(
              label: 'Plate number',
              hint: 'e.g. 4521 AB',
              controller: _plate,
              validator: (v) => (v ?? '').trim().length < 4
                  ? 'Enter a valid plate number'
                  : null,
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Make & model',
              hint: 'e.g. Toyota Hiace',
              controller: _model,
              textInputAction: TextInputAction.done,
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Model is required' : null,
            ),
            const SizedBox(height: 14),
            const Text(
              'Type',
              style: TextStyle(fontSize: 12, color: VolexColors.mute),
            ),
            const SizedBox(height: 6),
            SegmentedButton<VehicleType>(
              segments: [
                for (final t in VehicleType.values)
                  ButtonSegment(
                    value: t,
                    label: Text(t.label),
                    icon: Icon(t.icon),
                  ),
              ],
              selected: {_type},
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                selectedBackgroundColor: VolexColors.brand,
                selectedForegroundColor: Colors.white,
              ),
              onSelectionChanged: (s) => setState(() => _type = s.first),
            ),
            const SizedBox(height: 20),
            AppButton(
              label: 'Save vehicle',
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
