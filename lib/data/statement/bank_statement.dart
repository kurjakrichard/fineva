import '../../utils/utils.dart';

/// A bank account's statement (számlakivonat), as read from the bank's file.
class BankStatement {
  const BankStatement({
    required this.accountNumber,
    required this.currency,
    this.number = '',
    required this.from,
    required this.to,
    required this.opening,
    required this.closing,
    required this.lines,
  });

  /// As printed: 11773016-01234567.
  final String accountNumber;
  final Currency currency;

  /// The statement's own number (012/2026); empty if not found.
  final String number;

  /// The first and the last day of it.
  final DateTime from;
  final DateTime to;

  /// The balances before and after the [lines], in the smallest unit of
  /// [currency].
  final int opening;
  final int closing;
  final List<StatementLine> lines;
}

/// One item of a [BankStatement].
class StatementLine {
  const StatementLine({
    required this.booked,
    this.made,
    required this.amount,
    required this.description,
    this.fields = const {},
  });

  /// The day the bank booked it: the balances are by this.
  final DateTime booked;

  /// The day of a card payment itself, if given: up to a few days earlier.
  final DateTime? made;

  /// Signed, in the smallest unit of the currency.
  final int amount;

  /// The bank's whole text of it, in one line.
  final String description;

  /// What the numbered parts of the [description] ("(12.)Rent") are, from
  /// the statement's own key: 12 -> "Közlemény".
  final Map<int, String> fields;

  EntryType get type => amount < 0 ? EntryType.expense : EntryType.income;

  /// The [description] without the bank's numbers and codes, to be the
  /// entry's note: the shop, the partner, the message; what kind of
  /// transaction it is only if there is nothing else. Without the parts that
  /// are [ownName], the account holder's.
  String shortText({String ownName = ''}) {
    final text = description
        // Paid in another currency: "SHOP -ABCDEF 12,990EUR 1,".
        .replaceFirst(RegExp(r'\s\d+(?:[.,]\d+)*\s?[A-Z]{3}\s+[\d.,]+$'), '')
        .replaceFirst(RegExp(r'\s+-\p{Lu}{3,}$', unicode: true), '');
    final own = ownName.trim().toUpperCase();
    final parts = <String>[];
    // Inside a numbered part that isn't the message: its commas don't end it.
    var skipping = false;
    for (var part in text.split(RegExp(r',(?=\s|$)|(?=\(\d+\.\))'))) {
      part = part.trim();
      final numbered = RegExp(r'^\((\d+)\.\)\s*').firstMatch(part);
      if (numbered != null) {
        final field = fields[int.parse(numbered[1]!)];
        skipping = field != null && !field.toLowerCase().startsWith('közlem');
        part = part.substring(numbered.end);
      }
      // A long number beside words: a reference, an account.
      part = part.replaceAll(RegExp(r'(^|\s)[\d-]{10,}(?=\s|$)'), '').trim();
      if (skipping || _isCode(part)) continue;
      if (own.isNotEmpty && part.toUpperCase().startsWith(own)) continue;
      parts.add(part.replaceFirst(RegExp(r'\*$'), '').trim());
    }
    // The first is the kind of the transaction.
    if (parts.length > 1 && _kinds.hasMatch(parts.first)) parts.removeAt(0);
    final short = parts.isEmpty
        ? description.split(',').first
        : parts.join(', ');
    return short.length <= _longest
        ? short
        : '${short.substring(0, _longest).trimRight()}…';
  }

  static const int _longest = 100;

  static final _kinds = RegExp(
    r'^(?!.*DÍJ).*(VÁSÁRLÁS|ÁTUTALÁS|AZONNALI|BESZEDÉS)',
  );

  /// Nothing to read in it: a number, a date, an account or card number, a
  /// reference, the bank's code of the kind (K.0012), a BIC.
  static bool _isCode(String part) =>
      part.length < 2 ||
      !RegExp(r'\p{L}{2}', unicode: true).hasMatch(part) ||
      RegExp(r'^Tranzakció:').hasMatch(part) ||
      RegExp(r'^[A-Z]{4}HU[A-Z0-9]{2}([A-Z0-9]{3})?$').hasMatch(part) ||
      // One word with a long number in it.
      RegExp(r'^\S*\d{8}\S*$').hasMatch(part);
}

/// Why a file can't be imported.
enum StatementError {
  /// The PDF engine didn't start: not the file's fault. Its library is
  /// missing from an app that was only hot reloaded since it was added.
  engine,

  /// Not a PDF, broken, or locked with a password.
  unreadable,

  /// Only pictures (scanned): no text in it.
  noText,

  /// Not a statement the app knows.
  unknown,

  /// Its items don't add up to its own balances: something was read wrong.
  sums,
}

class StatementException implements Exception {
  const StatementException(this.error, [this.details = '']);

  final StatementError error;
  final String details;

  @override
  String toString() => 'StatementException: ${error.name} $details';
}
