import 'dart:developer' as developer;

/// Thin logging facade so the rest of the app never calls `print`.
abstract final class AppLogger {
  static void info(String message, {String name = 'app'}) {
    developer.log(message, name: name);
  }

  static void warning(
    String message, {
    String name = 'app',
    Object? error,
    StackTrace? stackTrace,
  }) {
    developer.log(
      message,
      name: name,
      level: 900,
      error: error,
      stackTrace: stackTrace,
    );
  }

  static void error(
    String message, {
    String name = 'app',
    Object? error,
    StackTrace? stackTrace,
  }) {
    developer.log(
      message,
      name: name,
      level: 1000,
      error: error,
      stackTrace: stackTrace,
    );
  }
}
