import 'package:xml/xml.dart';

import '../models/import_models.dart';
import 'file_validator.dart';

class StructuredParser {
  ParsedImportTable parse(String content, ImportFileFormat format) {
    if (format == ImportFileFormat.qif) {
      return _parseQif(content);
    }
    return _parseOfx(content, format);
  }

  ParsedImportTable _parseQif(String content) {
    const headers = ['D', 'P', 'T', 'M', 'L'];
    const displayHeaders = ['D', 'P', 'T', 'M', 'L'];
    final rows = <List<String>>[];
    var date = '';
    var payee = '';
    var amount = '';
    var memo = '';
    var category = '';

    void flush() {
      if (date.isEmpty && payee.isEmpty && amount.isEmpty) return;
      rows.add([date, payee, amount, memo, category]);
      date = '';
      payee = '';
      amount = '';
      memo = '';
      category = '';
      if (rows.length > ImportLimits.maxRowCount) {
        throw FormatException('File exceeds ${ImportLimits.maxRowCount} rows');
      }
    }

    for (final rawLine in content.split('\n')) {
      final line = rawLine.trim();
      if (line == '^') {
        flush();
        continue;
      }
      if (line.length < 2) continue;
      final code = line[0];
      final value = line.substring(1).trim();
      switch (code) {
        case 'D':
          date = value;
        case 'P':
          payee = value;
        case 'T':
          amount = value;
        case 'M':
          memo = value;
        case 'L':
          category = value;
      }
    }
    flush();

    return ParsedImportTable(
      headers: headers,
      rows: rows,
      format: ImportFileFormat.qif,
      displayHeaders: displayHeaders,
    );
  }

  ParsedImportTable _parseOfx(String content, ImportFileFormat format) {
    final document = XmlDocument.parse(content);
    if (document.descendants.length > 50000) {
      throw const FormatException('XML structure is too large');
    }

    const headers = ['DTPOSTED', 'NAME', 'TRNAMT', 'MEMO', 'FITID', 'TRNTYPE'];
    const displayHeaders = headers;
    final rows = <List<String>>[];

    for (final transaction in document.findAllElements('STMTTRN')) {
      rows.add([
        _text(transaction, 'DTPOSTED'),
        _text(transaction, 'NAME'),
        _text(transaction, 'TRNAMT'),
        _text(transaction, 'MEMO'),
        _text(transaction, 'FITID'),
        _text(transaction, 'TRNTYPE'),
      ]);
      if (rows.length > ImportLimits.maxRowCount) {
        throw FormatException('File exceeds ${ImportLimits.maxRowCount} rows');
      }
    }

    return ParsedImportTable(
      headers: headers,
      rows: rows,
      format: format,
      displayHeaders: displayHeaders,
    );
  }

  String _text(XmlElement parent, String tag) {
    return parent.getElement(tag)?.innerText.trim() ?? '';
  }
}
