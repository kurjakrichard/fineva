import 'dart:io';
import 'dart:typed_data';

import 'package:fineva/data/data_export.dart';
import 'package:fineva/utils/utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;

import 'otp_statement_pdf.dart';

void main() {
  late Directory cache;
  setUpAll(() => cache = Directory.systemTemp.createTempSync('fineva_pdf'));
  tearDownAll(() => cache.deleteSync(recursive: true));

  Future<BankStatement> read(Uint8List bytes) async =>
      parseOtpStatement(await readPdf(bytes, cacheDir: cache.path));

  Matcher fails(StatementError error) =>
      throwsA(isA<StatementException>().having((e) => e.error, 'error', error));

  test('an OTP statement is read from its PDF, over two pages', () async {
    final statement = await read(await novemberPdf());
    expect(statement.accountNumber, '11773016-01234567');
    expect(statement.currency, Currency.huf);
    expect(statement.number, '011/2026');
    expect(statement.from, DateTime(2026, 11));
    expect(statement.to, DateTime(2026, 11, 30));
    expect(statement.opening, 500000);
    expect(statement.closing, 600211);
    expect(
      [for (final line in statement.lines) (line.booked.day, line.amount)],
      [
        (3, -150000),
        (4, -4990),
        (5, -5200),
        (5, -99),
        (6, -40000),
        (10, 300000),
        (30, 500),
      ],
    );
    expect(statement.lines[1].made, DateTime(2026, 11, 2));
    expect(statement.lines.first.made, isNull);
    // Nothing of it was written to a file.
    expect(cache.listSync(recursive: true), isEmpty);
  });

  test('the short text is without the numbers and codes', () async {
    final statement = await read(await novemberPdf());
    expect(
      [
        for (final line in statement.lines)
          line.shortText(ownName: 'Kiss Anna'),
      ],
      [
        'FORINT ÁTUTALÁS, Albérlet, november',
        'KISBOLT 0123 SZEGED',
        'WEBSHOP.EU',
        'TRANZAKCIÓ ILLETÉK',
        'KÉSZPÉNZFELVÉT ATM-OTP, Szeged,FŐ.Tér 1',
        'MINTA KFT., Fizetés, október',
        'HITELKAMAT, Betéti kamat: 500',
      ],
    );
  });

  test('cents in another currency', () async {
    final statement = await read(
      await otpStatementPdf(
        const [
          ('26.11.03', '26.11.03', ['BEFIZETÉS'], '1.200,50'),
          ('26.11.04', '26.11.04', ['SZÁMLAVEZETÉSI DÍJ'], '-2,25'),
        ],
        currency: 'EUR',
        opening: '10,00',
        closing: '1.208,25',
        credits: '1.200,50',
        debits: '-2,25',
      ),
    );
    expect(statement.currency, Currency.eur);
    expect([for (final l in statement.lines) l.amount], [120050, -225]);
  });

  test('refused if it does not add up', () async {
    await expectLater(
      read(await novemberPdf(closing: '600.212')),
      fails(StatementError.sums),
    );
    // Two mistakes that even out: the totals tell.
    await expectLater(
      read(
        await otpStatementPdf(
          const [
            ('26.11.03', '26.11.03', ['A'], '1.000'),
            ('26.11.04', '26.11.04', ['B'], '-1.000'),
          ],
          opening: '0',
          closing: '0',
          credits: '2.000',
          debits: '-2.000',
        ),
      ),
      fails(StatementError.sums),
    );
  });

  test('refused if it is something else', () async {
    await expectLater(
      read(Uint8List.fromList('not a PDF'.codeUnits)),
      fails(StatementError.unreadable),
    );
    final empty = pw.Document()..addPage(pw.Page(build: (_) => pw.SizedBox()));
    await expectLater(read(await empty.save()), fails(StatementError.noText));
    final letter = pw.Document()
      ..addPage(pw.Page(build: (_) => pw.Text('Dear Anna')));
    await expectLater(read(await letter.save()), fails(StatementError.unknown));
  });
}
