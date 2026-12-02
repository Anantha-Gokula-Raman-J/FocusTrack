import 'package:flutter/material.dart';

import '../app/app_theme.dart';

/// State animations (ui.md): every duration goes through [motion] so all of
/// them stop when the platform asks for reduced motion.
Duration motion(BuildContext context, [int milliseconds = 220]) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: milliseconds);

/// The marigold "now" dot. It breathes a few times when it appears and again
/// when [time] (its minute label) changes, then rests, so it draws the eye to
/// the present without animating forever. Still under reduced motion.
class PulseDot extends StatefulWidget {
  const PulseDot({super.key, required this.time, this.size = 13});
  final String time;
  final double size;
  @override
  State<PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<PulseDot>
    with SingleTickerProviderStateMixin {
  static const _breaths = 3;
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  void _pulse() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 0;
      return;
    }
    _controller.repeat(count: _breaths);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_controller.isAnimating) _pulse();
  }

  @override
  void didUpdateWidget(PulseDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.time != widget.time) _pulse();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    return SizedBox(
      width: size,
      height: size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final p = context.palette;
          // 0 -> 1 -> 0 once per breath: a soft halo grows and fades.
          final t = _controller.isAnimating
              ? 1 - (2 * _controller.value - 1).abs()
              : 0.0;
          return Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              if (t > 0)
                OverflowBox(
                  maxWidth: size * 2.4,
                  maxHeight: size * 2.4,
                  child: Container(
                    width: size * (1 + 1.2 * t),
                    height: size * (1 + 1.2 * t),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: p.marigold.withValues(alpha: .35 * (1 - t * .6)),
                    ),
                  ),
                ),
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: p.marigold,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Tonal hover highlight for list rows (mouse only; no tap behaviour).
class HoverHighlight extends StatefulWidget {
  const HoverHighlight({
    super.key,
    required this.child,
    this.color,
    this.radius = 8,
  });
  final Widget child;

  /// Resting fill (e.g. a done row); hover darkens it slightly.
  final Color? color;
  final double radius;
  @override
  State<HoverHighlight> createState() => _HoverHighlightState();
}

class _HoverHighlightState extends State<HoverHighlight> {
  bool _hover = false;
  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (_) => setState(() => _hover = true),
    onExit: (_) => setState(() => _hover = false),
    child: AnimatedContainer(
      duration: motion(context, 150),
      decoration: BoxDecoration(
        color: _hover
            ? Color.alphaBlend(
                context.palette.ink.withValues(alpha: .05),
                widget.color ?? Colors.transparent,
              )
            : widget.color ?? Colors.transparent,
        borderRadius: BorderRadius.circular(widget.radius),
      ),
      child: widget.child,
    ),
  );
}

/// Animated 0..1 fill used by every progress bar.
class ProgressBar extends StatelessWidget {
  const ProgressBar({
    super.key,
    required this.value,
    this.height = 6,
    this.color,
    this.track,
  });
  final double value;
  final double height;
  final Color? color;
  final Color? track;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: value.clamp(0.0, 1.0).toDouble()),
    duration: motion(context, 450),
    curve: Curves.easeOutCubic,
    builder: (context, fill, _) => ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: track ?? context.palette.paper),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: fill,
              child: ColoredBox(color: color ?? context.palette.ink),
            ),
          ],
        ),
      ),
    ),
  );
}
