import 'dart:convert';

import 'package:trading_app/core/logging/app_logger.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/storage/key_value_store.dart';

/// Persists the last traded price of each stock, so prices continue from
/// where they were after an app restart.
class LtpLocalDataSource {
  LtpLocalDataSource(this._store);

  static const String storageKey = 'quotes.ltp.v1';
  static const int schemaVersion = 1;

  final KeyValueStore _store;

  /// Saved prices by symbol. Missing, unreadable or corrupt data returns an
  /// empty map (callers fall back to base prices).
  Future<Map<String, Money>> load() async {
    try {
      final raw = await _store.read(storageKey);
      if (raw == null) return {};
      final json = jsonDecode(raw);
      if (json is! Map<String, Object?> ||
          json['schemaVersion'] != schemaVersion) {
        throw const FormatException('Unexpected LTP document shape');
      }
      final prices = json['ltp'];
      if (prices is! Map<String, Object?>) {
        throw const FormatException('Missing ltp map');
      }
      return {
        for (final MapEntry(:key, :value) in prices.entries)
          if (value is int && value > 0) key: Money.paise(value),
      };
    } on Object catch (error, stackTrace) {
      AppLogger.warning(
        'Could not read saved prices, using base prices',
        name: 'market',
        error: error,
        stackTrace: stackTrace,
      );
      return {};
    }
  }

  Future<void> save(Map<String, Money> prices) {
    final json = {
      'schemaVersion': schemaVersion,
      'ltp': {
        for (final MapEntry(:key, :value) in prices.entries) key: value.paise,
      },
    };
    return _store.write(storageKey, jsonEncode(json));
  }
}
