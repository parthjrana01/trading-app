import 'package:get_it/get_it.dart';

/// The app's service locator. Registrations live in the composition root
/// (`app/di/injection.dart`); features only look services up, and only at
/// composition points (app root, a page's `BlocProvider`). Classes still
/// receive their dependencies through constructors, so they stay testable
/// without the locator.
final GetIt getIt = GetIt.instance;
