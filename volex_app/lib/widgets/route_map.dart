import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/place.dart';

/// Stylised map of a route between two places, with an optional driver
/// marker.
///
/// This draws the map itself, so it works without a Google Maps API key.
/// When a key is available, swap this widget for `GoogleMap` from the
/// `google_maps_flutter` package – the screens only pass pickup, drop-off
/// and the driver's position.
///
/// [driverT] places the driver:
///   -1.0 … 0.0  approaching the pickup point
///    0.0 … 1.0  along the route from pickup to drop-off
///   null        no driver shown
class RouteMapView extends StatelessWidget {
  const RouteMapView({
    super.key,
    required this.pickup,
    required this.dropoff,
    this.driverT,
    this.borderRadius = 14,
  });

  final Place pickup;
  final Place dropoff;
  final double? driverT;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: CustomPaint(
        painter: _RoutePainter(pickup, dropoff, driverT),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _RoutePainter extends CustomPainter {
  _RoutePainter(this.a, this.b, this.driverT);

  final Place a;
  final Place b;
  final double? driverT;

  static const _land = Color(0xFFECEDEF);
  static const _block = Color(0xFFF7F7F8);
  static const _sea = Color(0xFFD3E4F0);
  static const _road = Colors.white;

  @override
  void paint(Canvas canvas, Size size) {
    _drawBase(canvas, size);

    final (p, q) = _project(size);
    final ctrl = _control(p, q);

    // Route: soft shadow, full route in black, driven part in red.
    final full = Path()
      ..moveTo(p.dx, p.dy)
      ..quadraticBezierTo(ctrl.dx, ctrl.dy, q.dx, q.dy);
    canvas.drawPath(
      full,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.10)
        ..strokeWidth = 9
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      full,
      Paint()
        ..color = VolexColors.brand
        ..strokeWidth = 4.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    final t = driverT;
    if (t != null && t > 0) {
      final done = Path()..moveTo(p.dx, p.dy);
      const steps = 40;
      for (var i = 1; i <= steps; i++) {
        final pt = _bezier(p, ctrl, q, t.clamp(0.0, 1.0) * i / steps);
        done.lineTo(pt.dx, pt.dy);
      }
      canvas.drawPath(
        done,
        Paint()
          ..color = VolexColors.accent
          ..strokeWidth = 5
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round,
      );
    }

    // Approach leg (driver heading to pickup) as a dashed line.
    final approachStart = _approachStart(p, q);
    if (t != null && t < 0) {
      _dashed(canvas, approachStart, p, VolexColors.mute);
    }

    _pickupMarker(canvas, p);
    _dropoffMarker(canvas, q);

    if (t != null) {
      final pos = t < 0
          ? Offset.lerp(approachStart, p, (t + 1).clamp(0.0, 1.0))!
          : _bezier(p, ctrl, q, t.clamp(0.0, 1.0));
      _driverMarker(canvas, pos);
    }
  }

  // ---- geometry -----------------------------------------------------------

  (Offset, Offset) _project(Size size) {
    const pad = 46.0;
    final minLat = math.min(a.lat, b.lat), maxLat = math.max(a.lat, b.lat);
    final minLng = math.min(a.lng, b.lng), maxLng = math.max(a.lng, b.lng);
    final spanLat = math.max(maxLat - minLat, 0.004);
    final spanLng = math.max(maxLng - minLng, 0.004);
    final w = size.width - pad * 2, h = size.height - pad * 2;
    final scale = math.min(w / spanLng, h / spanLat);
    final cx = (minLng + maxLng) / 2, cy = (minLat + maxLat) / 2;
    Offset map(Place pl) => Offset(
          size.width / 2 + (pl.lng - cx) * scale,
          size.height / 2 - (pl.lat - cy) * scale,
        );
    return (map(a), map(b));
  }

  Offset _control(Offset p, Offset q) {
    final mid = (p + q) / 2;
    final d = q - p;
    final normal = Offset(-d.dy, d.dx);
    final len = normal.distance == 0 ? 1.0 : normal.distance;
    return mid + normal / len * (d.distance * 0.18);
  }

  Offset _approachStart(Offset p, Offset q) {
    final d = p - q;
    final len = d.distance == 0 ? 1.0 : d.distance;
    final out = p + d / len * math.min(70.0, len * 0.35);
    return out + const Offset(18, -10);
  }

  Offset _bezier(Offset p0, Offset p1, Offset p2, double t) {
    final u = 1 - t;
    return p0 * (u * u) + p1 * (2 * u * t) + p2 * (t * t);
  }

  // ---- drawing --------------------------------------------------------------

  void _drawBase(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = _land);

    // City blocks.
    final seed = (a.name.hashCode ^ b.name.hashCode) & 0x7fffffff;
    final rnd = math.Random(seed);
    const cell = 58.0;
    final blockPaint = Paint()..color = _block;
    final parkPaint = Paint()..color = const Color(0xFFDDEBD9);
    for (var x = -cell; x < size.width + cell; x += cell) {
      for (var y = -cell; y < size.height + cell; y += cell) {
        final r = Rect.fromLTWH(x + 5, y + 5, cell - 10, cell - 10);
        final park = rnd.nextDouble() < 0.08;
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(6)),
          park ? parkPaint : blockPaint,
        );
      }
    }

    // A couple of main roads.
    final road = Paint()
      ..color = _road
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(0, size.height * (0.35 + rnd.nextDouble() * 0.3)),
      Offset(size.width, size.height * (0.35 + rnd.nextDouble() * 0.3)),
      road,
    );
    canvas.drawLine(
      Offset(size.width * (0.3 + rnd.nextDouble() * 0.4), 0),
      Offset(size.width * (0.3 + rnd.nextDouble() * 0.4), size.height),
      road,
    );

    // Coastline along the top (the Gulf of Oman is north of Muscat).
    final sea = Path()..moveTo(0, 0);
    sea.lineTo(size.width, 0);
    sea.lineTo(size.width, size.height * 0.10);
    for (var x = size.width; x >= 0; x -= 20) {
      sea.lineTo(x, size.height * 0.10 + math.sin(x / 38 + seed) * 6);
    }
    sea.close();
    canvas.drawPath(sea, Paint()..color = _sea);
  }

  void _dashed(Canvas canvas, Offset from, Offset to, Color color) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final total = (to - from).distance;
    if (total == 0) return;
    final dir = (to - from) / total;
    for (var d = 0.0; d < total; d += 10) {
      final s = from + dir * d;
      final e = from + dir * math.min(d + 5, total);
      canvas.drawLine(s, e, paint);
    }
  }

  void _pickupMarker(Canvas canvas, Offset c) {
    canvas.drawCircle(c, 11, Paint()..color = Colors.white);
    canvas.drawCircle(c, 8, Paint()..color = VolexColors.brand);
    canvas.drawCircle(c, 3, Paint()..color = Colors.white);
  }

  void _dropoffMarker(Canvas canvas, Offset c) {
    // Pin: circle head with a point at the location.
    final tip = c;
    final head = c - const Offset(0, 22);
    final pin = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(head.dx - 9, head.dy + 5)
      ..arcToPoint(Offset(head.dx + 9, head.dy + 5),
          radius: const Radius.circular(11), largeArc: true)
      ..close();
    canvas.drawShadow(pin, Colors.black, 3, false);
    canvas.drawPath(pin, Paint()..color = VolexColors.accent);
    canvas.drawCircle(head, 4, Paint()..color = Colors.white);
  }

  void _driverMarker(Canvas canvas, Offset c) {
    canvas.drawCircle(
      c,
      24,
      Paint()..color = VolexColors.accent.withValues(alpha: 0.16),
    );
    canvas.drawShadow(
      Path()..addOval(Rect.fromCircle(center: c, radius: 15)),
      Colors.black,
      4,
      false,
    );
    canvas.drawCircle(c, 15, Paint()..color = Colors.white);
    const icon = Icons.local_shipping_rounded;
    final tp = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontSize: 18,
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          color: VolexColors.accent,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(_RoutePainter old) =>
      old.a != a || old.b != b || old.driverT != driverT;
}
