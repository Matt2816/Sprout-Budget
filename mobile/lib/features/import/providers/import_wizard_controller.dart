import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/preferences/app_preferences_controller.dart';
import '../data/import_repository.dart';
import '../models/import_models.dart';
import '../parsers/delimited_parser.dart';
import '../parsers/file_validator.dart';
import '../parsers/structured_parser.dart';
import '../services/import_mapper.dart';

enum ImportWizardStep {
  chooseFile,
  validating,
  parsing,
  preview,
  mapping,
  dateFormat,
  validationSummary,
  review,
  submitting,
  result,
}

class ImportWizardState {
  const ImportWizardState({
    this.step = ImportWizardStep.chooseFile,
    this.isBusy = false,
    this.fileName,
    this.fileContent,
    this.format,
    this.table,
    this.columnMappings = const {},
    this.dateFormat = ImportDateFormat.mdy,
    this.signConvention = SignConvention.creditsPositive,
    this.hasHeaderRow = true,
    this.merchantConfirmed = false,
    this.skipInvalidRows = false,
    this.parseProgress = 0,
    this.parsedRowCount = 0,
    this.mappedRows = const [],
    this.result,
    this.error,
  });

  final ImportWizardStep step;
  final bool isBusy;
  final String? fileName;
  final String? fileContent;
  final ImportFileFormat? format;
  final ParsedImportTable? table;
  final Map<ImportTargetField, int?> columnMappings;
  final ImportDateFormat dateFormat;
  final SignConvention signConvention;
  final bool hasHeaderRow;
  final bool merchantConfirmed;
  final bool skipInvalidRows;
  final double parseProgress;
  final int parsedRowCount;
  final List<MappedImportRow> mappedRows;
  final BulkImportResult? result;
  final String? error;

  ImportLane? get lane => format?.lane;

  bool get isStructured => lane == ImportLane.structured;

  bool get canAdvanceFromMapping {
    final hasMerchant = columnMappings[ImportTargetField.merchant] != null;
    final hasAmount = columnMappings[ImportTargetField.amount] != null ||
        columnMappings[ImportTargetField.debit] != null ||
        columnMappings[ImportTargetField.credit] != null;
    final hasDate = columnMappings[ImportTargetField.date] != null;
    final merchantOk = hasMerchant && (!isStructured || merchantConfirmed);
    return merchantOk && hasAmount && hasDate;
  }

  List<MappedImportRow> get invalidRows =>
      mappedRows.where((row) => !row.isValid).toList();

  List<MappedImportRow> get validRows =>
      mappedRows.where((row) => row.isValid).toList();

  ImportWizardState copyWith({
    ImportWizardStep? step,
    bool? isBusy,
    String? fileName,
    String? fileContent,
    ImportFileFormat? format,
    ParsedImportTable? table,
    Map<ImportTargetField, int?>? columnMappings,
    ImportDateFormat? dateFormat,
    SignConvention? signConvention,
    bool? hasHeaderRow,
    bool? merchantConfirmed,
    bool? skipInvalidRows,
    double? parseProgress,
    int? parsedRowCount,
    List<MappedImportRow>? mappedRows,
    BulkImportResult? result,
    String? error,
    bool clearError = false,
    bool clearResult = false,
  }) {
    return ImportWizardState(
      step: step ?? this.step,
      isBusy: isBusy ?? this.isBusy,
      fileName: fileName ?? this.fileName,
      fileContent: fileContent ?? this.fileContent,
      format: format ?? this.format,
      table: table ?? this.table,
      columnMappings: columnMappings ?? this.columnMappings,
      dateFormat: dateFormat ?? this.dateFormat,
      signConvention: signConvention ?? this.signConvention,
      hasHeaderRow: hasHeaderRow ?? this.hasHeaderRow,
      merchantConfirmed: merchantConfirmed ?? this.merchantConfirmed,
      skipInvalidRows: skipInvalidRows ?? this.skipInvalidRows,
      parseProgress: parseProgress ?? this.parseProgress,
      parsedRowCount: parsedRowCount ?? this.parsedRowCount,
      mappedRows: mappedRows ?? this.mappedRows,
      result: clearResult ? null : (result ?? this.result),
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class ImportWizardController extends StateNotifier<ImportWizardState> {
  ImportWizardController(this._repository) : super(const ImportWizardState());

  final ImportRepository _repository;
  final _validator = ImportFileValidator();
  final _mapper = ImportMapper();

  Future<void> pickFile() async {
    // File picking is triggered from the UI; this resets errors before re-pick.
    state = state.copyWith(clearError: true);
  }

  Future<void> processFile({
    required String fileName,
    required List<int> bytes,
  }) async {
    state = state.copyWith(
      step: ImportWizardStep.validating,
      isBusy: true,
      clearError: true,
      clearResult: true,
      fileName: fileName,
    );

    await Future<void>.delayed(const Duration(milliseconds: 350));

    final validation = _validator.validate(fileName: fileName, bytes: bytes);
    if (!validation.isValid) {
      state = state.copyWith(
        step: ImportWizardStep.chooseFile,
        isBusy: false,
        error: validation.error,
      );
      return;
    }

    final format = validation.format!;
    state = state.copyWith(
      step: ImportWizardStep.parsing,
      format: format,
      parseProgress: 0,
      parsedRowCount: 0,
    );

    final content = utf8.decode(bytes, allowMalformed: true);
    for (var tick = 1; tick <= 4; tick++) {
      await Future<void>.delayed(const Duration(milliseconds: 120));
      state = state.copyWith(parseProgress: tick / 4);
    }

    try {
      final table = await compute(
        _parseInIsolate,
        _ParseRequest(
          format: format,
          content: content,
          hasHeaderRow: state.hasHeaderRow,
        ),
      );
      final mappings = _mapper.defaultMappings(table);
      final detectedDateFormat = _mapper.detectDateFormatFromTable(table, mappings);

      state = state.copyWith(
        step: ImportWizardStep.preview,
        isBusy: false,
        fileContent: content,
        table: table,
        columnMappings: mappings,
        dateFormat: detectedDateFormat,
        parsedRowCount: table.rows.length,
        parseProgress: 1,
        merchantConfirmed: format.isTabular,
        clearError: true,
      );
    } catch (ex) {
      state = state.copyWith(
        step: ImportWizardStep.chooseFile,
        isBusy: false,
        error: ex.toString(),
      );
    }
  }

  void goToMapping() {
    if (state.table != null) {
      state = state.copyWith(step: ImportWizardStep.mapping, clearError: true);
    }
  }

  void goBack() {
    switch (state.step) {
      case ImportWizardStep.preview:
        state = state.copyWith(step: ImportWizardStep.chooseFile, clearError: true);
      case ImportWizardStep.mapping:
        state = state.copyWith(step: ImportWizardStep.preview, clearError: true);
      case ImportWizardStep.dateFormat:
        state = state.copyWith(step: ImportWizardStep.mapping, clearError: true);
      case ImportWizardStep.validationSummary:
        state = state.copyWith(step: ImportWizardStep.dateFormat, clearError: true);
      case ImportWizardStep.review:
        state = state.copyWith(
          step: state.invalidRows.isNotEmpty && !state.skipInvalidRows
              ? ImportWizardStep.validationSummary
              : ImportWizardStep.dateFormat,
          clearError: true,
        );
      default:
        break;
    }
  }

  void updateColumnMapping(ImportTargetField field, int? columnIndex) {
    state = state.copyWith(
      columnMappings: {...state.columnMappings, field: columnIndex},
      merchantConfirmed: field == ImportTargetField.merchant
          ? false
          : state.merchantConfirmed,
      clearError: true,
    );
  }

  void confirmMerchantMapping() {
    if (state.columnMappings[ImportTargetField.merchant] != null) {
      state = state.copyWith(merchantConfirmed: true, clearError: true);
    }
  }

  void updateDateFormat(ImportDateFormat format) {
    state = state.copyWith(dateFormat: format, clearError: true);
  }

  void updateSignConvention(SignConvention convention) {
    state = state.copyWith(signConvention: convention, clearError: true);
  }

  void goBackToMapping() {
    state = state.copyWith(step: ImportWizardStep.mapping, clearError: true);
  }

  void toggleHeaderRow(bool value) {
    final content = state.fileContent;
    final format = state.format;
    if (content == null || format == null || !format.isTabular) {
      state = state.copyWith(hasHeaderRow: value);
      return;
    }

    final table = DelimitedParser().parse(
      content,
      format,
      hasHeaderRow: value,
    );
    final mappings = _mapper.defaultMappings(table);
    state = state.copyWith(
      hasHeaderRow: value,
      table: table,
      columnMappings: mappings,
      dateFormat: _mapper.detectDateFormatFromTable(table, mappings),
      merchantConfirmed: false,
      clearError: true,
    );
  }

  void goToDateFormat() {
    if (!state.canAdvanceFromMapping) {
      state = state.copyWith(
        error: state.isStructured && !state.merchantConfirmed
            ? 'Confirm the Merchant mapping to continue'
            : 'Map merchant, date, and amount before continuing',
      );
      return;
    }
    state = state.copyWith(step: ImportWizardStep.dateFormat, clearError: true);
  }

  void applyDateFormatAndValidate() {
    final table = state.table;
    if (table == null) return;

    final mapped = _mapper.mapRows(
      table: table,
      columnMappings: state.columnMappings,
      dateFormat: state.dateFormat,
      signConvention: state.signConvention,
      defaultCurrency: AppPreferencesController.instance.currencyCode,
    );

    if (mapped.any((row) => !row.isValid)) {
      state = state.copyWith(
        mappedRows: mapped,
        step: ImportWizardStep.validationSummary,
        clearError: true,
      );
    } else {
      state = state.copyWith(
        mappedRows: mapped,
        step: ImportWizardStep.review,
        clearError: true,
      );
    }
  }

  void skipInvalidAndContinue() {
    state = state.copyWith(
      skipInvalidRows: true,
      step: ImportWizardStep.review,
      clearError: true,
    );
  }

  Future<void> submitImport() async {
    final rows = state.skipInvalidRows
        ? state.validRows
        : state.mappedRows.where((row) => row.isValid).toList();
    final payloads = _mapper.toPayloads(rows);
    if (payloads.isEmpty) {
      state = state.copyWith(error: 'No valid transactions to import');
      return;
    }

    state = state.copyWith(
      step: ImportWizardStep.submitting,
      isBusy: true,
      clearError: true,
    );

    try {
      final result = await _repository.bulkImport(payloads);
      state = state.copyWith(
        isBusy: false,
        result: result,
        step: ImportWizardStep.result,
        error: result.isSuccess
            ? null
            : (result.errors.isNotEmpty
                ? result.errors.first.reason
                : 'Import failed'),
      );
    } catch (ex) {
      state = state.copyWith(
        step: ImportWizardStep.result,
        isBusy: false,
        error: ex.toString(),
      );
    }
  }

  void retryFromBatchError() {
    state = state.copyWith(
      step: ImportWizardStep.review,
      clearResult: true,
      clearError: true,
      isBusy: false,
    );
  }

  void reset() {
    state = const ImportWizardState();
  }

  String? datePreviewSample() {
    final table = state.table;
    if (table == null) return null;
    final raw = _mapper.sampleRawDate(table, state.columnMappings);
    return _mapper.formatDatePreview(raw, state.dateFormat);
  }
}

class _ParseRequest {
  _ParseRequest({
    required this.format,
    required this.content,
    required this.hasHeaderRow,
  });

  final ImportFileFormat format;
  final String content;
  final bool hasHeaderRow;
}

ParsedImportTable _parseInIsolate(_ParseRequest request) {
  switch (request.format) {
    case ImportFileFormat.csv:
    case ImportFileFormat.tsv:
      return DelimitedParser().parse(
        request.content,
        request.format,
        hasHeaderRow: request.hasHeaderRow,
      );
    case ImportFileFormat.qif:
    case ImportFileFormat.ofx:
    case ImportFileFormat.qfx:
    case ImportFileFormat.xml:
      return StructuredParser().parse(request.content, request.format);
  }
}

final importRepositoryProvider = Provider<ImportRepository>((ref) {
  return ImportRepository();
});

final importWizardControllerProvider =
    StateNotifierProvider<ImportWizardController, ImportWizardState>((ref) {
  return ImportWizardController(ref.watch(importRepositoryProvider));
});
