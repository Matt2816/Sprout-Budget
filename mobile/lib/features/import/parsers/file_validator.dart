import 'dart:convert';

import '../models/import_models.dart';

abstract final class ImportLimits {
  static const maxFileBytes = 10 * 1024 * 1024;
  static const maxRowCount = 25000;
}

class ImportFileValidator {
  ImportFileValidationResult validate({
    required String fileName,
    required List<int> bytes,
  }) {
    if (bytes.isEmpty) {
      return const ImportFileValidationResult.invalid('File is empty');
    }
    if (bytes.length > ImportLimits.maxFileBytes) {
      return ImportFileValidationResult.invalid(
        'File exceeds ${ImportLimits.maxFileBytes ~/ (1024 * 1024)} MB limit',
      );
    }

    final format = detectFormat(fileName, bytes);
    if (format == null) {
      return const ImportFileValidationResult.invalid(
        'Unsupported file format. Use CSV, TSV, QIF, OFX, QFX, or XML.',
      );
    }

  final text = utf8.decode(bytes, allowMalformed: true);
    if (!_sniffContent(format, text)) {
      return const ImportFileValidationResult.invalid(
        'File content does not match the selected format',
      );
    }

    return ImportFileValidationResult.valid(format);
  }

  static ImportFileFormat? detectFormat(String fileName, List<int> bytes) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.csv')) return ImportFileFormat.csv;
    if (lower.endsWith('.tsv')) return ImportFileFormat.tsv;
    if (lower.endsWith('.qif')) return ImportFileFormat.qif;
    if (lower.endsWith('.ofx') || lower.endsWith('.qfx')) {
      return lower.endsWith('.qfx') ? ImportFileFormat.qfx : ImportFileFormat.ofx;
    }
    if (lower.endsWith('.xml')) return ImportFileFormat.xml;
    return null;
  }

  bool _sniffContent(ImportFileFormat format, String text) {
    final trimmed = text.trimLeft();
    return switch (format) {
      ImportFileFormat.csv || ImportFileFormat.tsv => trimmed.contains(',') || trimmed.contains('\t'),
      ImportFileFormat.qif => trimmed.startsWith('!Type:') || trimmed.contains('^'),
      ImportFileFormat.ofx ||
      ImportFileFormat.qfx ||
      ImportFileFormat.xml =>
        trimmed.contains('<OFX>') || trimmed.contains('<STMTTRN>'),
    };
  }
}

class ImportFileValidationResult {
  const ImportFileValidationResult._({this.format, this.error});

  const ImportFileValidationResult.valid(ImportFileFormat format)
      : this._(format: format);

  const ImportFileValidationResult.invalid(String message)
      : this._(error: message);

  final ImportFileFormat? format;
  final String? error;

  bool get isValid => format != null;
}
