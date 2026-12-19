import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/core/logging/app_logger.dart';
import 'package:trading_app/features/market/domain/entities/feed_config.dart';
import 'package:trading_app/features/market/domain/repositories/feed_settings_repository.dart';
import 'package:trading_app/features/market/domain/repositories/market_data_repository.dart';

class FeedSettingsState extends Equatable {
  const FeedSettingsState({
    required this.config,
    this.showPerformanceOverlay = false,
  });

  final FeedConfig config;

  /// Debug only: draws Flutter's frame-timing graphs over the app.
  final bool showPerformanceOverlay;

  FeedSettingsState copyWith({
    FeedConfig? config,
    bool? showPerformanceOverlay,
  }) {
    return FeedSettingsState(
      config: config ?? this.config,
      showPerformanceOverlay:
          showPerformanceOverlay ?? this.showPerformanceOverlay,
    );
  }

  @override
  List<Object?> get props => [config, showPerformanceOverlay];
}

/// Controls the mock feed: tick rate, pause and price reset.
class FeedSettingsCubit extends Cubit<FeedSettingsState> {
  FeedSettingsCubit({
    required MarketDataRepository marketData,
    required this._settings,
  }) : _marketData = marketData,
       super(FeedSettingsState(config: marketData.config));

  final MarketDataRepository _marketData;
  final FeedSettingsRepository _settings;

  /// Changes the per-stock tick rate. Pass `persist: false` while a slider
  /// is being dragged, and save once on release.
  void setRate(double ticksPerSecondPerStock, {bool persist = true}) {
    _apply(
      state.config.copyWith(ticksPerSecondPerStock: ticksPerSecondPerStock),
      persist: persist,
    );
  }

  void setPaused({required bool paused}) {
    _apply(state.config.copyWith(paused: paused), persist: true);
  }

  void setPerformanceOverlay({required bool visible}) {
    emit(state.copyWith(showPerformanceOverlay: visible));
  }

  Future<void> resetPrices() => _marketData.resetToBasePrices();

  void _apply(FeedConfig config, {required bool persist}) {
    _marketData.updateConfig(config);
    emit(state.copyWith(config: config));
    if (persist) unawaited(_save(config));
  }

  Future<void> _save(FeedConfig config) async {
    try {
      await _settings.save(config);
    } on Object catch (error, stackTrace) {
      AppLogger.warning(
        'Could not save feed settings',
        name: 'market',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
