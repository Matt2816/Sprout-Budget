import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import '../../core/utils/money_format.dart';
import '../../core/utils/sprout_dates.dart';
import '../../shared/widgets/form_nav_bar.dart';
import '../../shared/widgets/sprout_date_field.dart';
import '../../shared/widgets/segmented_control.dart';
import '../../shared/widgets/sprout_button.dart';
import '../../shared/widgets/sprout_form_field.dart';
import '../../shared/widgets/sprout_toast.dart';
import '../../shared/widgets/sprout_toggle.dart';
import '../../shared/widgets/type_segmented_control.dart';
import 'models/recurring_item.dart';

/// Add / edit recurring item — "04 Add / edit recurring" in
/// `screens-manage-forms.html`.
class RecurringFormScreen extends StatefulWidget {
  const RecurringFormScreen({super.key, this.existing});

  final RecurringItem? existing;

  bool get isEditing => existing != null;

  @override
  State<RecurringFormScreen> createState() => _RecurringFormScreenState();
}

class _RecurringFormScreenState extends State<RecurringFormScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _amountController;
  late DateTime _nextDate;
  late bool _isIncome;
  late String _frequency;
  late bool _isActive;

  static const _frequencies = ['Weekly', 'Monthly', 'Yearly'];

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _isIncome = existing == null || existing.amount >= 0;
    _frequency = existing?.frequencyLabel == 'WEEKLY'
        ? 'Weekly'
        : existing?.frequencyLabel == 'YEARLY'
            ? 'Yearly'
            : 'Monthly';
    _isActive = existing?.isActive ?? true;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _amountController = TextEditingController(
      text: existing != null
          ? NumberFormat('#,##0.00', 'en_US').format(existing.amount.abs())
          : '',
    );
    _nextDate = SproutDates.parseRecurringNextLabel(
          existing?.nextLabel ?? '',
          fallback: DateTime.now(),
        ) ??
        DateTime.now();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  double? _parseAmount() {
    final raw = _amountController.text.replaceAll(RegExp(r'[^\d.]'), '');
    if (raw.isEmpty) return null;
    final value = double.tryParse(raw);
    if (value == null) return null;
    return _isIncome ? value : -value;
  }

  bool get _canSave {
    return _nameController.text.trim().isNotEmpty && _parseAmount() != null;
  }

  RecurringCategory _categoryForName(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('paycheck') || lower.contains('salary')) {
      return RecurringCategory.income;
    }
    if (lower.contains('rent') || lower.contains('housing')) {
      return RecurringCategory.housing;
    }
    if (lower.contains('netflix') || lower.contains('subscription')) {
      return RecurringCategory.subscription;
    }
    if (lower.contains('gym') || lower.contains('health')) {
      return RecurringCategory.health;
    }
    return _isIncome ? RecurringCategory.income : RecurringCategory.other;
  }

  void _save() {
    if (!_canSave) return;
    final name = _nameController.text.trim();
    final amount = _parseAmount()!;
    final freqLabel = _frequency.toUpperCase();
    final nextLabel = _isActive
        ? SproutDates.formatRecurringNextLabel(_nextDate)
        : 'Paused';

    final item = RecurringItem(
      id: widget.existing?.id ??
          name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-'),
      name: name,
      category: _categoryForName(name),
      frequencyLabel: freqLabel,
      metaText: widget.existing?.metaText ??
          (_isIncome ? 'Direct deposit' : 'Expense'),
      amount: amount,
      nextLabel: nextLabel,
      isActive: _isActive,
    );

    context.pop(item);
    showSproutToast(
      context,
      SproutToastData(
        title: widget.isEditing ? 'Recurring item updated' : 'Recurring item saved',
        kind: SproutToastKind.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: SproutFormAppBar(
        title: widget.isEditing ? 'Edit recurring' : 'New recurring',
        onSave: _canSave ? _save : null,
        saveEnabled: _canSave,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          children: [
            SproutFormField(
              label: 'Type',
              child: SproutTypeSegmentedControl(
                isIncome: _isIncome,
                onChanged: (value) => setState(() => _isIncome = value),
              ),
            ),
            SproutFormField(
              label: 'Name',
              child: SproutTextInput(
                controller: _nameController,
                hintText: 'Paycheck — Acme Co.',
                onChanged: (_) => setState(() {}),
              ),
            ),
            SproutFormField(
              label: 'Amount',
              child: SproutTextInput(
                controller: _amountController,
                amountStyle: true,
                hintText: currencyInputHint(),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
              ),
            ),
            SproutFormField(
              label: 'Frequency',
              child: SproutSegmentedControl(
                labels: _frequencies,
                selectedIndex: _frequencies.indexOf(_frequency),
                onSelected: (index) =>
                    setState(() => _frequency = _frequencies[index]),
              ),
            ),
            SproutFormField(
              label: 'Next date',
              hint: 'Future transactions are created automatically on this date.',
              child: SproutDateField(
                value: _nextDate,
                onChanged: (date) => setState(() => _nextDate = date),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Active',
                    style: SproutFonts.body(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: context.sproutColors.inkSoft,
                    ),
                  ),
                  SproutToggle(
                    value: _isActive,
                    onChanged: (value) => setState(() => _isActive = value),
                  ),
                ],
              ),
            ),
            Row(
              children: [
                SproutButton(
                  label: 'Cancel',
                  variant: SproutButtonVariant.secondary,
                  onPressed: () => context.pop(),
                ),
                const SizedBox(width: 10),
                SproutButton(
                  label: 'Save recurring item',
                  variant: SproutButtonVariant.primary,
                  onPressed: _canSave ? _save : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
