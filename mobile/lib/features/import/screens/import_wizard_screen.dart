import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/sprout_colors.dart';
import '../../../core/theme/sprout_fonts.dart';
import '../../../shared/widgets/sprout_button.dart';
import '../models/import_models.dart';
import '../providers/import_wizard_controller.dart';
import '../widgets/import_wizard_widgets.dart';

class ImportWizardScreen extends ConsumerWidget {
  const ImportWizardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(importWizardControllerProvider);
    final controller = ref.read(importWizardControllerProvider.notifier);
    final colors = context.sproutColors;

    Future<void> handleCancel() async {
      if (state.step == ImportWizardStep.result) {
        controller.reset();
        context.pop(state.result?.isSuccess == true);
        return;
      }
      if (state.step == ImportWizardStep.chooseFile) {
        controller.reset();
        context.pop(false);
        return;
      }
      final confirmed = await showImportCancelDialog(context);
      if (confirmed == true && context.mounted) {
        controller.reset();
        context.pop(false);
      }
    }

    Future<void> handleBack() async {
      if (state.step == ImportWizardStep.chooseFile) {
        await handleCancel();
        return;
      }
      controller.goBack();
    }

    final showLaneStrip = state.lane != null &&
        {
          ImportWizardStep.preview,
          ImportWizardStep.mapping,
        }.contains(state.step);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (state.step == ImportWizardStep.result) {
          controller.reset();
          context.pop(state.result?.isSuccess == true);
          return;
        }
        if (state.showBackOnStep) {
          controller.goBack();
        } else {
          await handleCancel();
        }
      },
      child: Scaffold(
        backgroundColor: colors.paper,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (showLaneStrip) ImportLaneStrip(lane: state.lane!),
              ImportWizardNavRow(
                title: state.navTitle,
                showBack: state.showBackOnStep,
                showCancel: state.showCancelOnStep,
                onBack: handleBack,
                onCancel: handleCancel,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(15, 4, 15, 12),
                  child: _ImportWizardStepBody(
                    state: state,
                    controller: controller,
                    onPickFile: () => _pickFile(context, controller),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickFile(
    BuildContext context,
    ImportWizardController controller,
  ) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'tsv', 'qif', 'ofx', 'qfx', 'xml'],
      withData: true,
    );
    final file = result?.files.single;
    if (file == null || file.bytes == null) return;
    await controller.processFile(fileName: file.name, bytes: file.bytes!);
  }
}

extension on ImportWizardState {
  String get navTitle => switch (step) {
        ImportWizardStep.chooseFile => 'Import statement',
        ImportWizardStep.validating => 'Checking file',
        ImportWizardStep.parsing => 'Reading statement',
        ImportWizardStep.preview => 'Preview',
        ImportWizardStep.mapping => isStructured ? 'Confirm mapping' : 'Map columns',
        ImportWizardStep.dateFormat => 'Date format',
        ImportWizardStep.validationSummary => 'Summary',
        ImportWizardStep.review => 'Review',
        ImportWizardStep.submitting => 'Importing…',
        ImportWizardStep.result =>
          result?.isSuccess == true ? 'Import complete' : 'Import failed',
      };

  bool get showBackOnStep => switch (step) {
        ImportWizardStep.chooseFile ||
        ImportWizardStep.validating ||
        ImportWizardStep.parsing ||
        ImportWizardStep.submitting ||
        ImportWizardStep.result =>
          false,
        _ => true,
      };

  bool get showCancelOnStep => step != ImportWizardStep.result;
}

class _ImportWizardStepBody extends StatelessWidget {
  const _ImportWizardStepBody({
    required this.state,
    required this.controller,
    required this.onPickFile,
  });

  final ImportWizardState state;
  final ImportWizardController controller;
  final VoidCallback onPickFile;

  @override
  Widget build(BuildContext context) {
    return switch (state.step) {
      ImportWizardStep.chooseFile => _ChooseFileStep(
          state: state,
          onPickFile: onPickFile,
        ),
      ImportWizardStep.validating => _ValidatingStep(state: state),
      ImportWizardStep.parsing => _ParsingStep(state: state),
      ImportWizardStep.preview => _PreviewStep(state: state, controller: controller),
      ImportWizardStep.mapping => _MappingStep(state: state, controller: controller),
      ImportWizardStep.dateFormat => _DateFormatStep(state: state, controller: controller),
      ImportWizardStep.validationSummary =>
        _ValidationSummaryStep(state: state, controller: controller),
      ImportWizardStep.review => _ReviewStep(state: state, controller: controller),
      ImportWizardStep.submitting => _SubmittingStep(),
      ImportWizardStep.result => _ResultStep(state: state, controller: controller),
    };
  }
}

class _ChooseFileStep extends StatelessWidget {
  const _ChooseFileStep({required this.state, required this.onPickFile});

  final ImportWizardState state;
  final VoidCallback onPickFile;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ImportMonoLabel('Import statements → choose a file'),
        const SizedBox(height: 8),
        ImportCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colors.hair.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Icon(Icons.upload_file_outlined, color: colors.inkSoft, size: 22),
              ),
              const SizedBox(height: 10),
              Text(
                'Bank or card export',
                style: SproutFonts.body(fontSize: 13, fontWeight: FontWeight.w600),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                'Parsed on your device until you confirm import',
                style: SproutFonts.body(fontSize: 11, color: colors.inkSoft, height: 1.4),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        if (state.error != null) ...[
          const SizedBox(height: 12),
          _ValidationErrorCard(message: state.error!, onRetry: onPickFile),
        ],
        const SizedBox(height: 12),
        SproutButton(
          label: 'Choose file',
          variant: SproutButtonVariant.primary,
          expanded: false,
          onPressed: onPickFile,
        ),
        const SizedBox(height: 14),
        const ImportMonoLabel('Supported formats'),
        const SizedBox(height: 7),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: ImportFileFormat.values.map((format) => FormatBadge(format: format)).toList(),
        ),
      ],
    );
  }
}

class _ValidationErrorCard extends StatelessWidget {
  const _ValidationErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    return ImportCard(
      borderColor: colors.expense,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: colors.expenseTint,
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: Icon(Icons.error_outline, color: colors.expense, size: 18),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Could not use this file',
                      style: SproutFonts.body(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: colors.expense,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      message,
                      style: SproutFonts.body(fontSize: 10, color: colors.inkSoft, height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SproutButton(
            label: 'Choose a different file',
            variant: SproutButtonVariant.secondary,
            expanded: false,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}

class _ValidatingStep extends StatelessWidget {
  const _ValidatingStep({required this.state});

  final ImportWizardState state;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ImportCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                state.fileName ?? 'Checking file…',
                style: SproutFonts.body(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              const IndeterminateProgressBar(),
              const SizedBox(height: 9),
              const ImportMonoLabel('Size · format · security scan'),
            ],
          ),
        ),
        const Spacer(),
        Text(
          'Nothing is sent to Sprout until you tap Import.',
          style: SproutFonts.body(fontSize: 11, color: colors.inkSoft, height: 1.4),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _ParsingStep extends StatelessWidget {
  const _ParsingStep({required this.state});

  final ImportWizardState state;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final progress = state.parseProgress.clamp(0.0, 1.0);
    final estimatedRows = state.parsedRowCount > 0
        ? state.parsedRowCount
        : (progress * 1200).round();

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 52,
            height: 52,
            child: CircularProgressIndicator(
              strokeWidth: 5,
              color: colors.navy,
              backgroundColor: colors.hair,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Reading your statement…',
            style: SproutFonts.display(fontSize: 15, fontWeight: FontWeight.w600),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'Running on your device · nothing sent yet',
            style: SproutFonts.body(fontSize: 10.5, color: colors.inkSoft),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: MediaQuery.sizeOf(context).width * 0.8,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress > 0 ? progress : null,
                minHeight: 6,
                color: colors.navy,
                backgroundColor: colors.hair,
              ),
            ),
          ),
          const SizedBox(height: 7),
          ImportMonoLabel(
            progress >= 1 && state.parsedRowCount > 0
                ? '${formatRowCount(state.parsedRowCount)} rows'
                : 'Parsing…',
          ),
          if (progress < 1 && estimatedRows > 0)
            ImportMonoLabel('~${formatRowCount(estimatedRows)} rows'),
        ],
      ),
    );
  }
}

class _PreviewStep extends StatelessWidget {
  const _PreviewStep({required this.state, required this.controller});

  final ImportWizardState state;
  final ImportWizardController controller;

  @override
  Widget build(BuildContext context) {
    final table = state.table!;
    final colors = context.sproutColors;
    final countLabel = state.isStructured
        ? '${formatRowCount(table.rows.length)} tx'
        : '${formatRowCount(table.rows.length)} rows';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: ImportMonoLabel(state.fileName ?? 'Preview'),
            ),
            ImportMonoLabel(countLabel),
          ],
        ),
        const SizedBox(height: 8),
        if (state.isStructured)
          Expanded(
            child: SingleChildScrollView(
              child: StructuredPreviewCards(table: table, format: state.format!),
            ),
          )
        else ...[
          HeaderRowToggle(
            value: state.hasHeaderRow,
            onChanged: controller.toggleHeaderRow,
          ),
          const SizedBox(height: 10),
          Expanded(
            child: SingleChildScrollView(
              child: TabularPreviewGrid(headers: table.headers, rows: table.rows),
            ),
          ),
        ],
        const SizedBox(height: 12),
        SproutButton(
          label: 'Continue',
          variant: SproutButtonVariant.primary,
          expanded: false,
          onPressed: controller.goToMapping,
        ),
        const SizedBox(height: 4),
        Text(
          state.isStructured
              ? 'Sample transactions from your file'
              : 'First rows shown — full file stays on device',
          style: SproutFonts.body(fontSize: 10, color: colors.inkSoft),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _MappingStep extends StatelessWidget {
  const _MappingStep({required this.state, required this.controller});

  final ImportWizardState state;
  final ImportWizardController controller;

  @override
  Widget build(BuildContext context) {
    final table = state.table!;
    final colors = context.sproutColors;
    final headers = table.headers;
    final canContinue = state.canAdvanceFromMapping;

    return ListView(
      children: [
        if (state.isStructured)
          ImportCard(
            backgroundColor: colors.plumTint,
            borderColor: colors.plum,
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '✓ We mapped this for you',
                  style: SproutFonts.body(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: colors.plum,
                  ),
                ),
                Text(
                  'Tap any field to override.',
                  style: SproutFonts.body(fontSize: 9.5, color: colors.inkSoft),
                ),
              ],
            ),
          )
        else
          const ImportMonoLabel('• required   ◦ optional'),
        const SizedBox(height: 4),
        ..._primaryMappingFields(state).map((field) {
          if (state.isStructured) {
            return MappingPillRow(
              field: field,
              headers: headers,
              selectedIndex: state.columnMappings[field],
              onChanged: (value) => controller.updateColumnMapping(field, value),
              showConfirm: field == ImportTargetField.merchant,
              confirmed: state.merchantConfirmed,
              onConfirm: controller.confirmMerchantMapping,
            );
          }
          return MappingDropdownRow(
            field: field,
            headers: headers,
            selectedIndex: state.columnMappings[field],
            onChanged: (value) => controller.updateColumnMapping(field, value),
            forceUnset: field == ImportTargetField.merchant && state.columnMappings[field] == null,
          );
        }),
        Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 8),
          child: Text(
            'If both Description and Memo are filled, we\'ll combine them into one description.',
            style: SproutFonts.body(
              fontSize: 9,
              color: colors.inkSoft,
              height: 1.4,
            ).copyWith(fontStyle: FontStyle.italic),
          ),
        ),
        if (!state.isStructured) ...[
          const SizedBox(height: 12),
          ImportCard(
            backgroundColor: colors.slateTint,
            borderColor: colors.slate,
            padding: const EdgeInsets.all(11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ImportMonoLabel('Split Debit / Credit columns', color: colors.slate),
                const SizedBox(height: 4),
                MappingDropdownRow(
                  field: ImportTargetField.debit,
                  headers: headers,
                  selectedIndex: state.columnMappings[ImportTargetField.debit],
                  onChanged: (value) =>
                      controller.updateColumnMapping(ImportTargetField.debit, value),
                ),
                MappingDropdownRow(
                  field: ImportTargetField.credit,
                  headers: headers,
                  selectedIndex: state.columnMappings[ImportTargetField.credit],
                  onChanged: (value) =>
                      controller.updateColumnMapping(ImportTargetField.credit, value),
                ),
                const SizedBox(height: 9),
                Text(
                  'Which side is positive?',
                  style: SproutFonts.body(fontSize: 9.5, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                SignConventionSegment(
                  selected: state.signConvention,
                  onChanged: controller.updateSignConvention,
                ),
                const SizedBox(height: 6),
                Text(
                  'Sets how the merged Amount is signed.',
                  style: SproutFonts.body(fontSize: 9, color: colors.inkSoft),
                ),
              ],
            ),
          ),
        ],
        if (state.error != null) ...[
          const SizedBox(height: 8),
          Text(
            state.error!,
            style: SproutFonts.body(fontSize: 9.5, fontWeight: FontWeight.w600, color: colors.expense),
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: 12),
        SproutButton(
          label: 'Continue',
          variant: SproutButtonVariant.primary,
          expanded: false,
          onPressed: canContinue ? controller.goToDateFormat : null,
        ),
        if (!canContinue) ...[
          const SizedBox(height: 6),
          Text(
            state.isStructured && !state.merchantConfirmed
                ? 'Confirm the Merchant mapping to continue'
                : 'Select a Merchant column to continue',
            style: SproutFonts.body(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: colors.expense,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }

  List<ImportTargetField> _primaryMappingFields(ImportWizardState state) {
    return const [
      ImportTargetField.date,
      ImportTargetField.merchant,
      ImportTargetField.amount,
      ImportTargetField.description,
      ImportTargetField.memo,
    ];
  }
}

class _DateFormatStep extends StatelessWidget {
  const _DateFormatStep({required this.state, required this.controller});

  final ImportWizardState state;
  final ImportWizardController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final preview = controller.datePreviewSample() ?? '—';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ImportMonoLabel('How are dates written?'),
        const SizedBox(height: 8),
        for (final format in ImportDateFormat.values) ...[
          DateFormatOption(
            format: format,
            selected: state.dateFormat == format,
            onTap: () => controller.updateDateFormat(format),
          ),
          const SizedBox(height: 8),
        ],
        ImportCard(
          backgroundColor: colors.goldTint,
          borderColor: colors.gold,
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              const ImportMonoLabel('From your file'),
              const SizedBox(height: 4),
              Text(
                'Does this look right?',
                style: SproutFonts.display(fontSize: 16, fontWeight: FontWeight.w600),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                preview,
                style: SproutFonts.mono(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: colors.navy,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        const Spacer(),
        SproutButton(
          label: 'Continue',
          variant: SproutButtonVariant.primary,
          expanded: false,
          onPressed: controller.applyDateFormatAndValidate,
        ),
      ],
    );
  }
}

class _ValidationSummaryStep extends StatelessWidget {
  const _ValidationSummaryStep({required this.state, required this.controller});

  final ImportWizardState state;
  final ImportWizardController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final invalid = state.invalidRows;
    final total = state.mappedRows.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ImportCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Text(
                '${formatRowCount(total)} rows parsed',
                style: SproutFonts.display(fontSize: 22, fontWeight: FontWeight.w600),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                '${invalid.length} row${invalid.length == 1 ? '' : 's'} have issues',
                style: SproutFonts.body(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: colors.expense,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const ImportMonoLabel('Flagged rows'),
        const SizedBox(height: 7),
        Expanded(
          child: ListView(
            children: [
              for (final row in invalid.take(20))
                FlaggedRowTile(
                  rowNumber: row.sourceIndex,
                  reason: row.error ?? 'Invalid row',
                ),
            ],
          ),
        ),
        Row(
          children: [
            SproutButton(
              label: 'Back to mapping',
              variant: SproutButtonVariant.secondary,
              onPressed: controller.goBackToMapping,
            ),
            const SizedBox(width: 8),
            SproutButton(
              label: 'Skip ${invalid.length} & continue',
              variant: SproutButtonVariant.primary,
              onPressed: controller.skipInvalidAndContinue,
            ),
          ],
        ),
      ],
    );
  }
}

class _ReviewStep extends StatelessWidget {
  const _ReviewStep({required this.state, required this.controller});

  final ImportWizardState state;
  final ImportWizardController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final rows = state.skipInvalidRows ? state.validRows : state.mappedRows.where((r) => r.isValid).toList();
    final count = rows.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ImportCard(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          child: Text(
            '${formatRowCount(count)} transactions ready',
            style: SproutFonts.mono(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: colors.income,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.separated(
            itemCount: rows.take(50).length,
            separatorBuilder: (_, __) => Divider(height: 1, color: colors.hair),
            itemBuilder: (context, index) => ReviewTransactionRow(row: rows[index]),
          ),
        ),
        const SizedBox(height: 8),
        SproutButton(
          label: 'Import transactions',
          variant: SproutButtonVariant.primary,
          expanded: false,
          onPressed: count == 0 || state.isBusy ? null : controller.submitImport,
        ),
      ],
    );
  }
}

class _SubmittingStep extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 52,
            height: 52,
            child: CircularProgressIndicator(
              strokeWidth: 5,
              color: colors.navy,
              backgroundColor: colors.hair,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Importing transactions…',
            style: SproutFonts.display(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            'Large imports are saved in chunks as they complete',
            style: SproutFonts.body(fontSize: 10.5, color: colors.inkSoft),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _ResultStep extends ConsumerWidget {
  const _ResultStep({required this.state, required this.controller});

  final ImportWizardState state;
  final ImportWizardController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.sproutColors;
    final result = state.result;
    final success = result?.isSuccess == true;
    final batchRejected = !success;

    if (batchRejected && result == null && state.error != null) {
      return _BatchRejectedBody(
        errors: [BulkImportError(index: 0, reason: state.error!)],
        flaggedRows: state.mappedRows
            .where((row) => !row.isValid)
            .map((row) => (row.sourceIndex, row.error ?? 'Invalid row'))
            .toList(),
        onRetry: controller.retryFromBatchError,
      );
    }

    if (result == null) {
      return const Center(child: Text('No result'));
    }

    if (batchRejected) {
      return _BatchRejectedBody(
        errors: result.errors,
        flaggedRows: result.errors
            .map((error) => (error.index, error.reason))
            .toList(),
        onRetry: controller.retryFromBatchError,
      );
    }

    final duplicateRows = _duplicatePreviewRows(state, result);

    return ListView(
      children: [
        const SizedBox(height: 6),
        Center(child: ResultStatusIcon(success: true)),
        const SizedBox(height: 12),
        Text(
          '${formatRowCount(result.insertedCount)} imported',
          style: SproutFonts.display(fontSize: 18, fontWeight: FontWeight.w600),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 3),
        Text(
          '${formatRowCount(result.skippedDuplicateCount)} skipped as duplicates',
          style: SproutFonts.body(fontSize: 11, color: colors.inkSoft),
          textAlign: TextAlign.center,
        ),
        if (duplicateRows.isNotEmpty) ...[
          const SizedBox(height: 14),
          const ImportMonoLabel('Skipped duplicates'),
          const SizedBox(height: 6),
          ImportCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              children: [
                for (final item in duplicateRows)
                  DuplicateResultRow(
                    merchant: item.$1,
                    amount: item.$2,
                    matchedId: item.$3,
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 10),
        _IncomeDoneButton(
          onPressed: () {
            controller.reset();
            context.pop(true);
          },
        ),
      ],
    );
  }

  List<(String, double, String?)> _duplicatePreviewRows(
    ImportWizardState state,
    BulkImportResult result,
  ) {
    final rows = state.skipInvalidRows
        ? state.validRows
        : state.mappedRows.where((row) => row.isValid).toList();
    return result.skippedDuplicates.take(5).map((dup) {
      final row = dup.index >= 0 && dup.index < rows.length ? rows[dup.index] : null;
      final merchant = row?.merchant ?? 'Duplicate';
      final amount = row?.amount ?? 0;
      final id = dup.matchedTransactionId?.replaceAll(RegExp(r'[^0-9]'), '');
      return (merchant, amount, id);
    }).toList();
  }
}

class _BatchRejectedBody extends StatelessWidget {
  const _BatchRejectedBody({
    required this.errors,
    required this.flaggedRows,
    required this.onRetry,
  });

  final List<BulkImportError> errors;
  final List<(int, String)> flaggedRows;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final rows = flaggedRows.isNotEmpty
        ? flaggedRows
        : errors.map((error) => (error.index, error.reason)).toList();

    return ListView(
      children: [
        const SizedBox(height: 6),
        const Center(child: ResultStatusIcon(success: false)),
        const SizedBox(height: 12),
        Text(
          'Batch rejected',
          style: SproutFonts.display(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: colors.expense,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text(
            'Some rows could not be imported. Review the issue, then retry any missing rows.',
            style: SproutFonts.body(fontSize: 10.5, color: colors.inkSoft, height: 1.5),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 14),
        const ImportMonoLabel('What failed'),
        const SizedBox(height: 6),
        for (final (index, reason) in rows.take(10))
          FlaggedRowTile(rowNumber: index, reason: reason),
        const SizedBox(height: 10),
        SproutButton(
          label: 'Fix and retry',
          variant: SproutButtonVariant.danger,
          expanded: false,
          onPressed: onRetry,
        ),
      ],
    );
  }
}

class _IncomeDoneButton extends StatelessWidget {
  const _IncomeDoneButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    return Material(
      color: colors.income,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 11),
          alignment: Alignment.center,
          child: Text(
            'Done',
            style: SproutFonts.body(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
