import 'package:sqlite3/sqlite3.dart';

import '../row_ids.dart';
import 'app_schema.dart';
import 'database_files.dart';
import 'legacy_schema.dart';

/// The conversion of an old database gave another result than the old one.
class ConversionException implements Exception {
  const ConversionException(this.message);

  final String message;

  @override
  String toString() => 'ConversionException($message)';
}

/// Makes a database of today's schema in the new file [target] from the old
/// one in [source] (any of [LegacySchema]'s versions), which isn't changed.
/// Checks the result; if anything fails, [target] is deleted and an
/// exception thrown.
///
/// The old whole number ids become UUIDs (the fixed ones of `RowIds` where
/// a row has one), and stay as the rows' `created_at`: the order of the
/// rows is the same.
void convertLegacyDatabase(String source, String target) {
  // Brought to the last old version in a copy.
  final upgraded = '$target.legacy';
  deleteDatabaseFile(upgraded);
  deleteDatabaseFile(target);
  try {
    final original = sqlite3.open(source);
    try {
      original.execute('VACUUM INTO ?', [upgraded]);
    } finally {
      original.close();
    }
    final old = sqlite3.open(upgraded);
    try {
      LegacySchema.upgrade(old, old.userVersion);
      final db = sqlite3.open(target);
      try {
        db.execute('PRAGMA foreign_keys = ON');
        AppSchema.create.forEach(db.execute);
        db.execute('BEGIN');
        _Conversion(old, db)
          ..copy()
          ..check();
        db
          ..userVersion = AppSchema.version
          ..execute('COMMIT');
      } finally {
        db.close();
      }
    } finally {
      old.close();
    }
  } catch (_) {
    deleteDatabaseFile(target);
    rethrow;
  } finally {
    deleteDatabaseFile(upgraded);
  }
}

class _Conversion {
  _Conversion(this._old, this._new);

  final Database _old;
  final Database _new;

  /// Old id → new id, by table.
  final Map<String, Map<int, String>> _ids = {};

  /// How many rows should be in each table.
  final Map<String, int> _counts = {};

  /// Copies the rows of [table], [query]'s if given (in the order of their
  /// ids), each with the id [idOf] gives (a new one if null) and the
  /// references in [references] (column → table) changed to the new ids; a
  /// row with a missing one that is [required] is left out: it belongs to
  /// no user, the app never showed it. [extra] gives the new columns.
  void _copy(
    String table, {
    String? query,
    Map<String, String> references = const {},
    String? required,
    String? Function(Row row)? idOf,
    Map<String, Object?> Function(Row row)? extra,
  }) {
    final ids = _ids[table] = {};
    final used = <String>{};
    final columns = AppSchema.allColumns[table]!;
    final insert = _new.prepare(
      'INSERT INTO $table (${columns.join(', ')}) '
      'VALUES (${List.filled(columns.length, '?').join(', ')})',
    );
    try {
      for (final row in _old.select(
        query ?? 'SELECT * FROM $table ORDER BY id',
      )) {
        final values = <String, Object?>{...row};
        for (final MapEntry(key: column, value: parent) in references.entries) {
          values[column] = _ids[parent]![row[column]];
        }
        if (required != null && values[required] == null) continue;
        final fixed = idOf?.call(row);
        // Two rows that would have the same fixed id: the first has it.
        final id = fixed != null && used.add(fixed) ? fixed : RowIds.fresh();
        final oldId = row['id'] as int;
        ids[oldId] = id;
        values
          ..['id'] = id
          ..['created_at'] = oldId
          ..addAll(extra?.call(row) ?? const {});
        insert.execute([for (final column in columns) values[column]]);
      }
    } finally {
      insert.close();
    }
    _counts[table] = ids.length;
  }

  void copy() {
    const byUser = {'user_id': AppSchema.profiles};
    String user(Row row) => _ids[AppSchema.profiles]![row['user_id']] ?? '';
    _copy(AppSchema.profiles);
    _copy(AppSchema.accounts, references: byUser, required: 'user_id');
    _copy(
      AppSchema.categories,
      references: byUser,
      required: 'user_id',
      idOf: (row) => switch (row['system_key']) {
        final String key => RowIds.builtInCategory(user(row), key),
        _ => null,
      },
    );
    _copy(
      AppSchema.givenCategories,
      query: 'SELECT rowid AS id, * FROM given_categories ORDER BY rowid',
      references: byUser,
      required: 'user_id',
      idOf: (row) => RowIds.givenCategory(user(row), row['key'] as String),
    );
    _copy(AppSchema.transfers, references: byUser, required: 'user_id');
    _copy(
      AppSchema.invoices,
      references: const {
        ...byUser,
        'paid_account_id': AppSchema.accounts,
        'category_id': AppSchema.categories,
      },
      required: 'user_id',
    );
    _copy(
      AppSchema.invoicePayments,
      references: const {'invoice_id': AppSchema.invoices},
      required: 'invoice_id',
    );
    final booked = _bookedPayments();
    _copy(
      AppSchema.entries,
      references: const {
        'account_id': AppSchema.accounts,
        'category_id': AppSchema.categories,
        'invoice_id': AppSchema.invoices,
        'transfer_id': AppSchema.transfers,
      },
      required: 'account_id',
      idOf: (row) {
        if (booked[row['id']] case (final payment, final vat)) {
          return RowIds.paymentEntry(payment, vat: vat);
        }
        final transfer = _ids[AppSchema.transfers]![row['transfer_id']];
        return transfer == null
            ? null
            : RowIds.transferSide(transfer, to: row['type'] == 'income');
      },
      extra: (row) => {'payment_id': booked[row['id']]?.$1},
    );
    _copy(AppSchema.assets, references: byUser, required: 'user_id');
    _copy(
      AppSchema.taxMonths,
      references: byUser,
      required: 'user_id',
      idOf: (row) =>
          RowIds.taxMonth(user(row), row['year'] as int, row['month'] as int),
    );
    _copy(
      AppSchema.manualRates,
      query:
          'SELECT id, date, currency, base, rate FROM exchange_rates '
          "WHERE source = 'manual' ORDER BY id",
      idOf: (row) => RowIds.manualRate(
        row['currency'] as String,
        row['base'] as String,
        row['date'] as String,
      ),
    );
    final insert = _new.prepare(
      'INSERT INTO ${AppSchema.exchangeRates} '
      '(source, date, currency, base, rate) VALUES (?, ?, ?, ?, ?)',
    );
    final downloaded = _old.select(
      'SELECT source, date, currency, base, rate FROM exchange_rates '
      "WHERE source != 'manual'",
    );
    for (final row in downloaded) {
      insert.execute(row.values);
    }
    insert.close();
    _counts[AppSchema.exchangeRates] = downloaded.length;
  }

  /// Which payment (new id) each invoice entry (old id) books, and whether
  /// its VAT: not stored before. An invoice's entries were made in the
  /// order of its payments, on their days: one for each, or two (the net
  /// amount, then the VAT). An entry that fits neither stays without a
  /// payment; the next saving of its invoice replaces it.
  Map<int, (String, bool)> _bookedPayments() {
    Map<(int, String), List<int>> byDay(String table) {
      final result = <(int, String), List<int>>{};
      for (final row in _old.select(
        'SELECT id, invoice_id, date FROM $table '
        'WHERE invoice_id IS NOT NULL ORDER BY id',
      )) {
        final day = (row['invoice_id'] as int, row['date'] as String);
        (result[day] ??= []).add(row['id'] as int);
      }
      return result;
    }

    final payments = byDay('invoice_payments');
    final booked = <int, (String, bool)>{};
    for (final MapEntry(key: day, value: entries) in byDay('entries').entries) {
      final paid = payments[day] ?? const [];
      if (paid.isEmpty || entries.length % paid.length != 0) continue;
      final each = entries.length ~/ paid.length;
      if (each > 2) continue;
      for (final (i, entry) in entries.indexed) {
        final payment = _ids[AppSchema.invoicePayments]![paid[i ~/ each]];
        if (payment != null) booked[entry] = (payment, i % each == 1);
      }
    }
    return booked;
  }

  /// The rows are all there, the balances and the invoices' sums are the
  /// same, and every reference is to a row.
  void check() {
    for (final MapEntry(key: table, value: count) in _counts.entries) {
      final copied = _new.select('SELECT COUNT(*) FROM $table').single.values;
      if (copied.single != count) {
        throw ConversionException('$table: ${copied.single} of $count rows');
      }
    }
    _compare(
      'balances',
      AppSchema.accounts,
      'SELECT a.id, SUM(CASE e.type WHEN \'income\' THEN e.amount '
          'ELSE -e.amount END), COUNT(e.id) '
          'FROM accounts a LEFT JOIN entries e ON e.account_id = a.id '
          'GROUP BY a.id',
    );
    _compare(
      'invoices',
      AppSchema.invoices,
      'SELECT i.id, i.net_amount + i.vat_amount, SUM(p.amount), '
          'GROUP_CONCAT(p.record_number) '
          'FROM invoices i LEFT JOIN (SELECT * FROM invoice_payments '
          'ORDER BY record_number) p ON p.invoice_id = i.id GROUP BY i.id',
    );
    final orphans = _new.select('PRAGMA foreign_key_check');
    if (orphans.isNotEmpty) {
      throw ConversionException('References to nothing: $orphans');
    }
  }

  /// [query] gives the same for every row of [table] (its id first) in both
  /// databases.
  void _compare(String what, String table, String query) {
    final now = {
      for (final row in _new.select(query))
        row.values.first: row.values.skip(1).join(' '),
    };
    for (final row in _old.select(query)) {
      final id = _ids[table]![row.values.first];
      if (id == null) continue; // of no user
      final before = row.values.skip(1).join(' ');
      if (now[id] != before) {
        throw ConversionException('$what: ${now[id]} instead of $before');
      }
    }
  }
}
