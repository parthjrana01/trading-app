import 'package:shared_preferences/shared_preferences.dart';

/// Minimal persistent string storage. Repositories store JSON documents
/// through this, so they never depend on a specific storage plugin.
abstract interface class KeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// [KeyValueStore] backed by `shared_preferences` (works on every platform
/// without extra setup).
final class SharedPreferencesKeyValueStore implements KeyValueStore {
  SharedPreferencesKeyValueStore([SharedPreferencesAsync? preferences])
    : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;

  @override
  Future<String?> read(String key) => _preferences.getString(key);

  @override
  Future<void> write(String key, String value) =>
      _preferences.setString(key, value);

  @override
  Future<void> delete(String key) => _preferences.remove(key);
}

/// In-memory [KeyValueStore] for tests. Can simulate write failures.
final class InMemoryKeyValueStore implements KeyValueStore {
  InMemoryKeyValueStore([Map<String, String>? initial])
    : values = {...?initial};

  final Map<String, String> values;

  /// When set, every [write] throws this error.
  Object? failWritesWith;

  int writeCount = 0;

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    final error = failWritesWith;
    if (error != null) throw error;
    writeCount++;
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async => values.remove(key);
}
