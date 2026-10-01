import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/category_repository.dart';
import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import '../../shared/widgets/category_row.dart';
import '../../shared/widgets/delete_confirm_dialog.dart';
import '../../shared/widgets/sprout_toast.dart';
import '../../shared/widgets/sprout_palette_color.dart';
import 'models/category_item.dart';

/// Category list backed by `/api/v1/categories`.
class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  final _repository = CategoryRepository();

  var _loading = true;
  var _error = false;
  List<CategoryItem> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = false;
    });
    try {
      final items = await _repository.summary();
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = true;
      });
    }
  }

  void _openAdd() {
    context.push('/settings/categories/new').then((saved) {
      if (saved is CategoryItem) {
        _load();
      }
    });
  }

  void _openEdit(CategoryItem item) {
    context.push('/settings/categories/${item.id}/edit', extra: item).then((result) {
      if (!mounted || result == null) return;
      _load();
    });
  }

  Future<void> _deleteCategory(CategoryItem item) async {
    final confirmed = await showDeleteConfirmDialog(
      context,
      title: 'Delete this category?',
      body:
          '"${item.name}" will be removed. Existing transactions keep their labels, but the budget will no longer track.',
    );
    if (!confirmed || !mounted) return;
    try {
      await _repository.delete(item.id);
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      showSproutToast(
        context,
        const SproutToastData(
          title: 'Category deleted',
          kind: SproutToastKind.info,
        ),
      );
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
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.chevron_left_rounded),
          iconSize: 26,
          onPressed: () => context.pop(),
        ),
        title: const Text('Categories'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 18),
            child: Center(
              child: Material(
                color: colors.navy,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: _openAdd,
                  child: const SizedBox(
                    width: 34,
                    height: 34,
                    child: Icon(Icons.add_rounded, color: Colors.white),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
            children: [
              Text(
                'Progress bars use your category color to show spend against budget.',
                style: SproutFonts.body(
                  fontSize: 12.5,
                  color: colors.inkSoft,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 12),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'Could not load categories. Pull to refresh.',
                    style: SproutFonts.body(fontSize: 13, color: colors.expense),
                  ),
                )
              else
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: colors.card,
                    border: Border.all(color: colors.hair),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (var i = 0; i < _items.length; i++) ...[
                        if (i > 0)
                          Divider(height: 1, thickness: 1, color: colors.hair),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: CategoryRow(
                            name: _items[i].name,
                            icon: _items[i].icon,
                            iconColor: _items[i].paletteColor.resolve(colors),
                            spent: _items[i].spent,
                            limit: _items[i].budgetLimit,
                            fillColor: _items[i].paletteColor.resolve(colors),
                            overAmount: _items[i].overAmount,
                            onEdit: () => _openEdit(_items[i]),
                            onDelete: _items[i].system
                                ? null
                                : () => _deleteCategory(_items[i]),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
