import 'dart:async';

import 'package:material_ui/material_ui.dart';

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
    this.pressedScale = 0.985,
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
        duration: const Duration(milliseconds: 100),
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
