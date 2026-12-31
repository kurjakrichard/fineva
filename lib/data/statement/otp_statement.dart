import '../../utils/utils.dart';
import 'bank_statement.dart';
import 'pdf_text.dart';

/// Reads OTP Bank's statement of a personal account (számlakivonat) from the
/// lines of its PDF. Its table (FORGALMAK) has an item's two days (booked,
/// value) at the left, its text in the middle, going on in the lines below,
/// and its amount at the right edge:
///
///     26.11.03             NYITÓ EGYENLEG                     1.234.567
///     26.11.04  26.11.04   VÁSÁRLÁS KÁRTYÁVAL, 5550001234, …     -4.990
///                          …
///     26.11.30             ZÁRÓ EGYENLEG                      1.200.000
///                          JÓVÁÍRÁSOK ÖSSZESEN: … TERHELÉSEK ÖSSZESEN: …
///
/// What it read is only given back if it adds up to the statement's own
/// closing balance and totals; a [StatementException] otherwise.
BankStatement parseOtpStatement(List<PdfPageLines> pages) {
  String? account;
  Currency? currency;
  var number = '';
  (DateTime, DateTime)? period;
  (DateTime, int)? opening;
  (DateTime, int)? closing;
  int? credits;
  int? debits;
  final items = <({DateTime day, int amount, List<String> texts})>[];
  final after = <String>[];

  for (final page in pages) {
    // A line without days belongs to the item above it, on the same page.
    var inItem = false;
    for (final line in page.lines) {
      final texts = [for (final word in line) word.text];
      final text = texts.join(' ');

      if (_after(texts, 'SZÁMLASZÁM:') case final found?) {
        account ??= found;
        period ??= _period(text);
      }
      if (_after(texts, 'DEVIZANEM:') case final code?) {
        currency ??= Currency.values.where((c) => c.code == code).firstOrNull;
      }
      if (_after(texts, 'KIVONATSZÁM:') case final found? when number.isEmpty) {
        number = found;
      }

      if (closing != null) {
        if (text.contains('ÖSSZESEN:') && credits == null) {
          final amounts = [for (final t in texts) ?_amount(t, currency!)];
          if (amounts.length == 2) [credits, debits] = amounts;
        } else {
          after.add(text);
        }
        continue;
      }

      final first = line.first;
      final day = first.left < page.width * 0.1 ? _day(first.text) : null;
      final amount = line.last.right > page.width * 0.93 && currency != null
          ? _amount(line.last.text, currency)
          : null;
      if (opening == null) {
        if (day != null && amount != null && _openingLine.hasMatch(text)) {
          opening = (day, amount);
        }
        continue;
      }
      if (day != null && amount != null) {
        if (_closingLine.hasMatch(text)) {
          closing = (day, amount);
          continue;
        }
        // The value day isn't needed.
        final start = line.length > 2 && _day(line[1].text) != null ? 2 : 1;
        items.add((
          day: day,
          amount: amount,
          texts: texts.sublist(start, texts.length - 1),
        ));
        inItem = true;
      } else if (inItem && first.left > page.width * 0.15) {
        items.last.texts.addAll(texts);
      } else {
        inItem = false;
      }
    }
  }

  if (account == null ||
      currency == null ||
      opening == null ||
      closing == null) {
    throw const StatementException(StatementError.unknown);
  }
  final sum = items.fold(0, (sum, item) => sum + item.amount);
  int sumOf(bool Function(int amount) which) => items
      .map((item) => item.amount)
      .where(which)
      .fold(0, (sum, amount) => sum + amount);
  if (opening.$2 + sum != closing.$2 ||
      credits != null && credits != sumOf((a) => a > 0) ||
      debits != null && debits.abs() != -sumOf((a) => a < 0)) {
    throw StatementException(StatementError.sums, '${items.length} items');
  }

  final fields = _fields(after.join(' '));
  return BankStatement(
    accountNumber: account,
    currency: currency,
    number: number,
    from: period?.$1 ?? opening.$1,
    to: period?.$2 ?? closing.$1,
    opening: opening.$2,
    closing: closing.$2,
    lines: [
      for (final item in items)
        StatementLine(
          booked: item.day,
          made: _made(item.texts),
          amount: item.amount,
          // Old fonts have õ, û in place of ő, ű.
          description: item.texts
              .join(' ')
              .replaceAll('õ', 'ő')
              .replaceAll('Õ', 'Ő')
              .replaceAll('û', 'ű')
              .replaceAll('Û', 'Ű'),
          fields: fields,
        ),
    ],
  );
}

final _openingLine = RegExp(r' NYITÓ EGYENLEG ');
final _closingLine = RegExp(r' ZÁRÓ EGYENLEG ');

/// The word after [label].
String? _after(List<String> texts, String label) {
  final at = texts.indexOf(label);
  return at < 0 || at + 1 == texts.length ? null : texts[at + 1];
}

/// "26.11.04" (or "26.11.04,") as a day.
DateTime? _day(String text) {
  final match = RegExp(r'^(\d\d)\.(\d\d)\.(\d\d),?$').firstMatch(text);
  if (match == null) return null;
  final [year, month, day] = [
    for (var i = 1; i <= 3; i++) int.parse(match[i]!),
  ];
  final date = DateTime(2000 + year, month, day);
  // Not 26.02.31.
  return date.month == month && date.day == day ? date : null;
}

(DateTime, DateTime)? _period(String text) {
  final match = RegExp(r'(\d\d\.\d\d\.\d\d)-(\d\d\.\d\d\.\d\d)')
      .firstMatch(text);
  if (match == null) return null;
  final from = _day(match[1]!);
  final to = _day(match[2]!);
  return from == null || to == null ? null : (from, to);
}

/// "-1.234.567" or "1.234,56" in the smallest unit of [currency].
int? _amount(String text, Currency currency) {
  final match = RegExp(r'^([-+]?)(\d{1,3}(?:\.\d{3})*)(?:,(\d\d))?$')
      .firstMatch(text);
  if (match == null) return null;
  final cents = int.parse(match[3] ?? '0');
  if (currency.decimals == 0 && cents != 0) return null;
  final whole = int.parse(match[2]!.replaceAll('.', ''));
  final amount = currency.decimals == 0 ? whole : whole * 100 + cents;
  return match[1] == '-' ? -amount : amount;
}

/// The day of the card payment: "Tranzakció: 26.11.02,".
DateTime? _made(List<String> texts) {
  final text = _after(texts, 'Tranzakció:');
  return text == null ? null : _day(text);
}

/// The key of the numbered parts, printed under the table:
/// "(5.) Fizető azonosítója, (12.) Közlemény, …".
Map<int, String> _fields(String text) => {
  for (final match in RegExp(r'\((\d+)\.\)\s*([^,(]+)').allMatches(text))
    int.parse(match[1]!): match[2]!.trim(),
};
