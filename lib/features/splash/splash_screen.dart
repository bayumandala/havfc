import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/constants/palette.dart';

/// Cold-start splash: the pitch line draws itself, the crest pops in, the
/// wordmark rises, and a sage loading bar fills like a sprint to kickoff.
///
/// Motion follows Animate UI rules translated to Flutter curves: ease-out
/// for entrances, a slight overshoot only on the logo pop, ease-in-out for
/// the on-screen bar, and opacity-only when reduced motion is requested.
class SplashScreen extends StatefulWidget {
  final VoidCallback onContinue;

  const SplashScreen({super.key, required this.onContinue});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  );

  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && !_finished) {
        _finished = true;
        widget.onContinue();
      }
    });
    _controller.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _controller.duration = const Duration(milliseconds: 350);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _seg(double begin, double end, Curve curve) {
    final t = _controller.value.clamp(0.0, 1.0);
    return curve.transform(((t - begin) / (end - begin)).clamp(0.0, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [HavColors.background, HavColors.surface],
          ),
        ),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final pitchT = reduce ? 1.0 : _seg(0.0, 0.38, Curves.easeOutCubic);
            final logoT = reduce
                ? _seg(0.0, 1.0, Curves.easeOutCubic)
                : _seg(0.12, 0.52, Curves.easeOutBack);
            final logoOpacity = reduce
                ? _seg(0.0, 1.0, Curves.easeOutCubic)
                : _seg(0.12, 0.40, Curves.easeOutCubic);
            final wordT = _seg(0.38, 0.68, Curves.easeOutCubic);
            final tagT = _seg(0.55, 0.82, Curves.easeOutCubic);
            final barT = reduce
                ? _seg(0.0, 1.0, Curves.easeOutCubic)
                : _seg(0.0, 1.0, Curves.easeInOutCubic);

            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 280,
                    height: 280,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CustomPaint(
                          size: const Size(280, 280),
                          painter: _PitchDrawPainter(progress: pitchT),
                        ),
                        Opacity(
                          opacity: logoOpacity.clamp(0.0, 1.0),
                          child: Transform.scale(
                            scale: reduce ? 1.0 : 0.82 + 0.18 * logoT,
                            child: Image.asset(
                              'assets/images/logo_mark.png',
                              width: 150,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Opacity(
                    opacity: wordT,
                    child: Transform.translate(
                      offset: Offset(0, reduce ? 0 : 18 * (1.0 - wordT)),
                      child: const Text(
                        'HAVFC',
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 10,
                          color: HavColors.ink,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Opacity(
                    opacity: tagT,
                    child: Transform.translate(
                      offset: Offset(0, reduce ? 0 : 14 * (1.0 - tagT)),
                      child: const Text(
                        'PERFORMA DALAM SETIAP LAGA',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 3,
                          color: HavColors.inkSecondary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: SizedBox(
                      width: 180,
                      height: 3,
                      child: Stack(
                        children: [
                          const Positioned.fill(
                            child: ColoredBox(color: HavColors.border),
                          ),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Transform.scale(
                              scaleX: barT.clamp(0.0, 1.0),
                              alignment: Alignment.centerLeft,
                              child: const SizedBox(
                                width: 180,
                                height: 3,
                                child: ColoredBox(color: HavColors.sage),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Draws the halfway line and centre circle as the splash progresses.
class _PitchDrawPainter extends CustomPainter {
  final double progress;

  const _PitchDrawPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final center = Offset(size.width / 2, size.height / 2);
    final linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = HavColors.sage.withValues(alpha: 0.55 * progress);
    final half = size.width / 2 * progress;
    canvas.drawLine(
      Offset(center.dx - half, center.dy),
      Offset(center.dx + half, center.dy),
      linePaint,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: size.width * 0.39),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      linePaint,
    );
    canvas.drawCircle(
      center,
      4,
      Paint()..color = HavColors.sage.withValues(alpha: 0.8 * progress),
    );
  }

  @override
  bool shouldRepaint(covariant _PitchDrawPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
