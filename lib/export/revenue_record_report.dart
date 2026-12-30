import '../data/data_export.dart';
import '../l10n/l10n.dart';
import '../providers/providers.dart';
import '../utils/utils.dart';
import 'profile_header.dart';
import 'report.dart';

/// The columns of the revenue record, the same on the page and in what is
/// sent: sorszám, the document's number, the customer and their tax number,
/// the days issued, fulfilled and received, the payment method, the net, the
/// VAT rate, the VAT, the gross, the note.
List<ReportColumn> revenueColumns(AppLocalizations l10n) => [
  ReportColumn(l10n.reportRecordNumber, ReportType.integer, width: 0.9),
  ReportColumn(l10n.reportDocument, ReportType.text, width: 1.3),
  ReportColumn(l10n.recordBuyer, ReportType.text, width: 2),
  ReportColumn(l10n.recordIssued, ReportType.date, width: 1.2),
  ReportColumn(l10n.recordFulfilled, ReportType.date, width: 1.2),
  ReportColumn(l10n.recordReceived, ReportType.date, width: 1.2),
  ReportColumn(l10n.paymentMethod, ReportType.text, width: 1.1),
  ReportColumn(l10n.recordNet, ReportType.integer, width: 1.2),
  ReportColumn(l10n.recordVatRate, ReportType.text, width: 0.8),
  ReportColumn(l10n.recordVat, ReportType.integer, width: 1.1),
  ReportColumn(l10n.recordGross, ReportType.integer, width: 1.2),
  ReportColumn(l10n.note, ReportType.text, width: 2),
];

/// The values of [line] in the [revenueColumns].
List<Object?> revenueCells(RevenueLine line, AppLocalizations l10n) {
  final invoice = line.invoice;
  final parts = line.parts;
  return [
    line.number,
    invoice.number,
    [
      invoice.partnerName,
      invoice.partnerTaxNumber,
    ].where((text) => text.isNotEmpty).join(' / '),
    invoice.issueDate,
    invoice.fulfillmentDate,
    line.date,
    l10n.paymentMethodName(line.payment.method),
    parts.net,
    vatRateText(invoice.vatCode),
    parts.vat,
    parts.net + parts.vat,
    revenueNote(line, l10n),
  ];
}

/// "27%", or the code of a sale without VAT: "AAM".
String vatRateText(VatCode code) => code.nav ?? '${code.rate}%';

/// The note column of [line]: what it was for, the payment's note, and in
/// another currency the amount received and the rate.
String revenueNote(RevenueLine line, AppLocalizations l10n) {
  final invoice = line.invoice;
  return [
    invoice.description,
    line.payment.note,
    if (invoice.currency != Currency.huf)
      '${invoice.currency.format(line.payment.amount, l10n.localeName)}'
          ' × ${Report.text(invoice.exchangeRate / Invoice.rateScale, ReportType.decimal, l10n.localeName)}',
  ].where((text) => text.isNotEmpty).join(' · ');
}

/// The revenue record of [record]'s year as a [Report] to send: whose
/// (name, tax number, tax identification number, address), when made, for
/// flat-rate taxation the cost ratio; a line for each revenue received
/// ([revenueColumns]) and the year's total; the revenue limit, and the
/// revenues left out for want of an invoice ([unlinked], with their sum).
Report revenueRecordReport(
  RevenueRecord record,
  Profile profile,
  AppLocalizations l10n, {
  DateTime? madeOn,
  int unlinked = 0,
  int unlinkedSum = 0,
}) {
  final locale = l10n.localeName;
  final year = record.year;
  final flatRate = profile.taxRegime == TaxRegime.flatRate;
  final tax = FlatRateTax(const [], profile, year);
  final columns = revenueColumns(l10n);
  final total = record.parts;
  String huf(int amount) => Currency.huf.format(amount, locale);
  return Report(
    title: l10n.incomeRecord(year),
    header: [
      ...profileHeader(profile, l10n, madeOn: madeOn),
      if (flatRate) l10n.costRatioHint(tax.costRatio),
    ],
    tables: [
      ReportTable(
        columns: columns,
        rows: [
          for (final line in record.lines) ReportRow(revenueCells(line, l10n)),
          ReportRow([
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
          ], kind: ReportRowKind.total),
        ],
      ),
    ],
    footer: [
      l10n.reportRevenueLimit(
        year,
        huf(flatRate ? tax.revenueLimit : TaxYear.kataRevenueLimit),
      ),
      l10n.revenueRecordText,
      if (record.lines.any((line) => line.invoice.currency != Currency.huf))
        l10n.reportRateNote,
      if (unlinked > 0) l10n.unlinkedWarning(unlinked, huf(unlinkedSum)),
    ],
    locale: locale,
    fileName: l10n.reportFileName(year),
  );
}
