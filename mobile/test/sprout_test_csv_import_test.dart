import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sprout_mobile/features/import/models/import_models.dart';
import 'package:sprout_mobile/features/import/parsers/delimited_parser.dart';
import 'package:sprout_mobile/features/import/services/import_mapper.dart';

void main() {
  late String content;
  late ParsedImportTable table;
  final mapper = ImportMapper();

  setUpAll(() {
    final csvPath =
        '${Directory.current.path}${Platform.pathSeparator}..${Platform.pathSeparator}testdata${Platform.pathSeparator}import${Platform.pathSeparator}sprout-transactions-jan2024-aug2026.csv';
    content = File(csvPath).readAsStringSync();
    table = DelimitedParser().parse(content, ImportFileFormat.csv);
  });

  int duplicateKeys(List<MappedImportRow> mapped) {
    final keys = <String>{};
    var duplicates = 0;
    for (final row in mapped) {
      if (!row.isValid) continue;
      final key = '${row.transactionDate}|${row.merchant}|${row.amount.toStringAsFixed(2)}';
      if (!keys.add(key)) duplicates++;
    }
    return duplicates;
  }

  test('debit/credit split credits positive (recommended)', () {
    final mappings = mapper.defaultMappings(table)
      ..[ImportTargetField.merchant] = 1;
    final mapped = mapper.mapRows(
      table: table,
      columnMappings: mappings,
      dateFormat: ImportDateFormat.mdy,
      signConvention: SignConvention.creditsPositive,
    );
    expect(mapped.every((row) => row.isValid), isTrue);
    expect(duplicateKeys(mapped), 0);
  });

  test('amount+debit/credit split debits positive (user mapping)', () {
    final mappings = mapper.defaultMappings(table)
      ..[ImportTargetField.merchant] = 1
      ..[ImportTargetField.amount] = 2;
    final mapped = mapper.mapRows(
      table: table,
      columnMappings: mappings,
      dateFormat: ImportDateFormat.mdy,
      signConvention: SignConvention.debitsPositive,
    );
    expect(mapped.every((row) => row.isValid), isTrue);
    expect(duplicateKeys(mapped), 0);
  });

  test('transaction dates retain year span', () {
    final mappings = mapper.defaultMappings(table)..[ImportTargetField.merchant] = 1;
    final mapped = mapper.mapRows(
      table: table,
      columnMappings: mappings,
      dateFormat: ImportDateFormat.mdy,
      signConvention: SignConvention.creditsPositive,
    );
    final years = mapped.map((r) => r.transactionDate.substring(0, 4)).toSet();
    expect(years, containsAll(['2024', '2025', '2026']));
  });
}
