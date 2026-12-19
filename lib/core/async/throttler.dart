import 'dart:async';

/// Runs an action at most once per [interval].
///
/// The first call runs immediately. Calls during the cool-down are collapsed
/// into one trailing run at the end of the interval, so the latest request
/// is never lost.
final class Throttler {
  Throttler(this.interval);

  final Duration interval;

  Timer? _cooldown;
  void Function()? _pending;

  bool get isCoolingDown => _cooldown != null;

  void run(void Function() action) {
    if (_cooldown == null) {
      action();
      _startCooldown();
    } else {
      _pending = action;
    }
  }

  /// Runs the pending trailing action now, if there is one.
  void flush() {
    final pending = _pending;
    _pending = null;
    _cooldown?.cancel();
    _cooldown = null;
    pending?.call();
  }

  void cancel() {
    _cooldown?.cancel();
    _cooldown = null;
    _pending = null;
  }

  void _startCooldown() {
    _cooldown = Timer(interval, () {
      _cooldown = null;
      final pending = _pending;
      _pending = null;
      if (pending != null) run(pending);
    });
  }
}
