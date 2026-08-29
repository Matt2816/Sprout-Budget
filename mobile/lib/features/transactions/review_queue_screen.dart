import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/api/category_repository.dart';
import '../../core/api/transaction_repository.dart';
import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import '../../core/utils/money_format.dart';
import '../../shared/widgets/section_head.dart';
import '../../shared/widgets/sprout_palette_color.dart';
import '../../shared/widgets/sprout_toast.dart';
import '../categories/models/category_item.dart';
import 'models/transaction_item.dart';

/// One-at-a-time review queue — design screens 2c, 2d, and 2e.
class ReviewQueueScreen extends StatefulWidget {
  const ReviewQueueScreen({super.key});

  @override
  State<ReviewQueueScreen> createState() => _ReviewQueueScreenState();
}

class _ReviewQueueScreenState extends State<ReviewQueueScreen> {
  final _transactions = TransactionRepository();
  final _categories = CategoryRepository();

  var _loading = true;
  var _error = false;
  var _saving = false;
  var _completed = false;

  List<CategoryItem> _categoryOptions = const [];
  List<TransactionItem> _sessionItems = const [];
  String? _nextCursor;

  var _index = 0;
  var _sessionTotal = 0;
  var _remainingCount = 0;
  var _categorizedInSession = 0;
  int? _returnIndex;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = false;
      _completed = false;
    });
    try {
      final pageFuture = _transactions.listNeedsReview(limit: 50);
      final categoriesFuture = _categories.list();
      final page = await pageFuture;
      final categories = await categoriesFuture
        ..sort((a, b) {
          final order = a.sortOrder.compareTo(b.sortOrder);
          return order != 0 ? order : a.name.compareTo(b.name);
        });

      if (!mounted) return;
      setState(() {
        _categoryOptions = categories;
        _sessionItems = List<TransactionItem>.of(page.items);
        _nextCursor = page.nextCursor;
        _sessionTotal = page.totalCount;
        _remainingCount = page.totalCount;
        _index = 0;
        _categorizedInSession = 0;
        _returnIndex = null;
        _loading = false;
        _completed = page.totalCount == 0;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = true;
      });
    }
  }

  TransactionItem? get _currentItem {
    if (_index < 0 || _index >= _sessionItems.length) return null;
    return _sessionItems[_index];
  }

  bool get _canGoPrevious => _index > 0 && !_saving;

  bool get _canGoNext =>
      !_saving &&
      (_index < _sessionItems.length - 1 ||
          _nextCursor != null ||
          _returnIndex != null);

  Future<void> _fetchMoreIfNeeded() async {
    if (_nextCursor == null) return;
    final page = await _transactions.listNeedsReview(
      cursor: _nextCursor,
      limit: 50,
    );
    if (!mounted) return;
    setState(() {
      _sessionItems = [..._sessionItems, ...page.items];
      _nextCursor = page.nextCursor;
      _remainingCount = page.totalCount;
    });
  }

  Future<void> _advance({bool fromAssign = false}) async {
    if (_returnIndex != null && !fromAssign) {
      setState(() {
        _index = _returnIndex!;
        _returnIndex = null;
      });
      return;
    }

    var nextIndex = _index + 1;
    if (nextIndex >= _sessionItems.length) {
      await _fetchMoreIfNeeded();
    }

    if (!mounted) return;

    if (nextIndex >= _sessionItems.length) {
      setState(() {
        _completed = _remainingCount == 0;
        _returnIndex = null;
      });
      return;
    }

    setState(() {
      _index = nextIndex;
      _returnIndex = null;
    });
  }

  void _goPrevious() {
    if (!_canGoPrevious) return;
    setState(() {
      _returnIndex = _index;
      _index--;
    });
  }

  Future<void> _skipForNow() async {
    await _advance();
  }

  Future<void> _assignCategory(CategoryItem category) async {
    final item = _currentItem;
    if (item == null || _saving) return;

    final wasNeedsReview = item.needsReview;
    final revisiting = _returnIndex != null && _index < _returnIndex!;

    setState(() => _saving = true);
    try {
      final updated = await _transactions.updateCategory(item.id, category.id);
      if (!mounted) return;

      setState(() {
        _sessionItems[_index] = updated.copyWith(
          categoryLabel: category.name,
          needsReview: false,
        );
        if (wasNeedsReview) {
          _remainingCount = (_remainingCount - 1).clamp(0, _sessionTotal);
          _categorizedInSession++;
        }
        _saving = false;
      });

      if (revisiting) {
        setState(() {
          _index = _returnIndex!;
          _returnIndex = null;
        });
      } else if (wasNeedsReview) {
        await _advance(fromAssign: true);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showSproutToast(
        context,
        const SproutToastData(
          title: 'Could not save category',
          kind: SproutToastKind.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Scaffold(
      backgroundColor: colors.paper,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ReviewNavBar(
              remainingCount: _remainingCount,
              onBack: () => context.pop(_categorizedInSession),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error
                      ? _ReviewErrorState(onRetry: _load)
                      : _completed
                          ? _ReviewCompletedState(
                              categorizedCount: _categorizedInSession,
                              onDone: () => context.pop(_categorizedInSession),
                            )
                          : _buildQueueBody(colors),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQueueBody(SproutColors colors) {
    final item = _currentItem;
    if (item == null) {
      return _ReviewCompletedState(
        categorizedCount: _categorizedInSession,
        onDone: () => context.pop(_categorizedInSession),
      );
    }

    final progress = _sessionTotal == 0
        ? 0.0
        : _categorizedInSession / _sessionTotal;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ReviewStepper(
            canGoPrevious: _canGoPrevious,
            canGoNext: _canGoNext,
            positionLabel: '${_index + 1} of $_sessionTotal',
            onPrevious: _goPrevious,
            onNext: _skipForNow,
          ),
          const SizedBox(height: 4),
          _ReviewProgressBar(
            categorizedCount: _categorizedInSession,
            progress: progress,
          ),
          const SizedBox(height: 12),
          _ReviewFocusCard(item: item, colors: colors),
          const SizedBox(height: 14),
          if (!item.needsReview && item.categoryLabel != null) ...[
            Text(
              'Currently: ${item.categoryLabel}',
              style: SproutFonts.body(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: colors.navy,
              ),
            ),
            const SizedBox(height: 8),
          ],
          Text(
            'CHOOSE CATEGORY',
            style: SproutFonts.body(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: colors.inkSoft,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _CategoryPickList(
              categories: _categoryOptions,
              selectedCategoryId: item.categoryId,
              saving: _saving,
              onSelected: _assignCategory,
            ),
          ),
          TextButton(
            onPressed: _saving ? null : _skipForNow,
            style: TextButton.styleFrom(
              foregroundColor: colors.inkSoft,
              minimumSize: const Size.fromHeight(36),
            ),
            child: Text(
              'Skip for now',
              style: SproutFonts.body(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewNavBar extends StatelessWidget {
  const _ReviewNavBar({
    required this.remainingCount,
    required this.onBack,
  });

  final int remainingCount;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 18, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: Icon(Icons.arrow_back_ios_new_rounded, color: colors.ink, size: 18),
          ),
          Expanded(
            child: Text(
              'Need review',
              textAlign: TextAlign.center,
              style: SproutFonts.body(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: colors.ink,
              ),
            ),
          ),
          if (remainingCount > 0)
            ReviewChip(label: '$remainingCount')
          else
            const SizedBox(width: 48),
        ],
      ),
    );
  }
}

class _ReviewStepper extends StatelessWidget {
  const _ReviewStepper({
    required this.canGoPrevious,
    required this.canGoNext,
    required this.positionLabel,
    required this.onPrevious,
    required this.onNext,
  });

  final bool canGoPrevious;
  final bool canGoNext;
  final String positionLabel;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final disabledColor = colors.inkSoft.withValues(alpha: 0.45);

    return Row(
      children: [
        TextButton.icon(
          onPressed: canGoPrevious ? onPrevious : null,
          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 14, color: canGoPrevious ? colors.navy : disabledColor),
          label: Text(
            'Previous',
            style: SproutFonts.body(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: canGoPrevious ? colors.navy : disabledColor,
            ),
          ),
        ),
        Expanded(
          child: Text(
            positionLabel,
            textAlign: TextAlign.center,
            style: SproutFonts.mono(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: colors.inkSoft,
            ),
          ),
        ),
        TextButton.icon(
          onPressed: canGoNext ? onNext : null,
          iconAlignment: IconAlignment.end,
          icon: Icon(Icons.arrow_forward_ios_rounded, size: 14, color: canGoNext ? colors.navy : disabledColor),
          label: Text(
            'Next',
            style: SproutFonts.body(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: canGoNext ? colors.navy : disabledColor,
            ),
          ),
        ),
      ],
    );
  }
}

class _ReviewProgressBar extends StatelessWidget {
  const _ReviewProgressBar({
    required this.categorizedCount,
    required this.progress,
  });

  final int categorizedCount;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Row(
      children: [
        Text(
          '$categorizedCount categorized',
          style: SproutFonts.mono(fontSize: 10, color: colors.inkSoft),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: progress.clamp(0, 1),
              minHeight: 5,
              backgroundColor: colors.hair,
              color: colors.income,
            ),
          ),
        ),
      ],
    );
  }
}

class _ReviewFocusCard extends StatelessWidget {
  const _ReviewFocusCard({
    required this.item,
    required this.colors,
  });

  final TransactionItem item;
  final SproutColors colors;

  @override
  Widget build(BuildContext context) {
    final row = item.toTxRowData(colors);
    final dateLabel = item.transactionDate != null
        ? DateFormat('MMM d').format(item.transactionDate!)
        : item.dateLabel ?? '';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.hair),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: row.iconBackground,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(row.icon, size: 18, color: row.iconForeground),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: SproutFonts.body(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: colors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    if (item.source != null)
                      Text(
                        item.source!.toUpperCase(),
                        style: SproutFonts.mono(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: colors.inkSoft,
                        ),
                      ),
                    if (item.source != null && dateLabel.isNotEmpty)
                      const SizedBox(width: 8),
                    if (dateLabel.isNotEmpty)
                      Text(
                        dateLabel,
                        style: SproutFonts.mono(fontSize: 10, color: colors.inkSoft),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  formatSignedAmount(item.amount),
                  style: SproutFonts.mono(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: item.amount < 0 ? colors.expense : colors.income,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryPickList extends StatelessWidget {
  const _CategoryPickList({
    required this.categories,
    required this.selectedCategoryId,
    required this.saving,
    required this.onSelected,
  });

  final List<CategoryItem> categories;
  final String? selectedCategoryId;
  final bool saving;
  final ValueChanged<CategoryItem> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.card,
        border: Border.all(color: colors.hair),
        borderRadius: BorderRadius.circular(14),
      ),
      child: ListView.separated(
        padding: EdgeInsets.zero,
        itemCount: categories.length,
        separatorBuilder: (_, __) => Divider(height: 1, thickness: 1, color: colors.hair),
        itemBuilder: (context, index) {
          final category = categories[index];
          final selected = category.id == selectedCategoryId;
          final palette = category.paletteColor.resolve(colors);

          return Material(
            color: selected ? colors.navy.withValues(alpha: 0.04) : colors.card,
            child: InkWell(
              onTap: saving ? null : () => onSelected(category),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: palette,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        category.name,
                        style: SproutFonts.body(
                          fontSize: 14,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                          color: selected ? colors.navy : colors.ink,
                        ),
                      ),
                    ),
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected ? colors.navy : Colors.transparent,
                        border: Border.all(
                          color: selected ? colors.navy : colors.hair,
                          width: 2,
                        ),
                      ),
                      child: selected
                          ? const Icon(Icons.check, size: 14, color: Colors.white)
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ReviewErrorState extends StatelessWidget {
  const _ReviewErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Could not load review queue.',
              style: SproutFonts.body(fontSize: 14, color: colors.expense),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

class _ReviewCompletedState extends StatelessWidget {
  const _ReviewCompletedState({
    required this.categorizedCount,
    required this.onDone,
  });

  final int categorizedCount;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle_outline, size: 48, color: colors.income),
            const SizedBox(height: 12),
            Text(
              categorizedCount > 0
                  ? 'All caught up — $categorizedCount categorized'
                  : 'Nothing needs review right now',
              style: SproutFonts.body(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: colors.ink,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onDone, child: const Text('Done')),
          ],
        ),
      ),
    );
  }
}
