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
import 'business_tabs.dart';
import 'invoice_page.dart';

/// The revenue record (bevételi nyilvántartás) of the year, the same for
/// every flat-rate and KATA sole proprietor (`Profile.recordsRevenueOnly`),
/// VAT registered or exempt: the revenues received ([RevenueRecord]), a row
/// for each payment of an outgoing invoice, in the order received; on a wide
/// screen a table ([revenueColumns]), on a phone cards by month. The open
/// invoices are above them, the total below.
///
/// A revenue is recorded and edited on one form ([InvoicePage]): with the day
/// it was received it is a row here, without it an open one. An income
/// recorded on an account without an invoice (`RecordEntries.isUnlinked`) is a
/// red row without number: tapping it gives it its invoice ([_complete]).
class RevenueRecordPage extends ConsumerStatefulWidget {
  const RevenueRecordPage({super.key});

  @override
  ConsumerState<RevenueRecordPage> createState() => _RevenueRecordPageState();
}

class _RevenueRecordPageState extends ConsumerState<RevenueRecordPage> {
  final _search = TextEditingController();
  bool _searching = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _closeSearch() => setState(() {
    _searching = false;
    _search.clear();
  });

  static List<Entry> _unlinked(FinanceState state, int year) =>
      state.unlinkedIn(DateTime(year), DateTime(year + 1));

  static int _sum(FinanceState state, List<Entry> entries) =>
      entries.fold(0, (sum, e) => sum + (state.entryInMain(e) ?? 0));

  Report? _report(AppLocalizations l10n) {
    final state = ref.read(financeProvider);
    final profile = state.profile;
    if (profile == null) return null;
    final year = ref.read(businessYearProvider);
    final unlinked = _unlinked(state, year);
    return revenueRecordReport(
      RevenueRecord(state.invoices, year),
      profile,
      l10n,
      unlinked: unlinked.length,
      unlinkedSum: _sum(state, unlinked),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = ref.watch(financeProvider);
    final year = ref.watch(businessYearProvider);
    final compact = ScreenSize.of(context).isCompact;
    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? EntrySearchField(
                controller: _search,
                onChanged: (_) => setState(() {}),
              )
            : PageTitle(l10n.revenueRecord),
        actions: _searching
            ? [
                IconButton(
                  tooltip: l10n.clearSearch,
                  onPressed: _closeSearch,
                  icon: const Icon(Icons.close),
                ),
              ]
            : [
                IconButton(
                  tooltip: l10n.search,
                  onPressed: () => setState(() => _searching = true),
                  icon: const Icon(Icons.search),
                ),
                SendReportButton(report: _report),
                // On a phone in the first card: no room beside the title.
                if (!compact) const YearBar(),
              ],
      ),
      drawer: mainDrawer(context, MainDestination.revenueRecord),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.pushNamed(
          Routes.invoice.name,
          extra: PaidInvoice(currentDay()),
        ),
        icon: const Icon(Icons.add),
        label: Text(l10n.addRevenue),
      ),
      body: SoleProprietorContent(
        state: state,
        builder: (profile) => _content(context, state, profile, year),
      ),
    );
  }

  /// Whether every word searched for is in [texts].
  bool _found(List<String?> texts) {
    final text = foldForSearch(texts.nonNulls.join(' '));
    return foldForSearch(_search.text)
        .split(RegExp(r'\s+'))
        .every((word) => text.contains(word));
  }

  bool _foundInvoice(Invoice invoice, [InvoicePayment? payment]) => _found([
    invoice.number,
    invoice.partnerName,
    invoice.partnerTaxNumber,
    invoice.description,
    payment?.note,
    '${payment?.amount ?? invoice.gross}',
  ]);

  Widget _content(
    BuildContext context,
    FinanceState state,
    Profile profile,
    int year,
  ) {
    final l10n = context.l10n;
    final record = RevenueRecord(state.invoices, year);
    final open = [
      for (final invoice in state.invoices)
        if (invoice.direction == InvoiceDirection.outgoing &&
            invoice.openAmount != 0 &&
            _foundInvoice(invoice))
          invoice,
    ];
    final lines = [
      for (final line in record.lines)
        if (_foundInvoice(line.invoice, line.payment)) line,
    ];
    final unlinked = [
      for (final entry in _unlinked(state, year))
        if (_found([
          entry.note,
          state.account(entry.accountId)?.name,
          '${entry.amount}',
        ]))
          entry,
    ];
    final rows = <_Row>[
      for (final line in lines) _Row(line.date, line: line),
      for (final entry in unlinked.reversed) _Row(entry.date, entry: entry),
    ];
    // By day; on a day as they were (the numbers' order).
    final sorted = rows.indexed.toList()
      ..sort((a, b) {
        final byDay = a.$2.date.compareTo(b.$2.date);
        return byDay != 0 ? byDay : a.$1.compareTo(b.$1);
      });
    final shown = [for (final (_, row) in sorted) row];
    final total = RevenueRecord.sumOf(lines);
    final wide = !ScreenSize.of(context).isCompact;
    final flatRate = profile.taxRegime == TaxRegime.flatRate;
    final tax = FlatRateTax(state.invoices, profile, year);
    final textTheme = Theme.of(context).textTheme;

    void openRow(_Row row) => switch (row) {
      _Row(:final line?) => context.pushNamed<Invoice>(
        Routes.invoice.name,
        extra: line.invoice,
      ),
      _Row(:final entry?) => _complete(state, entry),
      _ => null,
    };

    return ListView(
      // Room for the + button.
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
      children: [
        MaxWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BusinessCard(
                title: wide ? l10n.incomeRecord(year) : l10n.revenue,
                trailing: wide ? null : const YearBar(),
                children: [
                  if (flatRate) ...[
                    LimitBar(
                      label: l10n.flatRateRevenue,
                      used: record.total,
                      limit: tax.revenueLimit,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.costRatioHint(tax.costRatio),
                      style: textTheme.bodySmall,
                    ),
                  ] else ...[
                    LimitBar(
                      label: l10n.kataRevenue,
                      used: record.total,
                      limit: TaxYear.kataRevenueLimit,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.kataTaxText(
                        Currency.huf.format(
                          TaxYear.kataMonthlyTax,
                          context.localeName,
                        ),
                      ),
                      style: textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
              if (open.isNotEmpty) ...[
                const SizedBox(height: 12),
                Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: Text(
                          l10n.openRevenues(open.length),
                          style: textTheme.titleMedium,
                        ),
                      ),
                      for (final invoice in open) InvoiceTile(invoice: invoice),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
            ],
          ),
        ),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              _search.text.isEmpty ? l10n.noRevenue : l10n.noMatchingEntries,
              textAlign: TextAlign.center,
            ),
          )
        else ...[
          if (wide)
            _RecordTable(
              state: state,
              rows: shown,
              total: total,
              onOpen: openRow,
            )
          else
            for (final month in {for (final row in shown) row.date.month})
              _MonthCard(
                state: state,
                month: DateTime(year, month),
                rows: [
                  for (final row in shown)
                    if (row.date.month == month) row,
                ],
                onOpen: openRow,
              ),
          const SizedBox(height: 12),
          MaxWidth(
            child: BusinessCard(
              title: _search.text.isEmpty
                  ? l10n.recordSummary
                  : l10n.recordSummaryFiltered,
              children: [
                AmountRow(l10n.receivedGross, total.net + total.vat),
                AmountRow(l10n.receivedVat, -total.vat),
                AmountRow(l10n.receivedNet, total.net, strong: true),
                if (unlinked.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      l10n.unlinkedWarning(
                        unlinked.length,
                        Currency.huf.format(
                          _sum(state, unlinked),
                          context.localeName,
                        ),
                      ),
                      style: textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                Text(l10n.revenueRecordText, style: textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ],
    );
  }

  /// Gives [entry], a revenue recorded without one, its invoice: an open one
  /// it fits, if there is any, or a new one on the form filled from it.
  Future<void> _complete(FinanceState state, Entry entry) async {
    final l10n = context.l10n;
    final account = state.account(entry.accountId);
    final fitting = [
      if (account != null)
        for (final invoice in state.invoices)
          if (withEntry(invoice, entry, account) != null) invoice,
    ];
    final choice = fitting.isEmpty
        ? NewInvoiceChoice.chosen
        : await showInvoiceChoice(
            context,
            invoices: fitting,
            title: l10n.chooseInvoice,
            text: l10n.linkInvoiceText,
            withNew: true,
          );
    if (choice == null || !mounted) return;
    if (choice is! Invoice) {
      await context.pushNamed(Routes.invoice.name, extra: entry);
      return;
    }
    final ok = await ref
        .read(financeProvider.notifier)
        .linkEntry(choice, entry);
    if (mounted) showMessage(context, ok ? l10n.entryLinked : l10n.saveError);
  }
}

/// A row of the record: a revenue received ([line]), or an income without an
/// invoice ([entry]).
class _Row {
  const _Row(this.date, {this.line, this.entry});

  final DateTime date;
  final RevenueLine? line;
  final Entry? entry;
}

/// The record as a table with the columns of the report ([revenueColumns]),
/// scrolled sideways if the window is too narrow for it.
class _RecordTable extends StatefulWidget {
  const _RecordTable({
    required this.state,
    required this.rows,
    required this.total,
    required this.onOpen,
  });

  final FinanceState state;
  final List<_Row> rows;
  final NetAndVat total;
  final ValueChanged<_Row> onOpen;

  @override
  State<_RecordTable> createState() => _RecordTableState();
}

class _RecordTableState extends State<_RecordTable> {
  final _scroll = ScrollController();

  /// The widest a text column gets; longer texts on two lines.
  static const double _textWidth = 180;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = context.localeName;
    final textTheme = Theme.of(context).textTheme;
    final error = Theme.of(context).colorScheme.error;
    final columns = revenueColumns(l10n);
    final total = widget.total;

    DataRow row(List<Object?> cells, {TextStyle? style, _Row? opens}) =>
        DataRow(
          onSelectChanged: opens == null ? null : (_) => widget.onOpen(opens),
          cells: [
            for (final (i, column) in columns.indexed)
              DataCell(
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _textWidth),
                  child: Text(
                    Report.text(cells[i], column.type, locale),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: style,
                  ),
                ),
              ),
          ],
        );

    /// What is known of an income without an invoice.
    List<Object?> unlinked(Entry entry) => [
      null,
      null,
      l10n.missingInvoice,
      null,
      null,
      entry.date,
      null,
      null,
      null,
      null,
      widget.state.entryInMain(entry),
      [
        ?widget.state.account(entry.accountId)?.name,
        if (entry.note.isNotEmpty) entry.note,
      ].join(' · '),
    ];

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Scrollbar(
        controller: _scroll,
        thumbVisibility: true,
        child: SingleChildScrollView(
          controller: _scroll,
          scrollDirection: Axis.horizontal,
          child: Padding(
            // Above the scroll bar.
            padding: const EdgeInsets.only(bottom: 12),
            child: DataTable(
              showCheckboxColumn: false,
              columnSpacing: 20,
              horizontalMargin: 16,
              headingRowHeight: 64,
              dataRowMinHeight: 44,
              dataRowMaxHeight: 72,
              columns: [
                for (final column in columns)
                  DataColumn(
                    numeric: column.isNumber,
                    label: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 110),
                      child: Text(
                        column.label,
                        softWrap: true,
                        maxLines: 3,
                        textAlign: column.isNumber ? TextAlign.end : null,
                        style: textTheme.labelMedium,
                      ),
                    ),
                  ),
              ],
              rows: [
                for (final item in widget.rows)
                  if (item.line case final line?)
                    row(revenueCells(line, l10n), opens: item)
                  else
                    row(
                      unlinked(item.entry!),
                      style: TextStyle(color: error),
                      opens: item,
                    ),
                row([
                  null,
                  null,
                  l10n.total,
                  null,
                  null,
                  null,
                  null,
                  total.net,
                  null,
                  total.vat,
                  total.net + total.vat,
                  null,
                ], style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The revenues of a [month] on a phone, with its total.
class _MonthCard extends StatelessWidget {
  const _MonthCard({
    required this.state,
    required this.month,
    required this.rows,
    required this.onOpen,
  });

  final FinanceState state;
  final DateTime month;
  final List<_Row> rows;
  final ValueChanged<_Row> onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = context.localeName;
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final day = DateFormat.MMMd(locale);
    final whole = DateFormat.yMMMd(locale);
    String huf(int amount) => Currency.huf.format(amount, locale);
    final total = RevenueRecord.sumOf([for (final row in rows) ?row.line]);

    Widget tile(_Row row) {
      final entry = row.entry;
      if (entry != null) {
        return RecordTile(
          onTap: () => onOpen(row),
          leading: CircleAvatar(
            backgroundColor: scheme.errorContainer,
            foregroundColor: scheme.onErrorContainer,
            child: const Icon(Icons.priority_high, size: 20),
          ),
          title: entry.note.isEmpty ? l10n.income : entry.note,
          amount: huf(state.entryInMain(entry) ?? 0),
          details: [
            day.format(entry.date),
            ?state.account(entry.accountId)?.name,
          ].join(' · '),
          footer: Text(
            l10n.missingInvoice,
            style: TextStyle(color: scheme.error, fontWeight: FontWeight.w600),
          ),
        );
      }
      final line = row.line!;
      final invoice = line.invoice;
      final partner = invoice.partnerName;
      final note = revenueNote(line, l10n);
      return RecordTile(
        onTap: () => onOpen(row),
        leading: CircleAvatar(
          backgroundColor: scheme.secondaryContainer,
          foregroundColor: scheme.onSecondaryContainer,
          child: Text('${line.number}', style: textTheme.labelMedium),
        ),
        title: partner.isEmpty ? invoice.number : partner,
        amount: huf(line.amount),
        details: [
          if (partner.isNotEmpty) invoice.number,
          day.format(line.date),
          l10n.paymentMethodName(line.payment.method),
        ].join(' · '),
        footer: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${l10n.vatAmount} (${vatRateText(invoice.vatCode)}): '
              '${huf(line.parts.vat)}',
            ),
            Text(
              '${l10n.grossAmount}: ${huf(line.parts.net + line.parts.vat)}',
            ),
            Text('${l10n.recordIssued}: ${whole.format(invoice.issueDate)}'),
            Text(
              '${l10n.fulfillmentDate}: '
              '${whole.format(invoice.fulfillmentDate)}',
            ),
            if (invoice.partnerTaxNumber.isNotEmpty)
              Text('${l10n.taxNumber}: ${invoice.partnerTaxNumber}'),
            if (note.isNotEmpty)
              Text(note, maxLines: 2, overflow: TextOverflow.ellipsis),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      toBeginningOfSentenceCase(
                        DateFormat.MMMM(locale).format(month),
                        locale,
                      ),
                      style: textTheme.titleSmall,
                    ),
                  ),
                  Text(huf(total.net), style: textTheme.titleSmall),
                ],
              ),
            ),
            for (final row in rows) tile(row),
          ],
        ),
      ),
    );
  }
}
