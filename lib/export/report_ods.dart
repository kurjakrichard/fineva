import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import 'report.dart';

/// [report] as an ODS spreadsheet (LibreOffice) of one sheet, the same as
/// the XLSX (`reportXlsx`): the title and its lines, the tables, the lines
/// after them; real numbers and dates.
Uint8List reportOds(Report report) {
  final widths = report.columnWidths;
  final rows = <String>[];
  void row(Iterable<String> cells) => rows.add(
    '<table:table-row>'
    '${cells.isEmpty ? '<table:table-cell/>' : cells.join()}'
    '</table:table-row>',
  );
  String text(String value, {bool bold = false}) =>
      '<table:table-cell office:value-type="string"'
      '${bold ? ' table:style-name="bold"' : ''}>'
      '${value.split('\n').map((line) => '<text:p>${_escape(line)}</text:p>').join()}'
      '</table:table-cell>';
  String cell(Object? value, ReportType type, bool bold) {
    if (value == null) return '<table:table-cell/>';
    final shown =
        '<text:p>${_escape(Report.text(value, type, report.locale))}</text:p>'
        '</table:table-cell>';
    final style = bold ? '-bold' : '';
    return switch (value) {
      final DateTime date =>
        '<table:table-cell table:style-name="date$style" '
            'office:value-type="date" office:date-value="${isoDate(date)}">'
            '$shown',
      final num number =>
        '<table:table-cell table:style-name="${type == ReportType.integer ? 'integer' : 'decimal'}$style" '
            'office:value-type="float" office:value="$number">$shown',
      _ => text('$value', bold: bold),
    };
  }

  row([text(report.title, bold: true)]);
  for (final line in report.header) {
    row([text(line)]);
  }
  for (final table in report.tables) {
    row([]);
    if (table.title case final title?) row([text(title, bold: true)]);
    row([for (final c in table.columns) text(c.label, bold: true)]);
    for (final line in table.rows) {
      row([
        for (final (i, column) in table.columns.indexed)
          cell(line.cells[i], column.type, line.kind != ReportRowKind.line),
      ]);
    }
  }
  if (report.footer.isNotEmpty) row([]);
  for (final line in report.footer) {
    row([text(line)]);
  }

  const separator = '<number:text>.</number:text>';
  const year = '<number:year number:style="long"/>';
  const month = '<number:month number:style="long"/>';
  const day = '<number:day number:style="long"/>';
  final dateStyle = report.locale == 'hu'
      ? '$year$separator$month$separator$day$separator'
      : '$year<number:text>-</number:text>$month'
            '<number:text>-</number:text>$day';
  String cellStyle(String name, String? data, {bool bold = false}) =>
      '<style:style style:name="$name" style:family="table-cell"'
      '${data == null ? '' : ' style:data-style-name="$data"'}>'
      '${bold ? '<style:text-properties fo:font-weight="bold"/>' : ''}'
      '</style:style>';
  final content =
      '<?xml version="1.0" encoding="UTF-8"?>'
      '<office:document-content $_namespaces office:version="1.3">'
      '<office:automatic-styles>'
      '${[for (final (i, width) in widths.indexed) '<style:style style:name="column$i" style:family="table-column"><style:table-column-properties style:column-width="${(width * 1.8).toStringAsFixed(2)}cm"/></style:style>'].join()}'
      '<number:date-style style:name="n-date">$dateStyle</number:date-style>'
      '<number:number-style style:name="n-integer"><number:number '
      'number:decimal-places="0" number:min-integer-digits="1" '
      'number:grouping="true"/></number:number-style>'
      '<number:number-style style:name="n-decimal"><number:number '
      'number:decimal-places="4" number:min-decimal-places="2" '
      'number:min-integer-digits="1" number:grouping="true"/>'
      '</number:number-style>'
      '${cellStyle('bold', null, bold: true)}'
      '${[
        for (final type in ['date', 'integer', 'decimal']) '${cellStyle(type, 'n-$type')}${cellStyle('$type-bold', 'n-$type', bold: true)}',
      ].join()}'
      '</office:automatic-styles>'
      '<office:body><office:spreadsheet>'
      '<table:table table:name="${_escape(report.sheetName)}">'
      '${[for (var i = 0; i < widths.length; i++) '<table:table-column table:style-name="column$i"/>'].join()}'
      '${rows.join()}'
      '</table:table></office:spreadsheet></office:body>'
      '</office:document-content>';
  const mimeType = 'application/vnd.oasis.opendocument.spreadsheet';
  const manifest =
      '<?xml version="1.0" encoding="UTF-8"?>'
      '<manifest:manifest xmlns:manifest="urn:oasis:names:tc:opendocument:xmlns:manifest:1.0" manifest:version="1.3">'
      '<manifest:file-entry manifest:full-path="/" manifest:version="1.3" manifest:media-type="$mimeType"/>'
      '<manifest:file-entry manifest:full-path="content.xml" manifest:media-type="text/xml"/>'
      '</manifest:manifest>';
  final archive = Archive()
    // The first and not compressed: the file is known by it.
    ..addFile(
      ArchiveFile.bytes('mimetype', utf8.encode(mimeType))
        ..compression = CompressionType.none,
    )
    ..addFile(ArchiveFile.bytes('content.xml', utf8.encode(content)))
    ..addFile(
      ArchiveFile.bytes('META-INF/manifest.xml', utf8.encode(manifest)),
    );
  return ZipEncoder().encodeBytes(archive);
}

const _oasis = 'urn:oasis:names:tc:opendocument:xmlns';
const _namespaces =
    'xmlns:office="$_oasis:office:1.0" xmlns:table="$_oasis:table:1.0" '
    'xmlns:text="$_oasis:text:1.0" xmlns:style="$_oasis:style:1.0" '
    'xmlns:number="$_oasis:datastyle:1.0" '
    'xmlns:fo="$_oasis:xsl-fo-compatible:1.0"';

String _escape(String text) => text
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');
