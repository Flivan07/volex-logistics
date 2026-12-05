import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/shipment.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.status, {super.key});

  final ShipmentStatus status;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg) = switch (status) {
      ShipmentStatus.pending => (VolexColors.orangeSoft, VolexColors.orange),
      ShipmentStatus.assigned ||
      ShipmentStatus.pickedUp ||
      ShipmentStatus.inTransit =>
        (const Color(0xFFE6EDF7), VolexColors.navy),
      ShipmentStatus.delivered => (
          VolexColors.successSoft,
          VolexColors.success
        ),
      ShipmentStatus.cancelled => (VolexColors.errorSoft, VolexColors.error),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
