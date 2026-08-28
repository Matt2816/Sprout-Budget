import 'package:csv/csv.dart';

import '../models/import_models.dart';
import 'file_validator.dart';

class DelimitedParser {
  ParsedImportTable parse(
    String content,
    ImportFileFormat format, {
    bool hasHeaderRow = true,
  }) {
    final delimiter = format == ImportFileFormat.tsv ? '\t' : ',';
    final rows = CsvToListConverter(
      shouldParseNumbers: false,
      eol: '\n',
      fieldDelimiter: delimiter,
    ).convert(content.replaceAll('\r\n', '\n'));

    if (rows.isEmpty) {
      return ParsedImportTable(headers: const [], rows: const [], format: format);
    }

    final List<String> headers;
    final Iterable<List<dynamic>> dataSource;
    if (hasHeaderRow) {
      headers = rows.first.map((cell) => cell.toString().trim()).toList();
      dataSource = rows.skip(1);
    } else {
      final colCount = rows.first.length;
      headers = List.generate(colCount, (i) => 'Col ${_columnLabel(i)}');
      dataSource = rows;
    }

    final dataRows = <List<String>>[];
    for (final row in dataSource) {
      if (row.every((cell) => cell.toString().trim().isEmpty)) continue;
      dataRows.add(row.map((cell) => cell.toString().trim()).toList());
      if (dataRows.length > ImportLimits.maxRowCount) {
        throw FormatException(
          'File exceeds ${ImportLimits.maxRowCount} transaction rows',
        );
      }
    }

    return ParsedImportTable(headers: headers, rows: dataRows, format: format);
  }

  static String _columnLabel(int index) {
    final code = 65 + (index % 26);
    return String.fromCharCode(code);
  }
}
