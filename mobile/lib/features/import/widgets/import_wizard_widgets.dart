import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/sprout_colors.dart';
import '../../../core/theme/sprout_fonts.dart';
import '../../../core/utils/money_format.dart';
import '../../../shared/widgets/sprout_button.dart';
import '../../../shared/widgets/sprout_toggle.dart';
import '../models/import_models.dart';

extension ImportTargetFieldLabel on ImportTargetField {
  String get label => switch (this) {
        ImportTargetField.date => 'Date',
        ImportTargetField.merchant => 'Merchant',
        ImportTargetField.description => 'Description',
        ImportTargetField.amount => 'Amount',
        ImportTargetField.debit => 'Debit',
        ImportTargetField.credit => 'Credit',
        ImportTargetField.currency => 'Currency',
        ImportTargetField.memo => 'Memo',
        ImportTargetField.reference => 'Reference',
      };

  bool get isRequired => switch (this) {
        ImportTargetField.date ||
        ImportTargetField.merchant ||
        ImportTargetField.amount =>
          true,
        _ => false,
      };
}

Future<bool?> showImportCancelDialog(BuildContext context) {
  final colors = context.sproutColors;
  return showDialog<bool>(
    context: context,
    barrierColor: const Color(0x6B14110E),
    builder: (context) => Dialog(
      backgroundColor: colors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Cancel import?',
              style: SproutFonts.display(fontSize: 15, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 7),
            Text(
              'Your file data will be cleared. Nothing has been saved to your ledger yet.',
              style: SproutFonts.body(fontSize: 11, color: colors.inkSoft, height: 1.5),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                SproutButton(
                  label: 'Keep going',
                  variant: SproutButtonVariant.secondary,
                  onPressed: () => Navigator.of(context).pop(false),
                ),
                const SizedBox(width: 8),
                SproutButton(
                  label: 'Cancel import',
                  variant: SproutButtonVariant.danger,
                  onPressed: () => Navigator.of(context).pop(true),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class ImportLaneStrip extends StatelessWidget {
  const ImportLaneStrip({super.key, required this.lane});

  final ImportLane lane;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final color = lane == ImportLane.tabular ? colors.slateTint : colors.plumTint;
    return ColoredBox(color: color, child: const SizedBox(height: 4, width: double.infinity));
  }
}

class ImportMonoLabel extends StatelessWidget {
  const ImportMonoLabel(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    return Text(
      text,
      style: SproutFonts.mono(
        fontSize: 8,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
        color: color ?? colors.inkSoft,
      ),
    );
  }
}

class ImportWizardNavRow extends StatelessWidget {
  const ImportWizardNavRow({
    super.key,
    required this.title,
    this.showBack = false,
    this.showCancel = true,
    this.onBack,
    this.onCancel,
  });

  final String title;
  final bool showBack;
  final bool showCancel;
  final VoidCallback? onBack;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 6),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: showBack
                ? IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    icon: Icon(Icons.chevron_left, color: colors.inkSoft, size: 22),
                    onPressed: onBack,
                  )
                : null,
          ),
          Expanded(
            child: Text(
              title,
              style: SproutFonts.body(fontSize: 13, fontWeight: FontWeight.w700),
              textAlign: showBack ? TextAlign.start : TextAlign.center,
            ),
          ),
          SizedBox(
            width: 64,
            child: showCancel
                ? Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: onCancel,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'Cancel',
                        style: SproutFonts.body(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: colors.expense,
                        ),
                      ),
                    ),
                  )
                : null,
          ),
        ],
      ),
    );
  }
}

class FormatBadge extends StatelessWidget {
  const FormatBadge({super.key, required this.format});

  final ImportFileFormat format;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final structured = !format.isTabular;
    final accent = structured ? colors.plum : colors.slate;
    final tint = structured ? colors.plumTint : colors.slateTint;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: accent),
      ),
      child: Text(
        format.badgeLabel,
        style: SproutFonts.mono(
          fontSize: 8.5,
          fontWeight: FontWeight.w600,
          color: accent,
        ),
      ),
    );
  }
}

class ImportCard extends StatelessWidget {
  const ImportCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.backgroundColor,
    this.borderColor,
    this.selected = false,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color? backgroundColor;
  final Color? borderColor;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? colors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected ? colors.navy : (borderColor ?? colors.hair),
          width: selected ? 1.5 : 1,
        ),
        boxShadow: selected
            ? [BoxShadow(color: colors.navy.withValues(alpha: 0.15), blurRadius: 0, spreadRadius: 1)]
            : null,
      ),
      child: child,
    );
  }
}

class IndeterminateProgressBar extends StatefulWidget {
  const IndeterminateProgressBar({super.key});

  @override
  State<IndeterminateProgressBar> createState() => _IndeterminateProgressBarState();
}

class _IndeterminateProgressBarState extends State<IndeterminateProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 6,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth * 0.42;
                final left = (constraints.maxWidth + width) * _controller.value - width;
                return Stack(
                  children: [
                    Container(color: colors.hair),
                    Positioned(
                      left: left.clamp(0, constraints.maxWidth - width),
                      width: width,
                      top: 0,
                      bottom: 0,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.navy,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class TabularPreviewGrid extends StatelessWidget {
  const TabularPreviewGrid({
    super.key,
    required this.headers,
    required this.rows,
    this.maxColumns = 3,
  });

  final List<String> headers;
  final List<List<String>> rows;
  final int maxColumns;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final visibleHeaders = headers.take(maxColumns).toList();
    final previewRows = rows.take(6).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: colors.hair),
            borderRadius: BorderRadius.circular(9),
            color: colors.card,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: visibleHeaders.length * 88.0,
                child: Column(
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(color: colors.slateTint),
                      child: Row(
                        children: [
                          for (final header in visibleHeaders)
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
                                decoration: BoxDecoration(
                                  border: Border(
                                    right: BorderSide(
                                      color: colors.hair,
                                      style: BorderStyle.solid,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  header,
                                  style: SproutFonts.mono(
                                    fontSize: 8,
                                    fontWeight: FontWeight.w600,
                                    color: colors.slate,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    for (final row in previewRows)
                      DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border(top: BorderSide(color: colors.hair)),
                        ),
                        child: Row(
                          children: [
                            for (var i = 0; i < visibleHeaders.length; i++)
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
                                  decoration: BoxDecoration(
                                    border: Border(
                                      right: BorderSide(color: colors.hair),
                                    ),
                                  ),
                                  child: Text(
                                    i < row.length ? row[i] : '',
                                    style: SproutFonts.mono(fontSize: 8, color: colors.inkSoft),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 5),
        Align(
          alignment: Alignment.centerRight,
          child: ImportMonoLabel('← scroll rows / cols →', color: colors.slate),
        ),
      ],
    );
  }
}

class StructuredPreviewCards extends StatelessWidget {
  const StructuredPreviewCards({
    super.key,
    required this.table,
    required this.format,
  });

  final ParsedImportTable table;
  final ImportFileFormat format;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final fieldNames = table.previewFieldNames;
    final previewRows = table.rows.take(3).toList();

    return Column(
      children: [
        for (final row in previewRows)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ImportCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Container(
                          height: 9,
                          decoration: BoxDecoration(
                            color: colors.hair.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FormatBadge(format: format),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _structuredPreviewLines(fieldNames, row),
                    style: SproutFonts.mono(fontSize: 10, color: colors.inkSoft, height: 1.7),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  String _structuredPreviewLines(List<String> fieldNames, List<String> row) {
    final buffer = StringBuffer();
    for (var i = 0; i < fieldNames.length && i < row.length; i++) {
      final value = row[i];
      if (value.isEmpty) continue;
      if (buffer.isNotEmpty) buffer.writeln();
      buffer.write('${fieldNames[i]} · $value');
    }
    return buffer.toString();
  }
}

class MappingDropdownRow extends StatelessWidget {
  const MappingDropdownRow({
    super.key,
    required this.field,
    required this.headers,
    required this.selectedIndex,
    required this.onChanged,
    this.subtitle,
    this.forceUnset = false,
  });

  final ImportTargetField field;
  final List<String> headers;
  final int? selectedIndex;
  final ValueChanged<int?> onChanged;
  final String? subtitle;
  final bool forceUnset;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final isSet = !forceUnset && selectedIndex != null;
    final label = isSet ? headers[selectedIndex!] : 'Select column';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      if (field.isRequired)
                        TextSpan(
                          text: '• ',
                          style: SproutFonts.body(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: colors.expense,
                          ),
                        ),
                      TextSpan(
                        text: field.label,
                        style: SproutFonts.body(fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: SproutFonts.body(fontSize: 8, color: colors.inkSoft),
                  ),
              ],
            ),
          ),
          Expanded(
            child: PopupMenuButton<int?>(
              initialValue: selectedIndex,
              onSelected: onChanged,
              itemBuilder: (context) => [
                const PopupMenuItem<int?>(value: null, child: Text('— Not mapped —')),
                for (var i = 0; i < headers.length; i++)
                  PopupMenuItem<int?>(value: i, child: Text(headers[i])),
              ],
              child: Container(
                height: 28,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: colors.card,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(
                    color: forceUnset
                        ? colors.expense
                        : (isSet ? colors.slate : colors.hair),
                    style: forceUnset ? BorderStyle.solid : BorderStyle.solid,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: SproutFonts.mono(
                          fontSize: 9,
                          color: forceUnset ? colors.expense : colors.inkSoft,
                        ).copyWith(fontStyle: forceUnset ? FontStyle.italic : FontStyle.normal),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Icon(Icons.expand_more, size: 16, color: colors.slate),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MappingPillRow extends StatelessWidget {
  const MappingPillRow({
    super.key,
    required this.field,
    required this.headers,
    required this.selectedIndex,
    required this.onChanged,
    this.confirmed = false,
    this.showConfirm = false,
    this.onConfirm,
    this.subtitle,
  });

  final ImportTargetField field;
  final List<String> headers;
  final int? selectedIndex;
  final ValueChanged<int?> onChanged;
  final bool confirmed;
  final bool showConfirm;
  final VoidCallback? onConfirm;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final isMerchant = field == ImportTargetField.merchant;
    final mapped = selectedIndex != null;
    final pillColor = isMerchant && confirmed ? colors.income : colors.plum;
    final pillTint = isMerchant && confirmed ? colors.incomeTint : colors.plumTint;
    final label = mapped ? headers[selectedIndex!] : 'Not present';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      if (field.isRequired)
                        TextSpan(
                          text: '• ',
                          style: SproutFonts.body(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: colors.expense,
                          ),
                        ),
                      TextSpan(
                        text: field.label,
                        style: SproutFonts.body(fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: SproutFonts.body(fontSize: 8, color: colors.inkSoft),
                  ),
              ],
            ),
          ),
          Expanded(
            child: mapped
                ? PopupMenuButton<int?>(
                    initialValue: selectedIndex,
                    onSelected: onChanged,
                    itemBuilder: (context) => [
                      const PopupMenuItem<int?>(value: null, child: Text('— Not mapped —')),
                      for (var i = 0; i < headers.length; i++)
                        PopupMenuItem<int?>(value: i, child: Text(headers[i])),
                    ],
                    child: Container(
                      height: 28,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: pillTint,
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(color: pillColor),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              label,
                              style: SproutFonts.mono(
                                fontSize: 9,
                                fontWeight: FontWeight.w500,
                                color: pillColor,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            'AUTO',
                            style: SproutFonts.mono(
                              fontSize: 7.5,
                              letterSpacing: 0.4,
                              color: pillColor.withValues(alpha: 0.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : MappingDropdownRow(
                    field: field,
                    headers: headers,
                    selectedIndex: selectedIndex,
                    onChanged: onChanged,
                  ),
          ),
          if (showConfirm)
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: Material(
                color: confirmed ? colors.incomeTint : colors.card,
                borderRadius: BorderRadius.circular(7),
                child: InkWell(
                  onTap: onConfirm,
                  borderRadius: BorderRadius.circular(7),
                  child: Container(
                    width: 26,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(
                        color: confirmed ? colors.income : colors.hair,
                      ),
                    ),
                    child: Icon(
                      Icons.check,
                      size: 14,
                      color: confirmed ? colors.income : colors.inkSoft,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class SignConventionSegment extends StatelessWidget {
  const SignConventionSegment({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final SignConvention selected;
  final ValueChanged<SignConvention> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: colors.hair),
      ),
      child: Row(
        children: [
          for (final option in SignConvention.values)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(option),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  decoration: BoxDecoration(
                    color: selected == option ? colors.navy : Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    option.label,
                    style: SproutFonts.body(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: selected == option ? Colors.white : colors.inkSoft,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class DateFormatOption extends StatelessWidget {
  const DateFormatOption({
    super.key,
    required this.format,
    required this.selected,
    required this.onTap,
  });

  final ImportDateFormat format;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    return GestureDetector(
      onTap: onTap,
      child: ImportCard(
        selected: selected,
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 11),
        child: Row(
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? colors.navy : colors.hair,
                  width: selected ? 5 : 1,
                ),
              ),
            ),
            const SizedBox(width: 9),
            Text(
              format.label,
              style: SproutFonts.mono(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: selected ? colors.ink : colors.inkSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FlaggedRowTile extends StatelessWidget {
  const FlaggedRowTile({super.key, required this.rowNumber, required this.reason});

  final int rowNumber;
  final String reason;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: colors.expenseTint,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.expense),
      ),
      child: Row(
        children: [
          Text(
            'R.${rowNumber + 1}',
            style: SproutFonts.mono(
              fontSize: 9,
              fontWeight: FontWeight.w600,
              color: colors.expense,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              reason,
              style: SproutFonts.body(fontSize: 10),
            ),
          ),
        ],
      ),
    );
  }
}

class ReviewTransactionRow extends StatelessWidget {
  const ReviewTransactionRow({super.key, required this.row});

  final MappedImportRow row;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final isIncome = row.amount >= 0;
    final dateLabel = _formatReviewDate(row.transactionDate);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: colors.hair.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.merchant,
                  style: SproutFonts.body(fontSize: 11, fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  dateLabel,
                  style: SproutFonts.mono(fontSize: 9, color: colors.inkSoft),
                ),
              ],
            ),
          ),
          Text(
            formatSignedAmount(row.amount),
            style: SproutFonts.mono(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: isIncome ? colors.income : colors.expense,
            ),
          ),
        ],
      ),
    );
  }

  String _formatReviewDate(String iso) {
    try {
      final parsed = DateTime.parse(iso);
      return DateFormat('MMM d').format(parsed);
    } catch (_) {
      return iso;
    }
  }
}

class ResultStatusIcon extends StatelessWidget {
  const ResultStatusIcon({super.key, required this.success});

  final bool success;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final accent = success ? colors.income : colors.expense;
    final tint = success ? colors.incomeTint : colors.expenseTint;
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: tint,
        shape: BoxShape.circle,
        border: Border.all(color: accent, width: 2),
      ),
      alignment: Alignment.center,
      child: Icon(
        success ? Icons.check : Icons.priority_high,
        color: accent,
        size: success ? 28 : 26,
      ),
    );
  }
}

class DuplicateResultRow extends StatelessWidget {
  const DuplicateResultRow({
    super.key,
    required this.merchant,
    required this.amount,
    this.matchedId,
  });

  final String merchant;
  final double amount;
  final String? matchedId;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$merchant ${formatSignedAmount(amount)}',
              style: SproutFonts.body(fontSize: 10, fontWeight: FontWeight.w600),
            ),
          ),
          if (matchedId != null)
            Text(
              'matched #$matchedId',
              style: SproutFonts.mono(fontSize: 8.5, color: colors.inkSoft),
            ),
        ],
      ),
    );
  }
}

class HeaderRowToggle extends StatelessWidget {
  const HeaderRowToggle({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return ImportCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Row(
        children: [
          SproutToggle(value: value, onChanged: onChanged),
          const SizedBox(width: 9),
          Text(
            'Row 1 contains headers',
            style: SproutFonts.body(fontSize: 10.5),
          ),
        ],
      ),
    );
  }
}

String formatRowCount(int count) {
  return NumberFormat.decimalPattern().format(count);
}
