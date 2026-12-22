import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/sync/sync_service.dart';
import 'package:book_shelved/features/account/sync_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class SyncTile extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final (label, sign) = switch (context.watch<SyncCubit>().state) {
      SyncStatus.off => (null, null),
      SyncStatus.waiting => (l10n.syncWaiting, const Icon(Icons.help_outline)),
      SyncStatus.syncing => (
        l10n.syncSyncing,
        const SizedBox.square(
          dimension: AppSizes.inlineSpinner,
          child: CircularProgressIndicator(
            strokeWidth: AppSizes.inlineSpinnerStroke,
          ),
        ),
      ),
      SyncStatus.synced => (l10n.syncSynced, const Icon(Icons.check)),
      SyncStatus.offline => (l10n.syncOffline, const Icon(Icons.wifi_off)),
      SyncStatus.failed => (
        l10n.syncFailed,
        Icon(Icons.error_outline, color: colors.stateDanger),
      ),
    };
    if (label == null) return const SizedBox.shrink();
    return ListTile(
      title: Text(l10n.syncTitle),
      subtitle: Semantics(liveRegion: true, child: Text(label)),
      trailing: ExcludeSemantics(child: sign),
      onTap: () {
        final sync = context.read<SyncCubit>();
        if (sync.state == SyncStatus.waiting) context.go('/');
        sync.syncNow().ignore();
      },
    );
  }
}
