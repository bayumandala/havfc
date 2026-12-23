import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../constants/palette.dart';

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
