import 'dart:io' show File;

import 'package:sqlite3/sqlite3.dart';

import 'app_schema.dart';
import 'legacy_database.dart';
import 'legacy_schema.dart';

/// Why a file can't be restored (see `FinanceDatasource.restore`).
enum BackupError {
  /// Not a Fineva database, or a damaged one.
  invalid,

  /// Made by a newer Fineva, with a schema this one doesn't know.
  newer,
}

class BackupException implements Exception {
  const BackupException(this.error, [this.cause]);

  final BackupError error;
  final Object? cause;

  @override
  String toString() => 'BackupException(${error.name}, $cause)';
}

// Everything here works on whole files, synchronously: run it in an isolate.

/// Writes a copy of the open database [source] to the new file [target]:
/// the app's own tables only, without the state of the sync (its queue and
/// triggers would carry on from an old point after a restore).
void copyDatabase(String source, String target) {
  final db = sqlite3.open(target);
  try {
    AppSchema.create.forEach(db.execute);
    db
      ..userVersion = AppSchema.version
      ..execute('ATTACH ? AS source', [source])
      ..execute('BEGIN');
    for (final MapEntry(key: table, value: columns)
        in AppSchema.allColumns.entries) {
      final names = columns.join(', ');
      db.execute(
        'INSERT INTO main.$table ($names) SELECT $names FROM source.$table',
      );
    }
    db
      ..execute('COMMIT')
      ..execute('DETACH source');
  } finally {
    db.close();
  }
}

/// Makes the backup in [file] one that can be opened, in place: one from
/// before the sync is converted. A [BackupException] if it isn't a Fineva
/// database, or is a newer one.
void prepareBackup(String file) {
  final version = _checkBackup(file);
  if (version > LegacySchema.version) return;
  final converted = '$file.converted';
  try {
    convertLegacyDatabase(file, converted);
    deleteDatabaseFile(file);
    File(converted).renameSync(file);
  } finally {
    deleteDatabaseFile(converted);
  }
}

/// The schema version of the Fineva database in [file].
int _checkBackup(String file) {
  final Database db;
  try {
    db = sqlite3.open(file, mode: OpenMode.readOnly);
  } catch (e) {
    throw BackupException(BackupError.invalid, e);
  }
  try {
    final int version;
    final Set<Object?> tables;
    try {
      final check = db.select('PRAGMA quick_check');
      if (check.first.values.first != 'ok') {
        throw BackupException(BackupError.invalid, check);
      }
      version = db.userVersion;
      tables = {
        for (final row in db.select(
          "SELECT name FROM sqlite_master WHERE type = 'table'",
        ))
          row['name'],
      };
    } on SqliteException catch (e) {
      // Not a database at all.
      throw BackupException(BackupError.invalid, e);
    }
    if (version > AppSchema.version) {
      throw BackupException(BackupError.newer, version);
    }
    final needed = version > LegacySchema.version
        ? AppSchema.allColumns.keys
        // Every Fineva database has had these.
        : const ['accounts', 'categories', 'entries'];
    if (version < 1 || !tables.containsAll(needed)) {
      throw BackupException(BackupError.invalid, tables);
    }
    return version;
  } finally {
    db.close();
  }
}

/// The files SQLite may keep next to a database.
const List<String> _companions = ['-wal', '-shm', '-journal'];

/// Deletes the database [path], if there is one.
void deleteDatabaseFile(String path) {
  for (final name in [path, for (final c in _companions) '$path$c']) {
    final file = File(name);
    if (file.existsSync()) file.deleteSync();
  }
}

/// Renames the closed database [from] to [to], replacing that one.
void moveDatabaseFile(String from, String to) {
  deleteDatabaseFile(to);
  // The changes not yet in the file first: never the file without them.
  for (final companion in _companions) {
    final file = File('$from$companion');
    if (file.existsSync()) file.renameSync('$to$companion');
  }
  File(from).renameSync(to);
}
