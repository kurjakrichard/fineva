import 'dart:io';

import 'package:fineva/data/data_export.dart';
import 'package:flutter_test/flutter_test.dart';

/// The server's files name the same tables and columns as [AppSchema]: a
/// missing one would refuse the uploads or stop the downloads.
void main() {
  final schema = File('supabase/schema.sql').readAsStringSync();

  test('supabase/schema.sql has the synced tables with their columns', () {
    for (final MapEntry(key: table, value: columns)
        in AppSchema.synced.entries) {
      final body = RegExp(
        'create table public\\.$table \\((.*?)\n\\);',
        dotAll: true,
      ).firstMatch(schema)![1]!;
      final found = [
        for (final m in RegExp(
          r'^  (\w+) (?!key)',
          multiLine: true,
        ).allMatches(body))
          if (m[1] != 'foreign') m[1],
      ];
      expect(found, ['owner_id', 'id', ...columns], reason: table);
    }
  });

  test('a column added since the first server has its upgrade', () {
    final upgrades = [
      for (final file in Directory('supabase/upgrades').listSync())
        (file as File).readAsStringSync(),
    ].join();
    for (final steps in AppSchema.upgrades.values) {
      for (final m in RegExp(r'ADD COLUMN (\w+)').allMatches(steps.join())) {
        expect(upgrades, contains('  ${m[1]} '));
      }
    }
  });

  test('PowerSync may read, and publishes, every one', () {
    final tables = [...AppSchema.synced.keys, 'sync_conflicts'];
    for (final text in [
      schema.substring(schema.indexOf('create publication')),
      File('supabase/powersync.sql').readAsStringSync(),
    ]) {
      expect(
        RegExp(r'public\.(\w+)').allMatches(text).map((m) => m[1]),
        tables,
      );
    }
  });

  test('the streams send the synced columns of the own rows', () {
    final config = File('supabase/sync-config.yaml').readAsStringSync();
    for (final MapEntry(key: table, value: columns)
        in AppSchema.synced.entries) {
      expect(
        config,
        contains(
          'SELECT id, ${columns.join(', ')} FROM $table '
          'WHERE owner_id = auth.user_id()\n',
        ),
      );
    }
  });
}
