import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/theme/trading_colors.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';

/// Briefly tints its background green (uptick) or red (downtick) whenever
/// the quote's [sequence] changes, fading out over [duration].
///
/// Uses an [AnimationController] driven by [didUpdateWidget], so no
/// `setState` is needed. Skipped when the platform asks for reduced motion.
class PriceFlash extends StatefulWidget {
  const PriceFlash({
    required this.sequence,
    required this.direction,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(6)),
    this.duration = const Duration(milliseconds: 400),
    super.key,
  });

  final int sequence;
  final TickDirection direction;
  final Widget child;
  final BorderRadius borderRadius;
  final Duration duration;

  @override
  State<PriceFlash> createState() => _PriceFlashState();
}

class _PriceFlashState extends State<PriceFlash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
    value: 1, // start "finished": no flash on first build
  );
  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
  );

  @override
  void didUpdateWidget(PriceFlash oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.sequence != oldWidget.sequence &&
        widget.direction != TickDirection.flat &&
        !MediaQuery.disableAnimationsOf(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = TradingColors.of(context);
    final flashColor = widget.direction == TickDirection.down
        ? colors.flashDown
        : colors.flashUp;
    return AnimatedBuilder(
      animation: _fade,
      builder: (context, child) {
        final opacity = 1 - _fade.value;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: opacity == 0
                ? Colors.transparent
                : flashColor.withValues(alpha: flashColor.a * opacity),
            borderRadius: widget.borderRadius,
          ),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
