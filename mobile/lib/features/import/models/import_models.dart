import '../../../core/preferences/app_preferences_controller.dart';
import '../../../core/utils/money_amount.dart';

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
        'amount': formatMoneyAmountForApi(amount),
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
    final problemDetail = json['detail'] ?? json['title'] ?? json['message'];
    return BulkImportResult(
      status: json['status'] is String ? json['status'] as String : 'error',
      insertedCount: _asInt(json['insertedCount']),
      skippedDuplicateCount: _asInt(json['skippedDuplicateCount']),
      skippedDuplicates: duplicates
          .map(
            (item) => BulkImportDuplicate(
              index: _asInt(item['index']),
              reason: item['reason']?.toString() ?? 'duplicate',
              matchedTransactionId: item['matchedTransactionId'] as String?,
            ),
          )
          .toList(),
      errors: errors.isNotEmpty
          ? errors
              .map(
                (item) => BulkImportError(
                  index: _asInt(item['index']),
                  reason: item['reason']?.toString() ?? 'Unknown error',
                ),
              )
              .toList()
          : [
              if (problemDetail != null)
                BulkImportError(index: 0, reason: problemDetail.toString()),
            ],
    );
  }

  final String status;
  final int insertedCount;
  final int skippedDuplicateCount;
  final List<BulkImportDuplicate> skippedDuplicates;
  final List<BulkImportError> errors;

  bool get isSuccess => status == 'success';

  static int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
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
