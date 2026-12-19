import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/app.dart';
import 'package:trading_app/app/di/app_dependencies.dart';
import 'package:trading_app/core/logging/app_logger.dart';

/// App entry point: installs error hooks, loads persisted state and starts
/// the market feed, then runs the app.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    AppLogger.error(
      'Flutter error',
      error: details.exception,
      stackTrace: details.stack,
    );
  };
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    AppLogger.error('Uncaught error', error: error, stackTrace: stackTrace);
    return true;
  };
  Bloc.observer = const _AppBlocObserver();

  final dependencies = await AppDependencies.create();
  runApp(TradingApp(dependencies: dependencies));
}

/// Logs bloc errors. State changes are not logged: price ticks would flood
/// the console.
class _AppBlocObserver extends BlocObserver {
  const _AppBlocObserver();

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    AppLogger.error(
      'Error in ${bloc.runtimeType}',
      name: 'bloc',
      error: error,
      stackTrace: stackTrace,
    );
    super.onError(bloc, error, stackTrace);
  }
}
