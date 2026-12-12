import 'package:flutter/material.dart';

/// The official VOLEX wordmark (red "VOL" + black "EX" with the arrow):
///   assets/images/logo_wordmark.png
/// It has black letters, so put it on a light background. On dark screens
/// use [VolexLogo], which places it on a white pill.
class VolexWordmark extends StatelessWidget {
  const VolexWordmark({super.key, this.height = 24});
  final double height;

  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/images/logo_wordmark.png',
        height: height,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        semanticLabel: 'Volex',
      );
}

/// The wordmark on a white rounded pill – for dark screens (splash, receipt
/// header) where the black "EX" would disappear. [size] is the pill height.
class VolexLogo extends StatelessWidget {
  const VolexLogo({super.key, this.size = 64});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.symmetric(
          horizontal: size * 0.4,
          vertical: size * 0.22,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(size * 0.3),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: VolexWordmark(height: size * 0.56),
      );
}
