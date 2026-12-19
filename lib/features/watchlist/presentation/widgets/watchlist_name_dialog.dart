import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/usecases/watchlist_name_policy.dart';
import 'package:trading_app/features/watchlist/presentation/cubit/watchlist_name_cubit.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_failure_message.dart';

/// Shows the create/rename dialog. Returns the trimmed name, or `null` if
/// cancelled.
Future<String?> showWatchlistNameDialog(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  required List<Watchlist> existing,
  String initialName = '',
  String? excludeId,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => BlocProvider(
      create: (_) => WatchlistNameCubit(
        existing: existing,
        initialName: initialName,
        excludeId: excludeId,
      ),
      child: _WatchlistNameDialog(
        title: title,
        confirmLabel: confirmLabel,
        initialName: initialName,
      ),
    ),
  );
}

class _WatchlistNameDialog extends StatefulWidget {
  const _WatchlistNameDialog({
    required this.title,
    required this.confirmLabel,
    required this.initialName,
  });

  final String title;
  final String confirmLabel;
  final String initialName;

  @override
  State<_WatchlistNameDialog> createState() => _WatchlistNameDialogState();
}

/// Holds only the text controller's lifecycle; all state is in the cubit.
class _WatchlistNameDialogState extends State<_WatchlistNameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit(WatchlistNameState state) {
    if (state.canSubmit) Navigator.of(context).pop(state.name.trim());
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WatchlistNameCubit, WatchlistNameState>(
      builder: (context, state) {
        final showError = state.touched && state.error != null;
        return AlertDialog(
          title: Text(widget.title),
          content: TextField(
            controller: _controller,
            autofocus: true,
            maxLength: WatchlistNamePolicy.maxLength,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            onChanged: context.read<WatchlistNameCubit>().changed,
            onSubmitted: (_) => _submit(state),
            decoration: InputDecoration(
              labelText: 'Name',
              errorText: showError ? state.error!.message : null,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: state.canSubmit ? () => _submit(state) : null,
              child: Text(widget.confirmLabel),
            ),
          ],
        );
      },
    );
  }
}
