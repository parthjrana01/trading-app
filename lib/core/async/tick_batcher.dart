import 'dart:async';

/// Coalesces rapid keyed updates into batches.
///
/// Every [add] stores the latest value for its key. At most once per [window]
/// the pending values are emitted on [batches] as one unmodifiable map, so a
/// burst of 100 ticks/second reaches listeners as ≤ 60 batches/second (with
/// the default 16 ms window), and only the newest value per key is delivered.
final class TickBatcher<K, V> {
  TickBatcher({this.window = const Duration(milliseconds: 16)});

  final Duration window;

  final Map<K, V> _pending = {};
  final StreamController<Map<K, V>> _controller =
      StreamController<Map<K, V>>.broadcast();
  Timer? _timer;

  Stream<Map<K, V>> get batches => _controller.stream;

  void add(K key, V value) {
    if (_controller.isClosed) return;
    _pending[key] = value;
    _timer ??= Timer(window, flush);
  }

  /// Emits pending values immediately (if any).
  void flush() {
    _timer?.cancel();
    _timer = null;
    if (_pending.isEmpty || _controller.isClosed) return;
    final batch = Map<K, V>.unmodifiable(_pending);
    _pending.clear();
    _controller.add(batch);
  }

  Future<void> dispose() async {
    _timer?.cancel();
    _timer = null;
    _pending.clear();
    await _controller.close();
  }
}
