import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

/// Semantic colours for market data. Widgets read these instead of
/// hard-coding hex values, so light and dark themes stay consistent.
@immutable
class TradingColors extends ThemeExtension<TradingColors> {
  const TradingColors({
    required this.gain,
    required this.loss,
    required this.neutral,
    required this.flashUp,
    required this.flashDown,
    required this.gainContainer,
    required this.lossContainer,
    required this.flashOpacity,
  });

  static const light = TradingColors(
    gain: Color(0xFF1B7F3B),
    loss: Color(0xFFC62828),
    neutral: Color(0xFF6B7280),
    flashUp: Color(0x2E1B7F3B),
    flashDown: Color(0x29C62828),
    gainContainer: Color(0xFFE9F5EC),
    lossContainer: Color(0xFFFDECEC),
    flashOpacity: 1,
  );

  static const dark = TradingColors(
    gain: Color(0xFF34C759),
    loss: Color(0xFFFF6B60),
    neutral: Color(0xFF9CA3AF),
    flashUp: Color(0x3D34C759),
    flashDown: Color(0x3DFF453A),
    gainContainer: Color(0xFF12321D),
    lossContainer: Color(0xFF3A1614),
    flashOpacity: 1,
  );

  final Color gain;
  final Color loss;
  final Color neutral;
  final Color flashUp;
  final Color flashDown;
  final Color gainContainer;
  final Color lossContainer;
  final double flashOpacity;

  /// Colour for a signed value: gain if positive, loss if negative,
  /// neutral if zero.
  Color forSign(int sign) => sign > 0 ? gain : (sign < 0 ? loss : neutral);

  static TradingColors of(BuildContext context) =>
      Theme.of(context).extension<TradingColors>() ?? light;

  @override
  TradingColors copyWith({
    Color? gain,
    Color? loss,
    Color? neutral,
    Color? flashUp,
    Color? flashDown,
    Color? gainContainer,
    Color? lossContainer,
    double? flashOpacity,
  }) {
    return TradingColors(
      gain: gain ?? this.gain,
      loss: loss ?? this.loss,
      neutral: neutral ?? this.neutral,
      flashUp: flashUp ?? this.flashUp,
      flashDown: flashDown ?? this.flashDown,
      gainContainer: gainContainer ?? this.gainContainer,
      lossContainer: lossContainer ?? this.lossContainer,
      flashOpacity: flashOpacity ?? this.flashOpacity,
    );
  }

  @override
  TradingColors lerp(TradingColors? other, double t) {
    if (other == null) return this;
    return TradingColors(
      gain: Color.lerp(gain, other.gain, t)!,
      loss: Color.lerp(loss, other.loss, t)!,
      neutral: Color.lerp(neutral, other.neutral, t)!,
      flashUp: Color.lerp(flashUp, other.flashUp, t)!,
      flashDown: Color.lerp(flashDown, other.flashDown, t)!,
      gainContainer: Color.lerp(gainContainer, other.gainContainer, t)!,
      lossContainer: Color.lerp(lossContainer, other.lossContainer, t)!,
      flashOpacity: lerpDouble(flashOpacity, other.flashOpacity, t)!,
    );
  }
}
