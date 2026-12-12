import 'dart:async';

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// A half-second white loading screen with a small truck driving in the
/// middle, shown every time the app moves from one page to another:
/// the old page fades to white (0.15 s), the truck drives, then the white
/// fades away to show the new page (0.2 s). 0.5 s in all.
///
/// It is triggered by [PageLoaderObserver] (opening / closing pages) and by
/// [AuthGate] (log in / log out), and drawn by [PageLoaderOverlay] on top of
/// everything else.
class PageLoader {
  PageLoader._();

  static const fadeIn = Duration(milliseconds: 150);
  static const fadeOut = Duration(milliseconds: 200);
  /// From the start of the fade-in to the start of the fade-out.
  static const hold = Duration(milliseconds: 300);
  static final visible = ValueNotifier<bool>(false);
  static Timer? _timer;

  static void show() {
    visible.value = true;
    _timer?.cancel();
    _timer = Timer(hold, () => visible.value = false);
  }
}

/// Shows the loader whenever a full page is pushed or popped. Dialogs and
/// bottom sheets don't count, and neither does the very first page.
class PageLoaderObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute && previousRoute != null) PageLoader.show();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute) PageLoader.show();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (newRoute is PageRoute) PageLoader.show();
  }
}

/// Put this above the Navigator (MaterialApp.builder). Blocks taps while the
/// loader is showing.
class PageLoaderOverlay extends StatelessWidget {
  const PageLoaderOverlay({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        ValueListenableBuilder<bool>(
          valueListenable: PageLoader.visible,
          builder: (context, show, _) => IgnorePointer(
            ignoring: !show,
            child: AnimatedSwitcher(
              duration: PageLoader.fadeIn,
              reverseDuration: PageLoader.fadeOut,
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              child: show
                  ? const SizedBox.expand(
                      key: ValueKey('loader'),
                      child: ColoredBox(
                        color: Colors.white,
                        child: Center(child: _MovingTruck()),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ),
      ],
    );
  }
}

/// Page transition used with the loader: the new page stays hidden until the
/// white loader has faded in over the old one (half of the 300 ms route
/// animation = the loader's 150 ms fade-in), so you never see the pages
/// swap – only old page → white → new page.
class LoaderPageTransitionsBuilder extends PageTransitionsBuilder {
  const LoaderPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) =>
      FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: const Threshold(0.5)),
        child: child,
      );
}

/// A small red truck driving left to right along a short road, on a loop.
class _MovingTruck extends StatefulWidget {
  const _MovingTruck();

  @override
  State<_MovingTruck> createState() => _MovingTruckState();
}

class _MovingTruckState extends State<_MovingTruck>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  static const _width = 96.0;
  static const _truck = 26.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _width,
      height: 34,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          // Drives across, fading in at the left and out at the right.
          final x = -_truck + t * (_width + _truck);
          final fade = (t < 0.2 ? t / 0.2 : (t > 0.8 ? (1 - t) / 0.2 : 1.0))
              .clamp(0.0, 1.0);
          final bounce = (t * 12 % 1) < 0.5 ? 0.0 : -1.0;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              // Road with dashes that slide backwards.
              Positioned(
                left: 0,
                right: 0,
                bottom: 4,
                child: CustomPaint(
                  size: const Size(_width, 2),
                  painter: _RoadPainter(t),
                ),
              ),
              Positioned(
                left: x,
                bottom: 6 + bounce,
                child: Opacity(
                  opacity: fade,
                  child: const Icon(
                    Icons.local_shipping_rounded,
                    size: _truck,
                    color: VolexColors.accent,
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

class _RoadPainter extends CustomPainter {
  _RoadPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = VolexColors.line
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    const dash = 8.0, gap = 6.0;
    var x = -(t * (dash + gap) * 3) % (dash + gap) - (dash + gap);
    while (x < size.width) {
      final a = x.clamp(0.0, size.width), b = (x + dash).clamp(0.0, size.width);
      if (b > a) canvas.drawLine(Offset(a, 1), Offset(b, 1), paint);
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(_RoadPainter old) => old.t != t;
}
