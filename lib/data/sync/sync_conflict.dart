import 'dart:convert' show jsonDecode;

import '../datasource/app_schema.dart';

/// The changes of a conflict can't be put in place of what there is now;
/// nothing was changed.
class ConflictNotApplied implements Exception {
  const ConflictNotApplied(this.cause);

  final Object cause;

  @override
  String toString() => 'ConflictNotApplied: $cause';
}

/// A row a [SyncConflict] is about: as the change that wasn't applied would
/// make it, and as it is now. Null: deleted (or never made).
class ConflictRow {
  const ConflictRow({
    required this.table,
    required this.id,
    required this.changed,
    required this.current,
  });

  final String table;
  final String id;
  final Map<String, Object?>? changed;
  final Map<String, Object?>? current;

  /// The columns that differ, when both are there.
  List<String> get differing {
    final changed = this.changed;
    final current = this.current;
    if (changed == null || current == null) return const [];
    return [
      for (final column in AppSchema.synced[table]!)
        if (column != 'created_at' && changed[column] != current[column])
          column,
    ];
  }

  bool get differs =>
      (changed == null) != (current == null) || differing.isNotEmpty;
}

/// A transaction the server didn't apply (`AppSchema.syncConflicts`),
/// compared with what there is now; the user chooses.
class SyncConflict {
  const SyncConflict({
    required this.id,
    required this.madeAt,
    required this.refused,
    required this.rows,
  });

  final String id;
  final DateTime madeAt;

  /// Not valid for the server; otherwise another device changed the same.
  final bool refused;
  final List<ConflictRow> rows;

  /// Nothing to choose: the change is what there is now.
  bool get settled => !rows.any((r) => r.differs);
}

/// The rows of [changes] (json, as `SyncConnector.parts` made them), once
/// each. [currentRow] gives the row there is now.
///
/// The changed row is the whole row as the device had it, not only its
/// changed columns over the current one: an invoice's net and VAT must not
/// come from two versions. Only the names and settings that the server too
/// merges by columns are different.
Future<List<ConflictRow>> conflictRows(
  String changes,
  Future<Map<String, Object?>?> Function(String table, String id) currentRow,
) async {
  final rows = <(String, String), ConflictRow>{};
  for (final change in (jsonDecode(changes) as List).cast<Map>()) {
    final table = change['table'] as String;
    final id = change['id'] as String;
    final columns = AppSchema.synced[table];
    if (columns == null) continue; // of a newer app
    final before = rows[(table, id)];
    final current = before != null
        ? before.current
        : await currentRow(table, id);
    final data = (change['data'] as Map?)?.cast<String, Object?>() ?? const {};
    final old = (change['old'] as Map?)?.cast<String, Object?>();
    final byColumn = AppSchema.mergedByColumn.contains(table);
    final Map<String, Object?>? base = switch (change['op']) {
      'DELETE' => null,
      'PUT' => byColumn && current != null ? current : data,
      _ => {
        ...?(byColumn ? current ?? old : before?.changed ?? old ?? current),
        ...data,
      },
    };
    rows[(table, id)] = ConflictRow(
      table: table,
      id: id,
      changed: base == null ? null : {for (final c in columns) c: base[c]},
      current: current == null
          ? null
          : {for (final c in columns) c: current[c]},
    );
  }
  return rows.values.toList();
}
