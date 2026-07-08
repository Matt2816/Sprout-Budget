import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/api/category_repository.dart';
import '../../core/api/transaction_repository.dart';
import '../../core/theme/sprout_colors.dart';
import '../../shared/widgets/chip_select_row.dart';
import '../../shared/widgets/form_nav_bar.dart';
import '../../shared/widgets/sprout_form_field.dart';
import '../../shared/widgets/sprout_toast.dart';
import '../../shared/widgets/type_segmented_control.dart';
import '../categories/models/category_item.dart';

/// Create a new transaction manually from the Activity add chooser.
class TransactionCreateScreen extends StatefulWidget {
  const TransactionCreateScreen({super.key});

  @override
  State<TransactionCreateScreen> createState() => _TransactionCreateScreenState();
}

class _TransactionCreateScreenState extends State<TransactionCreateScreen> {
  final _transactions = TransactionRepository();
  final _categories = CategoryRepository();

  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _dateController = TextEditingController(
    text: DateFormat('MMMM d, yyyy').format(DateTime.now()),
  );

  var _isIncome = false;
  String? _selectedCategoryId;
  var _saving = false;
  List<CategoryItem> _categoryOptions = const [];

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await _categories.list();
      if (!mounted) return;
      setState(() => _categoryOptions = categories);
    } catch (_) {}
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  double? _parseAmount() {
    final raw = _amountController.text.replaceAll(RegExp(r'[^\d.]'), '');
    if (raw.isEmpty) return null;
    final value = double.tryParse(raw);
    if (value == null) return null;
    return _isIncome ? value : -value;
  }

  DateTime? _parseDate() {
    return DateFormat('MMMM d, yyyy').tryParse(_dateController.text.trim()) ??
        DateFormat('yyyy-MM-dd').tryParse(_dateController.text.trim());
  }

  bool get _canSave {
    return !_saving &&
        _descriptionController.text.trim().isNotEmpty &&
        _parseAmount() != null;
  }

  Future<void> _save() async {
    if (!_canSave) return;
    setState(() => _saving = true);
    try {
      final created = await _transactions.create(
        merchant: _descriptionController.text.trim(),
        amount: _parseAmount()!,
        transactionDate: _parseDate() ?? DateTime.now(),
        categoryId: _selectedCategoryId,
      );
      if (!mounted) return;
      context.pop(created);
      showSproutToast(
        context,
        const SproutToastData(
          title: 'Transaction added',
          kind: SproutToastKind.success,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      showSproutToast(
        context,
        const SproutToastData(
          title: 'Could not add transaction',
          kind: SproutToastKind.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final categoryLabels = _categoryOptions.map((c) => c.name).toList();

    return Scaffold(
      appBar: SproutFormAppBar(
        title: 'Add transaction',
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
              label: 'Amount',
              child: SproutTextInput(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                hintText: '0.00',
              ),
            ),
            SproutFormField(
              label: 'Merchant / description',
              child: SproutTextInput(
                controller: _descriptionController,
                hintText: 'Where was this?',
              ),
            ),
            SproutFormField(
              label: 'Date',
              child: SproutTextInput(
                controller: _dateController,
                hintText: 'June 28, 2026',
              ),
            ),
            if (categoryLabels.isNotEmpty)
              SproutFormField(
                label: 'Category',
                child: SproutChipSelect<String>(
                  options: categoryLabels,
                  selected: _categoryOptions
                          .where((c) => c.id == _selectedCategoryId)
                          .map((c) => c.name)
                          .firstOrNull ??
                      categoryLabels.first,
                  labelBuilder: (option) => option,
                  onSelected: (value) {
                    final match = _categoryOptions.firstWhere(
                      (category) => category.name == value,
                    );
                    setState(() => _selectedCategoryId = match.id);
                  },
                ),
              ),
            if (_saving)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Center(
                  child: CircularProgressIndicator(color: colors.navy),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
