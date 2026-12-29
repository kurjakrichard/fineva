import 'dart:async';

import 'package:powersync/powersync.dart';

import '../datasource/app_schema.dart';
import '../datasource/database_files.dart';
import 'sync_connector.dart';

/// The users (id and name) the account has on the server, before anything
/// is synced: downloaded into a database of its own at [path], deleted
/// afterwards. Throws if there is no connection.
Future<Map<String, String>> serverUsers(
  SyncConnector connector,
  String path, {
  Duration timeout = const Duration(minutes: 1),
}) async {
  deleteDatabaseFile(path);
  final db = PowerSyncDatabase(
    schema: const Schema([
      Table(AppSchema.profiles, [Column.text('name')]),
    ]),
    path: path,
  );
  try {
    await db.initialize();
    final synced = db.statusStream
        .firstWhere((s) => s.hasSynced == true || s.downloadError != null)
        .timeout(timeout);
    await db.connect(
      connector: ConnectRequest.downloadOnly(
        endpoint: connector.server.downloadUrl,
        authenticator: connector,
      ),
    );
    final status = await synced;
    if (status.hasSynced != true) throw status.downloadError!;
    return {
      for (final row in await db.getAll(
        'SELECT id, name FROM ${AppSchema.profiles}',
      ))
        row['id'] as String: row['name'] as String? ?? '',
    };
  } finally {
    await db.close();
    deleteDatabaseFile(path);
  }
}
