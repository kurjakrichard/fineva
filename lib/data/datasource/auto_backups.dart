import 'dart:io' show Directory, File;
import 'dart:typed_data';

import 'package:path/path.dart' as p;

/// Why the app made a backup by itself, and how many of these are kept.
enum AutoBackupKind {
  /// Before the sync was switched on.
  start(5),

  /// Each day while the sync is on.
  daily(7);

  const AutoBackupKind(this.kept);

  final int kept;
}

typedef AutoBackup = ({AutoBackupKind kind, DateTime made, String path});

/// The backups the app makes by itself while the sync is tried, in
/// [folder]. The oldest ones of each kind are deleted.
class AutoBackups {
  const AutoBackups(this.folder);

  final String folder;

  /// The newest first.
  Future<List<AutoBackup>> list() async {
    final dir = Directory(folder);
    if (!await dir.exists()) return const [];
    final found = <AutoBackup>[];
    await for (final file in dir.list()) {
      final name = p.basename(file.path);
      // <kind>-<microseconds>.db
      final parts = p.basenameWithoutExtension(name).split('-');
      final kind = AutoBackupKind.values.asNameMap()[parts.first];
      final made = parts.length == 2 ? int.tryParse(parts.last) : null;
      if (file is! File || kind == null || made == null) continue;
      if (p.extension(name) != '.db') continue;
      found.add((
        kind: kind,
        made: DateTime.fromMicrosecondsSinceEpoch(made),
        path: file.path,
      ));
    }
    return found..sort((a, b) => b.made.compareTo(a.made));
  }

  Future<void> save(AutoBackupKind kind, Uint8List bytes) async {
    await Directory(folder).create(recursive: true);
    final made = DateTime.now().microsecondsSinceEpoch;
    final path = p.join(folder, '${kind.name}-$made.db');
    // Under its name only when it is complete.
    final writing = File('$path.writing');
    await writing.writeAsBytes(bytes, flush: true);
    await writing.rename(path);
    final same = (await list()).where((b) => b.kind == kind);
    for (final old in same.skip(kind.kept)) {
      await File(old.path).delete();
    }
  }
}
