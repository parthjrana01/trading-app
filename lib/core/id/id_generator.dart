import 'package:trading_app/core/time/clock.dart';

/// Generates unique string ids. Injected so tests get predictable ids.
abstract interface class IdGenerator {
  String next();
}

/// Time-based ids (`<microseconds>-<counter>`), unique within a process and
/// sortable by creation time. Enough for a local, single-user app.
final class TimeBasedIdGenerator implements IdGenerator {
  TimeBasedIdGenerator({this.clock = const SystemClock()});

  final Clock clock;
  int _counter = 0;

  @override
  String next() {
    _counter++;
    final micros = clock.now().microsecondsSinceEpoch;
    return '${micros.toRadixString(36)}-${_counter.toRadixString(36)}';
  }
}

/// Sequential ids (`prefix-1`, `prefix-2`, …). For tests.
final class SequentialIdGenerator implements IdGenerator {
  SequentialIdGenerator([this.prefix = 'id']);

  final String prefix;
  int _counter = 0;

  @override
  String next() => '$prefix-${++_counter}';
}
