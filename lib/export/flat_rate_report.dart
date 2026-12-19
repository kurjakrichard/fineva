import 'package:intl/intl.dart';

import '../data/data_export.dart';
import '../l10n/l10n.dart';
import '../providers/providers.dart';
import '../utils/utils.dart';
import 'profile_header.dart';
import 'report.dart';

/// In main occupation: the monthly minimum bases of the contributions,
/// which are due also on a smaller income; null otherwise.
String? flatRateMinimumNote(FlatRateTax tax, AppLocalizations l10n) {
  if (!tax.anyMainOccupation) return null;
  final tb = tax.monthlyContributionMinimum;
  final locale = l10n.localeName;
  final huf = Currency.huf;
  final wage = tax.qualifiedActivity
      ? l10n.guaranteedMinimumWageName
      : l10n.minimumWageName;
  final szocho = tax.monthlySzochoMinimum;
  return szocho == tb
      ? l10n.minimumBaseNote(huf.format(tb, locale), wage)
      : l10n.minimumBasesNote(
          huf.format(tb, locale),
          wage,
          huf.format(szocho, locale),
        );
}

/// A note on a year's amounts: not known yet (the latest known year's are
/// used) or not final yet; null if they are.
String? taxYearNote(TaxYear taxYear, AppLocalizations l10n) => !taxYear.isKnown
    ? l10n.taxYearUnknown(taxYear.year, TaxYear.known.last.year)
    : taxYear.provisional
    ? l10n.taxYearProvisional(taxYear.year)
    : null;

/// A rate in basis points as a percent: "2%", "1,6%".
String percentText(int rate, String locale) =>
    '${NumberFormat.decimalPattern(locale).format(rate / 100)}%';

/// The local business tax of the year: how much and how; null if there was
/// no business in it.
String? flatRateLocalTaxNote(FlatRateTax tax, AppLocalizations l10n) {
  if (!tax.carriedOn) return null;
  final locale = l10n.localeName;
  final local = tax.localTaxOfYear;
  final amount = Currency.huf.format(local.tax, locale);
  final rate = percentText(tax.localTaxRate, locale);
  return local.banded
      ? l10n.localTaxYearBanded(
          tax.taxYear.year,
          amount,
          Currency.huf.format(local.base, locale),
          rate,
        )
      : l10n.localTaxYearGeneral(tax.taxYear.year, amount, rate);
}

/// The local tax payments of a quarter: what each is for and its deadline,
/// with its amount if there are more.
String localTaxPartsText(List<LocalTaxPart> parts, AppLocalizations l10n) {
  final locale = l10n.localeName;
  String text(LocalTaxPart part) {
    final date = DateFormat.yMMMd(locale).format(part.deadline);
    return part.advance
        ? l10n.localTaxAdvance(part.year, date)
        : l10n.localTaxBalance(part.year, date);
  }

  return parts.length == 1
      ? text(parts.single)
      : [
          for (final part in parts)
            '${text(part)}: ${Currency.huf.format(part.amount, locale)}',
        ].join('; ');
}

/// In the year the business started: from when the limit, the minimums
/// and the local tax count; null otherwise.
String? flatRatePartYearNote(FlatRateTax tax, AppLocalizations l10n) {
  final start = tax.start;
  if (!tax.partYear || start == null) return null;
  return l10n.partYearNote(DateFormat.yMMMd(l10n.localeName).format(start));
}

/// [quarter] (1-4) of flat-rate taxation as a [Report] to send: whose, when
/// made; the calculation (revenue, income, tax-free and taxable income,
/// each tax with its base, the total) and what to transfer (payee, tax
/// code, account number, amount); the deadline.
Report flatRateQuarterReport(
  FlatRateTax tax,
  int quarter,
  Profile profile,
  AppLocalizations l10n, {
  DateTime? madeOn,
}) {
  final q = tax.quarters[quarter - 1];
  final year = tax.taxYear.year;
  final locale = l10n.localeName;
  ReportRow row(String label, int amount, {int? base}) =>
      ReportRow([label, base, amount]);
  return Report(
    title: l10n.flatRateQuarterTitle(year, quarter),
    header: profileHeader(profile, l10n, madeOn: madeOn),
    tables: [
      ReportTable(
        columns: [
          ReportColumn(l10n.reportItem, ReportType.text, width: 3),
          ReportColumn(l10n.reportBase, ReportType.integer, width: 1.3),
          ReportColumn(l10n.reportAmount, ReportType.integer, width: 1.3),
        ],
        rows: [
          row(l10n.revenue, q.revenue),
          row(l10n.flatRateCost, q.cost),
          row(l10n.flatRateIncome, q.income),
          row(l10n.taxFreePart, q.taxFreeIncome),
          row(l10n.taxBase, q.taxableIncome),
          // The allowances, if any: the SZJA base is the tax base less them.
          if (q.allowances.isNotEmpty) ...[
            for (final MapEntry(key: kind, value: amount)
                in q.allowances.entries)
              row(l10n.allowanceName(kind), -amount),
            row(l10n.szjaBase, q.szjaBase),
          ],
          row(l10n.szja, q.szja, base: q.szjaBase),
          row(l10n.tbContribution, q.tb, base: q.contributionBase),
          if (q.familyCredit > 0) row(l10n.familyCredit, -q.familyCredit),
          row(l10n.szocho, q.szocho, base: q.szochoBase),
          if (q.szochoCredit > 0) row(l10n.szochoCredit, -q.szochoCredit),
          if (q.localTaxParts.isNotEmpty) row(l10n.localTax, q.localTax),
          if (q.chamberFee > 0) row(l10n.chamberFee, q.chamberFee),
          ReportRow([l10n.total, null, q.total], kind: ReportRowKind.total),
        ],
      ),
      ReportTable(
        title: l10n.toTransfer,
        columns: [
          ReportColumn(l10n.reportPayee, ReportType.text, width: 3),
          ReportColumn(l10n.reportTaxCode, ReportType.text, width: 0.8),
          ReportColumn(l10n.reportAccount, ReportType.text, width: 1.8),
          ReportColumn(l10n.reportAmount, ReportType.integer, width: 1.3),
          ReportColumn(l10n.deadlineLabel, ReportType.date, width: 1.2),
        ],
        rows: [
          for (final payment in tax.payments(quarter))
            if (payment.amount > 0)
              ReportRow([
                l10n.taxKindName(payment.kind),
                payment.kind.code,
                payment.kind.account ?? l10n.municipalityAccount,
                payment.amount,
                payment.deadline ?? q.deadline,
              ]),
        ],
      ),
    ],
    footer: [
      l10n.deadline(DateFormat.yMMMd(locale).format(q.deadline)),
      ?flatRateMinimumNote(tax, l10n),
      ?flatRateLocalTaxNote(tax, l10n),
      ?taxYearNote(tax.taxYear, l10n),
    ],
    locale: locale,
    fileName: l10n.flatRateQuarterFile(year, quarter),
    // A few columns.
    landscape: false,
  );
}

/// The year of flat-rate taxation summed up as a [Report] to send: a
/// column a quarter and one for the year: revenue, income, taxable income,
/// each tax, the total, the deadline; the revenue limit and the tax-free
/// revenue below.
Report flatRateSummaryReport(
  FlatRateTax tax,
  Profile profile,
  AppLocalizations l10n, {
  DateTime? madeOn,
}) {
  final year = tax.taxYear.year;
  final locale = l10n.localeName;
  final quarters = tax.quarters;
  ReportRow row(
    String label,
    int Function(FlatRateQuarter q) of, {
    ReportRowKind kind = ReportRowKind.line,
  }) => ReportRow([
    label,
    for (final q in quarters) of(q),
    quarters.fold<int>(0, (sum, q) => sum + of(q)),
  ], kind: kind);
  final chamberFee = quarters.fold(0, (sum, q) => sum + q.chamberFee);
  return Report(
    title: l10n.flatRateSummaryTitle(year),
    header: profileHeader(profile, l10n, madeOn: madeOn),
    tables: [
      ReportTable(
        columns: [
          ReportColumn(l10n.reportItem, ReportType.text, width: 3),
          for (var q = 1; q <= 4; q++)
            ReportColumn(l10n.quarterName(q), ReportType.integer, width: 1.3),
          ReportColumn(l10n.periodYear, ReportType.integer, width: 1.3),
        ],
        rows: [
          row(l10n.revenue, (q) => q.revenue),
          row(l10n.flatRateCost, (q) => q.cost),
          row(l10n.flatRateIncome, (q) => q.income),
          row(l10n.taxFreePart, (q) => q.taxFreeIncome),
          row(l10n.taxBase, (q) => q.taxableIncome),
          for (final kind in TaxAllowance.values)
            if (quarters.any((q) => q.allowances.containsKey(kind)))
              row(l10n.allowanceName(kind), (q) => -(q.allowances[kind] ?? 0)),
          if (quarters.any((q) => q.allowances.isNotEmpty))
            row(l10n.szjaBase, (q) => q.szjaBase),
          row(l10n.szja, (q) => q.szja),
          row(l10n.tbContribution, (q) => q.tb),
          if (quarters.any((q) => q.familyCredit > 0))
            row(l10n.familyCredit, (q) => -q.familyCredit),
          row(l10n.szocho, (q) => q.szocho),
          if (quarters.any((q) => q.szochoCredit > 0))
            row(l10n.szochoCredit, (q) => -q.szochoCredit),
          row(l10n.localTax, (q) => q.localTax),
          if (chamberFee > 0) row(l10n.chamberFee, (q) => q.chamberFee),
          row(l10n.total, (q) => q.total, kind: ReportRowKind.total),
          ReportRow([
            l10n.deadlineLabel,
            for (final q in quarters) q.deadline,
            null,
          ]),
        ],
      ),
    ],
    footer: [
      l10n.reportRevenueLimit(
        year,
        Currency.huf.format(tax.revenueLimit, locale),
      ),
      l10n.taxFreeRevenueNote(Currency.huf.format(tax.taxFreeRevenue, locale)),
      ?flatRateMinimumNote(tax, l10n),
      ?flatRateLocalTaxNote(tax, l10n),
      ?flatRatePartYearNote(tax, l10n),
      if (tax.overLimit) l10n.flatRateOverLimit,
      ?taxYearNote(tax.taxYear, l10n),
    ],
    locale: locale,
    fileName: l10n.flatRateSummaryFile(year),
  );
}
