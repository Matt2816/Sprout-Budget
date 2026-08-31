import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/recurring_repository.dart';
import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import '../../shared/widgets/delete_confirm_dialog.dart';
import '../../shared/widgets/recurring_card.dart';
import '../../shared/widgets/sprout_toast.dart';
import '../../shared/widgets/summary_pill.dart';
import 'models/recurring_item.dart';

/// Recurring income & expenses — Flutter port of frame **4** in
/// `brand/sprout/designV1/Sprout Budget — Dashboard & Activity.htm`.
///
/// Tap a row to edit (frame 4b). Long-press or delete from the edit screen
/// opens the confirmation modal (frame 4c).
class RecurringScreen extends StatefulWidget {
  const RecurringScreen({super.key});

  @override
  State<RecurringScreen> createState() => _RecurringScreenState();
}

class _RecurringScreenState extends State<RecurringScreen> {
  final _repository = RecurringRepository();

  var _loading = true;
  var _error = false;
  double _monthlyIn = 0;
  double _monthlyOut = 0;
  List<RecurringItem> _items = const [];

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
      final summary = await _repository.list();
      if (!mounted) return;
      setState(() {
        _monthlyIn = summary.monthlyRecurringIn;
        _monthlyOut = summary.monthlyRecurringOut;
        _items = summary.items;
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

  Future<void> _handleToggle(String id, bool value) async {
    final index = _items.indexWhere((item) => item.id == id);
    if (index < 0) return;
    final previous = _items[index];
    setState(() {
      _items[index] = previous.copyWith(isActive: value);
    });
    try {
      await _repository.setActive(id, value);
      if (!mounted) return;
      await _load();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _items[index] = previous;
      });
      showSproutToast(
        context,
        const SproutToastData(
          title: "Couldn't save changes",
          kind: SproutToastKind.error,
        ),
      );
    }
  }

  void _openAdd() {
    context.push('/settings/recurring/new').then((saved) {
      if (saved is RecurringItem || saved == true) {
        _load();
      }
    });
  }

  void _openEdit(String id) {
    final item = _items.firstWhere((entry) => entry.id == id);
    context.push('/settings/recurring/$id/edit', extra: item).then((result) {
      if (!mounted || result == null) return;
      _load();
    });
  }

  Future<void> _handleDelete(String id) async {
    final item = _items.firstWhere((entry) => entry.id == id);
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
      await _load();
      if (!mounted) return;
      showSproutToast(
        context,
        const SproutToastData(
          title: 'Recurring item deleted',
          kind: SproutToastKind.info,
        ),
      );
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
    final active = _items.where((item) => item.isActive).toList();
    final paused = _items.where((item) => !item.isActive).toList();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.chevron_left_rounded),
          iconSize: 26,
          onPressed: () => context.pop(),
        ),
        title: const Text('Recurring'),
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
              SummaryPillRow(
                pills: [
                  SummaryPill(
                    kind: SummaryPillKind.income,
                    label: 'Monthly recurring in',
                    amount: _monthlyIn,
                    compact: true,
                  ),
                  SummaryPill(
                    kind: SummaryPillKind.expense,
                    label: 'Monthly recurring out',
                    amount: -_monthlyOut.abs(),
                    compact: true,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'Could not load recurring items. Pull to refresh.',
                    style:
                        SproutFonts.body(fontSize: 13, color: colors.expense),
                  ),
                )
              else ...[
                if (active.isNotEmpty) ...[
                  RecurringCard(
                    label: 'Active',
                    items: [
                      for (final item in active) item.toListItemData(colors),
                    ],
                    onToggleItem: _handleToggle,
                    onDeleteItem: _handleDelete,
                    onTapItem: _openEdit,
                  ),
                  const SizedBox(height: 14),
                ],
                if (paused.isNotEmpty)
                  RecurringCard(
                    label: 'Paused',
                    items: [
                      for (final item in paused) item.toListItemData(colors),
                    ],
                    onToggleItem: _handleToggle,
                    onDeleteItem: _handleDelete,
                    onTapItem: _openEdit,
                  ),
                if (active.isEmpty && paused.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      'No recurring income or expenses yet. Tap + to add one.',
                      textAlign: TextAlign.center,
                      style: SproutFonts.body(
                        fontSize: 13,
                        color: colors.inkSoft,
                        height: 1.5,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
