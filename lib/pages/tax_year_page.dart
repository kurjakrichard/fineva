import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../data/data_export.dart';
import '../l10n/l10n.dart';
import '../providers/providers.dart';
import '../utils/utils.dart';
import '../widgets/widgets.dart';

/// The details of [year] for the flat-rate tax, month by month
/// ([TaxMonth]): the occupation (main or secondary) and the allowances,
/// each for the whole year or by month; saved together. Opened from the
/// flat-rate tax's [TaxYearCard].
class TaxYearPage extends ConsumerStatefulWidget {
  static TaxYearPage builder(BuildContext context, GoRouterState state) =>
      TaxYearPage(year: state.extra! as int);

  const TaxYearPage({super.key, required this.year});

  final int year;

  @override
  ConsumerState<TaxYearPage> createState() => _TaxYearPageState();
}

class _TaxYearPageState extends ConsumerState<TaxYearPage> {
  late List<TaxMonth> _months = ref
      .read(financeProvider)
      .taxMonthsOf(widget.year);
  bool _saving = false;

  /// Every month changed by [change].
  void _set(TaxMonth Function(TaxMonth month, int index) change) => setState(
    () => _months = [for (var i = 0; i < 12; i++) change(_months[i], i)],
  );

  Future<void> _save() async {
    final l10n = context.l10n;
    final nav = Navigator.of(context);
    setState(() => _saving = true);
    final ok = await ref
        .read(financeProvider.notifier)
        .saveTaxYear(widget.year, _months);
    if (!mounted) return;
    if (ok) {
      nav.pop();
    } else {
      setState(() => _saving = false);
      showMessage(context, l10n.saveError);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = context.localeName;
    final taxYear = TaxYear.of(widget.year);
    final invoicesOnly = ref.watch(
      financeProvider.select((s) => s.profile?.invoicesOnly ?? false),
    );
    Widget months(
      bool Function(TaxMonth month) value,
      TaxMonth Function(TaxMonth month, bool value) change, {
      required String title,
      required String text,
      String? yes,
      String? no,
      String? monthsText,
    }) => _MonthsChoice(
      title: title,
      text: text,
      values: [for (final month in _months) value(month)],
      yes: yes ?? l10n.yes,
      no: no ?? l10n.no,
      monthsText: monthsText ?? l10n.allowanceMonthsText,
      onChanged: (values) => _set((month, i) => change(month, values[i])),
    );
    return Scaffold(
      drawer: mainDrawer(
        context,
        invoicesOnly ? MainDestination.flatRate : MainDestination.business,
      ),
      appBar: AppBar(
        leading: backButton(context),
        title: Text(l10n.yearDataTitle(widget.year)),
      ),
      body: MaxWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              l10n.yearDataText,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            months(
              (m) => m.mainOccupation,
              (m, value) => m.copyWith(mainOccupation: value),
              title: l10n.occupation,
              text: l10n.occupationText,
              yes: l10n.occupationMain,
              no: l10n.occupationSecondary,
              monthsText: l10n.mainMonthsText,
            ),
            _ChildrenChoice(
              values: [for (final month in _months) month.children],
              onChanged: (values) =>
                  _set((month, i) => month.copyWith(children: values[i])),
            ),
            months(
              (m) => m.under25,
              (m, value) => m.copyWith(under25: value),
              title: l10n.allowanceUnder25,
              text: l10n.under25Text(
                Currency.huf.format(taxYear.under25Limit, locale),
              ),
            ),
            months(
              (m) => m.mother,
              (m, value) => m.copyWith(mother: value),
              title: l10n.allowanceMother,
              text: l10n.motherText,
            ),
            months(
              (m) => m.firstMarriage,
              (m, value) => m.copyWith(firstMarriage: value),
              title: l10n.allowanceFirstMarriage,
              text: l10n.firstMarriageText,
            ),
            months(
              (m) => m.severelyDisabled,
              (m, value) => m.copyWith(severelyDisabled: value),
              title: l10n.allowancePersonal,
              text: l10n.personalAllowanceText,
            ),
            months(
              (m) => m.reducedCapacity,
              (m, value) => m.copyWith(reducedCapacity: value),
              title: l10n.reducedCapacity,
              text: l10n.reducedCapacityText,
            ),
            const SizedBox(height: 16),
            // Leaving without saving: Cancel.
            Row(
              spacing: 12,
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving
                        ? null
                        : () => Navigator.maybePop(context),
                    child: Text(l10n.cancel),
                  ),
                ),
                Expanded(
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Text(l10n.save),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The short names of the months, January first.
List<String> _monthNames(String locale) => [
  for (var m = 1; m <= 12; m++)
    DateFormat.MMM(locale).format(DateTime(2000, m)),
];

/// A card of a choice for the months of a year: its [title] and [text],
/// then the choice for the whole year or by month.
class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.title,
    required this.text,
    required this.children,
  });

  final String title;
  final String text;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              text,
              style: textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// A yes or no for each month of a year ([values], January first): [yes]
/// or [no] for the whole year, or by month: then a chip for each month,
/// selected for yes (after [monthsText]).
class _MonthsChoice extends StatefulWidget {
  const _MonthsChoice({
    required this.title,
    required this.text,
    required this.values,
    required this.yes,
    required this.no,
    required this.monthsText,
    required this.onChanged,
  });

  final String title;
  final String text;
  final List<bool> values;
  final String yes;
  final String no;
  final String monthsText;
  final ValueChanged<List<bool>> onChanged;

  @override
  State<_MonthsChoice> createState() => _MonthsChoiceState();
}

class _MonthsChoiceState extends State<_MonthsChoice> {
  /// By month: also once every month is the same again.
  late bool _byMonth = widget.values.toSet().length > 1;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final values = widget.values;
    // null: by month.
    final bool? all = _byMonth ? null : values.first;
    final names = _monthNames(context.localeName);
    return _ChoiceCard(
      title: widget.title,
      text: widget.text,
      children: [
        SegmentedButton<bool?>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(value: false, label: Text(widget.no)),
            ButtonSegment(value: true, label: Text(widget.yes)),
            ButtonSegment(value: null, label: Text(l10n.byMonth)),
          ],
          selected: {all},
          onSelectionChanged: (selected) {
            final value = selected.first;
            setState(() => _byMonth = value == null);
            if (value != null) widget.onChanged(List.filled(12, value));
          },
        ),
        if (_byMonth) ...[
          const SizedBox(height: 12),
          Text(widget.monthsText),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var i = 0; i < 12; i++)
                FilterChip(
                  label: Text(names[i]),
                  selected: values[i],
                  onSelected: (selected) => widget.onChanged([
                    for (var j = 0; j < 12; j++) j == i ? selected : values[j],
                  ]),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// The number of children counted for the családi kedvezmény in each month
/// ([values], January first): 0-4 for the whole year, or by month.
class _ChildrenChoice extends StatefulWidget {
  const _ChildrenChoice({required this.values, required this.onChanged});

  final List<int> values;
  final ValueChanged<List<int>> onChanged;

  @override
  State<_ChildrenChoice> createState() => _ChildrenChoiceState();
}

class _ChildrenChoiceState extends State<_ChildrenChoice> {
  late bool _byMonth = widget.values.toSet().length > 1;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final values = widget.values;
    final names = _monthNames(context.localeName);
    return _ChoiceCard(
      title: l10n.children,
      text: l10n.childrenText,
      children: [
        // The number for the whole year (none chosen by month), and by
        // month beside it (below on a narrow screen).
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SegmentedButton<int>(
              showSelectedIcon: false,
              emptySelectionAllowed: true,
              segments: [
                for (var n = 0; n <= TaxMonth.maxChildren; n++)
                  ButtonSegment(value: n, label: Text('$n')),
              ],
              selected: {if (!_byMonth) values.first},
              onSelectionChanged: (selected) {
                if (selected.isEmpty) return;
                setState(() => _byMonth = false);
                widget.onChanged(List.filled(12, selected.first));
              },
            ),
            FilterChip(
              label: Text(l10n.byMonth),
              selected: _byMonth,
              onSelected: (byMonth) {
                setState(() => _byMonth = byMonth);
                // Back to the whole year: the first month's.
                if (!byMonth) widget.onChanged(List.filled(12, values.first));
              },
            ),
          ],
        ),
        if (_byMonth) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < 12; i++)
                SizedBox(
                  width: 92,
                  child: DropdownButtonFormField<int>(
                    initialValue: values[i],
                    decoration: InputDecoration(
                      labelText: names[i],
                      isDense: true,
                    ),
                    items: [
                      for (var n = 0; n <= TaxMonth.maxChildren; n++)
                        DropdownMenuItem(value: n, child: Text('$n')),
                    ],
                    onChanged: (value) => widget.onChanged([
                      for (var j = 0; j < 12; j++) j == i ? value! : values[j],
                    ]),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
