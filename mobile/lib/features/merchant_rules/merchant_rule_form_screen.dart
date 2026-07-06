import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/category_repository.dart';
import '../../core/api/merchant_rule_repository.dart';
import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import '../../shared/widgets/chip_select_row.dart';
import '../../shared/widgets/delete_confirm_dialog.dart';
import '../../shared/widgets/form_nav_bar.dart';
import '../../shared/widgets/segmented_control.dart';
import '../../shared/widgets/sprout_form_field.dart';
import '../../shared/widgets/sprout_toast.dart';
import '../../shared/widgets/sprout_toggle.dart';
import '../categories/models/category_item.dart';
import 'models/merchant_rule.dart';

/// Add / edit merchant rule backed by `/api/v1/merchant-rules`.
class MerchantRuleFormScreen extends StatefulWidget {
  const MerchantRuleFormScreen({super.key, this.existing, this.seed});

  final MerchantRule? existing;
  final MerchantRule? seed;

  bool get isEditing => existing != null;

  MerchantRule? get _initial => existing ?? seed;

  @override
  State<MerchantRuleFormScreen> createState() => _MerchantRuleFormScreenState();
}

class _MerchantRuleFormScreenState extends State<MerchantRuleFormScreen> {
  final _rules = MerchantRuleRepository();
  final _categories = CategoryRepository();

  late final TextEditingController _patternController;
  late MerchantMatchType _matchType;
  late bool _applyToPast;
  var _saving = false;
  var _loadingCategories = true;
  List<CategoryItem> _categoryOptions = const [];
  String? _selectedCategoryId;

  @override
  void initState() {
    super.initState();
    final initial = widget._initial;
    _patternController = TextEditingController(
      text: initial?.merchantName ?? '',
    );
    _selectedCategoryId = initial?.categoryId;
    _matchType = initial?.matchType ?? MerchantMatchType.contains;
    _applyToPast = initial?.applyToPast ?? false;
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await _categories.list();
      if (!mounted) return;
      setState(() {
        _categoryOptions = categories;
        _loadingCategories = false;
        _selectedCategoryId ??= _resolveInitialCategoryId(categories);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingCategories = false);
    }
  }

  String? _resolveInitialCategoryId(List<CategoryItem> categories) {
    if (categories.isEmpty) return null;
    final initial = widget._initial;
    if (initial?.categoryId.isNotEmpty == true) {
      return initial!.categoryId;
    }
    if (initial?.categoryName.isNotEmpty == true) {
      for (final category in categories) {
        if (category.name == initial!.categoryName) return category.id;
      }
    }
    return categories.first.id;
  }

  @override
  void dispose() {
    _patternController.dispose();
    super.dispose();
  }

  bool get _canSave =>
      !_saving &&
      !_loadingCategories &&
      _patternController.text.trim().isNotEmpty &&
      _selectedCategoryId != null;

  String? get _selectedCategoryName {
    final id = _selectedCategoryId;
    if (id == null) return null;
    for (final category in _categoryOptions) {
      if (category.id == id) return category.name;
    }
    return widget._initial?.categoryName;
  }

  Future<void> _save() async {
    if (!_canSave) return;
    setState(() => _saving = true);
    try {
      final pattern = _patternController.text.trim().toUpperCase();
      final categoryId = _selectedCategoryId!;
      final MerchantRule saved;
      if (widget.isEditing) {
        saved = await _rules.update(
          widget.existing!.id,
          pattern: pattern,
          categoryId: categoryId,
          matchType: _matchType,
        );
      } else {
        saved = await _rules.create(
          pattern: pattern,
          categoryId: categoryId,
          matchType: _matchType,
        );
      }
      if (!mounted) return;
      context.pop(saved);
      showSproutToast(
        context,
        SproutToastData(
          title: widget.isEditing ? 'Rule updated' : 'Rule saved',
          kind: SproutToastKind.success,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      showSproutToast(
        context,
        const SproutToastData(
          title: 'Could not save rule',
          kind: SproutToastKind.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final rule = widget.existing!;
    final confirmed = await showDeleteConfirmDialog(
      context,
      title: 'Delete this rule?',
      body:
          'Transactions from "${rule.merchantName}" will no longer be auto-categorized.',
    );
    if (!confirmed || !mounted) return;
    try {
      await _rules.delete(rule.id);
      if (!mounted) return;
      context.pop('deleted:${rule.id}');
    } catch (_) {
      if (!mounted) return;
      showSproutToast(
        context,
        const SproutToastData(
          title: 'Could not delete rule',
          kind: SproutToastKind.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final existing = widget.existing;
    final categoryNames = _categoryOptions.map((c) => c.name).toList();
    final selectedName = _selectedCategoryName;

    return Scaffold(
      appBar: SproutFormAppBar(
        title: widget.isEditing ? 'Edit rule' : 'New rule',
        onSave: _canSave ? _save : null,
        saveEnabled: _canSave,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          children: [
            SproutFormField(
              label: 'Merchant name or pattern',
              child: SproutTextInput(
                controller: _patternController,
                hintText: 'TARGET',
                readOnly: existing?.isAutomatic == true,
                onChanged: (_) => setState(() {}),
              ),
            ),
            SproutFormField(
              label: 'Match type',
              child: SproutSegmentedControl(
                labels: const ['Contains', 'Exact'],
                selectedIndex: _matchType == MerchantMatchType.exact ? 1 : 0,
                onSelected: (index) {
                  if (existing?.isAutomatic == true) return;
                  setState(() {
                    _matchType = index == 1
                        ? MerchantMatchType.exact
                        : MerchantMatchType.contains;
                  });
                },
              ),
            ),
            if (categoryNames.isNotEmpty)
              SproutFormField(
                label: 'Category',
                child: SproutChipSelect<String>(
                  options: categoryNames,
                  selected: selectedName ?? categoryNames.first,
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
              label: 'Apply to past transactions',
              hint: _applyToPast
                  ? 'When on, matching past entries are recategorized immediately.'
                  : 'When off, only new transactions use this rule.',
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  SproutToggle(
                    value: _applyToPast,
                    onChanged: (value) => setState(() => _applyToPast = value),
                  ),
                ],
              ),
            ),
            if (existing?.isAutomatic == true &&
                existing?.matchedTransactionCount != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  'Auto-detected rule · ${existing!.matchedTransactionCount} transactions matched.',
                  style: SproutFonts.body(
                    fontSize: 10.5,
                    color: colors.inkSoft,
                    height: 1.4,
                  ),
                ),
              ),
            if (widget.isEditing && existing?.isAutomatic != true)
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
                          'Delete rule',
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
