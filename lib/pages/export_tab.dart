import 'package:material_ui/material_ui.dart';

import '../data/data_export.dart';
import '../export/export.dart';
import '../l10n/l10n.dart';
import '../providers/providers.dart';
import '../utils/utils.dart';
import '../widgets/widgets.dart';

/// What an entry is to the user: not the same as its [EntryType], a
/// transfer and an opening balance are neither income nor expense.
enum _Kind {
  income,
  expense,
  transfer,
  opening;

  static _Kind of(Entry entry) => entry.opening
      ? opening
      : entry.isTransfer
      ? transfer
      : entry.type == EntryType.income
      ? income
      : expense;

  String name(AppLocalizations l10n) => switch (this) {
    income => l10n.entryTypeName(EntryType.income),
    expense => l10n.entryTypeName(EntryType.expense),
    transfer => l10n.transfer,
    opening => l10n.openingEntry,
  };
}

/// The statistics' export: the entries of [period] by account, kind and
/// category, each of them ticked to go into the file or not; the bar at the
/// bottom sends or saves it. Everything is chosen at first: only what is
/// taken off is remembered, so a new account or entry is in it too.
class ExportTab extends StatefulWidget {
  const ExportTab({super.key, required this.state, required this.period});

  final FinanceState state;
  final DatePeriod period;

  @override
  State<ExportTab> createState() => _ExportTabState();
}

class _ExportTabState extends State<ExportTab>
    with AutomaticKeepAliveClientMixin {
  final _accountsOff = <String>{};
  final _kindsOff = <_Kind>{};

  /// Null: the ones without category.
  final _categoriesOff = <String?>{};
  final _entriesOff = <String>{};

  @override
  bool get wantKeepAlive => true;

  void _toggle<T>(Set<T> off, T value) => setState(() {
    if (!off.remove(value)) off.add(value);
  });

  /// Every one of [values] on, or if they are, off.
  void _toggleAll<T>(Set<T> off, Iterable<T> values) => setState(() {
    if (values.any(off.contains)) {
      off.removeAll(values);
    } else {
      off.addAll(values);
    }
  });

  static bool _hasCategory(Entry entry) => !entry.opening && !entry.isTransfer;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = context.l10n;
    final state = widget.state;
    final inPeriod = [
      for (final entry in state.entries)
        if (widget.period.contains(entry.date)) entry,
    ];
    if (inPeriod.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(l10n.noEntriesInPeriod, textAlign: TextAlign.center),
      );
    }
    // Only what there is something of to choose.
    final accountIds = {for (final entry in inPeriod) entry.accountId};
    final accounts = [
      for (final account in state.accounts)
        if (accountIds.contains(account.id)) account,
    ];
    final found = {for (final entry in inPeriod) _Kind.of(entry)};
    final kinds = _Kind.values.where(found.contains).toList();
    final categoryIds = {
      for (final entry in inPeriod)
        if (_hasCategory(entry)) state.category(entry.categoryId)?.id,
    };
    final categories = <EntryCategory?>[
      ...l10n.sortedCategories(
        state.categories.where((c) => categoryIds.contains(c.id)),
      ),
      if (categoryIds.contains(null)) null,
    ];
    final listed = [
      for (final entry in inPeriod)
        if (!_accountsOff.contains(entry.accountId) &&
            !_kindsOff.contains(_Kind.of(entry)) &&
            !(_hasCategory(entry) &&
                _categoriesOff.contains(state.category(entry.categoryId)?.id)))
          entry,
    ];
    final chosen = [
      for (final entry in listed)
        if (!_entriesOff.contains(entry.id)) entry,
    ];
    final categoriesOn = categories
        .where((c) => !_categoriesOff.contains(c?.id))
        .length;

    Widget chips<T>(String title, Set<T> off, Iterable<(T, String)> values) =>
        _Choice(
          title: title,
          onAll: values.length < 2
              ? null
              : () => _toggleAll(off, values.map((v) => v.$1)),
          children: [
            for (final (value, name) in values)
              FilterChip(
                label: Text(name),
                selected: !off.contains(value),
                onSelected: (_) => _toggle(off, value),
              ),
          ],
        );

    return Column(
      children: [
        Expanded(
          child: MaxWidth(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  sliver: SliverList.list(
                    children: [
                      chips(l10n.accountsName(state.profile), _accountsOff, [
                        for (final account in accounts)
                          (account.id!, account.name),
                      ]),
                      chips(l10n.filterType, _kindsOff, [
                        for (final kind in kinds) (kind, kind.name(l10n)),
                      ]),
                    ],
                  ),
                ),
                if (categories.isNotEmpty)
                  SliverToBoxAdapter(
                    // Many: closed until they are needed.
                    child: ExpansionTile(
                      title: Text(l10n.categories),
                      subtitle: Text('$categoriesOn / ${categories.length}'),
                      childrenPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                      ),
                      children: [
                        chips('', _categoriesOff, [
                          for (final category in categories)
                            (
                              category?.id,
                              category == null
                                  ? l10n.noCategory
                                  : l10n.categoryName(category),
                            ),
                        ]),
                      ],
                    ),
                  ),
                if (listed.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        l10n.noMatchingEntries,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else ...[
                  SliverToBoxAdapter(
                    child: CheckboxListTile(
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(l10n.exportAllEntries),
                      tristate: true,
                      value: chosen.length == listed.length
                          ? true
                          : chosen.isEmpty
                          ? false
                          : null,
                      onChanged: (_) =>
                          _toggleAll(_entriesOff, listed.map((e) => e.id!)),
                    ),
                  ),
                  SliverList.builder(
                    itemCount: listed.length,
                    itemBuilder: (context, index) {
                      final entry = listed[index];
                      return Row(
                        children: [
                          const SizedBox(width: 12),
                          Checkbox(
                            value: !_entriesOff.contains(entry.id),
                            onChanged: (_) => _toggle(_entriesOff, entry.id!),
                          ),
                          Expanded(
                            child: EntryTile(
                              entry: entry,
                              account: state.account(entry.accountId)!,
                              category: state.category(entry.categoryId),
                              transferPeer: state.transferPeer(entry),
                              onTap: () => _toggle(_entriesOff, entry.id!),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
                const SliverToBoxAdapter(child: SizedBox(height: 12)),
              ],
            ),
          ),
        ),
        Material(
          color: Theme.of(context).colorScheme.surfaceContainer,
          child: SafeArea(
            top: false,
            child: MaxWidth(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Expanded(child: Text(l10n.exportChosen(chosen.length))),
                    SendReportButton(
                      label: l10n.exportTab,
                      enabled: chosen.isNotEmpty,
                      report: (l10n) => entriesReport(
                        // By date, as they were made.
                        chosen.reversed.toList(),
                        state,
                        l10n,
                        period: periodName(context, widget.period),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The chips of a filter under its [title]; [onAll] turns all of them on or
/// off.
class _Choice extends StatelessWidget {
  const _Choice({required this.title, required this.children, this.onAll});

  final String title;
  final List<Widget> children;
  final VoidCallback? onAll;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 40,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              if (onAll != null)
                TextButton(
                  onPressed: onAll,
                  child: Text(context.l10n.exportAllOrNone),
                ),
            ],
          ),
        ),
        Wrap(spacing: 8, runSpacing: 4, children: children),
      ],
    ),
  );
}
