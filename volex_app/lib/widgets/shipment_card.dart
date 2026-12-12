import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/shipment.dart';
import 'status_badge.dart';

class ShipmentCard extends StatelessWidget {
  const ShipmentCard({
    super.key,
    required this.shipment,
    required this.onTap,
    this.showCustomer = false,
  });

  final Shipment shipment;
  final VoidCallback onTap;
  final bool showCustomer;

  @override
  Widget build(BuildContext context) {
    final s = shipment;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: VolexColors.line.withValues(alpha: 0.7)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      s.code,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: VolexColors.ink,
                      ),
                    ),
                  ),
                  StatusBadge(s.status),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.circle, size: 10, color: VolexColors.brand),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.pickup.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.square_rounded,
                      size: 10, color: VolexColors.accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.dropoff.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${s.vehicle.label} · ${s.cargoType} · ${formatWeight(s.weightKg)} · ${formatKm(s.distanceKm)}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: VolexColors.mute,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    formatOmr(s.estimatedFare),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: VolexColors.brand,
                    ),
                  ),
                ],
              ),
              if (showCustomer) ...[
                const SizedBox(height: 6),
                Text(
                  'Customer: ${s.customerName}'
                  '${s.driverName != null ? '  ·  Driver: ${s.driverName}' : ''}',
                  style: const TextStyle(fontSize: 12, color: VolexColors.mute),
                ),
              ],
              const SizedBox(height: 4),
              Text(
                formatDateTime(s.createdAt),
                style: const TextStyle(fontSize: 11, color: VolexColors.hint),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
