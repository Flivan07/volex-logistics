import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Placeholder brand mark. Replace the icon with the real Volex logo asset
/// (e.g. `Image.asset('assets/logo.png')`) when you have the file.
class VolexLogo extends StatelessWidget {
  const VolexLogo({
    super.key,
    this.size = 64,
    this.onDark = false,
    this.showWordmark = true,
  });

  final double size;
  final bool onDark;
  final bool showWordmark;

  @override
  Widget build(BuildContext context) {
    final mark = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: onDark ? VolexColors.orange : VolexColors.navy,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Icon(
        Icons.local_shipping_rounded,
        color: Colors.white,
        size: size * 0.55,
      ),
    );
    if (!showWordmark) return mark;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        SizedBox(height: size * 0.25),
        Text(
          'VOLEX',
          style: TextStyle(
            fontSize: size * 0.36,
            fontWeight: FontWeight.w800,
            letterSpacing: 5,
            color: onDark ? Colors.white : VolexColors.navy,
          ),
        ),
      ],
    );
  }
}
