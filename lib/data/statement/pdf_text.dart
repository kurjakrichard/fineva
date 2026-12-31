import 'dart:typed_data';

import 'package:pdfrx_engine/pdfrx_engine.dart';

import 'bank_statement.dart';

/// A word on a page: where it begins and ends from the left, and its middle
/// from the top, in points (1/72 inch).
typedef PdfWord = ({String text, double left, double right, double y});

/// The words of a page by line, from the top, each line from the left.
typedef PdfPageLines = ({double width, List<List<PdfWord>> lines});

/// The text of the PDF in [bytes] with its places. All on the device,
/// nothing is sent anywhere or written to a file; [cacheDir] is a folder the
/// PDF engine asks for. Throws a [StatementException].
Future<List<PdfPageLines>> readPdf(
  Uint8List bytes, {
  required String cacheDir,
}) async {
  try {
    await pdfrxInitialize(tmpPath: cacheDir);
  } catch (e) {
    throw StatementException(StatementError.engine, '$e');
  }
  final PdfDocument document;
  try {
    document = await PdfDocument.openData(bytes);
  } catch (e) {
    throw StatementException(StatementError.unreadable, '$e');
  }
  try {
    final pages = <PdfPageLines>[];
    for (final page in document.pages) {
      final text = await page.loadText();
      if (text == null) {
        throw const StatementException(StatementError.unreadable);
      }
      pages.add((width: page.width, lines: linesOf(_words(text, page.height))));
    }
    if (pages.every((page) => page.lines.isEmpty)) {
      throw const StatementException(StatementError.noText);
    }
    return pages;
  } finally {
    await document.dispose();
  }
}

List<PdfWord> _words(PdfPageRawText text, double height) {
  final words = <PdfWord>[];
  final buffer = StringBuffer();
  PdfRect? box;
  void end() {
    final b = box;
    if (b != null) {
      words.add((
        text: buffer.toString(),
        left: b.left,
        right: b.right,
        // A PDF's y goes up.
        y: height - (b.top + b.bottom) / 2,
      ));
    }
    buffer.clear();
    box = null;
  }

  for (var i = 0; i < text.fullText.length; i++) {
    final char = switch (text.fullText[i]) {
      // PDFium's marks for a hyphen at the end of a line.
      '\u0002' || '\uFFFE' => '-',
      final c => c,
    };
    if (char.trim().isEmpty) {
      end();
      continue;
    }
    final rect = text.charRects[i];
    final b = box;
    // Another column or line without a space between.
    if (b != null &&
        (rect.left - b.right > 6 ||
            rect.left < b.left - 1 ||
            rect.top < b.bottom - 3 ||
            rect.bottom > b.top + 3)) {
      end();
    }
    buffer.write(char);
    box = box?.merge(rect) ?? rect;
  }
  end();
  return words;
}

/// [words] by line. The words of a line aren't quite at the same height (a
/// comma, small letters): those within a few points of its first are one.
List<List<PdfWord>> linesOf(List<PdfWord> words) {
  const tolerance = 4.0;
  final sorted = [...words]..sort((a, b) => a.y.compareTo(b.y));
  final lines = <List<PdfWord>>[];
  var top = double.negativeInfinity;
  for (final word in sorted) {
    if (word.y - top > tolerance) {
      lines.add([]);
      top = word.y;
    }
    lines.last.add(word);
  }
  for (final line in lines) {
    line.sort((a, b) => a.left.compareTo(b.left));
  }
  return lines;
}
