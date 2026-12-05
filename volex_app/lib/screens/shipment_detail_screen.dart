import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/app_user.dart';
import '../models/shipment.dart';
import '../providers/auth_provider.dart';
import '../services/shipment_repository.dart';
import '../widgets/app_button.dart';
import '../widgets/message_banner.dart';
import '../widgets/status_badge.dart';

/// Shared by all roles. What the bottom action does depends on who is looking:
/// customer -> cancel, driver -> accept / advance status, admin -> read only.
class ShipmentDetailScreen extends StatefulWidget {
  const ShipmentDetailScreen({
    super.key,
    required this.shipmentId,
    this.justBooked = false,
  });

  final String shipmentId;
  final bool justBooked;

  @override
  State<ShipmentDetailScreen> createState() => _ShipmentDetailScreenState();
}

class _ShipmentDetailScreenState extends State<ShipmentDetailScreen> {
  late final Stream<Shipment?> _stream;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _stream = context.read<ShipmentRepository>().watchById(widget.shipmentId);
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on ShipmentException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Something went wrong. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmCancel(ShipmentRepository repo, Shipment s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel shipment?'),
        content: Text('${s.code} will be cancelled and the driver notified.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep it'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Cancel shipment',
              style: TextStyle(color: VolexColors.error),
            ),
          ),
        ],
      ),
    );
    if (ok == true) await _run(() => repo.cancel(s.id));
  }

  Widget? _actionBar(ShipmentRepository repo, Shipment s, AppUser user) {
    Widget? button;

    if (user.role == UserRole.customer &&
        s.customerId == user.id &&
        (s.status == ShipmentStatus.pending ||
            s.status == ShipmentStatus.assigned)) {
      button = AppButton(
        label: 'Cancel shipment',
        style: AppButtonStyle.outline,
        loading: _busy,
        onPressed: () => _confirmCancel(repo, s),
      );
    } else if (user.role == UserRole.driver) {
      if (s.status == ShipmentStatus.pending) {
        button = AppButton(
          label: 'Accept job',
          style: AppButtonStyle.accent,
          loading: _busy,
          onPressed: () => _run(() => repo.acceptJob(s.id, user)),
        );
      } else if (s.driverId == user.id && s.status.next != null) {
        final next = s.status.next!;
        final label = switch (next) {
          ShipmentStatus.pickedUp => 'Mark as picked up',
          ShipmentStatus.inTransit => 'Mark as in transit',
          _ => 'Mark as delivered',
        };
        button = AppButton(
          label: label,
          loading: _busy,
          onPressed: () => _run(() => repo.advanceStatus(s.id, next)),
        );
      }
    }

    if (button == null) return null;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: VolexColors.soft, width: 1.5)),
      ),
      child: SafeArea(top: false, child: button),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.read<ShipmentRepository>();
    final user = context.watch<AuthProvider>().user!;

    return StreamBuilder<Shipment?>(
      stream: _stream,
      builder: (context, snapshot) {
        final s = snapshot.data;

        if (snapshot.connectionState == ConnectionState.waiting && s == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Shipment')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        if (s == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Shipment')),
            body: const Center(child: Text('Shipment not found.')),
          );
        }

        return Scaffold(
          backgroundColor: VolexColors.soft,
          appBar: AppBar(
            title: Text(s.code),
            backgroundColor: Colors.white,
          ),
          bottomNavigationBar: _actionBar(repo, s, user),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (widget.justBooked) ...[
                const MessageBanner(
                  kind: BannerKind.success,
                  message:
                      'Booking confirmed! A driver will accept your shipment shortly.',
                ),
                const SizedBox(height: 12),
              ],
              if (_error != null) ...[
                MessageBanner(message: _error!, kind: BannerKind.error),
                const SizedBox(height: 12),
              ],
              _Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        StatusBadge(s.status),
                        const Spacer(),
                        Text(
                          formatOmr(s.estimatedFare),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: VolexColors.navy,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _RouteStop(
                      icon: const Icon(Icons.circle,
                          size: 12, color: VolexColors.navy),
                      label: 'PICKUP',
                      name: s.pickup.name,
                      area: s.pickup.area,
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 5),
                      child: Container(
                        width: 2,
                        height: 18,
                        color: VolexColors.line,
                      ),
                    ),
                    _RouteStop(
                      icon: const Icon(Icons.square_rounded,
                          size: 12, color: VolexColors.orange),
                      label: 'DROP-OFF',
                      name: s.dropoff.name,
                      area: s.dropoff.area,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _Card(
                child: Column(
                  children: [
                    _InfoRow('Cargo', s.cargoType),
                    _InfoRow('Weight', formatWeight(s.weightKg)),
                    _InfoRow('Vehicle', s.vehicle.label),
                    _InfoRow('Distance', formatKm(s.distanceKm)),
                    _InfoRow('Est. time', formatDuration(s.estimatedMinutes)),
                    if (s.notes.isNotEmpty) _InfoRow('Notes', s.notes),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _Card(
                child: Column(
                  children: [
                    _InfoRow('Customer', s.customerName),
                    if (s.customerPhone.isNotEmpty)
                      _InfoRow('Phone', s.customerPhone),
                    _InfoRow('Driver', s.driverName ?? 'Waiting for a driver'),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Status timeline',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _Timeline(events: s.history),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: child,
      );
}

class _RouteStop extends StatelessWidget {
  const _RouteStop({
    required this.icon,
    required this.label,
    required this.name,
    required this.area,
  });

  final Widget icon;
  final String label;
  final String name;
  final String area;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(padding: const EdgeInsets.only(top: 4), child: icon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: VolexColors.hint,
                    letterSpacing: 0.8,
                  ),
                ),
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  area,
                  style: const TextStyle(fontSize: 12, color: VolexColors.mute),
                ),
              ],
            ),
          ),
        ],
      );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 88,
              child: Text(
                label,
                style: const TextStyle(fontSize: 13, color: VolexColors.mute),
              ),
            ),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.events});
  final List<StatusEvent> events;

  @override
  Widget build(BuildContext context) {
    final items = events.reversed.toList(); // newest first
    return Column(
      children: [
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i == 0 ? VolexColors.orange : Colors.white,
                    border: Border.all(
                      color: i == 0 ? VolexColors.orange : VolexColors.line,
                      width: 2,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    items[i].status.label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: i == 0 ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                ),
                Text(
                  formatDateTime(items[i].at),
                  style: const TextStyle(fontSize: 12, color: VolexColors.mute),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
