import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import '../../shared/widgets/delete_confirm_dialog.dart';
import '../../shared/widgets/recurring_card.dart';
import '../../shared/widgets/sprout_toast.dart';
import '../../shared/widgets/summary_pill.dart';
import 'data/recurring_fixtures.dart';
import 'models/recurring_item.dart';

/// Recurring income & expenses — Flutter port of the "04 Recurring" phone
/// frame in `brand/sprout/designV1/screens-dashboard-activity.html`.
///
/// The HTML mockup's iPhone chrome (Dynamic Island, status bar, home
/// indicator, tab bar) is presentation-only scaffolding for the design
/// board; this screen instead relies on the real [Scaffold]/[AppBar]/
/// [SafeArea] and whatever [Navigator]/`go_router` shell hosts it.
class RecurringScreen extends StatefulWidget {
  const RecurringScreen({super.key});

  @override
  State<RecurringScreen> createState() => _RecurringScreenState();
}

class _RecurringScreenState extends State<RecurringScreen> {
  late final List<RecurringItem> _items = List.of(RecurringFixtures.items);

  void _handleToggle(String id, bool value) {
    setState(() {
      final index = _items.indexWhere((item) => item.id == id);
      if (index >= 0) {
        _items[index] = _items[index].copyWith(isActive: value);
      }
    });
  }

  void _openAdd() {
    context.push('/budgets/recurring/new').then((saved) {
      if (saved is RecurringItem) {
        setState(() => _items.add(saved));
      }
    });
  }

  void _openEdit(String id) {
    final item = _items.firstWhere((entry) => entry.id == id);
    context.push('/budgets/recurring/$id/edit', extra: item).then((saved) {
      if (saved is RecurringItem) {
        setState(() {
          final index = _items.indexWhere((entry) => entry.id == saved.id);
          if (index >= 0) {
            _items[index] = saved;
          }
        });
      }
    });
  }

  Future<void> _handleDelete(String id) async {
    final item = _items.firstWhere((entry) => entry.id == id);
    final confirmed = await showDeleteConfirmDialog(
      context,
      title: 'Delete this recurring item?',
      body:
          '"${item.name}" will stop generating future transactions. '
          'Past transactions won\'t be affected. This can\'t be undone.',
    );
    if (!confirmed) return;
    if (!mounted) return;

    setState(() => _items.removeWhere((entry) => entry.id == id));
    showSproutToast(
      context,
      SproutToastData(
        title: 'Recurring item deleted',
        kind: SproutToastKind.info,
        actionLabel: 'Undo',
        onAction: () => setState(() => _items.add(item)),
      ),
    );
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
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          children: [
            const SummaryPillRow(
              pills: [
                SummaryPill(
                  kind: SummaryPillKind.income,
                  label: 'Monthly recurring in',
                  amount: RecurringFixtures.monthlyRecurringIn,
                ),
                SummaryPill(
                  kind: SummaryPillKind.expense,
                  label: 'Monthly recurring out',
                  amount: RecurringFixtures.monthlyRecurringOut,
                ),
              ],
            ),
            const SizedBox(height: 16),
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
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Long-press a recurring item to delete',
                textAlign: TextAlign.center,
                style: SproutFonts.body(
                  fontSize: 10.5,
                  color: colors.inkSoft,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
