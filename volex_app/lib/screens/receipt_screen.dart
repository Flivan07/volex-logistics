import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/shipment.dart';
import '../widgets/app_button.dart';
import '../widgets/section_card.dart';
import '../widgets/volex_logo.dart';

/// Invoice / receipt for a paid shipment.
class ReceiptScreen extends StatelessWidget {
  const ReceiptScreen({
    super.key,
    required this.shipment,
    this.justPaid = false,
  });

  final Shipment shipment;
  final bool justPaid;

  String _asText() {
    final s = shipment;
    final f = s.fare;
    return [
      'VOLEX – Receipt',
      'Invoice: INV-${s.code.substring(3)}',
      'Shipment: ${s.code}',
      'Date: ${formatDateTime(s.paidAt ?? DateTime.now())}',
      'Route: ${s.pickup.name} -> ${s.dropoff.name}',
      'Vehicle: ${s.vehicle.label}, ${formatKm(s.distanceKm)}',
      'Base fare: ${formatOmr(f.baseFare)}',
      'Distance charge: ${formatOmr(f.distanceCharge)}',
      'VAT (5%): ${formatOmr(f.vat)}',
      'Total paid: ${formatOmr(s.amountPaid ?? f.total)}',
      'Method: ${s.paymentMethod?.label ?? '-'}',
      'Transaction: ${s.transactionId ?? '-'}',
    ].join('\n');
  }

  @override
  Widget build(BuildContext context) {
    final s = shipment;
    final f = s.fare;

    return Scaffold(
      backgroundColor: VolexColors.soft,
      appBar: AppBar(
        title: const Text('Receipt'),
        backgroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Copy receipt',
            icon: const Icon(Icons.copy_rounded),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: _asText()));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Receipt copied')),
                );
              }
            },
          ),
        ],
      ),
      bottomNavigationBar: Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        child: SafeArea(
          top: false,
          child: AppButton(
            label: 'Done',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: VolexColors.brand,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                const VolexLogo(size: 52),
                const SizedBox(height: 18),
                Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    color: VolexColors.success,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_rounded,
                      color: Colors.white, size: 32),
                ),
                const SizedBox(height: 12),
                Text(
                  justPaid ? 'Payment successful' : 'Paid',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.75),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  formatOmr(s.amountPaid ?? f.total),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: 'Invoice',
            trailing: Text(
              'INV-${s.code.substring(3)}',
              style: const TextStyle(fontSize: 12, color: VolexColors.mute),
            ),
            child: Column(
              children: [
                InfoRow('Shipment', s.code),
                InfoRow('Paid on', formatDateTime(s.paidAt ?? DateTime.now())),
                InfoRow('Method', s.paymentMethod?.label ?? '—'),
                InfoRow('Transaction', s.transactionId ?? '—'),
                InfoRow('Billed to', s.customerName),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: 'Charges',
            child: Column(
              children: [
                InfoRow('Route', '${s.pickup.name} → ${s.dropoff.name}'),
                InfoRow('Service',
                    '${s.vehicle.label} · ${s.cargoType} · ${formatWeight(s.weightKg)}'),
                InfoRow('Distance', formatKm(s.distanceKm)),
                const Divider(height: 20),
                InfoRow('Base fare', formatOmr(f.baseFare)),
                InfoRow('Distance charge', formatOmr(f.distanceCharge)),
                InfoRow('VAT (5%)', formatOmr(f.vat)),
                const Divider(height: 20),
                InfoRow('Total', formatOmr(s.amountPaid ?? f.total), bold: true),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Volex · Muscat, Sultanate of Oman\nThank you for shipping with us.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: VolexColors.mute, height: 1.5),
          ),
        ],
      ),
    );
  }
}
