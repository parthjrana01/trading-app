import 'dart:async';

/// Runs async actions one at a time, in call order.
///
/// Used where a read-modify-write must not interleave, for example two
/// orders placed at almost the same moment.
final class SerialLock {
  Future<void> _tail = Future<void>.value();

  Future<T> synchronized<T>(Future<T> Function() action) {
    final previous = _tail;
    final done = Completer<void>();
    _tail = done.future;
    return previous.then((_) => action()).whenComplete(done.complete);
  }
}
