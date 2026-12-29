import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/data_export.dart';
import '../l10n/l10n.dart';
import '../providers/providers.dart';
import '../utils/utils.dart';
import '../widgets/widgets.dart';

/// The current user, the users, the onboarding at start, language, theme,
/// backup and restore, the online sync.
class SettingsPage extends ConsumerWidget {
  static SettingsPage builder(BuildContext context, GoRouterState state) =>
      const SettingsPage();

  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final titleStyle = Theme.of(context).textTheme.titleMedium;
    final mode = ref.watch(modeProvider);
    final profile = ref.watch(financeProvider.select((state) => state.profile));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      drawer: mainDrawer(context, MainDestination.settings),
      body: MaxWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  if (profile != null)
                    ListTile(
                      leading: UserAvatar(profile: profile),
                      title: Text(l10n.userName(profile)),
                      subtitle: Text(l10n.profileSummary(profile)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.pushNamed(Routes.profile.name),
                    ),
                  SwitchListTile(
                    secondary: const Icon(Icons.start),
                    title: Text(l10n.onboardingAtStart),
                    subtitle: Text(l10n.onboardingAtStartText),
                    value: ref.watch(onboardingAtStartProvider),
                    onChanged: ref.read(onboardingAtStartProvider.notifier).set,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(l10n.language, style: titleStyle),
            const SizedBox(height: 8),
            const LanguageChoice(),
            const SizedBox(height: 24),
            Text(l10n.theme, style: titleStyle),
            const SizedBox(height: 8),
            SegmentedButton<ThemeMode>(
              segments: [
                ButtonSegment(
                  value: ThemeMode.system,
                  icon: const Icon(Icons.brightness_auto),
                  label: Text(l10n.themeSystem),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  icon: const Icon(Icons.light_mode),
                  label: Text(l10n.themeLight),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  icon: const Icon(Icons.dark_mode),
                  label: Text(l10n.themeDark),
                ),
              ],
              selected: {mode},
              onSelectionChanged: (value) =>
                  ref.read(modeProvider.notifier).setMode(value.first),
            ),
            const SizedBox(height: 24),
            Text(l10n.data, style: titleStyle),
            const SizedBox(height: 8),
            Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.currency_exchange),
                    title: Text(l10n.exchangeRates),
                    subtitle: Text(l10n.exchangeRatesText),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.pushNamed(Routes.rates.name),
                  ),
                  SwitchListTile(
                    secondary: const Icon(Icons.download),
                    title: Text(l10n.ratesAtStart),
                    subtitle: Text(l10n.ratesAtStartText),
                    value: ref.watch(ratesAtStartProvider),
                    onChanged: ref.read(ratesAtStartProvider.notifier).set,
                  ),
                  ListTile(
                    leading: const Icon(Icons.save_alt),
                    title: Text(l10n.backup),
                    subtitle: Text(l10n.backupText),
                    onTap: () => _backup(context, ref),
                  ),
                  ListTile(
                    leading: const Icon(Icons.settings_backup_restore),
                    title: Text(l10n.restore),
                    subtitle: Text(l10n.restoreText),
                    onTap: () => _restore(context, ref),
                  ),
                  const _SyncTiles(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The switch of the online sync with its state, and what else there is to
/// do about it once it was switched on.
class _SyncTiles extends ConsumerWidget {
  const _SyncTiles();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.watch(syncProvider);
    final sync = ref.read(syncProvider.notifier);
    final backups = ref.watch(autoBackupsProvider).value ?? const [];
    final error = state.error;
    final decisions = ref.watch(syncDecisionsProvider);
    return Column(
      children: [
        SwitchListTile(
          secondary: Icon(syncStatusIcon(state)),
          title: Text(l10n.syncTitle),
          subtitle: Text(
            [
              syncStatusDetails(l10n, state),
              if (state.email.isNotEmpty) state.email,
              if (error != null && state.mode == SyncMode.on) error,
            ].join('\n'),
          ),
          value: state.mode == SyncMode.on,
          onChanged: (on) async {
            if (!on) {
              await sync.pause();
            } else if (state.mode == SyncMode.paused) {
              await sync.resume();
            } else {
              await switchSyncOn(context, ref);
            }
            ref.invalidate(autoBackupsProvider);
          },
        ),
        if (state.mode == SyncMode.on &&
            state.activity == SyncActivity.signedOut)
          ListTile(
            leading: const Icon(Icons.login),
            title: Text(l10n.syncSignInAgain),
            onTap: () => signInToSyncAgain(context, ref),
          ),
        if (decisions > 0)
          ListTile(
            leading: const Icon(Icons.sync_problem),
            title: Text(l10n.syncDecisions),
            subtitle: Text(l10n.syncDecisionsCount(decisions)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.pushNamed(Routes.syncConflicts.name),
          ),
        if (state.mode != SyncMode.off)
          ListTile(
            leading: const Icon(Icons.link_off),
            title: Text(l10n.syncLeave),
            subtitle: Text(l10n.syncLeaveText),
            onTap: () => leaveSync(context, ref),
          ),
        if (backups.isNotEmpty)
          ListTile(
            leading: const Icon(Icons.history),
            title: Text(l10n.autoBackups),
            subtitle: Text(l10n.autoBackupsText),
            onTap: () => _restoreAuto(context, ref, backups),
          ),
      ],
    );
  }
}

/// Saves every user's data into a file the user picks.
Future<void> _backup(BuildContext context, WidgetRef ref) async {
  final l10n = context.l10n;
  try {
    final bytes = await ref.read(financeProvider.notifier).backup();
    final saved = await FilePicker.saveFile(
      dialogTitle: l10n.backup,
      fileName: 'fineva-${Entry.dateText(DateTime.now())}.db',
      bytes: bytes,
    );
    if (saved != null && context.mounted) {
      showMessage(context, l10n.backupSaved);
    }
  } catch (e) {
    debugPrint('Backup failed: $e');
    if (context.mounted) showMessage(context, l10n.backupError);
  }
}

/// Replaces every user's data with a backup file the user picks.
Future<void> _restore(BuildContext context, WidgetRef ref) async {
  final l10n = context.l10n;
  if (!await _confirmRestore(context, ref) || !context.mounted) return;
  await _doRestore(context, ref, () async {
    final file = await FilePicker.pickFile(dialogTitle: l10n.restore);
    if (file == null) return false;
    await ref.read(syncProvider.notifier).restore(await file.readAsBytes());
    return true;
  });
}

/// Replaces every user's data with one of the automatic backups.
Future<void> _restoreAuto(
  BuildContext context,
  WidgetRef ref,
  List<AutoBackup> backups,
) async {
  final backup = await pickAutoBackup(context, backups);
  if (backup == null || !context.mounted) return;
  if (!await _confirmRestore(context, ref) || !context.mounted) return;
  await _doRestore(context, ref, () async {
    await ref.read(syncProvider.notifier).restoreAuto(backup);
    return true;
  });
}

Future<bool> _confirmRestore(BuildContext context, WidgetRef ref) {
  final l10n = context.l10n;
  return showConfirmDialog(
    context,
    [
      l10n.restoreConfirm,
      if (ref.read(syncProvider).mode != SyncMode.off) l10n.syncRestoreNote,
    ].join('\n\n'),
    confirmText: l10n.restore,
  );
}

/// Does [restore] (false: there was nothing to restore), then goes to the
/// restored data or shows what was wrong.
Future<void> _doRestore(
  BuildContext context,
  WidgetRef ref,
  Future<bool> Function() restore,
) async {
  final l10n = context.l10n;
  try {
    if (!await restore()) return;
    if (!context.mounted) return;
    showMessage(context, l10n.restored);
    final empty = ref.read(financeProvider).profiles.isEmpty;
    context.go(empty ? Routes.onboarding.path : Routes.dashboard.path);
  } on BackupException catch (e) {
    if (!context.mounted) return;
    showMessage(context, switch (e.error) {
      BackupError.invalid => l10n.restoreInvalid,
      BackupError.newer => l10n.restoreNewer,
    });
  } catch (e) {
    debugPrint('Restore failed: $e');
    if (context.mounted) showMessage(context, l10n.restoreError);
  }
}
