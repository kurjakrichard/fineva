import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:fineva/data/data_export.dart';
import 'package:fineva/export/export.dart';
import 'package:fineva/l10n/l10n.dart';
import 'package:fineva/providers/providers.dart';
import 'package:fineva/utils/utils.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:xml/xml.dart';

const _ev = Profile(
  name: 'Kiss Anna',
  address: '1111 Budapest, Fő utca 1.',
  taxNumber: '10773381-1-44',
  userType: UserType.soleProprietor,
);

Invoice _sale(
  String number,
  DateTime paid,
  int amount, {
  Currency currency = Currency.huf,
  int rate = Invoice.rateScale,
}) => Invoice(
  direction: InvoiceDirection.outgoing,
  number: number,
  partnerName: 'Partner $number',
  description: 'Munka',
  issueDate: paid,
  fulfillmentDate: paid,
  currency: currency,
  exchangeRate: rate,
  netAmount: amount,
  vatCode: VatCode.aam,
  payments: [InvoicePayment(date: paid, amount: amount, recordNumber: null)],
);

void main() {
  setUpAll(() => initializeDateFormatting('hu'));
  final l10n = lookupAppLocalizations(const Locale('hu'));
  final huf = [
    _sale('A-1', DateTime(2026, 1, 20), 650000),
    _sale('A-2', DateTime(2026, 1, 28), 280000),
    _sale('A-3', DateTime(2026, 3, 5), 720000),
  ];
  // 1500.00 EUR at 386.41.
  final euro = _sale(
    'D-1',
    DateTime(2026, 2, 10),
    150000,
    currency: Currency.eur,
    rate: 3864100,
  );

  Report report(List<Invoice> invoices) => revenueRecordReport(
    RevenueRecord(invoices, 2026),
    _ev,
    l10n,
    madeOn: DateTime(2026, 11, 23),
  );

  test('the revenue record to send: whose, a line a revenue with the month '
      "of its return, the year's total (no months'); the columns of another "
      'currency only with one', () {
    final forints = report(huf);
    expect(forints.title, 'Bevételi nyilvántartás 2026');
    expect(forints.header.first, contains('Kiss Anna'));
    expect(forints.header.first, contains('Adószám: 10773381-1-44'));
    expect(forints.header, contains('1111 Budapest, Fő utca 1.'));
    expect(forints.header, contains('Készült: 2026. nov. 23.'));
    expect(forints.fileName, 'beveteli-nyilvantartas-2026');
    expect(forints.header, contains('45% költséghányad'));
    expect(forints.tables.single.columns.map((c) => c.label), [
      'Sorszám',
      'Bizonylat sorszáma',
      'Vevő neve / adószáma',
      'Számla kelte',
      'Teljesítés időpontja (ÁFA)',
      'Pénzügyi teljesítés (befolyás)',
      'Fizetési mód',
      'Nettó bevétel (Ft)',
      'ÁFA kulcs',
      'ÁFA összege (Ft)',
      'Bruttó bevétel (Ft)',
      'Megjegyzés',
    ]);
    final rows = forints.tables.single.rows;
    expect(rows.map((r) => r.kind), [
      ReportRowKind.line,
      ReportRowKind.line,
      ReportRowKind.line,
      ReportRowKind.total,
    ]);
    final day = DateTime(2026, 1, 28);
    expect(rows[1].cells, [
      2,
      'A-2',
      'Partner A-2',
      day,
      day,
      day,
      'Átutalás',
      280000,
      'AAM',
      0,
      280000,
      'Munka',
    ]);
    expect(rows.last.cells[2], 'Összesen');
    expect(rows.last.cells[7], 1650000);
    expect(rows.last.cells[10], 1650000);
    expect(forints.footer.first, contains('Bevételi határ 2026'));

    final withEuro = report([...huf, euro]);
    final line = withEuro.tables.single.rows.firstWhere(
      (r) => r.cells[1] == 'D-1',
    );
    expect(line.cells[7], 579615);
    expect(line.cells.last, allOf(contains('Munka'), contains('386,41')));
    expect(withEuro.tables.single.rows.last.cells[7], 2229615);
    expect(withEuro.footer.last, contains('árfolyam'));
  });

  test('with VAT: the net, the rate, the VAT and the gross of a part paid; '
      'the revenues without an invoice are told', () {
    final day = DateTime(2026, 5, 4);
    final invoice = Invoice(
      direction: InvoiceDirection.outgoing,
      number: 'V-1',
      partnerName: 'Vevő Kft.',
      partnerTaxNumber: '10773381-2-44',
      issueDate: day,
      fulfillmentDate: day,
      netAmount: 100000,
      vatCode: VatCode.vat27,
      vatAmount: 27000,
      payments: [InvoicePayment(date: day, amount: 63500, note: 'előleg')],
    );
    final sent = revenueRecordReport(
      RevenueRecord([invoice], 2026),
      _ev.copyWith(vatStatus: VatStatus.registered),
      l10n,
      unlinked: 2,
      unlinkedSum: 5000,
    );
    final cells = sent.tables.single.rows.first.cells;
    expect(cells[2], 'Vevő Kft. / 10773381-2-44');
    expect(cells.sublist(7), [50000, '27%', 13500, 63500, 'előleg']);
    expect(sent.footer.last, contains('2 bevételi tétel'));
  });

  test('XLSX: well formed, the title, head and lines where they belong, '
      'dates and numbers real ones', () {
    final bytes = reportXlsx(report([...huf, euro]));
    final archive = ZipDecoder().decodeBytes(bytes);
    for (final file in archive.files) {
      // Every part parses.
      XmlDocument.parse(utf8.decode(file.content));
    }
    final sheet = XmlDocument.parse(
      utf8.decode(archive.findFile('xl/worksheets/sheet1.xml')!.content),
    );
    final cells = {
      for (final c in sheet.findAllElements('c')) c.getAttribute('r')!: c,
    };
    String text(String ref) => cells[ref]!.innerText;
    expect(text('A1'), 'Bevételi nyilvántartás 2026');
    // Title, four lines, an empty row: the head in row 7.
    expect(text('A7'), 'Sorszám');
    expect(text('B8'), 'A-1');
    // A date as its serial number, with the date style.
    expect(cells['D8']!.getAttribute('t'), isNull);
    expect(int.parse(text('D8')), 46042);
    // Forints as numbers.
    expect(text('H8'), '650000');
    expect(cells['H8']!.getAttribute('t'), isNull);
    // Every row's number is its cells'.
    for (final row in sheet.findAllElements('row')) {
      final number = row.getAttribute('r');
      for (final cell in row.findElements('c')) {
        expect(cell.getAttribute('r')!.replaceAll(RegExp('[A-Z]'), ''), number);
      }
    }
    expect(sheet.findAllElements('pane').single.getAttribute('ySplit'), '7');
  });

  group('the entries', () {
    final state = FinanceState(
      loaded: true,
      profiles: const [Profile(id: '1', name: 'Anna')],
      profile: const Profile(id: '1', name: 'Anna'),
      accounts: const [
        Account(id: 'a', name: 'Bank'),
        Account(id: 'b', name: 'Euro', currency: Currency.eur),
      ],
      categories: const [
        EntryCategory(id: 'c', name: 'Élelmiszer', type: EntryType.expense),
      ],
    );
    Entry entry(
      String account,
      EntryType type,
      int amount, {
      String? category,
      String note = '',
    }) => Entry(
      accountId: account,
      type: type,
      amount: amount,
      date: DateTime(2026, 12, 5),
      categoryId: category,
      note: note,
    );
    final food = entry(
      'a',
      EntryType.expense,
      4500,
      category: 'c',
      note: 'tej; "Kenyér" <& só>',
    );
    final forints = [food, entry('a', EntryType.income, 300000)];
    final both = [...forints, entry('b', EntryType.expense, 1250)];
    Report made(List<Entry> entries) =>
        entriesReport(entries, state, l10n, madeOn: DateTime(2026, 12, 30));

    test('a cost with a minus sign, a total for each currency', () {
      final report = made(both);
      expect(report.fileName, 'tetelek-2026-12-30');
      final rows = report.tables.single.rows;
      expect(rows.first.cells, [
        DateTime(2026, 12, 5),
        'Kiadás',
        'Bank',
        'Élelmiszer',
        -4500,
        'HUF',
        'tej; "Kenyér" <& só>',
      ]);
      expect(
        [
          for (final r in rows)
            if (r.kind == ReportRowKind.total) r.cells.sublist(4, 6),
        ],
        [
          [295500, 'HUF'],
          [-12.5, 'EUR'],
        ],
      );
    });

    test('CSV: only the head and the lines, as a Hungarian spreadsheet '
        'takes it', () {
      final bytes = reportCsv(made(both));
      expect(bytes.sublist(0, 3), [0xef, 0xbb, 0xbf]);
      expect(utf8.decode(bytes).split('\r\n'), [
        'Dátum;Típus;Számla;Kategória;Összeg;Pénznem;Megjegyzés',
        '2026-12-05;Kiadás;Bank;Élelmiszer;-4500;HUF;'
            '"tej; ""Kenyér"" <& só>"',
        '2026-12-05;Bevétel;Bank;;300000;HUF;',
        '2026-12-05;Kiadás;Euro;;-12,5;EUR;',
        '',
      ]);
      expect(utf8.decode(reportCsv(made(forints))), contains(';-4500;HUF;'));
    });

    test('ODS: well formed, the mimetype first and as it is, real numbers '
        'and dates', () {
      final bytes = reportOds(made(both));
      expect(ascii.decode(bytes.sublist(30, 38)), 'mimetype');
      expect(
        ascii.decode(bytes.sublist(38, 84)),
        'application/vnd.oasis.opendocument.spreadsheet',
      );
      final archive = ZipDecoder().decodeBytes(bytes);
      final content = XmlDocument.parse(
        utf8.decode(archive.findFile('content.xml')!.content),
      );
      XmlDocument.parse(
        utf8.decode(archive.findFile('META-INF/manifest.xml')!.content),
      );
      Iterable<String> values(String name) => content
          .findAllElements('table:table-cell')
          .map((c) => c.getAttribute(name))
          .whereType<String>();
      expect(values('office:date-value').toSet(), {'2026-12-05'});
      expect(values('office:value').map((v) => num.parse(v)), [
        -4500, 300000, -12.5, 295500, -12.5, //
      ]);
      expect(content.innerText, contains('tej; "Kenyér" <& só>'));
      final out = Platform.environment['OUT'];
      if (out != null) {
        File('$out/e.ods').writeAsBytesSync(bytes);
        File('$out/e.xlsx').writeAsBytesSync(reportXlsx(made(both)));
        File('$out/e.csv').writeAsBytesSync(reportCsv(made(both)));
      }
    });
  });

  test('PDF: made with the bundled font', () async {
    pw.Font font(String name) => pw.Font.ttf(
      ByteData.view(
        File('assets/fonts/Roboto-$name.ttf').readAsBytesSync().buffer,
      ),
    );
    final bytes = await reportPdf(
      report([...huf, euro]),
      regular: font('Regular'),
      bold: font('Bold'),
    );
    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
    expect(bytes.length, greaterThan(5000));
  });

  group('flat-rate tax', () {
    final tax = FlatRateTax([...huf, euro], _ev, 2026);

    test('a quarter: the calculation, what to transfer, the deadline', () {
      final report = flatRateQuarterReport(
        tax,
        1,
        _ev,
        l10n,
        madeOn: DateTime(2026, 11, 23),
      );
      expect(report.title, 'Átalányadó 2026 – 1. negyedév');
      expect(report.fileName, 'atalanyado-2026-1-negyedev');
      expect(report.header.first, contains('Kiss Anna'));
      final (calculation, transfer) = (report.tables[0], report.tables[1]);
      expect(calculation.title, isNull);
      expect(calculation.columns.map((c) => c.label), [
        'Megnevezés',
        'Alap (Ft)',
        'Összeg (Ft)',
      ]);
      final q1 = tax.quarters.first;
      Object? amount(String label) =>
          calculation.rows.firstWhere((r) => r.cells[0] == label).cells[2];
      expect(amount('Bevétel'), q1.revenue);
      expect(amount('Bevétel'), 650000 + 280000 + 579615 + 720000);
      // The costs: the cost ratio of the revenue; the income the rest.
      expect(amount('Költség'), q1.revenue - q1.income);
      // Revenue - costs = income - tax-free part = tax base.
      expect(calculation.rows.map((r) => r.cells[0]).take(5), [
        'Bevétel',
        'Költség',
        'Jövedelem',
        'Adómentes rész',
        'Adóalap',
      ]);
      expect(amount('Jövedelem'), q1.revenue - q1.cost);
      expect(amount('Adóalap'), q1.income - q1.taxFreeIncome);
      expect(
        calculation.rows
            .firstWhere((r) => r.cells[0] == 'TB-járulék (18,5%)')
            .cells,
        ['TB-járulék (18,5%)', q1.contributionBase, q1.tb],
      );
      expect(calculation.rows.last.kind, ReportRowKind.total);
      expect(calculation.rows.last.cells[2], q1.total);

      expect(transfer.title, 'Utalandó');
      expect(transfer.rows.first.cells, [
        'NAV Szociális hozzájárulási adó',
        '258',
        '10032000-06055912',
        q1.szocho,
        q1.deadline,
      ]);
      expect(
        transfer.rows.fold(0, (sum, r) => sum + (r.cells[3]! as int)),
        q1.total,
      );
      expect(report.footer.first, 'Határidő: 2026. ápr. 13.');
      // In main occupation the minimum bases.
      expect(report.footer[1], contains('(garantált bérminimum)'));
    });

    test('the allowances and the credits: rows of their own', () {
      final withAllowances = FlatRateTax(
        [...huf, euro, _sale('A-4', DateTime(2026, 4, 15), 6000000)],
        _ev,
        2026,
        months: [
          for (var m = 1; m <= 12; m++)
            TaxMonth(year: 2026, month: m, under25: true, children: 1),
        ],
      );
      final q2 = withAllowances.quarters[1];
      expect(q2.allowances, isNotEmpty);
      final report = flatRateQuarterReport(withAllowances, 2, _ev, l10n);
      final rows = {
        for (final row in report.tables.first.rows)
          row.cells[0]: (row.cells[1], row.cells[2]),
      };
      expect(rows['25 év alattiak kedvezménye'], (
        null,
        -q2.allowances[TaxAllowance.under25]!,
      ));
      expect(rows['SZJA alapja'], (null, q2.szjaBase));
      expect(rows['SZJA (15%)'], (q2.szjaBase, q2.szja));
      expect(rows['Családi járulékkedvezmény'], (null, -q2.familyCredit));
      final summary = flatRateSummaryReport(withAllowances, _ev, l10n);
      expect(
        summary.tables.single.rows.map((r) => r.cells[0]),
        containsAllInOrder([
          'Adóalap',
          '25 év alattiak kedvezménye',
          'SZJA alapja',
          'SZJA (15%)',
          'TB-járulék (18,5%)',
          'Családi járulékkedvezmény',
        ]),
      );
    });

    test('the summary: a column a quarter and the year', () {
      final report = flatRateSummaryReport(tax, _ev, l10n);
      expect(report.title, 'Átalányadó 2026 – éves összesítő');
      final table = report.tables.single;
      expect(table.columns.map((c) => c.label), [
        'Megnevezés',
        '1. negyedév',
        '2. negyedév',
        '3. negyedév',
        '4. negyedév',
        'Év',
      ]);
      final total = table.rows.firstWhere((r) => r.kind == ReportRowKind.total);
      expect(total.cells, [
        'Összesen',
        for (final q in tax.quarters) q.total,
        tax.total,
      ]);
      expect(table.rows.last.cells, [
        'Határidő',
        for (final q in tax.quarters) q.deadline,
        null,
      ]);
      // The year's tax base: its income - its tax-free part.
      int sum(int Function(FlatRateQuarter q) of) =>
          tax.quarters.fold(0, (total, q) => total + of(q));
      final base = table.rows.firstWhere((r) => r.cells[0] == 'Adóalap');
      expect(
        base.cells.last,
        sum((q) => q.income) - sum((q) => q.taxFreeIncome),
      );
      expect(table.rows[1].cells, [
        'Költség',
        for (final q in tax.quarters) q.revenue - q.income,
        tax.revenue - tax.quarters.fold(0, (sum, q) => sum + q.income),
      ]);
      expect(report.footer.first, contains('Bevételi határ 2026'));
    });

    test('XLSX of two tables: well formed, each under its title, no head '
        'frozen', () {
      final bytes = reportXlsx(flatRateQuarterReport(tax, 1, _ev, l10n));
      final archive = ZipDecoder().decodeBytes(bytes);
      final sheet = XmlDocument.parse(
        utf8.decode(archive.findFile('xl/worksheets/sheet1.xml')!.content),
      );
      final texts = [
        for (final c in sheet.findAllElements('c'))
          if (c.getAttribute('t') == 'inlineStr') c.innerText,
      ];
      expect(
        texts,
        containsAllInOrder(['Megnevezés', 'Utalandó', 'Kedvezményezett']),
      );
      expect(sheet.findAllElements('pane'), isEmpty);
    });
  });
}
