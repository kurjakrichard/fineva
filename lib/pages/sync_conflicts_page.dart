import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/data_export.dart';
import '../l10n/l10n.dart';
import '../providers/providers.dart';
import '../utils/utils.dart';
import '../widgets/widgets.dart';

/// What the online sync needs the user for: the changes the server didn't
/// apply, each beside what there is now, to choose from; and the data that
/// don't fit together ([SyncProblems]).
class SyncConflictsPage extends ConsumerStatefulWidget {
  static SyncConflictsPage builder(BuildContext context, GoRouterState state) =>
      const SyncConflictsPage();

  const SyncConflictsPage({super.key});

  @override
  ConsumerState<SyncConflictsPage> createState() => _SyncConflictsPageState();
}

class _SyncConflictsPageState extends ConsumerState<SyncConflictsPage> {
  /// Decided ones, until the server's answer takes them off the list.
  final _decided = <String>{};
  bool _working = false;

  Future<void> _decide(SyncConflict conflict, {required bool apply}) async {
    final l10n = context.l10n;
    setState(() => _working = true);
    String? error;
    try {
      await ref.read(syncProvider.notifier).decide(conflict, apply: apply);
    } on ConflictNotApplied catch (e) {
      debugPrint('$e');
      error = l10n.syncApplyError;
    } catch (e) {
      debugPrint('Deciding a conflict failed: $e');
      error = l10n.syncDropError;
    }
    if (!mounted) return;
    setState(() {
      _working = false;
      if (error == null) _decided.add(conflict.id);
    });
    if (error != null) showMessage(context, error);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final titleStyle = Theme.of(context).textTheme.titleMedium;
    final sync = ref.watch(syncProvider);
    final names = ref.watch(conflictNamesProvider).value;
    final conflicts = [
      for (final c in ref.watch(syncConflictsProvider).value ?? const [])
        if (!_decided.contains(c.id)) c,
    ];
    final problems = ref.watch(syncProblemsProvider);
    final online =
        sync.mode == SyncMode.on &&
        (sync.activity == SyncActivity.done ||
            sync.activity == SyncActivity.working);
    return Scaffold(
      appBar: AppBar(
        leading: backButton(context),
        title: Text(l10n.syncDecisions),
      ),
      drawer: mainDrawer(context, MainDestination.settings),
      body: MaxWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (conflicts.isEmpty && problems.count == 0)
              Text(l10n.syncNoDecisions),
            if (conflicts.isNotEmpty) ...[
              Text(l10n.syncConflictText),
              if (!online) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.syncDecideOnline,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              if (names != null)
                for (final conflict in conflicts) ...[
                  const SizedBox(height: 16),
                  _ConflictCard(
                    key: ValueKey(conflict.id),
                    conflict: conflict,
                    names: names,
                    onDecided: online && !_working
                        ? (apply) => _decide(conflict, apply: apply)
                        : null,
                  ),
                ],
            ],
            if (problems.count > 0) ...[
              const SizedBox(height: 24),
              Text(l10n.syncProblems, style: titleStyle),
              const SizedBox(height: 8),
              Text(l10n.syncProblemsText),
              const SizedBox(height: 8),
              Card(
                margin: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final invoice in problems.overpaid)
                      ListTile(
                        leading: const Icon(Icons.request_quote_outlined),
                        title: Text(l10n.syncOverpaid),
                        subtitle: Text(
                          [
                            invoice.number,
                            if (invoice.partnerName.isNotEmpty)
                              invoice.partnerName,
                          ].join(' · '),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.pushNamed(
                          Routes.invoice.name,
                          extra: invoice,
                        ),
                      ),
                    for (final account in problems.closed)
                      ListTile(
                        leading: const Icon(
                          Icons.account_balance_wallet_outlined,
                        ),
                        title: Text(l10n.syncClosedUsed(account.name)),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.pushNamed(
                          Routes.account.name,
                          pathParameters: {'id': account.id!},
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ConflictCard extends StatelessWidget {
  const _ConflictCard({
    super.key,
    required this.conflict,
    required this.names,
    required this.onDecided,
  });

  final SyncConflict conflict;
  final ConflictNames names;

  /// With whether the change is applied; null: it can't be decided now.
  final ValueChanged<bool>? onDecided;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final date = DateFormat.yMMMd(context.localeName)
        .add_Hm()
        .format(conflict.madeAt);
    final texts = ConflictTexts(l10n, names, conflict);
    final onDecided = this.onDecided;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              conflict.refused
                  ? l10n.syncRefusedMade(date)
                  : l10n.syncConflictMade(date),
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            if (conflict.settled)
              Text(l10n.syncSettled)
            else ...[
              _Versions(
                Text(
                  l10n.syncVersionChanged,
                  style: theme.textTheme.labelLarge,
                ),
                Text(
                  l10n.syncVersionCurrent,
                  style: theme.textTheme.labelLarge,
                ),
              ),
              if (texts.rows.isEmpty) Text(l10n.syncOtherDetails),
              for (final row in texts.rows) ...[
                const Divider(height: 24),
                Text(row.title, style: theme.textTheme.titleSmall),
                for (final field in row.fields) ...[
                  const SizedBox(height: 8),
                  Text(
                    field.label,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  _Versions(Text(field.changed), Text(field.current)),
                ],
              ],
            ],
            const SizedBox(height: 16),
            if (conflict.settled)
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: onDecided == null ? null : () => onDecided(false),
                  child: Text(l10n.syncSettle),
                ),
              )
            else
              // Under each other if they don't fit.
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: onDecided == null ? null : () => onDecided(true),
                    child: Text(l10n.syncUseChange),
                  ),
                  OutlinedButton(
                    onPressed: onDecided == null
                        ? null
                        : () => onDecided(false),
                    child: Text(l10n.syncKeepCurrent),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// The change and the current one beside each other.
class _Versions extends StatelessWidget {
  const _Versions(this.changed, this.current);

  final Widget changed;
  final Widget current;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: changed),
      const SizedBox(width: 16),
      Expanded(child: current),
    ],
  );
}
