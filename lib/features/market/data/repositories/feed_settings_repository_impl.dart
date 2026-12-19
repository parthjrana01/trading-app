import 'dart:convert';

import 'package:trading_app/core/logging/app_logger.dart';
import 'package:trading_app/core/storage/key_value_store.dart';
import 'package:trading_app/features/market/domain/entities/feed_config.dart';
import 'package:trading_app/features/market/domain/repositories/feed_settings_repository.dart';

class FeedSettingsRepositoryImpl implements FeedSettingsRepository {
  FeedSettingsRepositoryImpl(this._store);

  static const String storageKey = 'feed.config.v1';
  static const int schemaVersion = 1;

  final KeyValueStore _store;

  @override
  Future<FeedConfig> load() async {
    try {
      final raw = await _store.read(storageKey);
      if (raw == null) return const FeedConfig();
      final json = jsonDecode(raw);
      if (json is! Map<String, Object?> ||
          json['schemaVersion'] != schemaVersion) {
        throw const FormatException('Unexpected feed config shape');
      }
      final rate = json['ticksPerSecondPerStock'];
      final paused = json['paused'];
      return const FeedConfig().copyWith(
        ticksPerSecondPerStock: rate is num ? rate.toDouble() : null,
        paused: paused is bool ? paused : null,
      );
    } on Object catch (error, stackTrace) {
      AppLogger.warning(
        'Could not read feed settings, using defaults',
        name: 'market',
        error: error,
        stackTrace: stackTrace,
      );
      return const FeedConfig();
    }
  }

  @override
  Future<void> save(FeedConfig config) {
    return _store.write(
      storageKey,
      jsonEncode({
        'schemaVersion': schemaVersion,
        'ticksPerSecondPerStock': config.ticksPerSecondPerStock,
        'paused': config.paused,
      }),
    );
  }
}
