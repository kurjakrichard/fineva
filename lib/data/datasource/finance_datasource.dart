import 'dart:io' show Directory, File;
import 'dart:isolate' show Isolate;
import 'dart:typed_data';

import 'package:path/path.dart' show dirname, join;
import 'package:path_provider/path_provider.dart';
import 'package:powersync/native.dart' show NativePowerSyncOpenFactory;
import 'package:powersync/powersync.dart' show PowerSyncDatabase;
import 'package:sqlite_async/sqlite_async.dart';

import '../../utils/utils.dart';
import '../built_in_categories.dart';
import '../models/models.dart';
import '../row_ids.dart';
import '../sync/sync_conflict.dart';
import 'app_schema.dart';
import 'auto_backups.dart';
import 'database_files.dart';
import 'legacy_database.dart';
import 'sync_queue.dart';

/// PowerSync's connections, with the foreign keys on.
base class _OpenFactory extends NativePowerSyncOpenFactory {
  _OpenFactory({required super.path});

  @override
  List<String> pragmaStatements(SqliteOpenOptions options) => [
    ...super.pragmaStatements(options),
    'PRAGMA foreign_keys = ON',
  ];
}

/// The app's sqlite database ([dbName] in the app support folder), with
/// [AppSchema]'s tables. PowerSync opens it, so it can sync
/// (docs/szinkron_terv.md); until [syncQueue] is started it is an ordinary
/// local database.
///
/// The generic functions ([getAll], [getById], [insert], [update], [delete])
/// work on any table through the models (see [DbModel]); only what a single
/// model can't express (e.g. [accountBalances], [insertProfile]) is written
/// out.
///
/// A saved row is changed in place, only in its changed columns ([_put]),
/// never deleted and inserted again: that would be uploaded as a deletion
/// and a new row, and another device's change of it would be lost.
class FinanceDatasource {
  /// [path] is only set by tests and the seeder, [legacyPath] (the database
  /// from before the sync, converted if there is none at [path]) with it;
  /// [builtIns] by them ([BuiltInCategories.current] if not).
  FinanceDatasource({this._path, this._legacyPath, BuiltInCategories? builtIns})
    : _builtInsGiven = builtIns;

  static const int schemaVersion = AppSchema.version;

  String? _path;
  String? _legacyPath;
  final BuiltInCategories? _builtInsGiven;

  BuiltInCategories get _builtIns =>
      _builtInsGiven ?? BuiltInCategories.current;
  Future<PowerSyncDatabase>? _dbFuture;

  Future<PowerSyncDatabase> get database =>
      // A failed open is not cached: the next call tries again.
      _dbFuture ??= _open().then(
        (db) => db,
        onError: (Object e, StackTrace st) {
          _dbFuture = null;
          Error.throwWithStackTrace(e, st);
        },
      );

  /// The database file.
  Future<String> get path async {
    final path = _path;
    if (path != null) return path;
    final dir = await getApplicationSupportDirectory();
    await Directory(dir.path).create(recursive: true);
    _legacyPath = join(dir.path, legacyDbName);
    return _path = join(dir.path, dbName);
  }

  Future<PowerSyncDatabase> _open() async {
    final path = await this.path;
    final legacy = _legacyPath;
    if (legacy != null &&
        !await File(path).exists() &&
        await File(legacy).exists()) {
      await _convert(legacy, path);
    }
    final db = PowerSyncDatabase.withFactory(
      _OpenFactory(path: path),
      schema: AppSchema.powerSync,
    );
    try {
      await db.initialize();
      await db.writeTransaction((tx) async {
        await _migrate(tx);
        // Every user gets the new built-in categories of their sets.
        await _giveNewBuiltIns(tx);
      });
    } catch (_) {
      await db.close();
      rethrow;
    }
    return db;
  }

  /// Makes the database from the one before the sync. That one stays as it
  /// is; the new one gets its name only when it is complete and checked.
  static Future<void> _convert(String legacy, String path) => Isolate.run(() {
    final converting = '$path.converting';
    convertLegacyDatabase(legacy, converting);
    moveDatabaseFile(converting, path);
  });

  static Future<void> _migrate(SqliteWriteContext tx) async {
    final row = await tx.get('PRAGMA user_version');
    final version = row.values.first! as int;
    if (version == schemaVersion) return;
    if (version > schemaVersion) {
      throw StateError('The database is of a newer version: $version');
    }
    // An upgrade isn't a change to upload, and the triggers have the columns
    // of the tables in them.
    final collecting = version > 0 && await SyncQueue.hasTriggers(tx);
    if (collecting) await SyncQueue.dropTriggers(tx);
    for (final sql in [
      if (version == 0) ...AppSchema.create,
      if (version > 0)
        for (var from = version; from < schemaVersion; from++)
          ...AppSchema.upgrades[from]!,
    ]) {
      await tx.execute(sql);
    }
    if (collecting) await SyncQueue.createTriggers(tx);
    await tx.execute('PRAGMA user_version = $schemaVersion');
  }

  Future<void> close() async {
    final db = _dbFuture;
    _dbFuture = null;
    if (db == null) return;
    try {
      await (await db).close();
    } catch (_) {
      // It was never opened.
    }
  }

  /// Collects the changes for the upload, if started.
  Future<SyncQueue> get syncQueue async => SyncQueue(await database);

  // ---- Rows ----

  static int _lastCreated = 0;

  /// The `created_at` of a new row: now, but always after the one before,
  /// so rows made at once keep their order.
  static int _createdAt() {
    final now = DateTime.now().microsecondsSinceEpoch;
    return _lastCreated = now > _lastCreated ? now : _lastCreated + 1;
  }

  static Future<void> _insert(
    SqliteWriteContext db,
    String table,
    String id,
    Map<String, Object?> row,
  ) async {
    final values = {'id': id, 'created_at': _createdAt(), ...row};
    await db.execute(
      'INSERT INTO $table (${values.keys.join(', ')}) '
      'VALUES (${List.filled(values.length, '?').join(', ')})',
      values.values.toList(),
    );
  }

  /// Saves [row] as the row of [table] with [id]: changes the columns of
  /// the saved one that differ (nothing is uploaded of the others), or
  /// inserts it if there is none.
  static Future<void> _put(
    SqliteWriteContext db,
    String table,
    String id,
    Map<String, Object?> row,
  ) async {
    final saved = await db.getOptional('SELECT * FROM $table WHERE id = ?', [
      id,
    ]);
    if (saved == null) return _insert(db, table, id, row);
    final changed = {
      for (final MapEntry(:key, :value) in row.entries)
        if (saved[key] != value) key: value,
    };
    if (changed.isEmpty) return;
    await db.execute(
      'UPDATE $table SET ${changed.keys.map((c) => '$c = ?').join(', ')} '
      'WHERE id = ?',
      [...changed.values, id],
    );
  }

  /// Whether [table] has a row with [id] of [userId] (a table with
  /// `user_id`).
  static Future<bool> _isTheirs(
    SqliteReadContext db,
    String table,
    String id,
    String userId,
  ) async =>
      await db.getOptional(
        'SELECT 1 FROM $table WHERE id = ? AND user_id = ?',
        [id, userId],
      ) !=
      null;

  static Future<void> _checkTheirs(
    SqliteReadContext db,
    String table,
    String id,
    String userId,
  ) async {
    if (!await _isTheirs(db, table, id, userId)) {
      throw _notTheirs(table, id, userId);
    }
  }

  static StateError _notTheirs(String table, String id, String userId) =>
      StateError('$table $id is not of user $userId');

  // ---- Generic operations ----

  /// Rows of [table] matching [where] (every row if null) as models.
  Future<List<T>> getAll<T extends DbModel>(
    String table,
    T Function(Map<String, Object?> row) fromMap, {
    String? where,
    List<Object?> whereArgs = const [],
    String? orderBy,
  }) async {
    final rows = await (await database).getAll(
      [
        'SELECT * FROM $table',
        if (where != null) 'WHERE $where',
        if (orderBy != null) 'ORDER BY $orderBy',
      ].join(' '),
      whereArgs,
    );
    return rows.map(fromMap).toList();
  }

  /// The row of [table] with [id], null if there is none.
  Future<T?> getById<T extends DbModel>(
    String table,
    String id,
    T Function(Map<String, Object?> row) fromMap,
  ) async {
    final rows = await getAll(table, fromMap, where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : rows.first;
  }

  /// Inserts [item] into [table]; returns the new row's id.
  Future<String> insert(String table, DbModel item) async {
    final id = RowIds.fresh();
    await (await database).writeTransaction(
      (tx) => _insert(tx, table, id, item.toMap()),
    );
    return id;
  }

  /// Saves [item] over its row in [table] (found by its id); a StateError
  /// if there is none. With [userId] only a row of that user (a table with
  /// `user_id`: an account, a category, an invoice, an asset).
  Future<void> update(String table, DbModel item, {String? userId}) async {
    final id = item.id;
    if (id == null) throw ArgumentError('Only a saved row can be updated');
    await (await database).writeTransaction((tx) async {
      if (userId != null) {
        await _checkTheirs(tx, table, id, userId);
      } else {
        await _checkSaved(tx, table, id);
      }
      await _put(tx, table, id, item.toMap());
    });
  }

  static Future<void> _checkSaved(
    SqliteReadContext db,
    String table,
    String id,
  ) async {
    final saved = await db.getOptional('SELECT 1 FROM $table WHERE id = ?', [
      id,
    ]);
    if (saved == null) throw StateError('$table has no $id');
  }

  /// Updates the saved [items] of [table] in one transaction; returns how
  /// many.
  Future<int> updateAll(String table, List<DbModel> items) async {
    if (items.isEmpty) return 0;
    await (await database).writeTransaction((tx) async {
      for (final item in items) {
        final id = item.id;
        if (id == null) throw ArgumentError('Only saved rows can be updated');
        await _checkSaved(tx, table, id);
        await _put(tx, table, id, item.toMap());
      }
    });
    return items.length;
  }

  /// Deletes the row of [table] with [id]. With [userId] only a row of
  /// that user (see [update]); a StateError for another's.
  Future<void> delete(String table, String id, {String? userId}) async =>
      (await database).writeTransaction((tx) async {
        if (userId != null) await _checkTheirs(tx, table, id, userId);
        await tx.execute('DELETE FROM $table WHERE id = ?', [id]);
      });

  // ---- A user's entries: through their accounts ----

  /// A StateError unless [entry]'s account and category (if any) are
  /// [userId]'s.
  static Future<void> _checkEntry(
    SqliteReadContext db,
    Entry entry,
    String userId,
  ) async {
    await _checkTheirs(db, Account.table, entry.accountId, userId);
    final category = entry.categoryId;
    if (category != null) {
      await _checkTheirs(db, EntryCategory.table, category, userId);
    }
  }

  /// A StateError unless the saved entry with [id] is [userId]'s.
  static Future<void> _checkSavedEntry(
    SqliteReadContext db,
    String id,
    String userId,
  ) async {
    final theirs = await db.getOptional(
      '''
      SELECT 1 FROM ${Entry.table} e
      JOIN ${Account.table} a ON a.id = e.account_id
      WHERE e.id = ? AND a.user_id = ?''',
      [id, userId],
    );
    if (theirs == null) throw _notTheirs(Entry.table, id, userId);
  }

  /// Saves [entry] (inserts it without id) of [userId]: on their account,
  /// in their category; a saved one only if it is theirs. Returns its id.
  Future<String> saveEntry(Entry entry, String userId) async =>
      (await database).writeTransaction((tx) async {
        await _checkEntry(tx, entry, userId);
        final id = entry.id;
        if (id != null) await _checkSavedEntry(tx, id, userId);
        final saved = id ?? RowIds.fresh();
        await _put(tx, Entry.table, saved, entry.toMap());
        return saved;
      });

  /// Deletes [userId]'s entry with [id]; a StateError for another's.
  Future<void> deleteEntry(String id, String userId) async =>
      (await database).writeTransaction((tx) async {
        await _checkSavedEntry(tx, id, userId);
        await tx.execute('DELETE FROM ${Entry.table} WHERE id = ?', [id]);
      });

  /// Saves [entries], which are every entry whose [column] (an invoice, a
  /// transfer) is [id]: the ones saved before that aren't among them are
  /// deleted. Each has its id.
  static Future<void> _putEntriesOf(
    SqliteWriteContext tx,
    String column,
    String id,
    Map<String, Entry> entries,
  ) async {
    for (final MapEntry(key: entryId, value: entry) in entries.entries) {
      await _put(tx, Entry.table, entryId, {...entry.toMap(), column: id});
    }
    for (final row in await tx.getAll(
      'SELECT id FROM ${Entry.table} WHERE $column = ?',
      [id],
    )) {
      if (entries.containsKey(row['id'])) continue;
      await tx.execute('DELETE FROM ${Entry.table} WHERE id = ?', [row['id']]);
    }
  }

  // ---- Flat-rate tax ----

  /// Saves the twelve [months] of [year] of [userId] over the ones saved
  /// before, in one transaction.
  Future<void> saveTaxYear(
    String userId,
    int year,
    List<TaxMonth> months,
  ) async {
    if ({for (final m in months) m.month}.length != 12 ||
        months.any((m) => m.year != year)) {
      throw ArgumentError('The twelve months of $year are needed');
    }
    await (await database).writeTransaction((tx) async {
      for (final month in months) {
        await _put(
          tx,
          TaxMonth.table,
          RowIds.taxMonth(userId, year, month.month),
          month.copyWith(userId: userId).toMap(),
        );
      }
    });
  }

  // ---- Users ----

  /// Inserts [profile] as a new user with the built-in categories of its
  /// kind ([BuiltInCategories.forNewUser]); returns its id.
  Future<String> insertProfile(Profile profile) async =>
      (await database).writeTransaction((tx) async {
        final id = RowIds.fresh();
        await _insert(tx, Profile.table, id, profile.toMap());
        for (final category in _builtIns.forNewUser(profile.userType)) {
          await _give(tx, id, category);
        }
        return id;
      });

  /// The id of the user that had the whole number [oldId] in the database
  /// from before the sync; null if there is none.
  Future<String?> convertedProfile(int oldId) async {
    // See [AppSchema.synced]: a converted row's `created_at`.
    final row = await (await database).getOptional(
      'SELECT id FROM ${Profile.table} WHERE created_at = ?',
      [oldId],
    );
    return row?['id'] as String?;
  }

  /// Gives [userId] the built-in categories of [set] they don't have now
  /// (by key; one they deleted again).
  Future<void> addBuiltIns(String userId, BuiltInSet set) async =>
      (await database).writeTransaction((tx) async {
        final rows = await tx.getAll(
          'SELECT system_key FROM ${EntryCategory.table} '
          'WHERE user_id = ? AND system_key IS NOT NULL',
          [userId],
        );
        final have = {for (final row in rows) row['system_key']};
        for (final category in _builtIns.ofSet(set)) {
          if (!have.contains(category.systemKey)) {
            await _give(tx, userId, category);
          }
        }
      });

  /// Adds the built-in [category] to [userId]'s categories, noted as given.
  static Future<void> _give(
    SqliteWriteContext tx,
    String userId,
    EntryCategory category,
  ) async {
    final key = category.systemKey!;
    final id = RowIds.builtInCategory(userId, key);
    // The one they renamed still has the fixed id: another one then.
    final taken = await tx.getOptional(
      'SELECT 1 FROM ${EntryCategory.table} WHERE id = ?',
      [id],
    );
    await _insert(
      tx,
      EntryCategory.table,
      taken == null ? id : RowIds.fresh(),
      category.copyWith(userId: userId).toMap(),
    );
    await _put(
      tx,
      AppSchema.givenCategories,
      RowIds.givenCategory(userId, key),
      {'user_id': userId, 'key': key},
    );
  }

  /// Gives every user the built-in categories of their sets they have never
  /// had ([BuiltInCategories.missing]): the ones added to
  /// assets/categories.json since. At every opening.
  Future<void> _giveNewBuiltIns(SqliteWriteContext tx) async {
    final users = await tx.getAll('SELECT id, user_type FROM ${Profile.table}');
    if (users.isEmpty) return;
    final given = <String, Set<String>>{};
    for (final row in await tx.getAll(
      'SELECT user_id, key FROM ${AppSchema.givenCategories}',
    )) {
      (given[row['user_id'] as String] ??= {}).add(row['key'] as String);
    }
    for (final user in users) {
      final id = user['id'] as String;
      final type = UserType.values.asNameMap()[user['user_type']];
      if (type == null) continue;
      for (final category in _builtIns.missing(type, given[id] ?? const {})) {
        await _give(tx, id, category);
      }
    }
  }

  // ---- Invoices ----

  /// The order of the revenue record (the payments of a user's outgoing
  /// invoices, each year apart): by the day received, then the invoice's
  /// fulfillment and number, then as recorded. The sorszám follows it.
  static const String revenueOrder =
      'p.date, i.fulfillment_date, i.number, p.created_at, p.id';

  /// Saves [invoice] (inserts it without id) with its payments and
  /// [entries] booking them (see [saveInvoices]); returns its id. The saved
  /// entries with the ids [replaced], recorded by themselves before the
  /// invoice, are deleted in the same transaction: [entries] have them now.
  Future<String> saveInvoice(
    Invoice invoice,
    List<Entry> entries, {
    Set<String> replaced = const {},
  }) async => (await database).writeTransaction((tx) async {
    final userId = invoice.userId!;
    for (final id in replaced) {
      await _checkSavedEntry(tx, id, userId);
      await tx.execute('DELETE FROM ${Entry.table} WHERE id = ?', [id]);
    }
    final id = await _saveInvoice(tx, invoice, entries);
    await renumber(tx, userId);
    return id;
  });

  /// Saves [invoices] (each inserted without id) in one transaction: each
  /// with its payments (a saved one updated, one of another invoice of the
  /// user moved here, one without id or with one not saved yet inserted,
  /// the others deleted) and exactly the entries booking them; then
  /// renumbers the revenue record ([renumber]). A payment moved to another
  /// invoice: that one first, then the one it leaves. Returns their ids.
  ///
  /// Each invoice must be its user's (`invoice.userId`), the entries on
  /// their accounts, each with its payment and the id fixed by it (as
  /// `invoiceEntries` makes them).
  Future<List<String>> saveInvoices(
    List<(Invoice, List<Entry>)> invoices,
  ) async => (await database).writeTransaction((tx) async {
    final ids = [
      for (final (invoice, entries) in invoices)
        await _saveInvoice(tx, invoice, entries),
    ];
    for (final userId in {for (final (i, _) in invoices) i.userId!}) {
      await renumber(tx, userId);
    }
    return ids;
  });

  static Future<String> _saveInvoice(
    SqliteWriteContext tx,
    Invoice invoice,
    List<Entry> entries,
  ) async {
    final userId = invoice.userId!;
    final paymentIds = {for (final p in invoice.payments) p.id};
    for (final entry in entries) {
      if (entry.id == null ||
          entry.paymentId == null ||
          !paymentIds.contains(entry.paymentId)) {
        throw ArgumentError('An entry of no payment of ${invoice.number}');
      }
      await _checkEntry(tx, entry, userId);
    }
    final savedId = invoice.id;
    if (savedId != null) {
      await _checkTheirs(tx, Invoice.table, savedId, userId);
    }
    final id = savedId ?? RowIds.fresh();
    await _put(tx, Invoice.table, id, invoice.toMap());

    final kept = <String>{};
    for (final payment in invoice.payments) {
      final paymentId = payment.id ?? RowIds.fresh();
      final owner = await tx.getOptional(
        '''
        SELECT i.user_id FROM ${InvoicePayment.table} p
        JOIN ${Invoice.table} i ON i.id = p.invoice_id
        WHERE p.id = ?''',
        [paymentId],
      );
      if (owner != null && owner['user_id'] != userId) {
        throw _notTheirs(InvoicePayment.table, paymentId, userId);
      }
      final row = payment.copyWith(invoiceId: id).toMap();
      await _put(tx, InvoicePayment.table, paymentId, row);
      kept.add(paymentId);
    }
    for (final row in await tx.getAll(
      'SELECT id FROM ${InvoicePayment.table} WHERE invoice_id = ?',
      [id],
    )) {
      if (kept.contains(row['id'])) continue;
      // Its entries with it (cascade).
      await tx.execute('DELETE FROM ${InvoicePayment.table} WHERE id = ?', [
        row['id'],
      ]);
    }
    await _putEntriesOf(tx, 'invoice_id', id, {
      for (final entry in entries) entry.id!: entry,
    });
    return id;
  }

  /// Deletes [userId]'s invoice with [id] (its payments and entries with
  /// it), then renumbers the revenue record; a StateError for another's.
  Future<void> deleteInvoice(String id, String userId) async =>
      (await database).writeTransaction((tx) async {
        await _checkTheirs(tx, Invoice.table, id, userId);
        // Its payments and entries with it (cascade).
        await tx.execute('DELETE FROM ${Invoice.table} WHERE id = ?', [id]);
        await renumber(tx, userId);
      });

  /// Numbers [userId]'s revenue record again, each year apart, in date
  /// order ([revenueOrder]): every payment of an outgoing invoice whose
  /// sorszám isn't its place gets it, one of an incoming invoice none. The
  /// payments can be recorded in any order (bank by bank): the numbers end
  /// up right. The numbers don't sync: each device counts them, after a
  /// download too.
  static Future<void> renumber(SqliteWriteContext db, String userId) async {
    final rows = await db.getAll(
      '''
      SELECT p.id, p.record_number AS old,
        ROW_NUMBER() OVER (
          PARTITION BY substr(p.date, 1, 4)
          ORDER BY $revenueOrder) AS n
      FROM ${InvoicePayment.table} p
      JOIN ${Invoice.table} i ON i.id = p.invoice_id
      WHERE i.direction = '${InvoiceDirection.outgoing.name}'
        AND i.user_id = ?''',
      [userId],
    );
    for (final row in rows) {
      if (row['old'] == row['n']) continue;
      await db.execute(
        'UPDATE ${InvoicePayment.table} SET record_number = ? WHERE id = ?',
        [row['n'], row['id']],
      );
    }
    // Not in the record: an incoming invoice's (one made incoming).
    await db.execute(
      '''
      UPDATE ${InvoicePayment.table} SET record_number = NULL
      WHERE record_number IS NOT NULL AND invoice_id IN (
        SELECT id FROM ${Invoice.table} WHERE user_id = ? AND direction != ?)''',
      [userId, InvoiceDirection.outgoing.name],
    );
  }

  /// [renumber]s every user's: after a download.
  Future<void> renumberAll() async =>
      (await database).writeTransaction((tx) async {
        for (final row in await tx.getAll('SELECT id FROM ${Profile.table}')) {
          await renumber(tx, row['id'] as String);
        }
      });

  /// The payments of [userId]'s invoices, in the order paid.
  Future<List<InvoicePayment>> getPayments(String userId) async {
    final rows = await (await database).getAll(
      '''
      SELECT p.* FROM ${InvoicePayment.table} p
      JOIN ${Invoice.table} i ON i.id = p.invoice_id
      WHERE i.user_id = ?
      ORDER BY p.date, p.created_at, p.id''',
      [userId],
    );
    return rows.map(InvoicePayment.fromMap).toList();
  }

  // ---- Transfers ----

  /// Saves a transfer of [userId] (a new one without [id]) as its two
  /// sides, [from] and [to], over the ones saved before; returns its id.
  Future<String> saveTransfer(
    String? id,
    String userId,
    Entry from,
    Entry to,
  ) async => (await database).writeTransaction((tx) async {
    // Both sides on the user's accounts; a saved one theirs.
    await _checkEntry(tx, from, userId);
    await _checkEntry(tx, to, userId);
    final transferId = id ?? RowIds.fresh();
    if (id == null) {
      await _insert(tx, AppSchema.transfers, transferId, {'user_id': userId});
    } else {
      await _checkTheirs(tx, AppSchema.transfers, id, userId);
    }
    await _putEntriesOf(tx, 'transfer_id', transferId, {
      RowIds.transferSide(transferId): from,
      RowIds.transferSide(transferId, to: true): to,
    });
    return transferId;
  });

  /// Saves what was chosen of a bank's statement for [userId], in one
  /// transaction: [entries] with their ids, and [transfers] by id
  /// (`RowIds.statementItem`). One that is there already stays as it is.
  /// Returns how many are new.
  Future<int> saveStatement(
    String userId,
    List<Entry> entries,
    Map<String, ({Entry from, Entry to})> transfers,
  ) async => (await database).writeTransaction((tx) async {
    Future<bool> isNew(String table, String id) async =>
        await tx.getOptional('SELECT 1 FROM $table WHERE id = ?', [id]) == null;
    var saved = 0;
    for (final entry in entries) {
      await _checkEntry(tx, entry, userId);
      if (!await isNew(Entry.table, entry.id!)) continue;
      await _insert(tx, Entry.table, entry.id!, entry.toMap());
      saved++;
    }
    for (final MapEntry(key: id, value: sides) in transfers.entries) {
      await _checkEntry(tx, sides.from, userId);
      await _checkEntry(tx, sides.to, userId);
      if (!await isNew(AppSchema.transfers, id)) continue;
      await _insert(tx, AppSchema.transfers, id, {'user_id': userId});
      await _putEntriesOf(tx, 'transfer_id', id, {
        RowIds.transferSide(id): sides.from,
        RowIds.transferSide(id, to: true): sides.to,
      });
      saved++;
    }
    return saved;
  });

  /// Deletes [userId]'s transfer with [id], both its sides; a StateError
  /// for another's.
  Future<void> deleteTransfer(String id, String userId) =>
      delete(AppSchema.transfers, id, userId: userId);

  // ---- Exchange rates ----

  /// Every rate: the ones typed in and the downloaded ones (without id).
  Future<List<ExchangeRate>> getRates() async {
    final rows = await (await database).getAll('''
      SELECT id, 'manual' AS source, date, currency, base, rate
      FROM ${AppSchema.manualRates}
      UNION ALL
      SELECT NULL, source, date, currency, base, rate
      FROM ${AppSchema.exchangeRates}''');
    return rows.map(ExchangeRate.fromMap).toList();
  }

  /// Saves [rates]: a rate of the same source, currency, base and day is
  /// replaced. The ones typed in go to their own table, which syncs.
  /// Returns how many.
  Future<int> saveRates(List<ExchangeRate> rates) async {
    if (rates.isEmpty) return 0;
    final downloaded = <List<Object?>>[];
    await (await database).writeTransaction((tx) async {
      for (final rate in rates) {
        final row = rate.toMap();
        if (rate.source != RateSource.manual) {
          downloaded.add([
            for (final c in ['source', 'date', 'currency', 'base', 'rate'])
              row[c],
          ]);
          continue;
        }
        final id = RowIds.manualRate(
          rate.currency.code,
          rate.base.code,
          row['date']! as String,
        );
        await _put(tx, AppSchema.manualRates, id, row..remove('source'));
      }
      if (downloaded.isEmpty) return;
      await tx.executeBatch(
        'INSERT OR REPLACE INTO ${AppSchema.exchangeRates} '
        '(source, date, currency, base, rate) VALUES (?, ?, ?, ?, ?)',
        downloaded,
      );
    });
    return rates.length;
  }

  /// Deletes [rate], one typed in.
  Future<void> deleteRate(ExchangeRate rate) =>
      delete(AppSchema.manualRates, rate.id!);

  /// The last day with a downloaded rate of [source] for each currency.
  Future<Map<Currency, DateTime>> lastRateDays(RateSource source) =>
      _rateDays(source, 'MAX');

  /// The day of the first downloaded rate of each currency of [source].
  Future<Map<Currency, DateTime>> firstRateDays(RateSource source) =>
      _rateDays(source, 'MIN');

  Future<Map<Currency, DateTime>> _rateDays(
    RateSource source,
    String aggregate,
  ) async {
    final rows = await (await database).getAll(
      'SELECT currency, $aggregate(date) AS day '
      'FROM ${AppSchema.exchangeRates} WHERE source = ? GROUP BY currency',
      [source.name],
    );
    return {
      for (final row in rows)
        Currency.fromCode(row['currency'] as String): DateTime.parse(
          row['day'] as String,
        ),
    };
  }

  /// What every user needs rates for: the currencies of the accounts and
  /// invoices and the main currencies, and the first day of an entry or
  /// invoice (null without any).
  Future<({Set<Currency> currencies, DateTime? firstDay})> rateNeeds() async {
    final db = await database;
    final rows = await db.getAll('''
      SELECT currency AS code FROM ${Account.table}
      UNION SELECT currency FROM ${Invoice.table}
      UNION SELECT main_currency FROM ${Profile.table}''');
    final first = await db.getAll('''
      SELECT MIN(day) AS day FROM (
        SELECT MIN(date) AS day FROM ${Entry.table}
        UNION ALL SELECT MIN(fulfillment_date) FROM ${Invoice.table})''');
    final day = first.first['day'] as String?;
    return (
      currencies: {
        for (final row in rows) Currency.fromCode(row['code'] as String),
      },
      firstDay: day == null ? null : DateTime.parse(day),
    );
  }

  // ---- Queries ----

  /// Balance of every account of the user with [userId] by id: the sum of
  /// its entries (the opening one too), income added, expenses taken.
  Future<Map<String, int>> accountBalances(String userId) async {
    final rows = await (await database).getAll(
      '''
      SELECT a.id, COALESCE(SUM(
               CASE e.type WHEN '${EntryType.income.name}' THEN e.amount
                           ELSE -e.amount END), 0) AS balance
      FROM ${Account.table} a
      LEFT JOIN ${Entry.table} e ON e.account_id = a.id
      WHERE a.user_id = ?
      GROUP BY a.id''',
      [userId],
    );
    return {for (final row in rows) row['id'] as String: row['balance'] as int};
  }

  /// Number of entries on the account with [accountId].
  Future<int> entryCount(String accountId) async {
    final rows = await (await database).getAll(
      'SELECT COUNT(*) AS n FROM ${Entry.table} WHERE account_id = ?',
      [accountId],
    );
    return rows.first['n'] as int;
  }

  // ---- Conflicts of the sync ----

  /// The changes the server didn't apply, the oldest first, each compared
  /// with the rows there are now.
  Future<List<SyncConflict>> getConflicts() async =>
      (await database).readTransaction((tx) async {
        final rows = await tx.getAll(
          'SELECT * FROM ${AppSchema.syncConflicts} ORDER BY created_at, id',
        );
        return [for (final row in rows) await _conflict(tx, row)];
      });

  static Future<SyncConflict> _conflict(
    SqliteReadContext db,
    Map<String, Object?> row,
  ) async => SyncConflict(
    id: row['id']! as String,
    madeAt: DateTime.fromMicrosecondsSinceEpoch(row['created_at']! as int),
    refused: row['kind'] == 'refused',
    rows: await conflictRows(
      row['changes']! as String,
      (table, id) => db.getOptional('SELECT * FROM $table WHERE id = ?', [id]),
    ),
  );

  /// Makes the rows of the conflict with [id] what its changes wanted, over
  /// the ones there are now, all or nothing; they are uploaded as any other
  /// change. Throws if they can't be: what they refer to is deleted, or an
  /// account to delete has other entries by now.
  Future<void> applyConflict(String id) async =>
      (await database).writeTransaction((tx) async {
        final saved = await tx.get(
          'SELECT * FROM ${AppSchema.syncConflicts} WHERE id = ?',
          [id],
        );
        final rows = (await _conflict(tx, saved)).rows;
        List<ConflictRow> of(String table) => [
          for (final row in rows)
            if (row.table == table && row.differs) row,
        ];
        for (final table in AppSchema.synced.keys) {
          for (final row in of(table)) {
            final changed = row.changed;
            if (changed == null) continue;
            // When it was made doesn't change.
            if (row.current != null) changed.remove('created_at');
            await _put(tx, table, row.id, changed);
          }
        }
        final profileGoes = of(Profile.table).any((r) => r.changed == null);
        for (final table in AppSchema.synced.keys.toList().reversed) {
          for (final row in of(table)) {
            if (row.changed != null) continue;
            if (table == Account.table && !profileGoes) {
              // As in the app: only one without entries is deleted.
              final entry = await tx.getOptional(
                'SELECT 1 FROM ${Entry.table} WHERE account_id = ?',
                [row.id],
              );
              if (entry != null) throw StateError('${row.id} has entries');
            }
            await tx.execute('DELETE FROM $table WHERE id = ?', [row.id]);
          }
        }
        for (final row in await tx.getAll('SELECT id FROM ${Profile.table}')) {
          await renumber(tx, row['id'] as String);
        }
      });

  // ---- Backup ----

  /// A copy of the whole database (every user) as the bytes of a file; the
  /// state of the sync isn't in it.
  Future<Uint8List> backup() async {
    await database;
    final path = await this.path;
    final copy = '$path.backup';
    return Isolate.run(() {
      deleteDatabaseFile(copy);
      try {
        copyDatabase(path, copy);
        return File(copy).readAsBytesSync();
      } finally {
        deleteDatabaseFile(copy);
      }
    });
  }

  /// The backups the app makes by itself, next to the database.
  Future<AutoBackups> get autoBackups async =>
      AutoBackups(join(dirname(await path), 'backups'));

  /// Replaces the whole database with a [backup]. An older backup is
  /// upgraded, one from before the sync converted. The replaced database is
  /// kept next to it as `<name>.previous` until the next restore. The sync
  /// is off after it: nothing of the restored data is queued.
  ///
  /// Throws a [BackupException] if [bytes] isn't a Fineva database or is
  /// from a newer version; the data stays as it was then.
  Future<void> restore(Uint8List bytes) async {
    final dbPath = await path;
    final restored = '$dbPath.restore';
    final previous = '$dbPath.previous';
    await Isolate.run(() {
      deleteDatabaseFile(restored);
      try {
        File(restored).writeAsBytesSync(bytes, flush: true);
        prepareBackup(restored);
      } catch (_) {
        deleteDatabaseFile(restored);
        rethrow;
      }
    });
    await close();
    if (await File(dbPath).exists()) moveDatabaseFile(dbPath, previous);
    moveDatabaseFile(restored, dbPath);
    try {
      await database; // opens and upgrades it
    } catch (_) {
      // Back to the replaced one.
      await close();
      deleteDatabaseFile(dbPath);
      if (await File(previous).exists()) moveDatabaseFile(previous, dbPath);
      rethrow;
    }
  }
}
