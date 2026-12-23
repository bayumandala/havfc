import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../constants/palette.dart';
import 'cards.dart';

// Brightens echo ghosts past their source colors so the trail reads against
// the dark card gradient instead of blending into it.
const _echoBrighten = ColorFilter.matrix([
  2.0,
  0.3,
  0.2,
  0,
  34,
  0.4,
  2.0,
  0.3,
  0,
  44,
  0.3,
  0.5,
  1.8,
  0,
  34,
  0,
  0,
  0,
  1,
  0,
]);

/// Route observer used by [HavHeroCard] to replay its entrance echo-slide
/// every time the user returns to the page that hosts it.
final RouteObserver<PageRoute<dynamic>> heroRouteObserver =
    RouteObserver<PageRoute<dynamic>>();

/// Signature dark charcoal banner with subtle pitch-line geometry.
///
/// The content slides in from the left trailing three fading echo ghosts
/// behind it, then settles with no ghosts left. The animation runs on every
/// mount and again whenever the hosting route becomes visible after a pop
/// ([RouteAware.didPopNext]), so returning to a page replays it.
class HavHeroCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const HavHeroCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  @override
  State<HavHeroCard> createState() => _HavHeroCardState();
}

class _HavHeroCardState extends State<HavHeroCard>
    with SingleTickerProviderStateMixin, RouteAware {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  bool _subscribed = false;

  @override
  void initState() {
    super.initState();
    _play();
  }

  // Start after the first frame so the card background is fully painted
  // before the content slides in.
  void _play() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.forward(from: 0);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (!_subscribed && route is PageRoute<dynamic>) {
      heroRouteObserver.subscribe(this, route);
      _subscribed = true;
    }
  }

  @override
  void didPopNext() => _play();

  @override
  void dispose() {
    if (_subscribed) heroRouteObserver.unsubscribe(this);
    _controller.dispose();
    super.dispose();
  }

  Widget _echoContent(BuildContext context) {
    // shortcut: ghosts reuse the same child widget, so hero content must not
    // carry GlobalKeys (would collide across copies); upgrade to built copies
    // if a hero ever needs one.
    if (MediaQuery.of(context).disableAnimations) return widget.child;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = Curves.easeOutCubic.transform(
          _controller.value.clamp(0.0, 1.0),
        );
        final dx = -84.0 * (1.0 - t);
        final main = Opacity(
          opacity: t,
          child: Transform.translate(offset: Offset(dx, 0), child: child),
        );
        if (_controller.value >= 1.0) return main;
        const ghostOpacities = [0.50, 0.32, 0.18];
        return Stack(
          children: [
            for (var i = 0; i < ghostOpacities.length; i++)
              ExcludeSemantics(
                child: IgnorePointer(
                  child: Opacity(
                    opacity: ghostOpacities[i] * (1.0 - t),
                    child: Transform.translate(
                      offset: Offset(dx - 22.0 * (i + 1), 0),
                      child: ColorFiltered(
                        colorFilter: _echoBrighten,
                        child: child,
                      ),
                    ),
                  ),
                ),
              ),
            main,
          ],
        );
      },
      child: widget.child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFF28323F), HavColors.ink],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: HavColors.ink.withValues(alpha: 0.16),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _PitchMotifPainter()),
            ),
          ),
          Padding(padding: widget.padding, child: _echoContent(context)),
        ],
      ),
    );
  }
}

class _PitchMotifPainter extends CustomPainter {
  const _PitchMotifPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = HavColors.sage.withValues(alpha: 0.14);

    final circleCenter = Offset(size.width * 0.92, size.height * 0.42);
    final circleRadius = math.min(size.height * 0.56, 78.0);

    canvas.drawLine(
      Offset(circleCenter.dx, -8),
      Offset(circleCenter.dx, size.height + 8),
      linePaint,
    );
    canvas.drawCircle(circleCenter, circleRadius, linePaint);
    canvas.drawCircle(
      circleCenter,
      circleRadius * 0.45,
      linePaint..color = HavColors.sage.withValues(alpha: 0.08),
    );
    canvas.drawCircle(
      circleCenter,
      3.5,
      Paint()..color = HavColors.sage.withValues(alpha: 0.24),
    );
  }

  @override
  bool shouldRepaint(covariant _PitchMotifPainter oldDelegate) => false;
}

/// Hairline divider for use inside [HavHeroCard].
class HavHeroDivider extends StatelessWidget {
  const HavHeroDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      color: HavColors.background.withValues(alpha: 0.12),
    );
  }
}

/// Translucent status pill for the top-right corner of [HavHeroCard].
class HavHeroPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const HavHeroPill({super.key, required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: HavColors.background.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: HavColors.background.withValues(alpha: 0.14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: HavColors.sage),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: HavColors.background,
                fontFeatures: [ui.FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Horizontal row of [HavHeroStat] items separated by subtle vertical hairlines.
class HavHeroStatRow extends StatelessWidget {
  final List<HavHeroStat> stats;

  const HavHeroStatRow({super.key, required this.stats});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < stats.length; i++) ...[
          if (i > 0)
            Container(
              width: 1,
              height: 28,
              color: HavColors.background.withValues(alpha: 0.12),
            ),
          Expanded(child: stats[i]),
        ],
      ],
    );
  }
}

class HavHeroStat extends StatelessWidget {
  final String label;
  final String value;

  const HavHeroStat({super.key, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: HavColors.background.withValues(alpha: 0.68),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: HavColors.background,
                letterSpacing: -0.2,
                fontFeatures: [ui.FontFeature.tabularFigures()],
              ),
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Large tabular metric paired with a muted baseline-aligned unit.
/// Set [animate] for a count-up entrance (preserves displayed decimals).
class HavUnitNumber extends StatelessWidget {
  final String value;
  final String unit;
  final double fontSize;
  final bool animate;

  const HavUnitNumber({
    super.key,
    required this.value,
    required this.unit,
    this.fontSize = 24,
    this.animate = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: 'Plus Jakarta Sans',
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.5,
      color: HavColors.ink,
      fontFeatures: const [ui.FontFeature.tabularFigures()],
    );
    final parsed = double.tryParse(value);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final number = animate && parsed != null
        ? TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: reduce ? parsed : 0.0, end: parsed),
            duration: reduce
                ? Duration.zero
                : const Duration(milliseconds: 750),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) {
              final decimals = value.contains('.')
                  ? value.split('.').last.length
                  : 0;
              return Text(v.toStringAsFixed(decimals), style: style);
            },
          )
        : Text(value, style: style);
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          number,
          const SizedBox(width: 4),
          Text(
            unit,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: HavColors.inkSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Unified horizontal metric strip inside one [HavCard] with hairline dividers.
class HavStripCard extends StatelessWidget {
  final List<HavStripMetric> metrics;

  const HavStripCard({super.key, required this.metrics});

  @override
  Widget build(BuildContext context) {
    return HavCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Container(
            height: 3,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  HavColors.sage.withValues(alpha: 0.0),
                  HavColors.sage.withValues(alpha: 0.65),
                  HavColors.positiveInk.withValues(alpha: 0.65),
                  HavColors.sage.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            child: Row(
              children: [
                for (var i = 0; i < metrics.length; i++) ...[
                  if (i > 0)
                    Container(width: 1, height: 32, color: HavColors.border),
                  Expanded(child: metrics[i]),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class HavStripMetric extends StatelessWidget {
  final IconData? icon;
  final String label;
  final String value;

  const HavStripMetric({
    super.key,
    this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 13, color: HavColors.inkSecondary),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: HavColors.ink,
                fontFeatures: [ui.FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
