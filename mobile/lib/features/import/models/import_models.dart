import '../../../core/preferences/app_preferences_controller.dart';

/// Outbound transaction payload for bulk import API.
class ImportTransactionPayload {
  ImportTransactionPayload({
    required this.merchant,
    required this.amount,
    required this.transactionDate,
    String? currency,
    this.description,
    this.externalId,
    this.location,
    this.cardType,
    this.categoryId,
  }) : currency = currency ?? AppPreferencesController.instance.currencyCode;

  final String merchant;
  final double amount;
  final String transactionDate;
  final String currency;
  final String? description;
  final String? externalId;
  final String? location;
  final String? cardType;
  final String? categoryId;

  Map<String, dynamic> toJson() => {
        'merchant': merchant,
        'amount': amount,
        'currency': currency,
        'transactionDate': transactionDate,
        'source': 'IMPORT',
        if (description != null && description!.isNotEmpty) 'description': description,
        if (externalId != null && externalId!.isNotEmpty) 'externalId': externalId,
        if (location != null && location!.isNotEmpty) 'location': location,
        if (cardType != null && cardType!.isNotEmpty) 'cardType': cardType,
        if (categoryId != null && categoryId!.isNotEmpty) 'categoryId': categoryId,
      };
}

enum ImportFileFormat { csv, tsv, qif, ofx, qfx, xml }

enum ImportLane { tabular, structured }

extension ImportFileFormatLane on ImportFileFormat {
  ImportLane get lane => switch (this) {
        ImportFileFormat.csv || ImportFileFormat.tsv => ImportLane.tabular,
        _ => ImportLane.structured,
      };

  String get badgeLabel => name.toUpperCase();

  bool get isTabular => lane == ImportLane.tabular;
}

enum ImportDateFormat {
  mdy('MM/DD/YYYY'),
  dmy('DD/MM/YYYY'),
  ymd('YYYY-MM-DD'),
  dMonY('DD MMM YYYY');

  const ImportDateFormat(this.label);
  final String label;
}

enum ImportTargetField {
  date,
  merchant,
  description,
  amount,
  debit,
  credit,
  currency,
  memo,
  reference,
}

enum SignConvention {
  creditsPositive('Credits positive'),
  debitsPositive('Debits positive');

  const SignConvention(this.label);
  final String label;
}

class BulkImportResult {
  const BulkImportResult({
    required this.status,
    required this.insertedCount,
    required this.skippedDuplicateCount,
    required this.skippedDuplicates,
    required this.errors,
  });

  factory BulkImportResult.fromJson(Map<String, dynamic> json) {
    final duplicates = (json['skippedDuplicates'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
    final errors = (json['errors'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
    return BulkImportResult(
      status: json['status'] as String? ?? 'error',
      insertedCount: json['insertedCount'] as int? ?? 0,
      skippedDuplicateCount: json['skippedDuplicateCount'] as int? ?? 0,
      skippedDuplicates: duplicates
          .map(
            (item) => BulkImportDuplicate(
              index: item['index'] as int? ?? 0,
              reason: item['reason'] as String? ?? 'duplicate',
              matchedTransactionId: item['matchedTransactionId'] as String?,
            ),
          )
          .toList(),
      errors: errors
          .map(
            (item) => BulkImportError(
              index: item['index'] as int? ?? 0,
              reason: item['reason'] as String? ?? 'Unknown error',
            ),
          )
          .toList(),
    );
  }

  final String status;
  final int insertedCount;
  final int skippedDuplicateCount;
  final List<BulkImportDuplicate> skippedDuplicates;
  final List<BulkImportError> errors;

  bool get isSuccess => status == 'success';
}

class BulkImportDuplicate {
  const BulkImportDuplicate({
    required this.index,
    required this.reason,
    this.matchedTransactionId,
  });

  final int index;
  final String reason;
  final String? matchedTransactionId;
}

class BulkImportError {
  const BulkImportError({required this.index, required this.reason});

  final int index;
  final String reason;
}

class ParsedImportTable {
  const ParsedImportTable({
    required this.headers,
    required this.rows,
    required this.format,
    this.displayHeaders,
  });

  final List<String> headers;
  final List<List<String>> rows;
  final ImportFileFormat format;
  /// Original/source field names for structured preview (e.g. DTPOSTED).
  final List<String>? displayHeaders;

  ImportLane get lane => format.lane;

  List<String> get previewFieldNames => displayHeaders ?? headers;
}

class MappedImportRow {
  const MappedImportRow({
    required this.sourceIndex,
    required this.merchant,
    required this.amount,
    required this.transactionDate,
    this.description,
    this.externalId,
    required this.currency,
    this.isValid = true,
    this.error,
  });

  final int sourceIndex;
  final String merchant;
  final double amount;
  final String transactionDate;
  final String? description;
  final String? externalId;
  final String currency;
  final bool isValid;
  final String? error;
}
