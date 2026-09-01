import 'package:flutter_test/flutter_test.dart';
import 'package:sprout_mobile/features/import/models/import_models.dart';
import 'package:sprout_mobile/features/import/services/import_mapper.dart';

void main() {
  group('ImportMapper', () {
    final mapper = ImportMapper();

    test('merges description and memo with em dash', () {
      final table = ParsedImportTable(
        headers: const ['Date', 'Merchant', 'Amount', 'Description', 'Memo'],
        rows: const [
          ['06/28/2026', 'Whole Foods', '64.18', 'Groceries', 'Store #482'],
        ],
        format: ImportFileFormat.csv,
      );

      final mapped = mapper.mapRows(
        table: table,
        columnMappings: {
          ImportTargetField.date: 0,
          ImportTargetField.merchant: 1,
          ImportTargetField.amount: 2,
          ImportTargetField.description: 3,
          ImportTargetField.memo: 4,
        },
        dateFormat: ImportDateFormat.mdy,
        signConvention: SignConvention.debitsPositive,
      );

      expect(mapped.single.description, 'Groceries — Store #482');
      expect(mapped.single.merchant, 'Whole Foods');
    });

    test('parses DD MMM YYYY dates like 15 Apr 2026', () {
      final table = ParsedImportTable(
        headers: const ['Date', 'Merchant', 'Amount'],
        rows: const [
          ['15 Apr 2026', 'Whole Foods', '64.18'],
          ['12 Apr 2026', 'Netflix', '15.49'],
        ],
        format: ImportFileFormat.csv,
      );

      final mapped = mapper.mapRows(
        table: table,
        columnMappings: {
          ImportTargetField.date: 0,
          ImportTargetField.merchant: 1,
          ImportTargetField.amount: 2,
        },
        dateFormat: ImportDateFormat.dMonY,
        signConvention: SignConvention.debitsPositive,
      );

      expect(mapped.every((row) => row.isValid), isTrue);
      expect(mapped.first.transactionDate, '2026-04-15');
      expect(mapped[1].transactionDate, '2026-04-12');
    });

    test('detects DD MMM YYYY from sample date', () {
      expect(
        mapper.detectDateFormat('15 Apr 2026'),
        ImportDateFormat.dMonY,
      );
    });

    test('does not strip month names when parsing text dates', () {
      final table = ParsedImportTable(
        headers: const ['Date', 'Merchant', 'Amount'],
        rows: const [
          ['15 Apr 2026', 'Store', '10.00'],
        ],
        format: ImportFileFormat.csv,
      );

      // Wrong slash format selected — text-month fallback still parses.
      final mapped = mapper.mapRows(
        table: table,
        columnMappings: {
          ImportTargetField.date: 0,
          ImportTargetField.merchant: 1,
          ImportTargetField.amount: 2,
        },
        dateFormat: ImportDateFormat.mdy,
        signConvention: SignConvention.debitsPositive,
      );

      expect(mapped.single.isValid, isTrue);
      expect(mapped.single.transactionDate, '2026-04-15');
    });

    test('falls back to credit when amount column is mapped to debit but empty', () {
      final table = ParsedImportTable(
        headers: const ['Date', 'Merchant', 'Debit', 'Credit', 'Description'],
        rows: const [
          ['01/15/2024', 'ACME CORP PAYROLL', '', '3447.53', 'Bi-weekly pay'],
          ['01/16/2024', 'Whole Foods', '64.18', '', 'Groceries'],
        ],
        format: ImportFileFormat.csv,
      );

      final mapped = mapper.mapRows(
        table: table,
        columnMappings: {
          ImportTargetField.date: 0,
          ImportTargetField.merchant: 1,
          ImportTargetField.amount: 2,
          ImportTargetField.debit: 2,
          ImportTargetField.credit: 3,
          ImportTargetField.description: 4,
        },
        dateFormat: ImportDateFormat.mdy,
        signConvention: SignConvention.debitsPositive,
      );

      expect(mapped.every((row) => row.isValid), isTrue);
      expect(mapped.first.amount, 3447.53);
      expect(mapped[1].amount, -64.18);
    });

    test('serializes payload with IMPORT source fields', () {
      final payload = ImportTransactionPayload(
        merchant: 'Netflix',
        amount: -15.49,
        transactionDate: '2026-06-28',
        description: 'Subscription',
      );

      expect(payload.toJson()['source'], 'IMPORT');
      expect(payload.toJson()['merchant'], 'Netflix');
    });
  });

  group('BulkImportResult', () {
    test('maps ProblemDetail error envelopes without type casts', () {
      final result = BulkImportResult.fromJson({
        'status': 500,
        'title': 'Internal Server Error',
        'detail': 'new row violates row-level security policy',
      });

      expect(result.isSuccess, isFalse);
      expect(result.insertedCount, 0);
      expect(result.errors.single.reason, contains('row-level security'));
    });
  });
}
