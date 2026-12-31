import 'dart:io';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// An item of the invented statement: its days, the lines of its text, its
/// amount as printed.
typedef PdfItem = (
  String booked,
  String value,
  List<String> text,
  String amount,
);

/// An invented statement in the layout of OTP Bank's (nobody's data): the
/// words at the places they have there, [perPage] items on a page.
Future<Uint8List> otpStatementPdf(
  List<PdfItem> items, {
  String account = '11773016-01234567',
  String currency = 'HUF',
  required String opening,
  required String closing,
  required String credits,
  required String debits,
  int perPage = 40,
}) async {
  final font = pw.Font.ttf(
    File('assets/fonts/Roboto-Regular.ttf')
        .readAsBytesSync()
        .buffer
        .asByteData(),
  );
  final style = pw.TextStyle(font: font, fontSize: 7);
  final pages = <List<pw.Widget>>[];
  var y = 0.0;
  void at(double x, String text) => pages.last.add(
    pw.Positioned(
      left: x,
      top: y,
      child: pw.Text(text, style: style),
    ),
  );
  void amount(String text) => pages.last.add(
    pw.Positioned(
      right: 595.28 - 573,
      top: y,
      child: pw.Text(text, style: style),
    ),
  );

  pages.add([]);
  y = 134;
  at(349, 'KIVONATSZÁM:');
  at(527, '011/2026');
  y = 253;
  at(34, 'SZÁMLASZÁM: $account');
  at(166, 'IDŐSZAK: 26.11.01-26.11.30');
  at(514, 'DEVIZANEM:');
  at(558, currency);
  y = 276;
  at(34, 'FORGALMAK');
  y = 287;
  at(34, 'KÖNYVELÉS/ÉRTÉKNAP');
  at(120, 'MEGNEVEZÉS');
  amount('ÖSSZEG');
  y = 299;
  at(34, '26.10.31');
  at(120, 'NYITÓ EGYENLEG');
  amount(opening);
  y = 312;
  for (final (i, (booked, value, text, sum)) in items.indexed) {
    if (i > 0 && i % perPage == 0) {
      // The foot of the page, then the head of the next one.
      y = 800;
      at(34, 'OTP BANK NYRT.');
      pages.add([]);
      y = 30;
      at(34, 'SZÁMLASZÁM: $account');
      at(181, 'IDŐSZAK: 26.11.01-26.11.30');
      at(409, 'KIVONATSZÁM: 011/2026');
      y = 53;
    }
    at(34, booked);
    at(78, value);
    amount(sum);
    for (final line in text) {
      at(120, line);
      y += 8.6;
    }
  }
  y += 4;
  at(34, '26.11.30');
  at(120, 'ZÁRÓ EGYENLEG');
  amount(closing);
  y += 12;
  at(120, 'JÓVÁÍRÁSOK ÖSSZESEN: $credits');
  at(247, 'TERHELÉSEK ÖSSZESEN: $debits');
  y += 40;
  at(34, '(1.) Fizető azonosítója, (4.) Tranzakció azonosító, (9.) Közlemény,');
  y += 8.6;
  at(34, '(10.) Tényleges kedvezményezett neve.');

  final document = pw.Document();
  for (final page in pages) {
    document.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Stack(children: page),
      ),
    );
  }
  return document.save();
}

/// Of Kiss Anna's November: 500 000 at first, 600 211 at the end.
const List<PdfItem> novemberItems = [
  (
    '26.11.03',
    '26.11.03',
    [
      'AZONNALI ÁTUTALÁS BANKON BELÜL, K.0012, 11773016-07654321-00000000, FORINT ÁTUTALÁS',
      '202611030000000000000001, OTPVHUHB, (4.)ABCDEFGHIJK, AB_20261103000_0001, 2026.11.03,',
      '(9.)Albérlet, november',
    ],
    '-150.000',
  ),
  (
    '26.11.04',
    '26.11.04',
    [
      'VÁSÁRLÁS KÁRTYÁVAL, 5550001234, 1234567812345678, Tranzakció: 26.11.02, KISBOLT 0123 SZEGED -ÉRINTŐ',
    ],
    '-4.990',
  ),
  (
    '26.11.05',
    '26.11.05',
    [
      'VÁSÁRLÁS KÁRTYÁVAL, 5550001234, 1234567812345678, Tranzakció: 26.11.03, WEBSHOP.EU -INTERNET',
      '12,990EUR 1,',
    ],
    '-5.200',
  ),
  ('26.11.05', '26.11.05', ['TRANZAKCIÓ ILLETÉK*'], '-99'),
  (
    '26.11.06',
    '26.11.06',
    [
      'KÉSZPÉNZFELVÉT ATM-OTP, 5550001234, 1234567812345678, Tranzakció: 26.11.06, Szeged,FŐ.Tér 1',
    ],
    '-40.000',
  ),
  (
    '26.11.10',
    '26.11.10',
    [
      'MUNKABÉR ÁTUTALÁS (CSOPORTOS), K.0044, 10918001-00000012-34560003, MINTA KFT.',
      '202611100000000000000002, (4.)A2026111000000000001, (9.)Fizetés, október, (10.)Kiss Anna',
    ],
    '300.000',
  ),
  (
    '26.11.30',
    '26.11.30',
    ['HITELKAMAT, 26.11.01-26.11.30 , Betéti kamat: 500'],
    '500',
  ),
];

Future<Uint8List> novemberPdf({
  String closing = '600.211',
  String account = '11773016-01234567',
  String currency = 'HUF',
  int perPage = 4,
}) => otpStatementPdf(
  novemberItems,
  account: account,
  currency: currency,
  opening: '500.000',
  closing: closing,
  credits: '300.500',
  debits: '-200.289',
  perPage: perPage,
);
