import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/geo.dart';
import '../core/theme.dart';
import '../models/place.dart';
import '../models/shipment.dart';
import '../models/vehicle_type.dart';
import '../providers/auth_provider.dart';
import '../services/shipment_repository.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';
import '../widgets/message_banner.dart';
import '../widgets/place_picker.dart';
import '../widgets/route_map.dart';
import 'shipment_detail_screen.dart';

const _cargoTypes = [
  'Documents',
  'Parcel',
  'Furniture',
  'Food',
  'Electronics',
  'Other',
];

/// Customer: pickup + drop-off, cargo, vehicle, live fare estimate, confirm.
class BookShipmentScreen extends StatefulWidget {
  const BookShipmentScreen({super.key});

  @override
  State<BookShipmentScreen> createState() => _BookShipmentScreenState();
}

class _BookShipmentScreenState extends State<BookShipmentScreen> {
  final _weight = TextEditingController();
  final _notes = TextEditingController();

  Place? _pickup;
  Place? _dropoff;
  String _cargo = 'Parcel';
  VehicleType? _vehicle;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _weight.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _weight.dispose();
    _notes.dispose();
    super.dispose();
  }

  double? get _weightKg => double.tryParse(_weight.text.trim());

  double? get _distanceKm => (_pickup != null && _dropoff != null)
      ? roadDistanceKm(_pickup!, _dropoff!)
      : null;

  /// The chosen vehicle, unless the weight now exceeds its capacity.
  VehicleType? get _selected {
    final v = _vehicle;
    if (v == null) return null;
    final w = _weightKg;
    if (w != null && w > v.maxWeightKg) return null;
    return v;
  }

  Future<void> _pick({required bool pickup}) async {
    final place = await showPlacePicker(
      context,
      title: pickup ? 'Pickup location' : 'Drop-off location',
      exclude: pickup ? _dropoff : _pickup,
    );
    if (place == null) return;
    setState(() {
      if (pickup) {
        _pickup = place;
      } else {
        _dropoff = place;
      }
      _error = null;
    });
  }

  String? _validate() {
    if (_pickup == null) return 'Choose a pickup location.';
    if (_dropoff == null) return 'Choose a drop-off location.';
    if (_pickup == _dropoff) {
      return 'Pickup and drop-off must be different places.';
    }
    final w = _weightKg;
    if (w == null || w <= 0) return 'Enter the cargo weight in kg.';
    final v = _selected;
    if (v == null) return 'Choose a vehicle that can carry ${formatWeight(w)}.';
    return null;
  }

  Future<void> _confirm() async {
    final problem = _validate();
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    FocusScope.of(context).unfocus();

    final vehicle = _selected!;
    final km = _distanceKm!;
    final draft = ShipmentDraft(
      pickup: _pickup!,
      dropoff: _dropoff!,
      cargoType: _cargo,
      weightKg: _weightKg!,
      notes: _notes.text.trim(),
      vehicle: vehicle,
      distanceKm: km,
      estimatedMinutes: vehicle.minutesFor(km),
      estimatedFare: vehicle.fareFor(km),
    );

    final user = context.read<AuthProvider>().user!;
    final repo = context.read<ShipmentRepository>();
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final shipment = await repo.create(user, draft);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => ShipmentDetailScreen(
            shipmentId: shipment.id,
            justBooked: true,
          ),
        ),
      );
    } on ShipmentException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Something went wrong. Try again.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final km = _distanceKm;
    final vehicle = _selected;
    final fare = (km != null && vehicle != null) ? vehicle.fareFor(km) : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Book a shipment')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error != null) ...[
                MessageBanner(message: _error!, kind: BannerKind.error),
                const SizedBox(height: 14),
              ],
              const _SectionTitle('Route'),
              _PlaceField(
                label: 'Pickup',
                hint: 'Choose pickup location',
                place: _pickup,
                marker: const Icon(Icons.circle,
                    size: 12, color: VolexColors.brand),
                onTap: () => _pick(pickup: true),
              ),
              const SizedBox(height: 12),
              _PlaceField(
                label: 'Drop-off',
                hint: 'Choose drop-off location',
                place: _dropoff,
                marker: const Icon(Icons.square_rounded,
                    size: 12, color: VolexColors.accent),
                onTap: () => _pick(pickup: false),
              ),
              if (km != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.route_rounded,
                        size: 16, color: VolexColors.mute),
                    const SizedBox(width: 6),
                    Text(
                      'Approx. ${formatKm(km)} by road',
                      style: const TextStyle(
                        fontSize: 12,
                        color: VolexColors.mute,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 150,
                  child: RouteMapView(pickup: _pickup!, dropoff: _dropoff!),
                ),
              ],
              const SizedBox(height: 22),
              const _SectionTitle('Cargo'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in _cargoTypes)
                    ChoiceChip(
                      label: Text(c),
                      selected: _cargo == c,
                      showCheckmark: false,
                      selectedColor: VolexColors.brand,
                      backgroundColor: Colors.white,
                      side: BorderSide(
                        color: _cargo == c
                            ? VolexColors.brand
                            : VolexColors.line,
                      ),
                      labelStyle: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _cargo == c ? Colors.white : VolexColors.ink,
                      ),
                      onSelected: (_) => setState(() => _cargo = c),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Weight (kg)',
                hint: 'e.g. 25',
                controller: _weight,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'Notes for the driver (optional)',
                hint: 'e.g. Fragile, call on arrival',
                controller: _notes,
                textInputAction: TextInputAction.done,
              ),
              const SizedBox(height: 22),
              const _SectionTitle('Vehicle'),
              for (final v in VehicleType.values) ...[
                _VehicleCard(
                  type: v,
                  distanceKm: km,
                  weightKg: _weightKg,
                  selected: _vehicle == v && _selected == v,
                  onTap: () => setState(() {
                    _vehicle = v;
                    _error = null;
                  }),
                ),
                const SizedBox(height: 10),
              ],
              if (km != null && vehicle != null) ...[
                const SizedBox(height: 6),
                _FareBreakdown(vehicle: vehicle, distanceKm: km),
              ],
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: VolexColors.soft, width: 1.5)),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Estimated fare',
                    style: TextStyle(fontSize: 11, color: VolexColors.mute),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    fare == null ? '—' : formatOmr(fare),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: VolexColors.brand,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 20),
              Expanded(
                child: AppButton(
                  label: 'Confirm booking',
                  style: AppButtonStyle.accent,
                  loading: _submitting,
                  onPressed: _confirm,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: VolexColors.ink,
          ),
        ),
      );
}

class _PlaceField extends StatelessWidget {
  const _PlaceField({
    required this.label,
    required this.hint,
    required this.place,
    required this.marker,
    required this.onTap,
  });

  final String label;
  final String hint;
  final Place? place;
  final Widget marker;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: VolexColors.mute,
          ),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: VolexColors.line),
            ),
            child: Row(
              children: [
                marker,
                const SizedBox(width: 12),
                Expanded(
                  child: place == null
                      ? Text(
                          hint,
                          style: const TextStyle(
                            fontSize: 14,
                            color: VolexColors.hint,
                          ),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              place!.name,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              place!.area,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: VolexColors.mute,
                              ),
                            ),
                          ],
                        ),
                ),
                const Icon(Icons.expand_more_rounded, color: VolexColors.mute),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _VehicleCard extends StatelessWidget {
  const _VehicleCard({
    required this.type,
    required this.distanceKm,
    required this.weightKg,
    required this.selected,
    required this.onTap,
  });

  final VehicleType type;
  final double? distanceKm;
  final double? weightKg;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tooHeavy = weightKg != null && weightKg! > type.maxWeightKg;
    final price =
        distanceKm == null ? null : formatOmr(type.fareFor(distanceKm!));

    return Opacity(
      opacity: tooHeavy ? 0.45 : 1,
      child: InkWell(
        onTap: tooHeavy ? null : onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected ? VolexColors.accentSoft : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? VolexColors.accent : VolexColors.line,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: selected ? VolexColors.accent : VolexColors.soft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  type.icon,
                  color: selected ? Colors.white : VolexColors.brand,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      type.label,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      tooHeavy
                          ? 'Too heavy · max ${type.maxWeightKg} kg'
                          : 'Up to ${type.maxWeightKg} kg',
                      style: const TextStyle(
                        fontSize: 12,
                        color: VolexColors.mute,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                price ?? '—',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: VolexColors.brand,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FareBreakdown extends StatelessWidget {
  const _FareBreakdown({required this.vehicle, required this.distanceKm});

  final VehicleType vehicle;
  final double distanceKm;

  @override
  Widget build(BuildContext context) {
    Widget row(String k, String v, {bool bold = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                k,
                style: TextStyle(
                  fontSize: 13,
                  color: bold ? VolexColors.ink : VolexColors.mute,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
              Text(
                v,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
                ),
              ),
            ],
          ),
        );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: VolexColors.soft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          row('Base fare', formatOmr(vehicle.baseFare)),
          row(
            '${formatKm(distanceKm)} × ${vehicle.perKmRate.toStringAsFixed(3)} / km',
            formatOmr(distanceKm * vehicle.perKmRate),
          ),
          row('Estimated time', formatDuration(vehicle.minutesFor(distanceKm))),
          const Divider(height: 16),
          row('Estimated total', formatOmr(vehicle.fareFor(distanceKm)),
              bold: true),
          const SizedBox(height: 4),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Estimate only. Final fare is confirmed on delivery.',
              style: TextStyle(fontSize: 11, color: VolexColors.hint),
            ),
          ),
        ],
      ),
    );
  }
}
