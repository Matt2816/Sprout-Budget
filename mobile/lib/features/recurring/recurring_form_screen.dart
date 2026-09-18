import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/api/recurring_repository.dart';
import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import '../../core/utils/money_format.dart';
import '../../core/utils/sprout_dates.dart';
import '../../shared/widgets/delete_confirm_dialog.dart';
import '../../shared/widgets/form_nav_bar.dart';
import '../../shared/widgets/sprout_date_field.dart';
import '../../shared/widgets/segmented_control.dart';
import '../../shared/widgets/sprout_button.dart';
import '../../shared/widgets/sprout_form_field.dart';
import '../../shared/widgets/sprout_toast.dart';
import '../../shared/widgets/sprout_toggle.dart';
import '../../shared/widgets/type_segmented_control.dart';
import 'models/recurring_item.dart';

/// Add / edit recurring — frame **4b** in
/// `brand/sprout/designV1/screens-manage-forms.html` and the Recurring board.
///
/// Delete from this screen opens the frame **4c** confirmation modal.
class RecurringFormScreen extends StatefulWidget {
  const RecurringFormScreen({super.key, this.existing});

  final RecurringItem? existing;

  bool get isEditing => existing != null;

  @override
  State<RecurringFormScreen> createState() => _RecurringFormScreenState();
}

class _RecurringFormScreenState extends State<RecurringFormScreen> {
  final _repository = RecurringRepository();

  late final TextEditingController _nameController;
  late final TextEditingController _amountController;
  late DateTime _nextDate;
  late DateTime _backloadFrom;
  late bool _isIncome;
  late String _frequency;
  late bool _isActive;
  var _backload = false;
  var _saving = false;

  static const _frequencies = ['Weekly', 'Bi-weekly', 'Monthly', 'Yearly'];

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _isIncome = existing?.isIncome ?? true;
    _frequency = _labelFromApiFrequency(existing?.frequency);
    _isActive = existing?.isActive ?? true;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _amountController = TextEditingController(
      text: existing != null
          ? NumberFormat('#,##0.00', 'en_US').format(existing.amount.abs())
          : '',
    );
    _nextDate = existing?.nextDate ?? DateTime.now();
    final today = DateTime.now();
    _backloadFrom = DateTime(today.year, today.month - 3, 1);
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
    return double.tryParse(raw);
  }

  bool get _canSave {
    return !_saving &&
        _nameController.text.trim().isNotEmpty &&
        _parseAmount() != null;
  }

  DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  bool get _nextDateIsSendable {
    final date = DateTime(_nextDate.year, _nextDate.month, _nextDate.day);
    return !date.isBefore(_today);
  }

  static String _labelFromApiFrequency(String? frequency) {
    return switch (frequency?.toUpperCase()) {
      'WEEKLY' => 'Weekly',
      'BI_WEEKLY' => 'Bi-weekly',
      'YEARLY' => 'Yearly',
      _ => 'Monthly',
    };
  }

  static String _apiFrequencyFromLabel(String label) {
    return switch (label) {
      'Weekly' => 'WEEKLY',
      'Bi-weekly' => 'BI_WEEKLY',
      'Yearly' => 'YEARLY',
      _ => 'MONTHLY',
    };
  }

  DateTime? get _nextDateForUpdate {
    if (_nextDateIsSendable) return _nextDate;
    final existing = widget.existing?.nextDate;
    if (existing == null) return null;
    final existingDay = DateTime(existing.year, existing.month, existing.day);
    final selected = DateTime(_nextDate.year, _nextDate.month, _nextDate.day);
    if (existingDay == selected) return null;
    return _nextDate;
  }

  bool get _backloadFromIsSendable {
    final date = DateTime(
      _backloadFrom.year,
      _backloadFrom.month,
      _backloadFrom.day,
    );
    return !date.isAfter(_today);
  }

  Future<void> _save() async {
    if (!_canSave) return;
    if (!widget.isEditing && !_nextDateIsSendable) {
      showSproutToast(
        context,
        const SproutToastData(
          title: 'Next date must be today or later',
          kind: SproutToastKind.error,
        ),
      );
      return;
    }
    if (widget.isEditing &&
        !_nextDateIsSendable &&
        _nextDateForUpdate != null) {
      showSproutToast(
        context,
        const SproutToastData(
          title: 'Next date must be today or later',
          kind: SproutToastKind.error,
        ),
      );
      return;
    }
    if (_backload && !_backloadFromIsSendable) {
      showSproutToast(
        context,
        const SproutToastData(
          title: 'Backload date must be today or earlier',
          kind: SproutToastKind.error,
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final name = _nameController.text.trim();
      final amount = _parseAmount()!;
      final type = _isIncome ? 'INCOME' : 'EXPENSE';
      final frequency = _apiFrequencyFromLabel(_frequency);
      final backloadFrom = _backload ? _backloadFrom : null;
      final RecurringItem saved;
      if (widget.isEditing) {
        saved = await _repository.update(
          widget.existing!.id,
          type: type,
          name: name,
          amount: amount,
          frequency: frequency,
          nextDate: _nextDateForUpdate,
          active: _isActive,
          categoryId: widget.existing!.categoryId,
          backloadFrom: backloadFrom,
        );
      } else {
        saved = await _repository.create(
          type: type,
          name: name,
          amount: amount,
          frequency: frequency,
          nextDate: _nextDate,
          active: _isActive,
          backloadFrom: backloadFrom,
        );
      }
      if (!mounted) return;
      showSproutToast(
        context,
        SproutToastData(
          title:
              widget.isEditing ? 'Recurring item updated' : 'Recurring saved',
          subtitle: _backload
              ? 'Past transactions were backloaded'
              : saved.isActive
                  ? 'Next charge ${SproutDates.formatShortDate(saved.nextDate)}'
                  : null,
          kind: SproutToastKind.success,
        ),
      );
      context.pop(saved);
    } catch (_) {
      if (!mounted) return;
      showSproutToast(
        context,
        const SproutToastData(
          title: "Couldn't save changes",
          kind: SproutToastKind.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final item = widget.existing!;
    final confirmed = await showDeleteConfirmDialog(
      context,
      title: 'Delete this recurring item?',
      body: '"${item.name}" will stop generating future transactions. '
          'Past transactions won\'t be affected. This can\'t be undone.',
    );
    if (!confirmed || !mounted) return;
    try {
      await _repository.delete(item.id);
      if (!mounted) return;
      showSproutToast(
        context,
        const SproutToastData(
          title: 'Recurring item deleted',
          kind: SproutToastKind.info,
        ),
      );
      context.pop('deleted:${item.id}');
    } catch (_) {
      if (!mounted) return;
      showSproutToast(
        context,
        const SproutToastData(
          title: 'Could not delete recurring item',
          kind: SproutToastKind.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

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
              hint:
                  'Future transactions are created automatically on this date.',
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
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Backload',
                          style: SproutFonts.body(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: colors.inkSoft,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Create past transactions from a start date',
                          style: SproutFonts.body(
                            fontSize: 11,
                            color: colors.inkSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SproutToggle(
                    value: _backload,
                    onChanged: (value) => setState(() => _backload = value),
                  ),
                ],
              ),
            ),
            if (_backload)
              SproutFormField(
                label: 'Backload from',
                hint:
                    'Transactions are created on each scheduled date from this day through today.',
                child: SproutDateField(
                  value: _backloadFrom,
                  lastDate: _today,
                  onChanged: (date) => setState(() => _backloadFrom = date),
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
                      color: colors.inkSoft,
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
            if (widget.isEditing)
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _saving ? null : _delete,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.delete_outline_rounded,
                          size: 15,
                          color: colors.expense,
                        ),
                        const SizedBox(width: 7),
                        Text(
                          'Delete recurring item',
                          style: SproutFonts.body(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: colors.expense,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
