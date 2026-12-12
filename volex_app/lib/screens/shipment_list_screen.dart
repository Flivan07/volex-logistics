import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../models/shipment.dart';
import '../services/shipment_repository.dart';
import '../widgets/shipment_card.dart';
import 'shipment_detail_screen.dart';

enum ShipmentFilter {
  all('All'),
  pending('Pending'),
  active('Active'),
  delivered('Delivered'),
  cancelled('Cancelled');

  const ShipmentFilter(this.label);
  final String label;

  bool matches(Shipment s) => switch (this) {
        ShipmentFilter.all => true,
        ShipmentFilter.pending => s.status == ShipmentStatus.pending,
        ShipmentFilter.active => s.status.isActive,
        ShipmentFilter.delivered => s.status == ShipmentStatus.delivered,
        ShipmentFilter.cancelled => s.status == ShipmentStatus.cancelled,
      };
}

/// Customer history / tracking list (pass [customerId]) or the admin list of
/// every shipment (leave [customerId] null). Has status filter chips.
class ShipmentListScreen extends StatefulWidget {
  const ShipmentListScreen({
    super.key,
    required this.title,
    this.customerId,
    this.initialFilter = ShipmentFilter.all,
    this.showCustomer = false,
  });

  final String title;
  final String? customerId;
  final ShipmentFilter initialFilter;
  final bool showCustomer;

  @override
  State<ShipmentListScreen> createState() => _ShipmentListScreenState();
}

class _ShipmentListScreenState extends State<ShipmentListScreen> {
  late final Stream<List<Shipment>> _stream;
  late ShipmentFilter _filter;

  @override
  void initState() {
    super.initState();
    _filter = widget.initialFilter;
    _stream = context
        .read<ShipmentRepository>()
        .watch(customerId: widget.customerId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VolexColors.soft,
      appBar: AppBar(title: Text(widget.title), backgroundColor: Colors.white),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final f in ShipmentFilter.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(f.label),
                        selected: _filter == f,
                        showCheckmark: false,
                        selectedColor: VolexColors.brand,
                        backgroundColor: Colors.white,
                        side: BorderSide(
                          color: _filter == f
                              ? VolexColors.brand
                              : VolexColors.line,
                        ),
                        labelStyle: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _filter == f ? Colors.white : VolexColors.ink,
                        ),
                        onSelected: (_) => setState(() => _filter = f),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Shipment>>(
              stream: _stream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Could not load shipments. Check your connection.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final items =
                    snapshot.data!.where(_filter.matches).toList();
                if (items.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.inventory_2_outlined,
                            size: 48, color: VolexColors.hint),
                        const SizedBox(height: 10),
                        Text(
                          _filter == ShipmentFilter.all
                              ? 'No shipments yet'
                              : 'No ${_filter.label.toLowerCase()} shipments',
                          style: const TextStyle(color: VolexColors.mute),
                        ),
                      ],
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 10),
                  itemBuilder: (context, i) => ShipmentCard(
                    shipment: items[i],
                    showCustomer: widget.showCustomer,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            ShipmentDetailScreen(shipmentId: items[i].id),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
