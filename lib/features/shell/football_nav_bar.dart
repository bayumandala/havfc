import 'dart:math' as math;

import 'package:flutter/services.dart';

import 'package:material_ui/material_ui.dart';

import '../../core/constants/palette.dart';

const _items = [
  (
    label: 'Beranda',
    icon: Icons.dashboard_outlined,
    activeIcon: Icons.dashboard,
  ),
  (
    label: 'Laga',
    icon: Icons.sports_soccer_outlined,
    activeIcon: Icons.sports_soccer,
  ),
  (label: 'Lapangan', icon: Icons.stadium_outlined, activeIcon: Icons.stadium),
  (label: 'Profil', icon: Icons.person_outline, activeIcon: Icons.person),
];

const double _barTop = 16;
const double _barHeight = 72;
const double _navHeight = _barTop + _barHeight;
const double _barRadius = 14;
const double _notchRadius = 30;
const double _notchShoulder = 12;
const double _circleRadius = 26;
const double _circleCenterY = _barTop + 10;
const double _bounceDistance = 5;
const Duration _moveDuration = Duration(milliseconds: 340);

double _interval(double t, double start, double end, Curve curve) {
  if (t <= start) return 0;
  if (t >= end) return 1;
  return curve.transform((t - start) / (end - start));
}

double _bounceCurve(double t) {
  const start = 0.42;
  const peak = 0.68;
  if (t <= start || t >= 1) return 0;
  if (t < peak) {
    return Curves.easeOutCubic.transform((t - start) / (peak - start));
  }
  return 1 - Curves.easeOutCubic.transform((t - peak) / (1 - peak));
}

class FootballNavBar extends StatefulWidget {
  final int index;
  final ValueChanged<int> onSelected;

  const FootballNavBar({
    super.key,
    required this.index,
    required this.onSelected,
  });

  @override
  State<FootballNavBar> createState() => _FootballNavBarState();
}

class _FootballNavBarState extends State<FootballNavBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double _from = 0;
  double _to = 0;
  double _slotWidth = 80;
  int _leavingIndex = 0;

  double _positionAt(double t) {
    final base = _from + (_to - _from) * Curves.easeOutQuart.transform(t);
    final delta = _to - _from;
    if (delta == 0) return base;
    final bounce = delta.sign * _bounceDistance * _bounceCurve(t) / _slotWidth;
    return base + bounce;
  }

  double get _position => _positionAt(_controller.value);

  @override
  void initState() {
    super.initState();
    _from = _to = widget.index.toDouble();
    _leavingIndex = widget.index;
    _controller = AnimationController(
      vsync: this,
      duration: _moveDuration,
      value: 1,
    );
  }

  @override
  void didUpdateWidget(covariant FootballNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      _leavingIndex = oldWidget.index;
      _from = _position;
      _to = widget.index.toDouble();
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final labelStyle = theme.textTheme.labelSmall?.copyWith(
      color: HavColors.ink,
      fontWeight: FontWeight.w600,
      fontSize: 11,
      height: 1.1,
    );

    return SizedBox(
      height: _navHeight,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final clearance =
              _notchRadius + _notchShoulder + _barRadius + _bounceDistance;
          final edgeInset = math.max(
            10.0,
            (clearance - constraints.maxWidth / 8) / 0.75,
          );
          final slotWidth =
              (constraints.maxWidth - edgeInset * 2) / _items.length;
          _slotWidth = slotWidth;
          return AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = _controller.value;
              final cx = edgeInset + slotWidth * (_positionAt(t) + 0.5);
              final labelOut = _interval(t, 0.0, 0.30, Curves.easeOutCubic);
              final labelIn = _interval(t, 0.56, 0.88, Curves.easeOutCubic);
              final iconIn = _interval(t, 0.12, 0.42, Curves.easeOutCubic);
              final iconOut = _interval(t, 0.20, 0.50, Curves.easeOutCubic);
              final activeIconOut = _interval(
                t,
                0.0,
                0.30,
                Curves.easeOutCubic,
              );
              final activeIconIn = _interval(
                t,
                0.26,
                0.60,
                Curves.easeOutCubic,
              );
              final activeIconScale = _interval(
                t,
                0.26,
                0.66,
                Curves.easeOutBack,
              );
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: ExcludeSemantics(
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _NavBarPainter(activeX: cx),
                            ),
                          ),
                          for (var i = 0; i < _items.length; i++)
                            Positioned(
                              left: edgeInset + slotWidth * i,
                              top: _barTop + 22,
                              width: slotWidth,
                              height: 24,
                              child: IgnorePointer(
                                child: Center(
                                  child: Opacity(
                                    opacity: i == widget.index
                                        ? 1 - iconOut
                                        : i == _leavingIndex
                                        ? iconIn
                                        : 1,
                                    child: Icon(
                                      _items[i].icon,
                                      size: 24,
                                      color: HavColors.inkSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          for (var i = 0; i < _items.length; i++)
                            Positioned(
                              left: edgeInset + slotWidth * i,
                              top: _barTop + 43,
                              width: slotWidth,
                              height: 16,
                              child: IgnorePointer(
                                child: Center(
                                  child: Transform.translate(
                                    offset: Offset(
                                      0,
                                      i == widget.index ? (1 - labelIn) * 3 : 0,
                                    ),
                                    child: Opacity(
                                      opacity: i == widget.index
                                          ? labelIn
                                          : i == _leavingIndex
                                          ? 1 - labelOut
                                          : 0,
                                      child: Text(
                                        _items[i].label,
                                        style: labelStyle,
                                        maxLines: 1,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          Positioned(
                            left: cx - _circleRadius,
                            top: _circleCenterY - _circleRadius,
                            width: _circleRadius * 2,
                            height: _circleRadius * 2,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: HavColors.ink,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: HavColors.sage,
                                  width: 3,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: HavColors.ink.withValues(
                                      alpha: 0.22,
                                    ),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      if (_leavingIndex != widget.index)
                                        Opacity(
                                          opacity: 1 - activeIconOut,
                                          child: Icon(
                                            _items[_leavingIndex].activeIcon,
                                            size: 24,
                                            color: HavColors.background,
                                          ),
                                        ),
                                      Opacity(
                                        opacity: activeIconIn,
                                        child: Transform.scale(
                                          scale: 0.6 + 0.4 * activeIconScale,
                                          child: Icon(
                                            _items[widget.index].activeIcon,
                                            size: 24,
                                            color: HavColors.background,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: Row(
                      children: [
                        for (var i = 0; i < _items.length; i++)
                          Expanded(
                            child: Semantics(
                              button: true,
                              selected: i == widget.index,
                              label: _items[i].label,
                              child: GestureDetector(
                                key: ValueKey(
                                  const [
                                    'nav-Home',
                                    'nav-Matches',
                                    'nav-Venues',
                                    'nav-Profile',
                                  ][i],
                                ),
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  if (i != widget.index) {
                                    HapticFeedback.selectionClick();
                                    widget.onSelected(i);
                                  }
                                },
                                child: const SizedBox.expand(),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _NavBarPainter extends CustomPainter {
  final double activeX;

  const _NavBarPainter({required this.activeX});

  @override
  void paint(Canvas canvas, Size size) {
    final barPath = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, _barTop, size.width, _barHeight),
          const Radius.circular(_barRadius),
        ),
      );

    final leftEdge = activeX - _notchRadius;
    final rightEdge = activeX + _notchRadius;
    final startX = leftEdge - _notchShoulder;
    final endX = rightEdge + _notchShoulder;
    const topExtent = _barTop - 40;
    final notch = Path()
      ..moveTo(startX, topExtent)
      ..lineTo(startX, _barTop)
      ..cubicTo(
        startX + _notchShoulder * 0.55,
        _barTop,
        leftEdge,
        _barTop + 3,
        leftEdge,
        _circleCenterY,
      )
      ..arcTo(
        Rect.fromCircle(
          center: Offset(activeX, _circleCenterY),
          radius: _notchRadius,
        ),
        math.pi,
        -math.pi,
        false,
      )
      ..cubicTo(
        rightEdge,
        _barTop + 3,
        endX - _notchShoulder * 0.55,
        _barTop,
        endX,
        _barTop,
      )
      ..lineTo(endX, topExtent)
      ..close();

    final body = Path.combine(PathOperation.difference, barPath, notch);

    canvas.drawPath(
      body.shift(const Offset(0, 8)),
      Paint()
        ..color = HavColors.ink.withValues(alpha: 0.10)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
    canvas.drawPath(body, Paint()..color = HavColors.surface);
    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = HavColors.border,
    );
  }

  @override
  bool shouldRepaint(covariant _NavBarPainter oldDelegate) =>
      oldDelegate.activeX != activeX;
}
