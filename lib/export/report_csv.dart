import 'dart:convert';
import 'dart:typed_data';

import 'report.dart';

/// [report] as a CSV: only the head and the lines of its table, without the
/// title, the subtotals and the totals, for another program to read. More
/// tables (a tax report's) come one after the other, each after its title
/// and with every row.
///
/// As a spreadsheet of the [Report.locale] opens it: in Hungarian ';'
/// between the columns and a decimal comma; dates as 2026-12-30. UTF-8,
/// marked so (Excel would take the accents wrong).
Uint8List reportCsv(Report report) {
  final hungarian = report.locale == 'hu';
  final separator = hungarian ? ';' : ',';
  final quoted = RegExp('[$separator"\r\n]');
  String cell(Object? value) {
    final text = switch (value) {
      null => '',
      final DateTime date => isoDate(date),
      final double number when number == number.roundToDouble() =>
        number.toStringAsFixed(0),
      final double number when hungarian => '$number'.replaceAll('.', ','),
      _ => '$value',
    };
    return text.contains(quoted) ? '"${text.replaceAll('"', '""')}"' : text;
  }

  final single = report.tables.length == 1;
  final rows = <List<Object?>>[];
  for (final table in report.tables) {
    if (!single) {
      if (rows.isNotEmpty) rows.add([]);
      rows.add([table.title ?? report.title]);
    }
    rows.add([for (final column in table.columns) column.label]);
    for (final row in table.rows) {
      if (!single || row.kind == ReportRowKind.line) rows.add(row.cells);
    }
  }
  final text = [for (final row in rows) '${row.map(cell).join(separator)}\r\n']
      .join();
  return utf8.encode('\u{feff}$text');
}
