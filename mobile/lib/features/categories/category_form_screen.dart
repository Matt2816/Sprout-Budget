import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/api/category_repository.dart';
import '../../core/utils/money_format.dart';
import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import '../../shared/widgets/color_picker_row.dart';
import '../../shared/widgets/delete_confirm_dialog.dart';
import '../../shared/widgets/form_nav_bar.dart';
import '../../shared/widgets/sprout_button.dart';
import '../../shared/widgets/sprout_form_field.dart';
import '../../shared/widgets/sprout_palette_color.dart';
import '../../shared/widgets/sprout_toast.dart';
import 'models/category_item.dart';

/// Add / edit category form backed by `/api/v1/categories`.
class CategoryFormScreen extends StatefulWidget {
  const CategoryFormScreen({super.key, this.existing});

  final CategoryItem? existing;

  bool get isEditing => existing != null;

  @override
  State<CategoryFormScreen> createState() => _CategoryFormScreenState();
}

class _CategoryFormScreenState extends State<CategoryFormScreen> {
  final _repository = CategoryRepository();

  late final TextEditingController _nameController;
  late final TextEditingController _budgetController;
  late SproutPaletteColor _selectedColor;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _budgetController = TextEditingController(
      text: existing != null && existing.budgetLimit > 0
          ? formatCurrencyInput(existing.budgetLimit)
          : '',
    );
    _selectedColor = existing?.paletteColor ?? SproutPaletteColor.plum;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _budgetController.dispose();
    super.dispose();
  }

  String formatCurrencyInput(double amount) {
    return NumberFormat('#,##0.00', 'en_US').format(amount);
  }

  bool get _canSave =>
      !_saving && _nameController.text.trim().isNotEmpty;

  IconData _iconForColor(SproutPaletteColor color) {
    return switch (color) {
      SproutPaletteColor.navy => Icons.home_rounded,
      SproutPaletteColor.income => Icons.savings_outlined,
      SproutPaletteColor.slate => Icons.local_shipping_outlined,
      SproutPaletteColor.gold => Icons.shopping_bag_outlined,
      SproutPaletteColor.plum => Icons.subscriptions_outlined,
      SproutPaletteColor.expense => Icons.shopping_cart_outlined,
    };
  }

  double? _parseBudget() {
    final raw = _budgetController.text.replaceAll(RegExp(r'[^\d.]'), '');
    if (raw.isEmpty) return null;
    return double.tryParse(raw);
  }

  Future<void> _save() async {
    if (!_canSave) return;
    setState(() => _saving = true);
    try {
      final name = _nameController.text.trim();
      final icon = _iconForColor(_selectedColor);
      final monthlyBudget = _parseBudget();
      final CategoryItem saved;
      if (widget.isEditing) {
        saved = await _repository.update(
          widget.existing!.id,
          name: name,
          paletteColor: _selectedColor,
          icon: icon,
          monthlyBudget: monthlyBudget,
        );
      } else {
        saved = await _repository.create(
          name: name,
          paletteColor: _selectedColor,
          icon: icon,
          monthlyBudget: monthlyBudget,
        );
      }
      if (!mounted) return;
      context.pop(saved);
      showSproutToast(
        context,
        SproutToastData(
          title: widget.isEditing ? 'Category updated' : 'Category saved',
          kind: SproutToastKind.success,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      showSproutToast(
        context,
        const SproutToastData(
          title: 'Could not save category',
          kind: SproutToastKind.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final category = widget.existing!;
    final confirmed = await showDeleteConfirmDialog(
      context,
      title: 'Delete this category?',
      body:
          '"${category.name}" will be removed. Existing transactions keep their labels, but the budget will no longer track.',
    );
    if (!confirmed || !mounted) return;
    try {
      await _repository.delete(category.id);
      if (!mounted) return;
      context.pop('deleted:${category.id}');
    } catch (_) {
      if (!mounted) return;
      showSproutToast(
        context,
        const SproutToastData(
          title: 'Could not delete category',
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
        title: widget.isEditing ? 'Edit category' : 'Add category',
        onSave: _canSave ? _save : null,
        saveEnabled: _canSave,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          children: [
            SproutFormField(
              label: 'Name',
              child: SproutTextInput(
                controller: _nameController,
                hintText: 'Entertainment',
                onChanged: (_) => setState(() {}),
              ),
            ),
            SproutFormField(
              label: 'Color',
              child: SproutColorPicker(
                selected: _selectedColor,
                onSelected: (color) => setState(() => _selectedColor = color),
              ),
            ),
            SproutFormField(
              label: 'Monthly budget',
              hint: 'Optional monthly spending limit for this category.',
              child: SproutTextInput(
                controller: _budgetController,
                amountStyle: true,
                hintText: currencyInputHint(),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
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
                  label: 'Save category',
                  variant: SproutButtonVariant.primary,
                  onPressed: _canSave ? _save : null,
                ),
              ],
            ),
            if (widget.isEditing && widget.existing?.system != true)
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
                          'Delete category',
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
