import 'package:book_shelved/core/design_system/platform/haptics.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/sync/sync_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class PullToSync extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  Future<void> _sync(BuildContext context) async {
    final sync = context.read<SyncService>();
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    Haptics.of(context).light().ignore();
    await sync.syncNow();
    final problem = switch (sync.status) {
      SyncStatus.offline => l10n.syncOffline,
      SyncStatus.failed => l10n.syncFailed,
      SyncStatus.off ||
      SyncStatus.waiting ||
      SyncStatus.syncing ||
      SyncStatus.synced => null,
    };
    if (problem == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(problem)));
  }

  @override
  Widget build(BuildContext context) {
    final sync = context.read<SyncService>();
    final colors = AppColors.of(context);
    return RefreshIndicator(
      color: colors.accentPrimary,
      backgroundColor: colors.bgSurface,
      triggerMode: RefreshIndicatorTriggerMode.anywhere,
      notificationPredicate: (notification) =>
          notification.depth == 0 && sync.status != SyncStatus.off,
      onRefresh: () => _sync(context),
      child: child,
    );
  }
}
