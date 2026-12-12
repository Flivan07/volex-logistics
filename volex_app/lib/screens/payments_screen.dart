import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/shipment.dart';
import '../services/shipment_repository.dart';
import '../widgets/section_card.dart';
import 'payment_screen.dart';
import 'receipt_screen.dart';

/// Customer: outstanding payments and receipts.
class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({super.key, required this.customerId});

  final String customerId;

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  late final Stream<List<Shipment>> _stream;

  @override
  void initState() {
    super.initState();
    _stream =
        context.read<ShipmentRepository>().watch(customerId: widget.customerId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VolexColors.soft,
      appBar:
          AppBar(title: const Text('Payments'), backgroundColor: Colors.white),
      body: StreamBuilder<List<Shipment>>(
        stream: _stream,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final all = snap.data!
              .where((s) => s.status != ShipmentStatus.cancelled || s.isPaid)
              .toList();
          final due = all.where((s) => s.canPay).toList();
          final paid = all.where((s) => s.isPaid).toList();
          final dueTotal = due.fold<double>(0, (sum, s) => sum + s.fare.total);
          final paidTotal =
              paid.fold<double>(0, (sum, s) => sum + (s.amountPaid ?? 0));

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: _Stat(
                      label: 'Due',
                      value: formatOmr(dueTotal),
                      dark: true,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _Stat(label: 'Paid', value: formatOmr(paidTotal)),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (due.isNotEmpty) ...[
                const _Header('Awaiting payment'),
                for (final s in due)
                  _PaymentRow(
                    shipment: s,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => PaymentScreen(shipment: s),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
              ],
              const _Header('Receipts'),
              if (paid.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'No payments yet.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: VolexColors.mute),
                  ),
                ),
              for (final s in paid)
                _PaymentRow(
                  shipment: s,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ReceiptScreen(shipment: s),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.dark = false});
  final String label;
  final String value;
  final bool dark;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: dark ? VolexColors.brand : Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: dark ? Colors.white70 : VolexColors.mute,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: dark ? Colors.white : VolexColors.ink,
              ),
            ),
          ],
        ),
      );
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          text,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
        ),
      );
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({required this.shipment, required this.onTap});
  final Shipment shipment;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = shipment;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: s.isPaid ? VolexColors.successSoft : VolexColors.accentSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    s.isPaid ? Icons.receipt_long_rounded : Icons.payments_outlined,
                    color: s.isPaid ? VolexColors.success : VolexColors.accent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.code,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        s.isPaid
                            ? '${s.paymentMethod?.label ?? 'Paid'} · ${formatDateTime(s.paidAt ?? s.createdAt)}'
                            : '${s.pickup.name} → ${s.dropoff.name}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: VolexColors.mute,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatOmr(s.amountPaid ?? s.fare.total),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    s.isPaid
                        ? const Pill('Paid',
                            bg: VolexColors.successSoft, fg: VolexColors.success)
                        : const Pill('Pay now',
                            bg: VolexColors.accent, fg: Colors.white),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
