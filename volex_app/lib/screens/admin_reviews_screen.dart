import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/shipment.dart';
import '../services/shipment_repository.dart';
import 'shipment_detail_screen.dart';

/// Admin: every customer review, the average rating, the star breakdown and
/// a per-driver average.
class AdminReviewsScreen extends StatefulWidget {
  const AdminReviewsScreen({super.key});

  @override
  State<AdminReviewsScreen> createState() => _AdminReviewsScreenState();
}

class _AdminReviewsScreenState extends State<AdminReviewsScreen> {
  late final Stream<List<Shipment>> _stream;
  int? _stars; // filter: null = all

  @override
  void initState() {
    super.initState();
    _stream = context.read<ShipmentRepository>().watch();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VolexColors.soft,
      appBar: AppBar(
        title: const Text('Reviews & feedback'),
        backgroundColor: Colors.white,
      ),
      body: StreamBuilder<List<Shipment>>(
        stream: _stream,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final reviewed = snap.data!.where((s) => s.rating != null).toList()
            ..sort((a, b) => (b.reviewedAt ?? b.createdAt)
                .compareTo(a.reviewedAt ?? a.createdAt));
          if (reviewed.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'No reviews yet.\nCustomers can rate a trip once it is delivered.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: VolexColors.mute),
                ),
              ),
            );
          }

          final avg = reviewed.fold<int>(0, (sum, s) => sum + s.rating!) /
              reviewed.length;
          final counts = List<int>.generate(
              5, (i) => reviewed.where((s) => s.rating == 5 - i).length);

          final byDriver = <String, List<int>>{};
          for (final s in reviewed) {
            byDriver.putIfAbsent(s.driverName ?? 'Unknown', () => []).add(s.rating!);
          }

          final shown = _stars == null
              ? reviewed
              : reviewed.where((s) => s.rating == _stars).toList();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _SummaryCard(avg: avg, total: reviewed.length, counts: counts),
              const SizedBox(height: 12),
              _Card(
                title: 'Drivers',
                child: Column(
                  children: [
                    for (final e in byDriver.entries)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            const CircleAvatar(
                              radius: 16,
                              backgroundColor: VolexColors.accentSoft,
                              child: Icon(Icons.person_outline,
                                  size: 18, color: VolexColors.accent),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(e.key,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600)),
                            ),
                            const Icon(Icons.star_rounded,
                                size: 18, color: Color(0xFFF5A524)),
                            const SizedBox(width: 2),
                            Text(
                              (e.value.reduce((a, b) => a + b) / e.value.length)
                                  .toStringAsFixed(1),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            Text('  (${e.value.length})',
                                style: const TextStyle(
                                    color: VolexColors.mute, fontSize: 12)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final v in <int?>[null, 5, 4, 3, 2, 1])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: v == null
                              ? const Text('All')
                              : Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text('$v'),
                                    const SizedBox(width: 2),
                                    const Icon(Icons.star_rounded,
                                        size: 16, color: Color(0xFFF5A524)),
                                  ],
                                ),
                          showCheckmark: false,
                          selected: _stars == v,
                          onSelected: (_) => setState(() => _stars = v),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              if (shown.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('No reviews with this rating.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: VolexColors.mute)),
                ),
              for (final s in shown)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _ReviewTile(shipment: s),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard(
      {required this.avg, required this.total, required this.counts});

  final double avg;
  final int total;
  final List<int> counts; // index 0 = 5 stars

  @override
  Widget build(BuildContext context) {
    final maxCount = counts.reduce((a, b) => a > b ? a : b).clamp(1, 1 << 30);
    return _Card(
      child: Row(
        children: [
          Column(
            children: [
              Text(
                avg.toStringAsFixed(1),
                style: const TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w800,
                  color: VolexColors.ink,
                ),
              ),
              _Stars(avg.round()),
              const SizedBox(height: 4),
              Text('$total reviews',
                  style:
                      const TextStyle(fontSize: 12, color: VolexColors.mute)),
            ],
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              children: [
                for (var i = 0; i < 5; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 14,
                          child: Text('${5 - i}',
                              style: const TextStyle(
                                  fontSize: 12, color: VolexColors.mute)),
                        ),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: counts[i] / maxCount,
                              minHeight: 8,
                              backgroundColor: VolexColors.soft,
                              color: VolexColors.accent,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 24,
                          child: Text('${counts[i]}',
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                  fontSize: 12, color: VolexColors.mute)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.shipment});
  final Shipment shipment;

  @override
  Widget build(BuildContext context) {
    final s = shipment;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => ShipmentDetailScreen(shipmentId: s.id),
        )),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _Stars(s.rating!),
                  const Spacer(),
                  Text(
                    formatDateTime(s.reviewedAt ?? s.createdAt),
                    style:
                        const TextStyle(fontSize: 11, color: VolexColors.hint),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                s.reviewComment.isEmpty ? 'No comment' : '“${s.reviewComment}”',
                style: TextStyle(
                  fontSize: 14,
                  color: s.reviewComment.isEmpty
                      ? VolexColors.hint
                      : VolexColors.ink,
                  fontStyle: s.reviewComment.isEmpty
                      ? FontStyle.italic
                      : FontStyle.normal,
                ),
              ),
              if (s.reviewTags.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final t in s.reviewTags)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: VolexColors.accentSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(t,
                            style: const TextStyle(
                                fontSize: 11, color: VolexColors.accent)),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              Text(
                '${s.code} · ${s.customerName} → driver ${s.driverName ?? '-'}',
                style: const TextStyle(fontSize: 12, color: VolexColors.mute),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stars extends StatelessWidget {
  const _Stars(this.value);
  final int value;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            Icon(
              i <= value ? Icons.star_rounded : Icons.star_outline_rounded,
              size: 18,
              color: const Color(0xFFF5A524),
            ),
        ],
      );
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.title});
  final Widget child;
  final String? title;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null) ...[
              Text(title!,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
            ],
            child,
          ],
        ),
      );
}
