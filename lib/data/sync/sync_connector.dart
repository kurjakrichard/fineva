import 'dart:convert' show jsonEncode;
import 'dart:math' show min;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:powersync/powersync.dart';

import '../row_ids.dart';
import 'sync_server.dart';

/// Connects PowerSync to the [server]: gives it the token for the
/// downloads, and uploads what the device changed.
class SyncConnector implements Authenticator, MutationUploader {
  SyncConnector(this.server, {required this.accountId, required this.queueId});

  final SyncServer server;

  /// The only account this device's changes may go to.
  final String accountId;

  /// Of this device's queue, new at every switching on (see [uploadId]).
  final String queueId;

  /// The most rows sent at once of the data there was when the sync was
  /// switched on: that is one transaction, too much for one request.
  static const int partSize = 500;

  void _checkAccount() {
    // PowerSync uploads without a token too.
    if (server.account?.id != accountId) {
      throw StateError('Not signed in with the account of this device');
    }
  }

  @override
  Future<String> resolveCredentials(Future<void> abortSignal) async {
    _checkAccount();
    return server.token();
  }

  @override
  void invalidateCredentials() => server.renewToken();

  /// Uploads the next transaction. If it throws, PowerSync keeps it and
  /// tries again later.
  ///
  /// One the server didn't apply (a conflict) is taken off the queue too:
  /// the server keeps it for the user to decide, and PowerSync puts back
  /// the server's rows here with the next download.
  @override
  Future<void> upload(PowerSyncDatabase db, Future<void> abortSignal) async {
    final transaction = await db.getNextCrudTransaction();
    if (transaction == null) return;
    for (final changes in parts(transaction.crud)) {
      _checkAccount();
      final id = uploadId(queueId, transaction.transactionId, changes);
      final answer = await server.upload(id, changes);
      if (answer != UploadAnswer.applied) {
        debugPrint('Upload $id of ${changes.length} rows: ${answer.name}');
      }
    }
    await transaction.complete();
  }

  /// [crud] as the server takes it: in one, except a big one of only new
  /// rows (parents first, so a part never refers to a later one). A new
  /// row's empty columns aren't sent: the same for the server, and one that
  /// doesn't have a new column yet doesn't refuse the row.
  static List<List<Map<String, Object?>>> parts(List<CrudEntry> crud) {
    final changes = [
      for (final e in crud)
        {
          'op': e.op.toJson(),
          'table': e.table,
          'id': e.id,
          'data': e.op == UpdateType.put
              ? {
                  for (final MapEntry(:key, :value) in {...?e.opData}.entries)
                    key: ?value,
                }
              : e.opData,
          'old': e.previousValues,
        },
    ];
    if (crud.any((e) => e.op != UpdateType.put)) return [changes];
    return [
      for (var i = 0; i < changes.length; i += partSize)
        changes.sublist(i, min(i + partSize, changes.length)),
    ];
  }

  /// The same if [changes] are sent again (the answer was lost), so the
  /// server does them once. It has the changes themselves in it: two
  /// different uploads can't get the same one, whatever happened to the
  /// device's database.
  static String uploadId(
    String queueId,
    int? transactionId,
    List<Map<String, Object?>> changes,
  ) => RowIds.upload(queueId, transactionId, jsonEncode(changes));
}
