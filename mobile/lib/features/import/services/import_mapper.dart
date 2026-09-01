import 'package:intl/intl.dart';

import '../../../core/preferences/app_preferences_controller.dart';
import '../models/import_models.dart';

class ImportMapper {
  List<MappedImportRow> mapRows({
    required ParsedImportTable table,
    required Map<ImportTargetField, int?> columnMappings,
    required ImportDateFormat dateFormat,
    required SignConvention signConvention,
    String? defaultCurrency,
  }) {
    final merchantColumn = columnMappings[ImportTargetField.merchant];
    if (merchantColumn == null) {
      throw StateError('Merchant column is required');
    }

    final currencyCode =
        defaultCurrency ?? AppPreferencesController.instance.currencyCode;

    return table.rows.asMap().entries.map((entry) {
      final index = entry.key;
      try {
        final row = entry.value;
        final merchant = _cell(row, merchantColumn);
        if (merchant.isEmpty) {
          return MappedImportRow(
            sourceIndex: index,
            merchant: '',
            amount: 0,
            transactionDate: '',
            currency: currencyCode,
            isValid: false,
            error: 'Merchant is required',
          );
        }

        final amount = _resolveAmount(row, columnMappings, signConvention);
        final dateRaw = _cell(row, columnMappings[ImportTargetField.date]);
        final isoDate = _parseDate(dateRaw, dateFormat);
        final description = _mergeDescription(row, columnMappings);

        return MappedImportRow(
          sourceIndex: index,
          merchant: merchant,
          amount: amount,
          transactionDate: isoDate,
          description: description,
          externalId: _optionalCell(row, columnMappings[ImportTargetField.reference]),
          currency: currencyCode,
          isValid: true,
        );
      } catch (ex) {
        return MappedImportRow(
          sourceIndex: index,
          merchant: '',
          amount: 0,
          transactionDate: '',
          currency: currencyCode,
          isValid: false,
          error: _friendlyRowError(ex),
        );
      }
    }).toList();
  }

  List<ImportTransactionPayload> toPayloads(List<MappedImportRow> rows) {
    return rows
        .where((row) => row.isValid)
        .map(
          (row) => ImportTransactionPayload(
            merchant: row.merchant,
            amount: row.amount,
            transactionDate: row.transactionDate,
            currency: row.currency,
            description: row.description,
            externalId: row.externalId,
          ),
        )
        .toList();
  }

  String? _optionalCell(List<String> row, int? index) {
    if (index == null || index < 0 || index >= row.length) return null;
    final value = row[index].trim();
    return value.isEmpty ? null : value;
  }

  String _cell(List<String> row, int? index) {
    return _optionalCell(row, index) ?? '';
  }

  double _resolveAmount(
    List<String> row,
    Map<ImportTargetField, int?> mappings,
    SignConvention signConvention,
  ) {
    final amountColumn = mappings[ImportTargetField.amount];
    if (amountColumn != null) {
      final rawAmount = _cell(row, amountColumn);
      if (rawAmount.isNotEmpty) {
        return _parseSignedAmount(rawAmount, signConvention);
      }
      // Amount column mapped but empty — fall through to debit/credit split.
    }

    final debit = _parsePlainAmount(_cell(row, mappings[ImportTargetField.debit]));
    final credit = _parsePlainAmount(_cell(row, mappings[ImportTargetField.credit]));
    if (debit == 0 && credit == 0) {
      throw FormatException('Amount is required');
    }

    return switch (signConvention) {
      SignConvention.creditsPositive => credit > 0 ? credit : -debit,
      SignConvention.debitsPositive => debit > 0 ? -debit : credit,
    };
  }

  double _parseSignedAmount(String raw, SignConvention signConvention) {
    final value = _parsePlainAmount(raw);
    if (value == 0) throw FormatException('Amount is required');
    if (raw.contains('-')) return -value.abs();
    if (raw.contains('+')) return value.abs();
    return signConvention == SignConvention.creditsPositive ? value : -value;
  }

  double _parsePlainAmount(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^\d.\-]'), '');
    if (cleaned.isEmpty) return 0;
    return double.parse(cleaned);
  }

  String _mergeDescription(
    List<String> row,
    Map<ImportTargetField, int?> mappings,
  ) {
    final description = _optionalCell(row, mappings[ImportTargetField.description]);
    final memo = _optionalCell(row, mappings[ImportTargetField.memo]);
    if (description != null && memo != null) return '$description — $memo';
    return description ?? memo ?? '';
  }

  String _parseDate(String raw, ImportDateFormat format) {
    if (raw.isEmpty) throw FormatException('Date is required');

    if (format == ImportDateFormat.dMonY || _looksLikeTextMonthDate(raw)) {
      return _parseTextMonthDate(raw);
    }

    if (format == ImportDateFormat.ymd) {
      final digits = raw.replaceAll(RegExp(r'[^\d]'), '');
      if (digits.length >= 8) {
        final normalized = digits.substring(0, 8);
        if (RegExp(r'^\d{8}$').hasMatch(normalized)) {
          return '${normalized.substring(0, 4)}-${normalized.substring(4, 6)}-${normalized.substring(6, 8)}';
        }
      }
      if (RegExp(r'^\d{4}-\d{2}-\d{2}').hasMatch(raw.trim())) {
        return DateFormat('yyyy-MM-dd').format(DateTime.parse(raw.trim()));
      }
    }

    final pattern = format == ImportDateFormat.mdy ? 'MM/dd/yyyy' : 'dd/MM/yyyy';
    final cleaned = raw.replaceAll(RegExp(r'[^\d/\-]'), '');
    if (!cleaned.contains('/')) {
      throw FormatException('Expected slashes for ${format.label} but got "$raw"');
    }
    final parsed = DateFormat(pattern).parse(cleaned);
    return DateFormat('yyyy-MM-dd').format(parsed);
  }

  static bool _looksLikeTextMonthDate(String raw) {
    return RegExp(r'[A-Za-z]{3,}').hasMatch(raw) && RegExp(r'\d').hasMatch(raw);
  }

  String _parseTextMonthDate(String raw) {
    final trimmed = raw.trim();
    const patterns = [
      'd MMM yyyy',
      'dd MMM yyyy',
      'd MMMM yyyy',
      'dd MMMM yyyy',
      'MMM d yyyy',
      'MMM dd yyyy',
      'MMM d, yyyy',
      'MMM dd, yyyy',
    ];
    for (final pattern in patterns) {
      try {
        final parsed = DateFormat(pattern, 'en_US').parse(trimmed);
        return DateFormat('yyyy-MM-dd').format(parsed);
      } catch (_) {
        continue;
      }
    }
    throw FormatException('Unrecognized date "$raw"');
  }

  /// Guess the best date format from a sample value in the file.
  ImportDateFormat? detectDateFormat(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final trimmed = raw.trim();

    if (_looksLikeTextMonthDate(trimmed)) {
      return ImportDateFormat.dMonY;
    }

    final digits = trimmed.replaceAll(RegExp(r'[^\d]'), '');
    if (digits.length == 8 && RegExp(r'^\d{8}$').hasMatch(digits)) {
      return ImportDateFormat.ymd;
    }

    if (trimmed.contains('-') && RegExp(r'^\d{4}-\d{2}-\d{2}').hasMatch(trimmed)) {
      return ImportDateFormat.ymd;
    }

    if (trimmed.contains('/')) {
      final parts = trimmed.split('/');
      if (parts.length >= 2) {
        final first = int.tryParse(parts[0].replaceAll(RegExp(r'[^\d]'), '')) ?? 0;
        final second = int.tryParse(parts[1].replaceAll(RegExp(r'[^\d]'), '')) ?? 0;
        if (first > 12 && second <= 12) return ImportDateFormat.dmy;
        if (second > 12 && first <= 12) return ImportDateFormat.mdy;
      }
      return ImportDateFormat.mdy;
    }

    return null;
  }

  ImportDateFormat detectDateFormatFromTable(
    ParsedImportTable table,
    Map<ImportTargetField, int?> mappings,
  ) {
    final sample = sampleRawDate(table, mappings);
    return detectDateFormat(sample) ?? ImportDateFormat.mdy;
  }

  static String _friendlyRowError(Object ex) {
    if (ex is FormatException) {
      final message = ex.message;
      if (message.contains('Expected slashes') || message.contains('Unrecognized date')) {
        return message;
      }
      if (message.contains('Trying to read /')) {
        return 'Date format mismatch — try DD MMM YYYY if your file uses month names';
      }
      return message.isNotEmpty ? message : 'Invalid date format';
    }
    return ex.toString();
  }

  Map<ImportTargetField, int?> defaultMappings(ParsedImportTable table) {
    final headers = table.headers.map((h) => h.toLowerCase()).toList();
    int? find(List<String> candidates) {
      for (var i = 0; i < headers.length; i++) {
        if (candidates.any((candidate) => headers[i].contains(candidate))) {
          return i;
        }
      }
      return null;
    }

    return {
      ImportTargetField.date: find(['date', 'posted', 'dtposted', 'transaction date']),
      ImportTargetField.merchant: table.format.isTabular
          ? null
          : find(['merchant', 'payee', 'name', 'description']),
      ImportTargetField.description: find(['description', 'details', 'narrative', 'memo']),
      ImportTargetField.amount: find(['amount', 'trnamt', 'transaction amount']),
      ImportTargetField.debit: find(['debit', 'withdrawal', 'withdrawals']),
      ImportTargetField.credit: find(['credit', 'deposit', 'deposits']),
      ImportTargetField.memo: find(['memo', 'note', 'notes']),
      ImportTargetField.reference: find(['fitid', 'reference', 'id', 'check', 'trntype']),
    };
  }

  String? sampleRawDate(ParsedImportTable table, Map<ImportTargetField, int?> mappings) {
    final column = mappings[ImportTargetField.date];
    if (column == null) return null;
    for (final row in table.rows) {
      final value = _optionalCell(row, column);
      if (value != null && value.isNotEmpty) return value;
    }
    return null;
  }

  String formatDatePreview(String? raw, ImportDateFormat format) {
    if (raw == null || raw.isEmpty) return '—';
    try {
      final iso = _parseDate(raw, format);
      final parsed = DateTime.parse(iso);
      final long = DateFormat('MMMM d, yyyy').format(parsed);
      final short = DateFormat(switch (format) {
        ImportDateFormat.mdy => 'MM/dd/yyyy',
        ImportDateFormat.dmy => 'dd/MM/yyyy',
        ImportDateFormat.ymd => 'yyyy-MM-dd',
        ImportDateFormat.dMonY => 'd MMM yyyy',
      }).format(parsed);
      return '$long — $short';
    } catch (_) {
      return raw;
    }
  }
}
