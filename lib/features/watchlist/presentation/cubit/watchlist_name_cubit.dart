import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/failures/watchlist_failure.dart';
import 'package:trading_app/features/watchlist/domain/usecases/watchlist_name_policy.dart';

class WatchlistNameState extends Equatable {
  const WatchlistNameState({
    required this.name,
    this.error,
    this.touched = false,
  });

  final String name;
  final WatchlistFailure? error;

  /// The user has typed; errors are shown only after this.
  final bool touched;

  bool get canSubmit => error == null;

  int get length => name.trim().length;

  @override
  List<Object?> get props => [name, error, touched];
}

/// Live validation for the create/rename dialog, using the same policy as
/// the use cases.
class WatchlistNameCubit extends Cubit<WatchlistNameState> {
  WatchlistNameCubit({
    required List<Watchlist> existing,
    String initialName = '',
    String? excludeId,
  }) : _existing = existing,
       _excludeId = excludeId,
       super(
         WatchlistNameState(
           name: initialName,
           error: WatchlistNamePolicy.validate(
             initialName,
             existing,
             excludeId: excludeId,
           ).failureOrNull,
         ),
       );

  final List<Watchlist> _existing;
  final String? _excludeId;

  void changed(String name) {
    emit(
      WatchlistNameState(
        name: name,
        touched: true,
        error: WatchlistNamePolicy.validate(
          name,
          _existing,
          excludeId: _excludeId,
        ).failureOrNull,
      ),
    );
  }
}
