import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../models/shipment.dart';
import '../providers/auth_provider.dart';
import '../models/fleet.dart';
import '../services/fleet_repository.dart';
import '../services/shipment_repository.dart';
import '../widgets/shipment_card.dart';
import 'shipment_detail_screen.dart';

/// Driver job board: open jobs to accept, and the driver's own jobs.
class DriverJobsScreen extends StatefulWidget {
  const DriverJobsScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<DriverJobsScreen> createState() => _DriverJobsScreenState();
}

class _DriverJobsScreenState extends State<DriverJobsScreen> {
  late final Stream<List<Shipment>> _open;
  late final Stream<List<Shipment>> _mine;
  late final Stream<DriverProfile?> _profile;

  @override
  void initState() {
    super.initState();
    final repo = context.read<ShipmentRepository>();
    final user = context.read<AuthProvider>().user!;
    _open = repo.watch(status: ShipmentStatus.pending);
    _mine = repo.watch(driverId: user.id);
    _profile = context.read<FleetRepository>().watchDriver(user.id);
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: widget.initialTab,
      child: Scaffold(
        backgroundColor: VolexColors.soft,
        appBar: AppBar(
          title: const Text('Job board'),
          backgroundColor: Colors.white,
          bottom: const TabBar(
            labelColor: VolexColors.brand,
            unselectedLabelColor: VolexColors.mute,
            indicatorColor: VolexColors.accent,
            labelStyle: TextStyle(fontWeight: FontWeight.w700),
            tabs: [
              Tab(text: 'Open jobs'),
              Tab(text: 'My jobs'),
            ],
          ),
        ),
        body: Column(
          children: [
            StreamBuilder<DriverProfile?>(
              stream: _profile,
              builder: (context, snap) => _DriverStrip(profile: snap.data),
            ),
            Expanded(
              child: TabBarView(
          children: [
            _JobList(
              stream: _open,
              emptyText: 'No open jobs right now.\nNew bookings appear here.',
            ),
            _JobList(
              stream: _mine,
              emptyText: "You haven't accepted any jobs yet.",
            ),
          ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One-line status: approval, online state and the mapped vehicle.
class _DriverStrip extends StatelessWidget {
  const _DriverStrip({required this.profile});
  final DriverProfile? profile;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    if (p == null) return const SizedBox.shrink();
    final String text;
    final Color color;
    if (!p.isApproved) {
      text = p.status == DriverStatus.pending
          ? 'Waiting for admin approval – you can browse jobs but not accept yet.'
          : 'Account suspended – contact the Volex admin.';
      color = VolexColors.accent;
    } else if (!p.hasVehicle) {
      text = 'No vehicle mapped to you yet – ask the admin.';
      color = VolexColors.accent;
    } else {
      text = '${p.isAvailable ? 'Online' : 'Offline'} · '
          '${p.vehicleType?.label ?? 'Vehicle'} ${p.vehiclePlate}';
      color = p.isAvailable ? VolexColors.success : VolexColors.mute;
    }
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        children: [
          Icon(Icons.circle, size: 10, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color == VolexColors.mute ? VolexColors.mute : VolexColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _JobList extends StatefulWidget {
  const _JobList({required this.stream, required this.emptyText});

  final Stream<List<Shipment>> stream;
  final String emptyText;

  @override
  State<_JobList> createState() => _JobListState();
}

class _JobListState extends State<_JobList>
    with AutomaticKeepAliveClientMixin {
  // Keeps the stream subscription alive while switching tabs.
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return StreamBuilder<List<Shipment>>(
      stream: widget.stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Could not load jobs.'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final items = snapshot.data!;
        if (items.isEmpty) {
          return Center(
            child: Text(
              widget.emptyText,
              textAlign: TextAlign.center,
              style: const TextStyle(color: VolexColors.mute, height: 1.4),
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          separatorBuilder: (context, index) => const SizedBox(height: 10),
          itemBuilder: (context, i) => ShipmentCard(
            shipment: items[i],
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ShipmentDetailScreen(shipmentId: items[i].id),
              ),
            ),
          ),
        );
      },
    );
  }
}
