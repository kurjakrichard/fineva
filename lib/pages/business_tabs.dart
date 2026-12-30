import 'dart:math' show max;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../data/data_export.dart';
import '../export/export.dart';
import '../l10n/l10n.dart';
import '../providers/providers.dart';
import '../utils/utils.dart';
import '../widgets/widgets.dart';
import 'entries_page.dart';

// The tabs of the sole proprietors' pages: the business page, and an
// invoices only user's (Profile.invoicesOnly) invoices and flat-rate tax.

/// The invoices of the year, outgoing or incoming (chosen above them
/// unless [onDirectionChanged] is null); a flat-rate or KATA user's (only
/// the incoming ones) with their totals ([InvoiceTotals]; an itemized user
/// has them on their record, [RecordTotalsCard]).
class InvoicesTab extends StatelessWidget {
  const InvoicesTab({
    super.key,
    required this.invoices,
    required this.profile,
    required this.year,
    this.direction = InvoiceDirection.outgoing,
    this.onDirectionChanged,
  });

  final List<Invoice> invoices;
  final Profile profile;
  final int year;
  final InvoiceDirection direction;
  final ValueChanged<InvoiceDirection>? onDirectionChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final shown = _invoicesOf(invoices, direction, year);
    // Numbered in the order of fulfillment, as in the income record.
    final numbers = {
      for (final (i, invoice) in shown.reversed.indexed) invoice: i + 1,
    };
    final onDirectionChanged = this.onDirectionChanged;

    return BusinessList(
      children: [
        if (onDirectionChanged != null) ...[
          Center(
            child: SegmentedButton<InvoiceDirection>(
              segments: [
                for (final d in InvoiceDirection.values)
                  ButtonSegment(
                    value: d,
                    label: Text(l10n.invoiceDirectionName(d)),
                  ),
              ],
              selected: {direction},
              onSelectionChanged: (value) => onDirectionChanged(value.first),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (profile.recordsRevenueOnly) ...[
          BusinessCard(
            title: direction == InvoiceDirection.outgoing
                ? l10n.outgoingInvoicesYear(year)
                : l10n.incomingInvoicesYear(year),
            children: [
              InvoiceTotals(
                invoices: invoices,
                year: year,
                direction: direction,
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(l10n.noInvoices, textAlign: TextAlign.center),
          )
        else
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final invoice in shown)
                  InvoiceTile(invoice: invoice, number: numbers[invoice]!),
              ],
            ),
          ),
      ],
    );
  }
}

/// The invoices of [direction] fulfilled in [year], as given (the newest
/// first).
List<Invoice> _invoicesOf(
  List<Invoice> invoices,
  InvoiceDirection direction,
  int year,
) => [
  for (final invoice in invoices)
    if (invoice.direction == direction && invoice.fulfillmentDate.year == year)
      invoice,
];

/// The invoices of [direction] of [year] in total, in forints: gross and
/// still open.
class InvoiceTotals extends StatelessWidget {
  const InvoiceTotals({
    super.key,
    required this.invoices,
    required this.year,
    required this.direction,
  });

  final List<Invoice> invoices;
  final int year;
  final InvoiceDirection direction;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final shown = _invoicesOf(invoices, direction, year);
    final gross = shown.fold(0, (sum, i) => sum + i.huf(i.gross));
    final open = shown.fold(0, (sum, i) => sum + i.huf(i.openAmount));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AmountRow(l10n.grossTotal, gross),
        AmountRow(l10n.openTotal, open),
      ],
    );
  }
}

/// A warning in red above a tax calculation if there are revenues without an
/// invoice from [start] to before [end] ([RecordEntries.isUnlinked]): they
/// aren't in it. Its button opens them in the record.
class UnlinkedWarning extends ConsumerWidget {
  const UnlinkedWarning({super.key, required this.start, required this.end});

  final DateTime start;
  final DateTime end;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final state = ref.watch(financeProvider);
    final entries = state.unlinkedIn(start, end);
    if (entries.isEmpty) return const SizedBox.shrink();
    final sum = entries.fold(0, (s, e) => s + (state.entryInMain(e) ?? 0));
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        margin: EdgeInsets.zero,
        color: scheme.errorContainer,
        child: ListTile(
          leading: Icon(Icons.warning_amber, color: scheme.onErrorContainer),
          title: Text(
            l10n.unlinkedWarning(
              entries.length,
              Currency.huf.format(sum, context.localeName),
            ),
            style: TextStyle(color: scheme.onErrorContainer),
          ),
          trailing: Icon(Icons.chevron_right, color: scheme.onErrorContainer),
          onTap: () {
            if (state.profile?.recordsRevenueOnly ?? false) {
              ref.read(businessYearProvider.notifier).set(start.year);
              context.go(Routes.revenueRecord.path);
              return;
            }
            context.go(
              EntriesPage.location(
                DatePeriod.range(
                  start,
                  DateTime(end.year, end.month, end.day - 1),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// An itemized sole proprietor's invoices in total on their record (the entries
/// page, named by [L10nNames.entriesName]), of the business page's year,
/// chosen in its corner too: the revenue, for itemized taxation the costs
/// too.
class RecordTotalsCard extends ConsumerWidget {
  const RecordTotalsCard({super.key, required this.state});

  final FinanceState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final year = ref.watch(businessYearProvider);
    final titleStyle = Theme.of(context).textTheme.titleSmall;
    InvoiceTotals totals(InvoiceDirection direction) => InvoiceTotals(
      invoices: state.invoices,
      year: year,
      direction: direction,
    );
    return BusinessCard(
      title: l10n.invoices,
      trailing: const YearBar(),
      children: [
        Text(l10n.revenue, style: titleStyle),
        totals(InvoiceDirection.outgoing),
        const SizedBox(height: 12),
        Text(l10n.costs, style: titleStyle),
        totals(InvoiceDirection.incoming),
      ],
    );
  }
}

/// The flat-rate tax of [year] (an invoices only user's page, the other
/// flat-rate users' business tab): a quarter ([FlatRateQuarterView]) or the
/// year's summary ([FlatRateSummaryView]), chosen at the top, beside it a
/// button to send or save what is shown (PDF, XLSX). The current quarter
/// first, the summary for another year, or [quarter].
class FlatRateTaxView extends StatefulWidget {
  const FlatRateTaxView({
    super.key,
    required this.profile,
    required this.invoices,
    required this.year,
    required this.months,
    this.quarter,
  });

  final Profile profile;
  final List<Invoice> invoices;
  final int year;

  /// The year's twelve months: occupation, allowances (shown above,
  /// changed on [TaxYearPage]).
  final List<TaxMonth> months;

  /// 1-4: the quarter shown first.
  final int? quarter;

  @override
  State<FlatRateTaxView> createState() => _FlatRateTaxViewState();
}

class _FlatRateTaxViewState extends State<FlatRateTaxView> {
  /// 1-4 a quarter, 0 the summary.
  late int _view = widget.quarter ?? _first(widget.year);

  /// The current quarter of this year, the summary of another.
  static int _first(int year) {
    final today = currentDay();
    return year == today.year ? (today.month - 1) ~/ 3 + 1 : 0;
  }

  @override
  void didUpdateWidget(FlatRateTaxView old) {
    super.didUpdateWidget(old);
    // Another year: its first.
    if (old.year != widget.year) _view = _first(widget.year);
  }

  void _show(int view) => setState(() => _view = view);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final profile = widget.profile;
    final tax = FlatRateTax(
      widget.invoices,
      profile,
      widget.year,
      months: widget.months,
    );
    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  // Changed from the summary too.
                  key: ValueKey(_view),
                  initialValue: _view,
                  decoration: InputDecoration(labelText: l10n.period),
                  items: [
                    for (var q = 1; q <= 4; q++)
                      DropdownMenuItem(
                        value: q,
                        child: Text(l10n.quarterName(q)),
                      ),
                    DropdownMenuItem(
                      value: 0,
                      child: Text(l10n.flatRateSummary),
                    ),
                  ],
                  onChanged: (view) => _show(view!),
                ),
              ),
              const SizedBox(width: 4),
              // What is shown.
              SendReportButton(
                report: (l10n) => _view == 0
                    ? flatRateSummaryReport(tax, profile, l10n)
                    : flatRateQuarterReport(tax, _view, profile, l10n),
              ),
            ],
          ),
        ),
        // The taxes are counted from the year's start.
        UnlinkedWarning(
          start: DateTime(widget.year),
          end: DateTime(widget.year, _view == 0 ? 13 : _view * 3 + 1),
        ),
        TaxYearCard(tax: tax),
        const SizedBox(height: 12),
      ],
    );
    return _view == 0
        ? FlatRateSummaryView(tax: tax, header: header, onQuarter: _show)
        : FlatRateQuarterView(tax: tax, quarter: _view, header: header);
  }
}

/// The year's details of the flat-rate tax ([FlatRateTaxView]): the
/// occupation and the allowances of its months ([FlatRateTax.months]) in a
/// line each; the button opens [TaxYearPage] to change them.
class TaxYearCard extends StatelessWidget {
  const TaxYearCard({super.key, required this.tax});

  final FlatRateTax tax;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final months = tax.months;
    final main = months.where((m) => m.mainOccupation).length;
    final children = months.map((m) => m.children).reduce(max);
    final allowances = [
      if (children > 0) l10n.childrenCount(children),
      if (months.any((m) => m.under25)) l10n.allowanceUnder25,
      if (months.any((m) => m.mother)) l10n.allowanceMother,
      if (months.any((m) => m.firstMarriage)) l10n.allowanceFirstMarriage,
      if (months.any((m) => m.severelyDisabled)) l10n.allowancePersonal,
      if (months.any((m) => m.reducedCapacity)) l10n.reducedCapacity,
    ];
    return BusinessCard(
      title: l10n.yearData,
      trailing: IconButton(
        icon: const Icon(Icons.edit_outlined),
        tooltip: l10n.edit,
        onPressed: () =>
            context.pushNamed(Routes.taxYear.name, extra: tax.taxYear.year),
      ),
      children: [
        Text(switch (main) {
          12 => l10n.occupationAllYear('true'),
          0 => l10n.occupationAllYear('false'),
          _ => l10n.occupationMonths(main),
        }),
        Text(allowances.isEmpty ? l10n.noAllowances : allowances.join(', ')),
      ],
    );
  }
}

/// One quarter of flat-rate taxation ([FlatRateTaxView]): [header] (the choice of the quarter), its taxes and deadline,
/// what to transfer, and the year up to its end (the revenue against the
/// limit, the taxes).
class FlatRateQuarterView extends StatelessWidget {
  const FlatRateQuarterView({
    super.key,
    required this.tax,
    required this.quarter,
    this.header,
  });

  final FlatRateTax tax;

  /// 1-4.
  final int quarter;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final upTo = tax.quarters.sublist(0, quarter);
    final payments = [
      for (final payment in tax.payments(quarter))
        if (payment.amount > 0) payment,
    ];
    return BusinessList(
      children: [
        ?header,
        ResponsiveRow(
          children: [
            _QuarterCard(tax: tax, quarter: tax.quarters[quarter - 1]),
            BusinessCard(
              title: l10n.toTransfer,
              children: [
                for (final payment in payments) TaxPaymentRow(payment: payment),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        _FlatRateYearCard(
          tax: tax,
          revenueLabel: l10n.cumulativeRevenue,
          revenue: upTo.fold(0, (sum, q) => sum + q.revenue),
          after: [
            AmountRow(
              l10n.taxesSoFar,
              upTo.fold(0, (sum, q) => sum + q.total),
              strong: true,
            ),
          ],
        ),
      ],
    );
  }
}

/// The year of flat-rate taxation summed up: [header] (the choice), the
/// revenue against the limit, the year's taxes by kind, and each quarter's
/// total with its deadline ([onQuarter] opens one).
class FlatRateSummaryView extends StatelessWidget {
  const FlatRateSummaryView({
    super.key,
    required this.tax,
    required this.onQuarter,
    this.header,
  });

  final FlatRateTax tax;
  final ValueChanged<int> onQuarter;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = context.localeName;
    final quarters = tax.quarters;
    int sum(int Function(FlatRateQuarter q) of) =>
        quarters.fold(0, (total, q) => total + of(q));
    final chamberFee = sum((q) => q.chamberFee);
    final familyCredit = sum((q) => q.familyCredit);
    final szochoCredit = sum((q) => q.szochoCredit);
    return BusinessList(
      children: [
        ?header,
        _FlatRateYearCard(
          tax: tax,
          revenueLabel: l10n.flatRateRevenue,
          revenue: tax.revenue,
          // Revenue - costs = income - tax-free part = tax base.
          before: [
            AmountRow(l10n.revenue, tax.revenue),
            AmountRow(
              l10n.flatRateCost,
              sum((q) => q.cost),
              hint: l10n.costRatioHint(tax.costRatio),
            ),
            AmountRow(l10n.flatRateIncome, sum((q) => q.income)),
            AmountRow(
              l10n.taxFreePart,
              sum((q) => q.taxFreeIncome),
              hint: l10n.taxFreePartHint(
                Currency.huf.format(tax.taxYear.taxFreeIncome, locale),
              ),
            ),
            AmountRow(l10n.taxBase, sum((q) => q.taxableIncome), strong: true),
            // The allowances, if any: the SZJA base is the tax base less them.
            if (quarters.any((q) => q.allowances.isNotEmpty)) ...[
              for (final kind in TaxAllowance.values)
                if (quarters.any((q) => q.allowances.containsKey(kind)))
                  AmountRow(
                    l10n.allowanceName(kind),
                    -sum((q) => q.allowances[kind] ?? 0),
                  ),
              AmountRow(l10n.szjaBase, sum((q) => q.szjaBase), strong: true),
            ],
          ],
        ),
        const SizedBox(height: 12),
        ResponsiveRow(
          children: [
            BusinessCard(
              title: l10n.taxesOfYear,
              children: [
                AmountRow(l10n.szja, sum((q) => q.szja)),
                AmountRow(l10n.tbContribution, sum((q) => q.tb)),
                if (familyCredit > 0)
                  AmountRow(l10n.familyCredit, -familyCredit),
                AmountRow(l10n.szocho, sum((q) => q.szocho)),
                if (szochoCredit > 0)
                  AmountRow(l10n.szochoCredit, -szochoCredit),
                AmountRow(l10n.localTax, sum((q) => q.localTax)),
                if (chamberFee > 0) AmountRow(l10n.chamberFee, chamberFee),
                AmountRow(l10n.total, tax.total, strong: true),
              ],
            ),
            BusinessCard(
              title: l10n.quarters,
              children: [
                for (final quarter in quarters)
                  InkWell(
                    onTap: () => onQuarter(quarter.quarter),
                    child: AmountRow(
                      l10n.quarterName(quarter.quarter),
                      quarter.total,
                      hint: l10n.deadline(
                        DateFormat.yMMMd(locale).format(quarter.deadline),
                      ),
                    ),
                  ),
                AmountRow(l10n.total, tax.total, strong: true),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

/// The year's card: [revenue] (labelled [revenueLabel]) against the limit,
/// a warning above it, a note of the tax-free revenue, the rows [before]
/// and [after] (the calculation), a note for a year whose amounts aren't
/// known yet.
class _FlatRateYearCard extends StatelessWidget {
  const _FlatRateYearCard({
    required this.tax,
    required this.revenueLabel,
    required this.revenue,
    this.before = const [],
    this.after = const [],
  });

  final FlatRateTax tax;
  final String revenueLabel;
  final int revenue;
  final List<Widget> before;
  final List<Widget> after;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = context.localeName;
    final scheme = Theme.of(context).colorScheme;
    final taxYear = tax.taxYear;
    return BusinessCard(
      title: l10n.flatRateYear(taxYear.year),
      children: [
        LimitBar(label: revenueLabel, used: revenue, limit: tax.revenueLimit),
        if (revenue > tax.revenueLimit) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.warning_amber, color: scheme.error, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.flatRateOverLimit,
                  style: TextStyle(color: scheme.error),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 4),
        // Not a result: the revenue up to which there is no tax.
        Text(
          l10n.taxFreeRevenueNote(
            Currency.huf.format(tax.taxFreeRevenue, locale),
          ),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        for (final note in [
          ?flatRateMinimumNote(tax, l10n),
          ?flatRateLocalTaxNote(tax, l10n),
          ?flatRatePartYearNote(tax, l10n),
        ]) ...[
          const SizedBox(height: 4),
          Text(note, style: Theme.of(context).textTheme.bodySmall),
        ],
        const SizedBox(height: 8),
        ...before,
        ...after,
        if (taxYearNote(taxYear, l10n) case final note?) ...[
          const SizedBox(height: 8),
          Text(note, style: Theme.of(context).textTheme.bodySmall),
        ],
      ],
    );
  }
}

/// A quarter's taxes and deadline; its costs at [costRatio] percent.
class _QuarterCard extends StatelessWidget {
  const _QuarterCard({required this.tax, required this.quarter});

  final FlatRateTax tax;
  final FlatRateQuarter quarter;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = context.localeName;
    final textTheme = Theme.of(context).textTheme;
    final huf = Currency.huf;
    // The base; if the income doesn't reach the minimum, the minimum (three
    // months of [monthly], or less in the year the business started).
    String baseHint(int base, int monthly, {required bool atMinimum}) =>
        !atMinimum
        ? l10n.baseHint(huf.format(base, locale))
        : base == 3 * monthly
        ? l10n.minimumBaseHint(
            huf.format(base, locale),
            huf.format(monthly, locale),
          )
        : l10n.minimumBaseHintPlain(huf.format(base, locale));
    return BusinessCard(
      title: l10n.quarterName(quarter.quarter),
      trailing: Text(
        l10n.deadline(DateFormat.yMMMd(locale).format(quarter.deadline)),
        style: textTheme.bodySmall,
      ),
      children: [
        AmountRow(l10n.revenue, quarter.revenue),
        // How the income, the tax base comes out.
        AmountRow(
          l10n.flatRateCost,
          quarter.cost,
          hint: l10n.costRatioHint(tax.costRatio),
        ),
        AmountRow(l10n.flatRateIncome, quarter.income),
        // What is left of the year's tax-free part.
        AmountRow(l10n.taxFreePart, quarter.taxFreeIncome),
        AmountRow(l10n.taxBase, quarter.taxableIncome, strong: true),
        // The allowances, if any: the SZJA base is the tax base less them.
        if (quarter.allowances.isNotEmpty) ...[
          for (final MapEntry(key: kind, value: amount)
              in quarter.allowances.entries)
            AmountRow(l10n.allowanceName(kind), -amount),
          AmountRow(l10n.szjaBase, quarter.szjaBase, strong: true),
        ],
        const Divider(),
        AmountRow(l10n.szja, quarter.szja),
        AmountRow(
          l10n.tbContribution,
          quarter.tb,
          hint: baseHint(
            quarter.contributionBase,
            tax.monthlyContributionMinimum,
            atMinimum: quarter.contributionAtMinimum,
          ),
        ),
        if (quarter.familyCredit > 0)
          AmountRow(l10n.familyCredit, -quarter.familyCredit),
        AmountRow(
          l10n.szocho,
          quarter.szocho,
          hint: baseHint(
            quarter.szochoBase,
            tax.monthlySzochoMinimum,
            atMinimum: quarter.szochoAtMinimum,
          ),
        ),
        if (quarter.szochoCredit > 0)
          AmountRow(l10n.szochoCredit, -quarter.szochoCredit),
        // The local tax only when due: its payments and their deadlines.
        if (quarter.localTaxParts.isNotEmpty)
          AmountRow(
            l10n.localTax,
            quarter.localTax,
            hint: localTaxPartsText(quarter.localTaxParts, l10n),
          ),
        if (quarter.chamberFee > 0)
          AmountRow(l10n.chamberFee, quarter.chamberFee),
        AmountRow(l10n.total, quarter.total, strong: true),
      ],
    );
  }
}

/// The VAT of a return period: payable, deductible, balance.
class VatTab extends StatefulWidget {
  const VatTab({
    super.key,
    required this.invoices,
    required this.profile,
    required this.year,
  });

  final List<Invoice> invoices;
  final Profile profile;
  final int year;

  @override
  State<VatTab> createState() => _VatTabState();
}

class _VatTabState extends State<VatTab> {
  int? _index;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = context.localeName;
    final textTheme = Theme.of(context).textTheme;
    final profile = widget.profile;
    // An exempt sole proprietor with EU reporting files quarterly.
    final vatPeriod = profile.vatStatus == VatStatus.registered
        ? profile.vatPeriod
        : VatPeriod.quarterly;
    final periods = VatReturnPeriod.ofYear(widget.year, vatPeriod);
    final now = DateTime.now();
    final index =
        (_index ??
                periods
                    .indexWhere((p) => p.contains(now))
                    .clamp(0, periods.length - 1))
            .clamp(0, periods.length - 1);
    final summaries = [
      for (final period in periods)
        VatSummary(widget.invoices, profile, period),
    ];
    final summary = summaries[index];
    // A negative balance of the periods before is carried forward.
    final carriedIn = vatCarriedIn(summaries)[index];
    final balance = summary.balance + carriedIn;

    String periodName(VatReturnPeriod period) => switch (vatPeriod) {
      VatPeriod.monthly => DateFormat.MMM(locale).format(period.start),
      VatPeriod.quarterly => l10n.quarterName(period.start.month ~/ 3 + 1),
      VatPeriod.yearly => '${period.start.year}',
    };

    return BusinessList(
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final (i, period) in periods.indexed)
              ChoiceChip(
                label: Text(periodName(period)),
                selected: i == index,
                onSelected: (_) => setState(() => _index = i),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          l10n.vatDateRuleText(Invoice.vatDateDays),
          textAlign: TextAlign.center,
          style: textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        UnlinkedWarning(start: periods[index].start, end: periods[index].end),
        BusinessCard(
          title: l10n.vatPayable,
          trailing: Text(
            l10n.deadline(
              DateFormat.yMMMd(locale).format(periods[index].deadline),
            ),
            style: textTheme.bodySmall,
          ),
          children: [
            for (final rate in [27, 18, 5, 0])
              if (summary.payable[rate] case final line?)
                AmountRow(
                  '$rate%',
                  line.vat,
                  hint: l10n.baseHint(Currency.huf.format(line.base, locale)),
                ),
            if (summary.reverseCharge.base != 0)
              AmountRow(
                l10n.reverseCharge,
                summary.reverseCharge.vat,
                hint: l10n.baseHint(
                  Currency.huf.format(summary.reverseCharge.base, locale),
                ),
              ),
            AmountRow(l10n.vatTotalRounded, summary.totalPayable, strong: true),
          ],
        ),
        const SizedBox(height: 12),
        if (summary.registered) ...[
          BusinessCard(
            title: l10n.vatDeductible,
            children: [
              for (final rate in [27, 18, 5, 0])
                if (summary.deductible[rate] case final line?)
                  AmountRow(
                    '$rate%',
                    line.vat,
                    hint: l10n.baseHint(Currency.huf.format(line.base, locale)),
                  ),
              if (summary.reverseCharge.base != 0)
                AmountRow(l10n.reverseCharge, summary.reverseChargeDeductible),
              AmountRow(
                l10n.vatTotalRounded,
                summary.totalDeductible,
                strong: true,
              ),
              if (summary.notDeductible != 0)
                AmountRow(l10n.vatNotDeductible, summary.notDeductible),
            ],
          ),
          const SizedBox(height: 12),
        ] else ...[
          Text(l10n.vatExemptReverseChargeText, style: textTheme.bodySmall),
          const SizedBox(height: 12),
        ],
        BusinessCard(
          title: balance >= 0 ? l10n.vatToPay : l10n.vatToReclaim,
          trailing: Text(
            Currency.huf.format(balance.abs(), locale),
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          children: [
            if (carriedIn != 0) ...[
              AmountRow(l10n.vatPeriodBalance, summary.balance),
              AmountRow(l10n.vatCarriedIn, carriedIn),
            ],
            if (summary.exemptSales.isNotEmpty) ...[
              Text(l10n.salesWithoutVat, style: textTheme.titleSmall),
              for (final location in PartnerLocation.values)
                if (summary.exemptSales[location] case final amount?)
                  AmountRow(l10n.partnerLocationName(location), amount),
            ],
          ],
        ),
      ],
    );
  }
}

/// An app bar's title, smaller on a narrow phone beside the year.
class PageTitle extends StatelessWidget {
  const PageTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: AlignmentDirectional.centerStart,
    child: Text(text),
  );
}

/// [builder] with the sole proprietor once the data is loaded
/// ([FinanceContent]); a note for anyone else, or to complete the profile.
class SoleProprietorContent extends StatelessWidget {
  const SoleProprietorContent({
    super.key,
    required this.state,
    required this.builder,
  });

  final FinanceState state;
  final Widget Function(Profile profile) builder;

  @override
  Widget build(BuildContext context) => FinanceContent(
    state: state,
    // The invoices and the taxes need no account.
    needsAccount: false,
    builder: (context) {
      final l10n = context.l10n;
      final profile = state.profile;
      if (profile == null || !profile.isSoleProprietor) {
        return _Note(text: l10n.businessOnlyText);
      }
      if (!profile.isComplete) {
        return _Note(
          text: l10n.businessIncompleteText,
          action: FilledButton(
            onPressed: () => context.pushNamed(Routes.profile.name),
            child: Text(l10n.profile),
          ),
        );
      }
      return builder(profile);
    },
  );
}

class _Note extends StatelessWidget {
  const _Note({required this.text, this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text, textAlign: TextAlign.center),
          if (action case final action?) ...[
            const SizedBox(height: 16),
            action,
          ],
        ],
      ),
    ),
  );
}
