import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/api/category_repository.dart';
import '../../core/api/transaction_repository.dart';
import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import '../../shared/widgets/chip_select_row.dart';
import '../../shared/widgets/delete_confirm_dialog.dart';
import '../../shared/widgets/form_nav_bar.dart';
import '../../shared/widgets/source_chip.dart';
import '../../shared/widgets/sprout_form_field.dart';
import '../../shared/widgets/sprout_toast.dart';
import '../../shared/widgets/type_segmented_control.dart';
import '../categories/models/category_item.dart';
import 'models/transaction_item.dart';

/// Edit transaction form backed by transaction and category APIs.
class TransactionFormScreen extends StatefulWidget {
  const TransactionFormScreen({super.key, required this.item});

  final TransactionItem item;

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  final _transactions = TransactionRepository();
  final _categories = CategoryRepository();

  late final TextEditingController _amountController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _dateController;
  late bool _isIncome;
  late String? _selectedCategoryId;
  var _saving = false;
  List<CategoryItem> _categoryOptions = const [];

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _isIncome = item.amount >= 0;
    _selectedCategoryId = item.categoryId;
    _amountController = TextEditingController(
      text: NumberFormat('#,##0.00', 'en_US').format(item.amount.abs()),
    );
    _descriptionController = TextEditingController(text: item.name);
    _dateController = TextEditingController(
      text: item.dateLabel ?? DateFormat('MMMM d, yyyy').format(DateTime.now()),
    );
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await _categories.list();
      if (!mounted) return;
      setState(() => _categoryOptions = categories);
    } catch (_) {
      // Category chips stay empty; save still works without category change.
    }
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
    return widget.item.transactionDate ??
        DateFormat('MMMM d, yyyy').tryParse(_dateController.text.trim());
  }

  bool get _canSave {
    return !_saving &&
        _descriptionController.text.trim().isNotEmpty &&
        _parseAmount() != null;
  }

  String? get _selectedCategoryLabel {
    if (_selectedCategoryId == null) return null;
    for (final category in _categoryOptions) {
      if (category.id == _selectedCategoryId) return category.name;
    }
    return widget.item.categoryLabel;
  }

  Future<void> _save() async {
    if (!_canSave) return;
    setState(() => _saving = true);
    try {
      final amount = _parseAmount()!;
      final merchant = _descriptionController.text.trim();
      final date = _parseDate() ?? DateTime.now();
      var updated = await _transactions.update(
        widget.item.id,
        merchant: merchant,
        amount: amount,
        transactionDate: date,
        recategorize: false,
      );

      if (_selectedCategoryId != null &&
          _selectedCategoryId != widget.item.categoryId) {
        updated = await _transactions.updateCategory(
          widget.item.id,
          _selectedCategoryId!,
        );
      }

      if (!mounted) return;
      context.pop(updated);
      showSproutToast(
        context,
        const SproutToastData(
          title: 'Transaction saved',
          kind: SproutToastKind.success,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      showSproutToast(
        context,
        const SproutToastData(
          title: 'Could not save transaction',
          kind: SproutToastKind.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDeleteConfirmDialog(
      context,
      title: 'Delete this transaction?',
      body:
          '"${widget.item.name}" will be removed from your ledger. '
          'This can\'t be undone.',
    );
    if (!confirmed || !mounted) return;
    try {
      await _transactions.delete(widget.item.id);
      if (!mounted) return;
      context.pop('deleted:${widget.item.id}');
    } catch (_) {
      if (!mounted) return;
      showSproutToast(
        context,
        const SproutToastData(
          title: 'Could not delete transaction',
          kind: SproutToastKind.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final source = widget.item.source;
    final categoryLabels = _categoryOptions.map((c) => c.name).toList();
    final selectedLabel = _selectedCategoryLabel;

    return Scaffold(
      appBar: SproutFormAppBar(
        title: 'Edit transaction',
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
                amountStyle: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
              ),
            ),
            SproutFormField(
              label: 'Description',
              child: SproutTextInput(
                controller: _descriptionController,
                onChanged: (_) => setState(() {}),
              ),
            ),
            if (categoryLabels.isNotEmpty)
              SproutFormField(
                label: 'Category',
                child: SproutChipSelect<String>(
                  options: categoryLabels,
                  selected: selectedLabel ?? categoryLabels.first,
                  labelBuilder: (option) => option,
                  onSelected: (value) {
                    final match = _categoryOptions.firstWhere(
                      (category) => category.name == value,
                    );
                    setState(() => _selectedCategoryId = match.id);
                  },
                ),
              ),
            SproutFormField(
              label: 'Date',
              child: SproutTextInput(
                controller: _dateController,
                readOnly: true,
                onTap: () {},
              ),
            ),
            if (source != null)
              SproutFormField(
                label: 'Source',
                child: Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
                  decoration: BoxDecoration(
                    color: colors.paper,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: colors.hair),
                  ),
                  child: SourceChip(
                    label: source,
                    foreground: colors.slate,
                    borderColor: colors.slate,
                  ),
                ),
              ),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _delete,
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
                        'Delete transaction',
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

/// Loads a transaction by id when the edit route has no navigation extra.
class TransactionFormLoader extends StatefulWidget {
  const TransactionFormLoader({super.key, required this.id});

  final String id;

  @override
  State<TransactionFormLoader> createState() => _TransactionFormLoaderState();
}

class _TransactionFormLoaderState extends State<TransactionFormLoader> {
  final _repository = TransactionRepository();
  TransactionItem? _item;
  var _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final item = await _repository.get(widget.id);
      if (!mounted) return;
      setState(() => _item = item);
    } catch (_) {
      if (!mounted) return;
      setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_item != null) {
      return TransactionFormScreen(item: _item!);
    }
    if (_failed) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: TextButton(
            onPressed: () => context.pop(),
            child: const Text('Could not load transaction'),
          ),
        ),
      );
    }
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
