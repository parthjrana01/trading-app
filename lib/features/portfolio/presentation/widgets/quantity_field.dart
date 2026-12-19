import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/theme/trading_colors.dart';
import 'package:trading_app/core/widgets/app_text_styles.dart';

/// Quantity input with − / + steppers.
///
/// Stateful only to own the [TextEditingController]; the value lives in the
/// bloc. When the bloc changes the value (steppers), the controller is
/// updated in [didUpdateWidget] — no `setState`.
class QuantityField extends StatefulWidget {
  const QuantityField({
    required this.value,
    required this.onChanged,
    required this.onStep,
    this.hasError = false,
    super.key,
  });

  final String value;
  final bool hasError;
  final ValueChanged<String> onChanged;
  final ValueChanged<int> onStep;

  @override
  State<QuantityField> createState() => _QuantityFieldState();
}

class _QuantityFieldState extends State<QuantityField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value,
  );

  @override
  void didUpdateWidget(QuantityField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final borderColor = widget.hasError
        ? TradingColors.of(context).loss
        : scheme.outline;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: borderColor),
    );
    return TextField(
      key: const Key('ticket-quantity'),
      controller: _controller,
      onChanged: widget.onChanged,
      keyboardType: TextInputType.number,
      textAlign: TextAlign.center,
      style: AppTextStyles.tabular(
        const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      ),
      decoration: InputDecoration(
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: BorderSide(color: borderColor, width: 2),
        ),
        prefixIcon: IconButton(
          key: const Key('ticket-minus'),
          tooltip: 'Decrease',
          icon: const Icon(Icons.remove),
          onPressed: () => widget.onStep(-1),
        ),
        suffixIcon: IconButton(
          key: const Key('ticket-plus'),
          tooltip: 'Increase',
          icon: const Icon(Icons.add),
          onPressed: () => widget.onStep(1),
        ),
      ),
    );
  }
}
