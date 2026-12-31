import 'dart:convert';

import 'package:equatable/equatable.dart';

import '../../data/data_export.dart';
import '../../utils/utils.dart';
import 'entry_filter.dart' show foldForSearch;
import 'finance_state.dart';

/// Why a statement can't be imported to an account.
enum StatementMismatch {
  /// The account is in another currency.
  currency,

  /// It is another account's: the number differs.
  account,

  /// The account has no number to compare (or it isn't a Hungarian one).
  unknownNumber,
}

/// What the user chose for an item: its note, and its category or the
/// account it is a transfer with. Kept on the device for the next statement's
/// items like it, but a transfer never: that is only made when asked for, item
/// by item, since the other account may have its side recorded already.
class StatementChoice extends Equatable {
  const StatementChoice({
    this.note = '',
    this.categoryId,
    this.transferAccountId,
  });

  final String note;
  final String? categoryId;

  /// The other account of a transfer; null if it is an income or expense.
  final String? transferAccountId;

  StatementChoice withNote(String note) => StatementChoice(
    note: note,
    categoryId: categoryId,
    transferAccountId: transferAccountId,
  );

  static const int _most = 1000;

  /// The choices saved as [json], by [StatementItem.kind].
  static Map<String, StatementChoice> decode(String? json) {
    if (json == null) return {};
    try {
      return {
        for (final MapEntry(:key, :value)
            in (jsonDecode(json) as Map<String, dynamic>).entries)
          // Transfers were kept too at first.
          if (value['transfer'] == null)
            key: StatementChoice(
              note: value['note'] as String,
              categoryId: value['category'] as String?,
            ),
      };
    } catch (_) {
      // Only suggestions: without them rather than an error.
      return {};
    }
  }

  /// At most the latest [_most].
  static String encode(Map<String, StatementChoice> choices) => jsonEncode({
    for (final MapEntry(:key, :value) in choices.entries.skip(
      choices.length > _most ? choices.length - _most : 0,
    ))
      key: {'note': value.note, 'category': ?value.categoryId},
  });

  @override
  List<Object?> get props => [note, categoryId, transferAccountId];
}

/// An item of a statement to be imported, or left out.
class StatementItem extends Equatable {
  const StatementItem({
    required this.id,
    required this.line,
    required this.text,
    required this.kind,
    this.recorded,
    this.beforeOpening = false,
    this.choice = const StatementChoice(),
  });

  /// The id of the entry or transfer it is saved as (`RowIds.statementItem`).
  final String id;
  final StatementLine line;

  /// What it is, shortly ([StatementLine.shortText]): the note if nothing
  /// else is chosen.
  final String text;

  /// The same for the items like it (the same shop, the same partner).
  final String kind;

  /// The entry of the account that seems to be this item; null if none.
  final Entry? recorded;

  /// Booked before the account's opening balance, which has it already.
  final bool beforeOpening;
  final StatementChoice choice;

  /// Whether it is to be imported, unless the user says otherwise.
  bool get isNew => recorded == null && !beforeOpening;

  StatementItem withChoice(StatementChoice choice) => StatementItem(
    id: id,
    line: line,
    text: text,
    kind: kind,
    recorded: recorded,
    beforeOpening: beforeOpening,
    choice: choice,
  );

  @override
  List<Object?> get props => [id, recorded, beforeOpening, choice];
}

/// Imports a [BankStatement] to an account: compares it with what is
/// recorded, suggests, and makes the entries.
abstract final class StatementImport {
  /// Null if [statement] is [account]'s.
  static StatementMismatch? mismatch(Account account, BankStatement statement) {
    if (account.currency != statement.currency) {
      return StatementMismatch.currency;
    }
    final own = _giro(account.bankAccount);
    if (own == null) return StatementMismatch.unknownNumber;
    return own == _giro(statement.accountNumber)
        ? null
        : StatementMismatch.account;
  }

  /// The account of [state] whose number the statement has; null if none.
  static Account? accountOf(FinanceState state, BankStatement statement) {
    final number = _giro(statement.accountNumber);
    for (final account in state.accounts) {
      if (number != null && _giro(account.bankAccount) == number) {
        return account;
      }
    }
    return null;
  }

  /// A Hungarian number (or IBAN) as 16 or 24 digits, 16 if the last block
  /// is only zeros; null if it isn't one.
  static String? _giro(String number) {
    var compact = number.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();
    if (compact.startsWith('HU') && compact.length == 28) {
      compact = compact.substring(4);
    }
    if (!RegExp(r'^(\d{16}|\d{24})$').hasMatch(compact)) return null;
    return compact.length == 24 && compact.endsWith('00000000')
        ? compact.substring(0, 16)
        : compact;
  }

  /// The items of [statement] for [account], in its order, each compared
  /// with what is recorded and with what [remembered] (by
  /// [StatementItem.kind]) or the earlier entries suggest for it.
  static List<StatementItem> plan(
    FinanceState state,
    Account account,
    BankStatement statement, {
    Map<String, StatementChoice> remembered = const {},
  }) {
    final lines = statement.lines;
    final ids = _ids(account, lines);
    final recorded = _recorded(state, account, lines, ids);
    final opening = _openingDay(state, account);
    final ownName = state.profile?.name ?? '';
    final notes = _earlierNotes(state);
    return [
      for (final (i, line) in lines.indexed)
        () {
          final text = line.shortText(ownName: ownName);
          final kind = _kind(line, text);
          return StatementItem(
            id: ids[i],
            line: line,
            text: text,
            kind: kind,
            recorded: recorded[i],
            beforeOpening: opening != null && line.booked.isBefore(opening),
            choice:
                _usable(state, line, text, remembered[kind]) ??
                _suggest(line, text, notes),
          );
        }(),
    ];
  }

  static List<String> _ids(Account account, List<StatementLine> lines) {
    final counts = <(DateTime, int), int>{};
    return [
      for (final line in lines)
        RowIds.statementItem(
          account.id!,
          Entry.dateText(line.booked),
          line.amount,
          counts.update(
            (line.booked, line.amount),
            (n) => n + 1,
            ifAbsent: () => 0,
          ),
        ),
    ];
  }

  /// How many days an entry's day may differ from the bank's.
  static const int _daysOff = 3;

  /// The entry of [account] that is each of [lines], by its index: the one
  /// it was imported as, otherwise one of the same amount on about the same
  /// day (a card payment's day or the booking's), the nearest first; each
  /// entry only once.
  static Map<int, Entry> _recorded(
    FinanceState state,
    Account account,
    List<StatementLine> lines,
    List<String> ids,
  ) {
    final own = [
      for (final entry in state.entries)
        if (entry.accountId == account.id && !entry.opening) entry,
    ];
    final byId = {
      for (final entry in own) (entry.transferId ?? entry.id!): entry,
    };
    final found = <int, Entry>{for (final (i, id) in ids.indexed) i: ?byId[id]};
    final used = {for (final entry in found.values) entry.id};
    final byAmount = <int, List<Entry>>{};
    for (final entry in own) {
      if (used.contains(entry.id)) continue;
      byAmount.putIfAbsent(entry.signedAmount, () => []).add(entry);
    }
    // Without the hours: the clock changes between the days.
    int day(DateTime date) =>
        DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
    final pairs = <(int, int, Entry)>[];
    for (final (i, line) in lines.indexed) {
      if (found.containsKey(i)) continue;
      final booked = day(line.booked);
      final made = day(line.made ?? line.booked);
      for (final entry in byAmount[line.amount] ?? const <Entry>[]) {
        final date = day(entry.date);
        if (date < made - _daysOff || date > booked + _daysOff) continue;
        final off = [
          (date - made).abs(),
          (date - booked).abs(),
        ].reduce((a, b) => a < b ? a : b);
        pairs.add((off, i, entry));
      }
    }
    pairs.sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
    for (final (_, i, entry) in pairs) {
      if (found.containsKey(i) || used.contains(entry.id)) continue;
      found[i] = entry;
      used.add(entry.id);
    }
    return found;
  }

  /// The day of [account]'s first opening entry; null without one.
  static DateTime? _openingDay(FinanceState state, Account account) {
    DateTime? first;
    for (final entry in state.openingsOf(account)) {
      if (first == null || entry.date.isBefore(first)) first = entry.date;
    }
    return first;
  }

  /// Income or expense and the letters of [text]: a shop's receipts differ
  /// in their numbers.
  static String _kind(StatementLine line, String text) =>
      '${line.type.name}:'
      '${foldForSearch(text).replaceAll(RegExp(r'[^\p{L}]+', unicode: true), ' ').trim()}';

  /// The accounts a transfer of an item of [account] on [day] can be with:
  /// open ones of the same currency (of another one, how much it was there
  /// isn't known), if there is a rate for it.
  static List<Account> transferAccounts(
    FinanceState state,
    Account account,
    DateTime day,
  ) =>
      account.currency != state.mainCurrency &&
          state.offeredRate(account.currency, day) == null
      ? const []
      : [
          for (final other in state.openAccounts())
            if (other.id != account.id && other.currency == account.currency)
              other,
        ];

  /// The categories an item of [type] can have.
  static List<EntryCategory> categories(FinanceState state, EntryType type) => [
    for (final category in state.visibleCategories)
      if (category.type == type) category,
  ];

  /// [choice] if its category is still there; without a note of its own with
  /// [text].
  static StatementChoice? _usable(
    FinanceState state,
    StatementLine line,
    String text,
    StatementChoice? choice,
  ) {
    if (choice == null) return null;
    final category = choice.categoryId;
    return category == null ||
            categories(state, line.type).any((c) => c.id == category)
        ? (choice.note.isEmpty ? choice.withNote(text) : choice)
        : null;
  }

  /// The notes with a category of the earlier entries, folded for the search,
  /// the longest first (it says the most), then the newest.
  static List<(String, Entry)> _earlierNotes(FinanceState state) {
    final shown = {for (final c in state.visibleCategories) c.id};
    final found = <(String, EntryType), (String, Entry)>{};
    for (final entry in state.entries) {
      if (entry.invoiceId != null || !shown.contains(entry.categoryId)) {
        continue;
      }
      final note = foldForSearch(entry.note.trim());
      // "OTP" or "gáz" would be in many.
      if (note.length < 4) continue;
      found.putIfAbsent((note, entry.type), () => (note, entry));
    }
    final notes = found.values.toList();
    final order = {for (final (i, n) in notes.indexed) n.$1: i};
    return notes..sort(
      (a, b) => a.$1.length != b.$1.length
          ? b.$1.length - a.$1.length
          : order[a.$1]! - order[b.$1]!,
    );
  }

  static StatementChoice _suggest(
    StatementLine line,
    String text,
    List<(String, Entry)> notes,
  ) {
    final searched = ' ${_words(line.description)} ';
    for (final (note, entry) in notes) {
      final words = _words(note);
      if (entry.type == line.type &&
          words.length >= 4 &&
          searched.contains(' $words ')) {
        return StatementChoice(
          note: entry.note.trim(),
          categoryId: entry.categoryId,
        );
      }
    }
    return StatementChoice(note: text);
  }

  static String _words(String text) =>
      foldForSearch(text)
          .replaceAll(RegExp(r'[^\p{L}\d]+', unicode: true), ' ')
          .trim();

  /// The entries and transfers of [items] (the chosen ones) on [account], by
  /// their day of booking, so the balances are the bank's.
  static ({
    List<Entry> entries,
    Map<String, ({Entry from, Entry to})> transfers,
  })
  toSave(FinanceState state, Account account, Iterable<StatementItem> items) {
    final entries = <Entry>[];
    final transfers = <String, ({Entry from, Entry to})>{};
    for (final item in items) {
      final line = item.line;
      final rate = state.offeredRate(account.currency, line.booked);
      final other = switch (item.choice.transferAccountId) {
        final id? => state.account(id),
        null => null,
      };
      if (other == null) {
        entries.add(
          Entry(
            id: item.id,
            accountId: account.id!,
            categoryId: item.choice.categoryId,
            type: line.type,
            amount: line.amount.abs(),
            date: line.booked,
            note: item.choice.note.trim(),
            rate: rate?.rate,
            rateSource: rate?.source,
          ),
        );
        continue;
      }
      final out = line.type == EntryType.expense;
      final sides = transferSides(
        from: out ? account : other,
        to: out ? other : account,
        fromAmount: line.amount.abs(),
        date: line.booked,
        note: item.choice.note.trim(),
        main: state.mainCurrency,
        fromRate: rate?.rate,
        fromRateSource: rate?.source,
      );
      // [transferAccounts] only gives the ones that can be.
      if (sides == null) throw StateError('No rate for a transfer');
      transfers[item.id] = (from: sides.from, to: sides.to);
    }
    return (entries: entries, transfers: transfers);
  }
}
