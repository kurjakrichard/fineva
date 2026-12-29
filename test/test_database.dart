import 'dart:io';

import 'package:fineva/data/data_export.dart';
import 'package:path/path.dart' as p;

/// A datasource on a new, empty database in a temp folder. [dispose] closes
/// it and deletes the folder.
class TestDatabase {
  TestDatabase._(this._dir)
    : path = p.join(_dir.path, 'test.db'),
      legacyPath = p.join(_dir.path, 'legacy.db') {
    datasource = open();
  }

  static Future<TestDatabase> create() async =>
      TestDatabase._(await Directory.systemTemp.createTemp('fineva_test'));

  final Directory _dir;

  /// The database file (created on the datasource's first use).
  final String path;

  /// Where a test can put a database from before the sync.
  final String legacyPath;
  late final FinanceDatasource datasource;

  /// Another datasource on the same files; close the one before first.
  FinanceDatasource open({BuiltInCategories? builtIns}) =>
      FinanceDatasource(path: path, legacyPath: legacyPath, builtIns: builtIns);

  Future<void> dispose() async {
    await datasource.close();
    await _dir.delete(recursive: true);
  }
}
