import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../constants/palette.dart';

/// Tactile spring scale tap animation for buttons, tiles and interactive cards.
/// Uses Flutter's built-in [AnimatedScale] for zero-overhead, ultra-reliable press animations.
class BouncyTap extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double pressedScale;

  const BouncyTap({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.pressedScale = 0.94,
  });

  @override
  State<BouncyTap> createState() => _BouncyTapState();
}

class _BouncyTapState extends State<BouncyTap> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    Widget child = widget.child;
    if (widget.onTap != null || widget.onLongPress != null) {
      child = GestureDetector(
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        behavior: HitTestBehavior.opaque,
        child: child,
      );
    }
    return Listener(
      onPointerDown: (_) => setState(() => _isPressed = true),
      onPointerUp: (_) => setState(() => _isPressed = false),
      onPointerCancel: (_) => setState(() => _isPressed = false),
      child: AnimatedScale(
        scale: reduceMotion || !_isPressed ? 1.0 : widget.pressedScale,
        duration: const Duration(milliseconds: 170),
        curve: Curves.easeOutBack,
        child: child,
      ),
    );
  }
}

/// Staggered entrance animation for page elements.
/// Uses Flutter's built-in [TweenAnimationBuilder] for smooth, rock-solid entrance animations.
class StaggerItem extends StatefulWidget {
  final int index;
  final Widget child;

  const StaggerItem({super.key, required this.index, required this.child});

  @override
  State<StaggerItem> createState() => _StaggerItemState();
}

class _StaggerItemState extends State<StaggerItem> {
  Timer? _delay;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(covariant StaggerItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      _delay?.cancel();
      _started = false;
      _schedule();
    }
  }

  void _schedule() {
    _delay = Timer(
      Duration(milliseconds: (widget.index * 45).clamp(0, 250).toInt()),
      () {
        if (mounted) setState(() => _started = true);
      },
    );
  }

  @override
  void dispose() {
    _delay?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: _started ? 1.0 : 0.0),
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 18 * (1.0 - value)),
            child: Transform.scale(scale: 0.985 + 0.015 * value, child: child),
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Rounded floating surface used across Havfc screens.
class HavCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const HavCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(20);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: HavColors.ink.withValues(alpha: 0.07),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: HavColors.ink.withValues(alpha: 0.03),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [HavColors.surface, Color(0xFFFCFBF6)],
            ),
            borderRadius: radius,
            border: Border.all(color: HavColors.border),
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Keeps tab/list content readable on wide phones, tablets and desktop windows.
class HavPageBody extends StatelessWidget {
  final Widget child;

  const HavPageBody({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: child,
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const SectionHeader(this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 4),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [HavColors.sage, HavColors.positiveInk],
              ),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final String? sub;
  final Widget? icon;

  const MetricCard({
    super.key,
    required this.label,
    required this.value,
    this.sub,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return HavCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    label,
                    style: theme.textTheme.labelSmall,
                    maxLines: 1,
                  ),
                ),
              ),
              if (icon != null) ...[
                const SizedBox(width: 6),
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        HavColors.sage.withValues(alpha: 0.38),
                        HavColors.sage.withValues(alpha: 0.16),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: HavColors.sage.withValues(alpha: 0.35),
                    ),
                  ),
                  child: IconTheme(
                    data: const IconThemeData(size: 17, color: HavColors.ink),
                    child: icon!,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: theme.textTheme.headlineSmall,
              maxLines: 1,
            ),
          ),
          if (sub != null) ...[
            const SizedBox(height: 2),
            Text(
              sub!,
              style: theme.textTheme.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
}

/// Faint concentric pitch markings (centre circle + halfway ticks) behind
/// empty-state medallions.
class _PitchRingsPainter extends CustomPainter {
  const _PitchRingsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = HavColors.sage.withValues(alpha: 0.45);
    canvas.drawCircle(center, size.width / 2 - 2, paint);
    canvas.drawCircle(
      center,
      size.width / 3.4,
      paint..color = HavColors.sage.withValues(alpha: 0.28),
    );
    final tick = Paint()
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..color = HavColors.sage.withValues(alpha: 0.5);
    for (final dir in const [
      Offset(1, 0),
      Offset(-1, 0),
      Offset(0, 1),
      Offset(0, -1),
    ]) {
      canvas.drawLine(
        center + dir * (size.width / 2 - 7),
        center + dir * (size.width / 2 - 2),
        tick,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PitchRingsPainter oldDelegate) => false;
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 112,
                height: 112,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Positioned.fill(
                      child: CustomPaint(painter: _PitchRingsPainter()),
                    ),
                    Container(
                      width: 72,
                      height: 72,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            HavColors.sage.withValues(alpha: 0.38),
                            HavColors.sage.withValues(alpha: 0.18),
                          ],
                        ),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: HavColors.sage.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Icon(icon, size: 32, color: HavColors.ink),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                message,
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
              if (action != null) ...[const SizedBox(height: 20), action!],
            ],
          ),
        ),
      ),
    );
  }
}

/// Sculpted inline action pill for app bars and empty states.
/// Replaces dated Material FABs with Havfc's charcoal + sage medallion language.
class HavActionPill extends StatefulWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final String? tooltip;

  const HavActionPill({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.tooltip,
  });

  @override
  State<HavActionPill> createState() => _HavActionPillState();
}

class _HavActionPillState extends State<HavActionPill> {
  bool _pressed = false;
  bool _hovered = false;
  bool _focused = false;

  void _handleTap() {
    if (widget.onTap == null) return;
    HapticFeedback.lightImpact();
    widget.onTap!();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final pill = AnimatedScale(
      scale: _pressed ? 0.94 : 1.0,
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOutCubic,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              _hovered ? const Color(0xFF2B3440) : const Color(0xFF252D38),
              HavColors.ink,
            ],
          ),
          border: Border.all(
            color: _focused
                ? HavColors.sage
                : HavColors.sage.withValues(alpha: _hovered ? 0.55 : 0.30),
            width: _focused ? 1.8 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: HavColors.ink.withValues(alpha: _pressed ? 0.10 : 0.16),
              blurRadius: _pressed ? 4 : 10,
              offset: Offset(0, _pressed ? 1 : 4),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: enabled ? _handleTap : null,
            onHighlightChanged: (v) {
              if (_pressed != v) setState(() => _pressed = v);
            },
            onHover: (v) {
              if (_hovered != v) setState(() => _hovered = v);
            },
            onFocusChange: (v) {
              if (_focused != v) setState(() => _focused = v);
            },
            customBorder: const StadiumBorder(),
            splashColor: HavColors.sage.withValues(alpha: 0.24),
            highlightColor: HavColors.sage.withValues(alpha: 0.10),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(5, 5, 13, 5),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: HavColors.sage,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(widget.icon, size: 16, color: HavColors.ink),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    widget.label,
                    style: const TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.15,
                      color: HavColors.background,
                      height: 1.0,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    Widget result = Semantics(
      button: true,
      enabled: enabled,
      label: widget.tooltip ?? widget.label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Center(
          widthFactor: 1.0,
          child: Opacity(opacity: enabled ? 1.0 : 0.5, child: pill),
        ),
      ),
    );

    if (widget.tooltip != null) {
      result = Tooltip(message: widget.tooltip!, child: result);
    }
    return result;
  }
}

/// Animated fraction bar (0..1) with a sage-to-color gradient fill.
/// Snaps instantly when reduced motion is requested.
class HavAnimatedBar extends StatelessWidget {
  final double value;
  final Color color;
  final double height;
  final Duration duration;

  const HavAnimatedBar({
    super.key,
    required this.value,
    required this.color,
    this.height = 10,
    this.duration = const Duration(milliseconds: 650),
  });

  @override
  Widget build(BuildContext context) {
    final target = value.clamp(0.0, 1.0);
    final reduce = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: reduce ? target : 0.0, end: target),
      duration: reduce ? Duration.zero : duration,
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Container(
        height: height,
        decoration: BoxDecoration(
          color: HavColors.border.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(999),
        ),
        child: FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: v.clamp(0.0, 1.0),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [color.withValues(alpha: 0.72), color],
              ),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ),
      ),
    );
  }
}

/// Backwards-friendly alias used by [ZoneBar].
typedef _AnimatedFractionBar = HavAnimatedBar;

/// Horizontal labelled bar used for zone distributions.
class ZoneBar extends StatelessWidget {
  final String label;
  final double value; // 0..1
  final String trailing;
  final Color color;

  const ZoneBar({
    super.key,
    required this.label,
    required this.value,
    required this.trailing,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 86,
            child: Text(label, style: theme.textTheme.bodySmall),
          ),
          Expanded(
            child: _AnimatedFractionBar(
              value: value.clamp(0.0, 1.0),
              color: color,
            ),
          ),
          SizedBox(
            width: 74,
            child: Text(
              trailing,
              style: theme.textTheme.bodySmall?.copyWith(
                fontFeatures: const [ui.FontFeature.tabularFigures()],
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}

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

/// Consistent sage-tinted rounded icon container used in headers and tiles.
class HavIconBadge extends StatelessWidget {
  final IconData icon;
  final double size;
  final double iconSize;
  final double radius;
  final Color? backgroundColor;
  final Color? iconColor;

  const HavIconBadge({
    super.key,
    required this.icon,
    this.size = 34,
    this.iconSize = 18,
    this.radius = 10,
    this.backgroundColor,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final custom = backgroundColor != null;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: custom ? backgroundColor : null,
        gradient: custom
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  HavColors.sage.withValues(alpha: 0.38),
                  HavColors.sage.withValues(alpha: 0.16),
                ],
              ),
        borderRadius: BorderRadius.circular(radius),
        border: custom
            ? null
            : Border.all(color: HavColors.sage.withValues(alpha: 0.35)),
        boxShadow: custom
            ? null
            : [
                BoxShadow(
                  color: HavColors.sage.withValues(alpha: 0.18),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Icon(icon, size: iconSize, color: iconColor ?? HavColors.ink),
    );
  }
}

/// Compact muted pill badge for counts, versions, and secondary metadata.
class HavCountPill extends StatelessWidget {
  final String label;

  const HavCountPill(this.label, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            HavColors.sage.withValues(alpha: 0.30),
            HavColors.sage.withValues(alpha: 0.16),
          ],
        ),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: HavColors.sage.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: HavColors.positiveInk,
          fontWeight: FontWeight.w700,
          fontFeatures: const [ui.FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// Styled inline alert banner for errors or positive feedback inside forms/cards.
class HavNoticeBanner extends StatelessWidget {
  final String message;
  final bool isError;
  final IconData? icon;

  const HavNoticeBanner({
    super.key,
    required this.message,
    this.isError = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final fg = isError ? HavColors.heatPeak : HavColors.positiveInk;
    final bg = isError
        ? HavColors.heatPeak.withValues(alpha: 0.10)
        : HavColors.sage.withValues(alpha: 0.20);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon ??
                (isError
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_outline_rounded),
            size: 16,
            color: fg,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: fg, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

/// Consistent centered error view with retry action.
class HavErrorState extends StatelessWidget {
  final String title;
  final String detail;
  final VoidCallback onRetry;

  const HavErrorState({
    super.key,
    required this.title,
    required this.detail,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 36,
              color: HavColors.heatPeak,
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              detail,
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
