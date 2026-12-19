import 'package:equatable/equatable.dart';

/// Settings of the mock market-data feed.
class FeedConfig extends Equatable {
  const FeedConfig({
    this.ticksPerSecondPerStock = normalRate,
    this.paused = false,
  });

  static const double minRate = 0.5;
  static const double maxRate = 20;
  static const double normalRate = 1;
  static const double busyRate = 5;
  static const double stressRate = 10;

  /// Average ticks per second for each stock (overall rate = this × 10).
  final double ticksPerSecondPerStock;

  final bool paused;

  /// Overall ticks per second across [stockCount] stocks.
  double totalRate(int stockCount) => ticksPerSecondPerStock * stockCount;

  FeedConfig copyWith({double? ticksPerSecondPerStock, bool? paused}) {
    return FeedConfig(
      ticksPerSecondPerStock:
          (ticksPerSecondPerStock ?? this.ticksPerSecondPerStock)
              .clamp(minRate, maxRate)
              .toDouble(),
      paused: paused ?? this.paused,
    );
  }

  @override
  List<Object?> get props => [ticksPerSecondPerStock, paused];
}
