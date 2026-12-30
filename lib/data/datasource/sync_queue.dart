import 'dart:convert' show jsonEncode;

import 'package:powersync/powersync.dart';
import 'package:sqlite_async/sqlite_async.dart';

import 'app_schema.dart';

/// Collects the changes of the synced tables for the upload, by three
/// triggers on each. Off (as in an app that has never synced) there are no
/// triggers and nothing is collected: an ordinary database.
///
/// Pausing the sync leaves it on, so the changes made meanwhile are
/// uploaded later; only leaving the server for good stops it.
class SyncQueue {
  const SyncQueue(this._db);

  final PowerSyncDatabase _db;

  static const List<String> _writes = ['INSERT', 'UPDATE', 'DELETE'];

  static String _trigger(String table, String write) =>
      'sync_${table}_${write.toLowerCase()}';

  Future<bool> get isOn => hasTriggers(_db);

  static Future<bool> hasTriggers(SqliteReadContext db) async =>
      (await db.getAll(
        "SELECT 1 FROM sqlite_master WHERE type = 'trigger' AND name = ?",
        [_trigger(AppSchema.entries, _writes.first)],
      )).isNotEmpty;

  /// Starts collecting. With [uploadExisting] every row there is now is
  /// queued too, parents first; with [deleteExisting] they are deleted
  /// first, only here (the server's come instead of them). Does nothing if
  /// it is on.
  Future<void> start({
    required bool uploadExisting,
    bool deleteExisting = false,
  }) async {
    if (await isOn) return;
    await _db.writeTransaction((tx) async {
      if (deleteExisting) {
        for (final table in AppSchema.synced.keys.toList().reversed) {
          await tx.execute('DELETE FROM $table');
        }
      }
      await createTriggers(tx);
      if (!uploadExisting) return;
      for (final MapEntry(key: table, value: columns)
          in AppSchema.synced.entries) {
        final data = columns.map((c) => "'$c', $c").join(', ');
        await tx.execute(
          'INSERT INTO powersync_crud (op, id, type, data) '
          "SELECT 'PUT', id, '$table', json_object($data) FROM $table "
          'ORDER BY created_at, id',
        );
      }
    });
  }

  /// Stops collecting, and forgets what was collected and the state of the
  /// downloads. The app's own rows stay.
  Future<void> stop() async {
    await _db.writeTransaction(dropTriggers);
    await _db.disconnectAndClear();
  }

  static Future<void> createTriggers(SqliteWriteContext tx) async {
    for (final table in AppSchema.rawTables) {
      for (final write in _writes) {
        await tx.execute(
          'SELECT powersync_create_raw_table_crud_trigger(?, ?, ?)',
          [jsonEncode(table), _trigger(table.name, write), write],
        );
      }
    }
  }

  static Future<void> dropTriggers(SqliteWriteContext tx) async {
    for (final table in AppSchema.synced.keys) {
      for (final write in _writes) {
        await tx.execute('DROP TRIGGER IF EXISTS ${_trigger(table, write)}');
      }
    }
  }
}
