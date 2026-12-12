import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/app_user.dart';
import '../models/shipment.dart';
import '../providers/auth_provider.dart';
import '../models/fleet.dart';
import '../services/fleet_repository.dart';
import '../services/shipment_repository.dart';
import '../widgets/app_button.dart';
import '../widgets/message_banner.dart';
import '../widgets/route_map.dart';
import '../widgets/section_card.dart';
import '../widgets/status_badge.dart';
import 'payment_screen.dart';
import 'receipt_screen.dart';
import 'review_screen.dart';
import 'tracking_screen.dart';

/// Shared by all roles. What the bottom action does depends on who is looking:
/// customer -> pay / track / review, driver -> accept / advance status,
/// admin -> assign a driver to a pending shipment.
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
    } on FleetException catch (e) {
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
        content: Text(
          '${s.code} will be cancelled and the driver notified.'
          '${s.isPaid ? ' Your payment will be refunded.' : ''}',
        ),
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

  /// Only approved drivers with a mapped vehicle can take jobs.
  Future<void> _accept(ShipmentRepository repo, Shipment s, AppUser user) async {
    final profile = await context.read<FleetRepository>().getDriver(user.id);
    if (profile == null || !profile.isApproved) {
      throw const ShipmentException(
        'Your driver account is waiting for admin approval.',
      );
    }
    if (!profile.hasVehicle) {
      throw const ShipmentException(
        'No vehicle is assigned to you yet. Ask the admin to map one.',
      );
    }
    await repo.acceptJob(s.id, user, vehiclePlate: profile.vehiclePlate);
  }

  /// Admin dispatch: pick an approved driver with a mapped vehicle and give
  /// them this pending shipment.
  Future<void> _assignDriver(ShipmentRepository repo, Shipment s) async {
    final fleet = context.read<FleetRepository>();
    final drivers = (await fleet.watchDrivers().first)
        .where((d) => d.isApproved && d.hasVehicle)
        .toList();
    if (!mounted) return;
    if (drivers.isEmpty) {
      throw const ShipmentException(
        'No approved driver with a vehicle. Approve a driver and map a vehicle first.',
      );
    }
    final picked = await showModalBottomSheet<DriverProfile>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Assign a driver',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
            ),
            for (final d in drivers)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: VolexColors.accentSoft,
                  child: Icon(d.vehicleType?.icon ?? Icons.person_outline,
                      color: VolexColors.accent),
                ),
                title: Text(d.fullName,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  '${d.vehiclePlate ?? ''} · ${d.vehicleType?.label ?? ''}'
                  '${d.isAvailable ? ' · Online' : ' · Offline'}',
                ),
                trailing: d.vehicleType == s.vehicle
                    ? const Pill('Match',
                        fg: VolexColors.success, bg: VolexColors.successSoft)
                    : null,
                onTap: () => Navigator.of(ctx).pop(d),
              ),
          ],
        ),
      ),
    );
    if (picked == null) return;
    await repo.acceptJob(
      s.id,
      AppUser(
        id: picked.userId,
        fullName: picked.fullName,
        email: picked.email,
        phone: picked.phone,
        role: UserRole.driver,
      ),
      vehiclePlate: picked.vehiclePlate,
    );
  }

  void _open(Widget screen) => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => screen),
      );

  Widget? _actionBar(ShipmentRepository repo, Shipment s, AppUser user) {
    Widget? button;

    final isOwner =
        user.role == UserRole.customer && s.customerId == user.id;
    if (isOwner && s.canPay) {
      button = AppButton(
        label: 'Pay ${formatOmr(s.fare.total)}',
        style: AppButtonStyle.accent,
        onPressed: () => _open(PaymentScreen(shipment: s)),
      );
    } else if (isOwner && s.canReview) {
      button = AppButton(
        label: 'Rate your delivery',
        style: AppButtonStyle.accent,
        onPressed: () => _open(ReviewScreen(shipment: s)),
      );
    } else if (isOwner && s.status.isActive) {
      button = AppButton(
        label: 'Track live',
        style: AppButtonStyle.accent,
        onPressed: () => _open(TrackingScreen(shipmentId: s.id)),
      );
    } else if (user.role == UserRole.admin &&
        s.status == ShipmentStatus.pending) {
      button = AppButton(
        label: 'Assign driver',
        style: AppButtonStyle.accent,
        loading: _busy,
        onPressed: () => _run(() => _assignDriver(repo, s)),
      );
    } else if (user.role == UserRole.driver) {
      if (s.status == ShipmentStatus.pending) {
        button = AppButton(
          label: 'Accept job',
          style: AppButtonStyle.accent,
          loading: _busy,
          onPressed: () => _run(() => _accept(repo, s, user)),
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

  Widget _mapCard(Shipment s) {
    final trackable = s.status.isActive || s.status == ShipmentStatus.delivered;
    final driverT = switch (s.status) {
      ShipmentStatus.assigned => -0.6,
      ShipmentStatus.pickedUp => 0.0,
      ShipmentStatus.inTransit => 0.5,
      ShipmentStatus.delivered => 1.0,
      _ => null,
    };
    return GestureDetector(
      onTap: trackable ? () => _open(TrackingScreen(shipmentId: s.id)) : null,
      child: Stack(
        children: [
          SizedBox(
            height: 170,
            child: RouteMapView(
              pickup: s.pickup,
              dropoff: s.dropoff,
              driverT: driverT,
            ),
          ),
          if (trackable)
            Positioned(
              right: 10,
              bottom: 10,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: VolexColors.brand,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.my_location_rounded,
                        size: 14, color: Colors.white),
                    SizedBox(width: 6),
                    Text(
                      'Live tracking',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _paymentCard(Shipment s, AppUser user) {
    final isOwner = user.role == UserRole.customer && s.customerId == user.id;
    return SectionCard(
      title: 'Payment',
      trailing: s.isPaid
          ? const Pill('Paid',
              bg: VolexColors.successSoft, fg: VolexColors.success)
          : s.status == ShipmentStatus.cancelled
              ? const Pill('Not charged',
                  bg: VolexColors.soft, fg: VolexColors.mute)
              : const Pill('Unpaid',
                  bg: VolexColors.accentSoft, fg: VolexColors.accent),
      child: Column(
        children: [
          InfoRow('Fare + VAT', formatOmr(s.fare.total)),
          if (s.isPaid) ...[
            InfoRow('Method', s.paymentMethod?.label ?? '—'),
            InfoRow('Transaction', s.transactionId ?? '—'),
            if (isOwner || user.role == UserRole.admin)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => _open(ReceiptScreen(shipment: s)),
                  icon: const Icon(Icons.receipt_long_rounded, size: 18),
                  label: const Text('View receipt'),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _reviewCard(Shipment s) {
    return SectionCard(
      title: 'Customer review',
      trailing: StarRating(value: s.rating ?? 0, size: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (s.reviewTags.isNotEmpty)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final t in s.reviewTags)
                  Pill(t, bg: VolexColors.soft, fg: VolexColors.ink),
              ],
            ),
          if (s.reviewComment.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('“${s.reviewComment}”', style: const TextStyle(fontSize: 13)),
          ],
          if (s.reviewTags.isEmpty && s.reviewComment.isEmpty)
            const Text(
              'Rated without a comment.',
              style: TextStyle(fontSize: 13, color: VolexColors.mute),
            ),
        ],
      ),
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
                      'Booking confirmed! Pay now or later – a driver will accept your shipment shortly.',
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
                            color: VolexColors.brand,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _RouteStop(
                      icon: const Icon(Icons.circle,
                          size: 12, color: VolexColors.brand),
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
                          size: 12, color: VolexColors.accent),
                      label: 'DROP-OFF',
                      name: s.dropoff.name,
                      area: s.dropoff.area,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _mapCard(s),
              const SizedBox(height: 12),
              _paymentCard(s, user),
              if (s.isReviewed) ...[
                const SizedBox(height: 12),
                _reviewCard(s),
              ],
              if (user.role == UserRole.customer &&
                  s.customerId == user.id &&
                  (s.status == ShipmentStatus.pending ||
                      s.status == ShipmentStatus.assigned)) ...[
                const SizedBox(height: 4),
                Center(
                  child: TextButton(
                    onPressed: _busy ? null : () => _confirmCancel(repo, s),
                    child: const Text(
                      'Cancel shipment',
                      style: TextStyle(color: VolexColors.error),
                    ),
                  ),
                ),
              ],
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
                    if (s.vehiclePlate != null)
                      _InfoRow('Vehicle no.', s.vehiclePlate!),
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
                    color: i == 0 ? VolexColors.accent : Colors.white,
                    border: Border.all(
                      color: i == 0 ? VolexColors.accent : VolexColors.line,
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
