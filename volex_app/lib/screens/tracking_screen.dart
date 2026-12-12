import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/shipment.dart';
import '../providers/auth_provider.dart';
import '../services/shipment_repository.dart';
import '../widgets/route_map.dart';
import '../widgets/section_card.dart';
import '../widgets/status_badge.dart';

/// Live tracking: map with the driver's position, ETA and progress steps.
///
/// The driver position is estimated from the shipment status and the time
/// since the last status change. In demo mode the trip plays back in about a
/// minute so it visibly moves. For real GPS, have the driver app write its
/// location (geolocator package) to `driver_locations/{driverId}` and read it
/// here instead of [_estimate].
class TrackingScreen extends StatefulWidget {
  const TrackingScreen({super.key, required this.shipmentId});

  final String shipmentId;

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  late final Stream<Shipment?> _stream;
  late final bool _demo;
  Timer? _ticker;
  final DateTime _openedAt = DateTime.now();

  // Where the playback started, per status, so the marker never jumps back.
  final Map<ShipmentStatus, double> _startAt = {};

  static const _approachMinutes = 12;
  static const _demoTripSeconds = 60;

  @override
  void initState() {
    super.initState();
    _stream = context.read<ShipmentRepository>().watchById(widget.shipmentId);
    _demo = context.read<AuthProvider>().isDemo;
    _ticker = Timer.periodic(
      const Duration(milliseconds: 500),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  DateTime _since(Shipment s, ShipmentStatus status) {
    for (final e in s.history.reversed) {
      if (e.status == status) return e.at;
    }
    return s.createdAt;
  }

  double _playback(ShipmentStatus status, double real) {
    if (!_demo) return real;
    final start = _startAt.putIfAbsent(status, () => math.min(real, 0.55));
    final secs = DateTime.now().difference(_openedAt).inMilliseconds / 1000;
    return start + (secs / _demoTripSeconds) * (1 - start);
  }

  /// (driverT for the map, minutes left, headline)
  (double?, int?, String) _estimate(Shipment s) {
    final now = DateTime.now();
    switch (s.status) {
      case ShipmentStatus.pending:
        return (null, null, 'Waiting for a driver to accept');
      case ShipmentStatus.assigned:
        final mins = now.difference(_since(s, ShipmentStatus.assigned)).inSeconds /
            60;
        final p = _playback(s.status, mins / _approachMinutes).clamp(0.0, 0.97);
        final left = ((1 - p) * _approachMinutes).ceil();
        return (-1 + p, left, 'Driver is heading to pickup');
      case ShipmentStatus.pickedUp:
        return (0.0, s.estimatedMinutes, 'Cargo picked up');
      case ShipmentStatus.inTransit:
        final mins =
            now.difference(_since(s, ShipmentStatus.inTransit)).inSeconds / 60;
        final total = math.max(s.estimatedMinutes, 1);
        final p = _playback(s.status, mins / total).clamp(0.0, 0.98);
        final left = math.max(1, ((1 - p) * total).ceil());
        return (p, left, 'On the way to drop-off');
      case ShipmentStatus.delivered:
        return (1.0, 0, 'Delivered');
      case ShipmentStatus.cancelled:
        return (null, null, 'Shipment cancelled');
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Shipment?>(
      stream: _stream,
      builder: (context, snap) {
        final s = snap.data;
        if (s == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Live tracking')),
            body: Center(
              child: snap.connectionState == ConnectionState.waiting
                  ? const CircularProgressIndicator()
                  : const Text('Shipment not found.'),
            ),
          );
        }
        final (driverT, minutesLeft, headline) = _estimate(s);

        return Scaffold(
          backgroundColor: VolexColors.soft,
          appBar: AppBar(
            title: Text('Tracking ${s.code}'),
            backgroundColor: Colors.white,
          ),
          body: Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: RouteMapView(
                        pickup: s.pickup,
                        dropoff: s.dropoff,
                        driverT: driverT,
                        borderRadius: 0,
                      ),
                    ),
                    if (s.status.isActive)
                      Positioned(
                        top: 12,
                        left: 12,
                        child: _LiveChip(demo: _demo),
                      ),
                  ],
                ),
              ),
              _BottomPanel(
                shipment: s,
                headline: headline,
                minutesLeft: minutesLeft,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _LiveChip extends StatelessWidget {
  const _LiveChip({required this.demo});
  final bool demo;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: VolexColors.brand,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: VolexColors.accent,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              demo ? 'LIVE · demo playback' : 'LIVE',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      );
}

class _BottomPanel extends StatelessWidget {
  const _BottomPanel({
    required this.shipment,
    required this.headline,
    required this.minutesLeft,
  });

  final Shipment shipment;
  final String headline;
  final int? minutesLeft;

  @override
  Widget build(BuildContext context) {
    final s = shipment;
    final eta = minutesLeft == null
        ? null
        : DateTime.now().add(Duration(minutes: minutesLeft!));

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(color: Color(0x1A000000), blurRadius: 16, offset: Offset(0, -4)),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        headline,
                        style: const TextStyle(
                          fontSize: 13,
                          color: VolexColors.mute,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        minutesLeft == null
                            ? s.status.label
                            : minutesLeft == 0
                                ? 'Arrived'
                                : '${formatDuration(minutesLeft!)} away',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: VolexColors.ink,
                        ),
                      ),
                      if (eta != null && minutesLeft! > 0)
                        Text(
                          'ETA ${formatDateTime(eta).split(', ').last}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: VolexColors.accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ),
                StatusBadge(s.status),
              ],
            ),
            const SizedBox(height: 16),
            _Steps(status: s.status),
            const SizedBox(height: 16),
            if (s.driverName != null)
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: VolexColors.brand,
                    child: Text(
                      initialsOf(s.driverName!),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.driverName!,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          '${s.vehicle.label}'
                          '${s.vehiclePlate != null ? ' · ${s.vehiclePlate}' : ''}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: VolexColors.mute,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: VolexColors.accent,
                    ),
                    tooltip: 'Call driver',
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Calling ${s.driverName}…')),
                    ),
                    icon: const Icon(Icons.call_rounded, color: Colors.white),
                  ),
                ],
              )
            else
              const Text(
                'A driver will be assigned shortly.',
                style: TextStyle(color: VolexColors.mute),
              ),
          ],
        ),
      ),
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps({required this.status});
  final ShipmentStatus status;

  static const _order = [
    ShipmentStatus.assigned,
    ShipmentStatus.pickedUp,
    ShipmentStatus.inTransit,
    ShipmentStatus.delivered,
  ];

  @override
  Widget build(BuildContext context) {
    final reached = _order.indexOf(status);
    return Row(
      children: [
        for (var i = 0; i < _order.length; i++) ...[
          Expanded(
            child: Column(
              children: [
                Container(
                  height: 5,
                  decoration: BoxDecoration(
                    color: i <= reached ? VolexColors.accent : VolexColors.soft,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _order[i].label,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: i == reached ? FontWeight.w800 : FontWeight.w500,
                    color: i <= reached ? VolexColors.ink : VolexColors.hint,
                  ),
                ),
              ],
            ),
          ),
          if (i < _order.length - 1) const SizedBox(width: 6),
        ],
      ],
    );
  }
}
