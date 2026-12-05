import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../models/shipment.dart';
import '../providers/auth_provider.dart';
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

  @override
  void initState() {
    super.initState();
    final repo = context.read<ShipmentRepository>();
    final user = context.read<AuthProvider>().user!;
    _open = repo.watch(status: ShipmentStatus.pending);
    _mine = repo.watch(driverId: user.id);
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
            labelColor: VolexColors.navy,
            unselectedLabelColor: VolexColors.mute,
            indicatorColor: VolexColors.orange,
            labelStyle: TextStyle(fontWeight: FontWeight.w700),
            tabs: [
              Tab(text: 'Open jobs'),
              Tab(text: 'My jobs'),
            ],
          ),
        ),
        body: TabBarView(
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
          separatorBuilder: (_, __) => const SizedBox(height: 10),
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
