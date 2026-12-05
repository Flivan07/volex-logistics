import 'package:flutter/material.dart';

import '../core/theme.dart';

enum BannerKind { error, success, info }

class MessageBanner extends StatelessWidget {
  const MessageBanner({super.key, required this.message, required this.kind});

  final String message;
  final BannerKind kind;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, IconData icon) = switch (kind) {
      BannerKind.error => (
          VolexColors.errorSoft,
          VolexColors.error,
          Icons.error_outline_rounded
        ),
      BannerKind.success => (
          VolexColors.successSoft,
          VolexColors.success,
          Icons.check_circle_outline_rounded
        ),
      BannerKind.info => (
          VolexColors.orangeSoft,
          VolexColors.orange,
          Icons.info_outline_rounded
        ),
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: fg, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 13,
                color: VolexColors.ink,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
