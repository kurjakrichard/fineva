import 'dart:math' show pow;

import '../data/data_export.dart';
import '../l10n/l10n.dart';
import '../providers/providers.dart';
import '../utils/utils.dart';
import 'profile_header.dart';
import 'report.dart';

/// [entries] (those chosen on the statistics' export, in this order) as a
/// [Report] to send: a line each, a cost with a minus sign, and the sum of
/// each currency; [period]: the name of theirs.
Report entriesReport(
  List<Entry> entries,
  FinanceState state,
  AppLocalizations l10n, {
  String? period,
  DateTime? madeOn,
}) {
  final made = madeOn ?? DateTime.now();
  final profile = state.profile!;
  Currency? currencyOf(Entry entry) => state.account(entry.accountId)?.currency;
  final sums = <Currency, int>{};
  for (final entry in entries) {
    final currency = currencyOf(entry);
    if (currency == null) continue;
    sums[currency] = (sums[currency] ?? 0) + entry.signedAmount;
  }
  final decimals = sums.keys.any((c) => c.decimals > 0);
  num amount(int amount, Currency currency) =>
      decimals ? amount / pow(10, currency.decimals) : amount;
  return Report(
    // Not the name of the record the taxes require: these are only some.
    title: l10n.entries,
    header: [
      ?period,
      ...profileHeader(profile, l10n, madeOn: made),
    ],
    tables: [
      ReportTable(
        columns: [
          ReportColumn(l10n.date, ReportType.date, width: 1.4),
          ReportColumn(l10n.filterType, ReportType.text, width: 1.6),
          ReportColumn(l10n.accountName(profile), ReportType.text, width: 2),
          ReportColumn(l10n.category, ReportType.text, width: 2.4),
          ReportColumn(
            l10n.amount,
            decimals ? ReportType.decimal : ReportType.integer,
            width: 1.8,
          ),
          ReportColumn(l10n.currency, ReportType.text, width: 1.1),
          ReportColumn(l10n.note, ReportType.text, width: 4),
        ],
        rows: [
          for (final entry in entries)
            if (state.account(entry.accountId) case final account?)
              ReportRow([
                entry.date,
                entry.opening
                    ? l10n.openingEntry
                    : entry.isTransfer
                    ? l10n.transfer
                    : l10n.entryTypeName(entry.type),
                account.name,
                switch (state.category(entry.categoryId)) {
                  final category? => l10n.categoryName(category),
                  null => null,
                },
                amount(entry.signedAmount, account.currency),
                account.currency.code,
                entry.note.isEmpty ? null : entry.note,
              ]),
          for (final MapEntry(key: currency, value: sum) in sums.entries)
            ReportRow([
              null,
              l10n.total,
              null,
              null,
              amount(sum, currency),
              currency.code,
              null,
            ], kind: ReportRowKind.total),
        ],
      ),
    ],
    locale: l10n.localeName,
    fileName: l10n.entriesFileName(isoDate(made)),
  );
}
