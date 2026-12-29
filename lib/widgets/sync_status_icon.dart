import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../providers/providers.dart';
import '../utils/utils.dart';

/// The state of the online sync in words, without the counts.
String syncStatusText(AppLocalizations l10n, SyncState state) =>
    switch (state.mode) {
      SyncMode.off => l10n.syncOffText,
      SyncMode.paused => l10n.syncPaused,
      SyncMode.on => switch (state.activity) {
        SyncActivity.done => l10n.syncDone,
        SyncActivity.working => l10n.syncWorking,
        SyncActivity.offline => l10n.syncOffline,
        SyncActivity.error => l10n.syncError,
        SyncActivity.signedOut => l10n.syncSignedOut,
      },
    };

IconData syncStatusIcon(SyncState state) => switch (state.mode) {
  SyncMode.off => Icons.cloud_outlined,
  SyncMode.paused => Icons.pause_circle_outline,
  SyncMode.on => switch (state.activity) {
    SyncActivity.done => Icons.cloud_done_outlined,
    SyncActivity.working => Icons.cloud_sync_outlined,
    SyncActivity.offline => Icons.cloud_off,
    SyncActivity.error => Icons.sync_problem,
    SyncActivity.signedOut => Icons.no_accounts_outlined,
  },
};

/// [syncStatusText], with the changes not uploaded and the conflicts.
String syncStatusDetails(AppLocalizations l10n, SyncState state) => [
  syncStatusText(l10n, state),
  if (state.pending > 0) l10n.syncPending(state.pending),
  if (state.conflicts > 0) l10n.syncConflicts(state.conflicts),
].join('\n');

/// The state of the online sync in an app bar; nothing while it is off. If
/// something waits for the user, it opens that (`SyncConflictsPage`).
class SyncStatusIcon extends ConsumerWidget {
  const SyncStatusIcon({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(syncProvider);
    if (state.mode == SyncMode.off) return const SizedBox.shrink();
    final l10n = context.l10n;
    final decisions = ref.watch(syncDecisionsProvider);
    if (decisions > 0) {
      return IconButton(
        tooltip: l10n.syncDecisionsCount(decisions),
        onPressed: () => context.pushNamed(Routes.syncConflicts.name),
        icon: Badge(
          label: Text('$decisions'),
          child: const Icon(Icons.sync_problem),
        ),
      );
    }
    return Tooltip(
      message: syncStatusDetails(l10n, state),
      triggerMode: TooltipTriggerMode.tap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Badge(
          isLabelVisible: state.pending > 0,
          label: Text('${state.pending}'),
          child: Icon(
            syncStatusIcon(state),
            semanticLabel: syncStatusText(l10n, state),
          ),
        ),
      ),
    );
  }
}
