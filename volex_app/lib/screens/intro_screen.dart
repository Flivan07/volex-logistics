import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../widgets/volex_logo.dart';
import 'auth_gate.dart';
import 'login_screen.dart';

/// Opening animation: a Volex truck drives in, stops, then drives away and the
/// scene fades to white with the VOLEX wordmark in the middle. The app then
/// takes over that logo, glides it up into its place on the login page and
/// fades the rest of the login page in around it.
///
/// The video (assets/video/volex_intro.mp4) is made with Remotion; its source
/// is in the `volex_intro/` folder next to this app.
class IntroGate extends StatefulWidget {
  const IntroGate({super.key});

  @override
  State<IntroGate> createState() => _IntroGateState();
}

enum _Phase { video, handoff, done }

class _IntroGateState extends State<IntroGate>
    with SingleTickerProviderStateMixin {
  final _stackKey = GlobalKey();
  _Phase _phase = _Phase.video;
  Rect? _from; // the logo in the video's last frame
  Rect? _to; // the logo on the login page

  // Logo glide + login fade-in.
  late final AnimationController _handoff = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );
  late final Animation<double> _glide =
      CurvedAnimation(parent: _handoff, curve: Curves.easeInOutCubic);
  late final Animation<double> _pageIn = CurvedAnimation(
    parent: _handoff,
    curve: const Interval(0.35, 1, curve: Curves.easeOut),
  );

  @override
  void dispose() {
    _handoff.dispose();
    LoginScreen.hideLogo.value = false;
    super.dispose();
  }

  /// [logo] is where the video shows the logo on its last frame, or null when
  /// the intro was skipped or failed (then the login page just fades in).
  void _videoFinished(Rect? logo) {
    if (_phase != _Phase.video) return;
    final to = _loginLogoRect();
    if (logo == null || to == null) {
      setState(() => _phase = _Phase.handoff);
      _handoff.duration = const Duration(milliseconds: 500);
      _handoff.forward().whenComplete(_end);
      return;
    }
    LoginScreen.hideLogo.value = true;
    setState(() {
      _from = logo;
      _to = to;
      _phase = _Phase.handoff;
    });
    _handoff.forward().whenComplete(_end);
  }

  void _end() {
    if (!mounted) return;
    LoginScreen.hideLogo.value = false;
    setState(() => _phase = _Phase.done);
  }

  Rect? _loginLogoRect() {
    final logo = LoginScreen.logoKey.currentContext?.findRenderObject();
    final stack = _stackKey.currentContext?.findRenderObject();
    if (logo is! RenderBox || stack is! RenderBox || !logo.hasSize) return null;
    final topLeft = logo.localToGlobal(Offset.zero, ancestor: stack);
    return topLeft & logo.size;
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      key: _stackKey,
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Colors.white),
        // The login page is built (invisible) from the start, so its logo
        // position is known when the video ends.
        FadeTransition(
          opacity: _phase == _Phase.done
              ? const AlwaysStoppedAnimation(1)
              : (_phase == _Phase.video
                  ? const AlwaysStoppedAnimation(0)
                  : _pageIn),
          child: IgnorePointer(
            ignoring: _phase == _Phase.video,
            child: const AuthGate(),
          ),
        ),
        if (_phase == _Phase.video) IntroVideo(onFinished: _videoFinished),
        if (_phase == _Phase.handoff && _from != null && _to != null)
          AnimatedBuilder(
            animation: _glide,
            builder: (context, _) {
              final r = Rect.lerp(_from, _to, _glide.value)!;
              return Positioned.fromRect(
                rect: r,
                child: IgnorePointer(child: VolexWordmark(height: r.height)),
              );
            },
          ),
      ],
    );
  }
}

class IntroVideo extends StatefulWidget {
  const IntroVideo({super.key, required this.onFinished});

  /// Called with the logo's rectangle on the video's last frame, or null if
  /// the video was skipped or could not play.
  final void Function(Rect? logo) onFinished;

  @override
  State<IntroVideo> createState() => _IntroVideoState();
}

class _IntroVideoState extends State<IntroVideo> {
  // First-frame colours of the video (sky above, desert below) so the screen
  // around the video matches it on wide screens.
  static const _sky = Color(0xFFA9CBEA);
  static const _sand = Color(0xFFE9D8BF);

  // In the video (1080 px wide design) the logo is 640 px wide, centred, and
  // the wordmark image is 510 x 133.
  static const _logoWidthShare = 640 / 1080;
  static const _logoAspect = 510 / 133;

  late final VideoPlayerController _controller =
      VideoPlayerController.asset('assets/video/volex_intro.mp4');
  Timer? _safety;
  bool _ready = false;
  bool _fadingToWhite = false;
  bool _finished = false;
  Rect? _logoRect;

  @override
  void initState() {
    super.initState();
    // Never get stuck on the intro, whatever happens with the video.
    _safety = Timer(const Duration(seconds: 9), () => _finish(skipped: true));
    _start();
  }

  Future<void> _start() async {
    try {
      await _controller.initialize();
      await _controller.setVolume(0); // muted, so browsers allow autoplay
      _controller.addListener(_onTick);
      if (!mounted) return;
      setState(() => _ready = true);
      await _controller.play();
    } catch (e) {
      debugPrint('Intro video failed, skipping: $e');
      _finish(skipped: true);
    }
  }

  void _onTick() {
    final v = _controller.value;
    if (!v.isInitialized) return;
    if (v.hasError) return _finish(skipped: true);
    // The last ~1.5 s of the video fade to white.
    if (!_fadingToWhite &&
        v.position >= v.duration - const Duration(milliseconds: 1600)) {
      setState(() => _fadingToWhite = true);
    }
    if (v.position >= v.duration - const Duration(milliseconds: 60) ||
        (!v.isPlaying && v.position >= v.duration)) {
      _finish(skipped: false);
    }
  }

  void _finish({required bool skipped}) {
    if (_finished || !mounted) return;
    _finished = true;
    _safety?.cancel();
    widget.onFinished(skipped ? null : _logoRect);
  }

  @override
  void dispose() {
    _safety?.cancel();
    _controller.removeListener(_onTick);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final white = _fadingToWhite;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _finish(skipped: true), // tap to skip
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 900),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: white
                ? const [Colors.white, Colors.white]
                : const [_sky, _sand],
            stops: const [0.583, 0.583],
          ),
        ),
        child: LayoutBuilder(
          builder: (context, c) {
            if (!_ready) return const SizedBox.expand();
            final size = _controller.value.size;
            // Phones (portrait): fill the screen. Wide screens: show the whole
            // video in the middle.
            final portrait = c.maxHeight >= c.maxWidth;
            final scale = portrait
                ? (c.maxWidth / size.width > c.maxHeight / size.height
                    ? c.maxWidth / size.width
                    : c.maxHeight / size.height)
                : (c.maxWidth / size.width < c.maxHeight / size.height
                    ? c.maxWidth / size.width
                    : c.maxHeight / size.height);
            final logoW = size.width * scale * _logoWidthShare;
            _logoRect = Rect.fromCenter(
              center: Offset(c.maxWidth / 2, c.maxHeight / 2),
              width: logoW,
              height: logoW / _logoAspect,
            );
            return SizedBox.expand(
              child: FittedBox(
                fit: portrait ? BoxFit.cover : BoxFit.contain,
                clipBehavior: Clip.hardEdge,
                child: SizedBox(
                  width: size.width,
                  height: size.height,
                  child: VideoPlayer(_controller),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
