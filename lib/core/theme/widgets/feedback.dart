import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../constants/palette.dart';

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
          color: Theme.of(context).brightness == Brightness.dark
              ? HavColors.background
              : HavColors.positiveInk,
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
    final fg = Theme.of(context).brightness == Brightness.dark
        ? HavColors.background
        : isError
        ? HavColors.heatPeak
        : HavColors.positiveInk;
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

class HavSkeleton extends StatelessWidget {
  const HavSkeleton({super.key});
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Memuat data',
    child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final height in [208.0, 48.0, 144.0, 88.0])
          Container(
            height: height,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.onSurface
                  .withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
      ],
    ),
  );
}
