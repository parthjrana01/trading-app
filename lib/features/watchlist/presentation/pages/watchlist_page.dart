import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/widgets/empty_state.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/failures/watchlist_failure.dart';
import 'package:trading_app/features/watchlist/presentation/cubit/watchlist_cubit.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_failure_message.dart';
import 'package:trading_app/features/watchlist/presentation/widgets/stock_picker_sheet.dart';
import 'package:trading_app/features/watchlist/presentation/widgets/watchlist_list.dart';
import 'package:trading_app/features/watchlist/presentation/widgets/watchlist_name_dialog.dart';
import 'package:trading_app/features/watchlist/presentation/widgets/watchlist_tabs.dart';

enum _MenuAction { create, rename, delete }

class WatchlistPage extends StatelessWidget {
  const WatchlistPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<WatchlistCubit, WatchlistState>(
      listenWhen: (previous, current) => previous.notice != current.notice,
      listener: _showNotice,
      child:
          BlocSelector<WatchlistCubit, WatchlistState, (Watchlist, bool, int)>(
            selector: (state) =>
                (state.selected, state.editing, state.collection.lists.length),
            builder: (context, data) {
              final (watchlist, editing, listCount) = data;
              return Scaffold(
                appBar: AppBar(
                  title: Text(editing ? 'Edit ${watchlist.name}' : 'Watchlist'),
                  actions: editing
                      ? [
                          Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: FilledButton(
                              onPressed: () => context
                                  .read<WatchlistCubit>()
                                  .setEditing(editing: false),
                              child: const Text('Done'),
                            ),
                          ),
                        ]
                      : [
                          IconButton(
                            tooltip: 'Edit watchlist',
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: watchlist.isEmpty
                                ? null
                                : () => context
                                      .read<WatchlistCubit>()
                                      .setEditing(editing: true),
                          ),
                          _OptionsMenu(canDelete: listCount > 1),
                        ],
                ),
                body: Column(
                  children: [
                    if (!editing)
                      WatchlistTabs(onCreate: () => _create(context)),
                    const Divider(height: 1),
                    Expanded(child: _body(context, watchlist, editing)),
                  ],
                ),
                floatingActionButton: editing || watchlist.isEmpty
                    ? null
                    : FloatingActionButton.extended(
                        onPressed: () => _addStocks(context, watchlist),
                        icon: const Icon(Icons.add),
                        label: const Text('Add stocks'),
                      ),
              );
            },
          ),
    );
  }

  Widget _body(BuildContext context, Watchlist watchlist, bool editing) {
    if (watchlist.isEmpty) {
      return EmptyState(
        icon: Icons.star_outline,
        title: 'No stocks in ${watchlist.name}',
        message:
            'Add stocks to this watchlist to track their live prices here.',
        actionLabel: 'Add stocks',
        onAction: () => _addStocks(context, watchlist),
      );
    }
    // Keyed by list id so switching lists never reuses another list's rows.
    return KeyedSubtree(
      key: ValueKey('${watchlist.id}-$editing'),
      child: editing
          ? EditableWatchlistList(watchlist: watchlist)
          : WatchlistList(watchlist: watchlist),
    );
  }

  static void _showNotice(BuildContext context, WatchlistState state) {
    final notice = state.notice;
    if (notice == null) return;
    final cubit = context.read<WatchlistCubit>();
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    switch (notice) {
      case WatchlistFailureNotice(:final failure):
        messenger.showSnackBar(SnackBar(content: Text(failure.message)));
      case StockRemovedNotice(:final symbol):
        messenger.showSnackBar(
          SnackBar(
            content: Text('$symbol removed'),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () => cubit.undoRemove(notice),
            ),
          ),
        );
    }
  }

  static Future<void> _addStocks(
    BuildContext context,
    Watchlist watchlist,
  ) async {
    final cubit = context.read<WatchlistCubit>();
    final picked = await showStockPickerSheet(
      context,
      watchlistName: watchlist.name,
      alreadyAdded: watchlist.symbols.toSet(),
    );
    await cubit.addStocks(picked);
  }

  static Future<void> _create(BuildContext context) async {
    final cubit = context.read<WatchlistCubit>();
    final name = await showWatchlistNameDialog(
      context,
      title: 'New watchlist',
      confirmLabel: 'Create',
      existing: cubit.state.collection.lists,
    );
    if (name == null) return;
    final failure = await cubit.create(name);
    if (context.mounted) _reportFailure(context, failure);
  }

  /// Dialog flows return their failure (e.g. a failed save) instead of
  /// going through the notice stream; show it the same way.
  static void _reportFailure(BuildContext context, WatchlistFailure? failure) {
    if (failure == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(failure.message)));
  }
}

class _OptionsMenu extends StatelessWidget {
  const _OptionsMenu({required this.canDelete});

  final bool canDelete;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_MenuAction>(
      tooltip: 'Watchlist options',
      onSelected: (action) => switch (action) {
        _MenuAction.create => WatchlistPage._create(context),
        _MenuAction.rename => _rename(context),
        _MenuAction.delete => _confirmDelete(context),
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: _MenuAction.create,
          child: Text('New watchlist'),
        ),
        const PopupMenuItem(
          value: _MenuAction.rename,
          child: Text('Rename list'),
        ),
        PopupMenuItem(
          value: _MenuAction.delete,
          enabled: canDelete,
          child: Text(
            canDelete ? 'Delete list' : 'Delete list (keep at least one)',
          ),
        ),
      ],
    );
  }

  Future<void> _rename(BuildContext context) async {
    final cubit = context.read<WatchlistCubit>();
    final selected = cubit.state.selected;
    final name = await showWatchlistNameDialog(
      context,
      title: 'Rename watchlist',
      confirmLabel: 'Save',
      existing: cubit.state.collection.lists,
      initialName: selected.name,
      excludeId: selected.id,
    );
    if (name == null) return;
    final failure = await cubit.renameSelected(name);
    if (context.mounted) WatchlistPage._reportFailure(context, failure);
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final cubit = context.read<WatchlistCubit>();
    final selected = cubit.state.selected;
    final count = selected.symbols.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete “${selected.name}”?'),
        content: Text(
          count == 0
              ? 'This removes the list.'
              : 'This removes the list and its $count '
                    '${count == 1 ? 'stock' : 'stocks'}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed ?? false) await cubit.deleteSelected();
  }
}
