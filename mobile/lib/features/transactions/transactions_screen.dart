import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/transaction_repository.dart';
import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import '../import/widgets/activity_add_sheet.dart';
import '../../shared/widgets/delete_confirm_dialog.dart';
import '../../shared/widgets/search_box.dart';
import '../../shared/widgets/sprout_toast.dart';
import '../../shared/widgets/swipe_tx_row.dart';
import '../../shared/widgets/tx_row.dart';
import 'models/transaction_item.dart';

/// Transaction list backed by `/api/v1/transactions`.
class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final _repository = TransactionRepository();
  final _searchController = TextEditingController();

  var _selectedFilter = 0;
  var _query = '';
  var _loading = true;
  var _error = false;
  List<TransactionItem> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = false;
    });
    try {
      final items = await _repository.list(limit: 100, allPages: true);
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

  List<TransactionGroup> get _filteredGroups {
    final query = _query.trim().toLowerCase();
    var items = _items.where((item) {
      final matchesType = switch (_selectedFilter) {
        1 => item.amount > 0,
        2 => item.amount < 0,
        3 => item.needsReview,
        4 => true,
        _ => true,
      };
      if (!matchesType) return false;
      if (_selectedFilter != 4) return true;
      final date = item.transactionDate;
      if (date == null) return false;
      final now = DateTime.now();
      return date.year == now.year && date.month == now.month;
    });

    if (query.isNotEmpty) {
      items = items.where((t) => t.name.toLowerCase().contains(query));
    }

    return groupTransactionsByDate(items.toList());
  }

  Future<void> _deleteTransaction(TransactionItem item) async {
    try {
      await _repository.delete(item.id);
      if (!mounted) return;
      setState(() => _items.removeWhere((tx) => tx.id == item.id));
      showSproutToast(
        context,
        const SproutToastData(
          title: 'Transaction deleted',
          kind: SproutToastKind.info,
        ),
      );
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

  void _openEdit(TransactionItem item) {
    context.push('/activity/transactions/${item.id}/edit', extra: item).then((result) {
      if (!mounted || result == null) return;
      if (result is String && result.startsWith('deleted:')) {
        final id = result.split(':').last;
        setState(() => _items.removeWhere((tx) => tx.id == id));
        return;
      }
      if (result is TransactionItem) {
        setState(() {
          final index = _items.indexWhere((tx) => tx.id == result.id);
          if (index >= 0) {
            _items[index] = result;
          }
        });
      }
    });
  }

  Future<void> _openAddChooser() async {
    final choice = await showActivityAddSheet(context);
    if (!mounted || choice == null) return;

    switch (choice) {
      case ActivityAddChoice.manual:
        final created = await context.push('/activity/transactions/new');
        if (created != null && mounted) {
          await _load();
        }
      case ActivityAddChoice.import:
        final imported = await context.push<bool>('/activity/import');
        if (imported == true && mounted) {
          await _load();
        }
    }
  }

  Future<void> _confirmHighStakesDelete(TransactionItem item) async {
    final confirmed = await showDeleteConfirmDialog(
      context,
      title: 'Delete this transaction?',
      body:
          '"${item.name}" will be removed from your ledger. '
          'This can\'t be undone.',
    );
    if (!context.mounted) return;
    if (confirmed) {
      await _deleteTransaction(item);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final groups = _filteredGroups;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Transactions',
                      style: SproutFonts.body(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: colors.ink,
                      ),
                    ),
                  ),
                  Material(
                    color: colors.navy,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      onTap: _openAddChooser,
                      borderRadius: BorderRadius.circular(10),
                      child: const SizedBox(
                        width: 34,
                        height: 34,
                        child: Icon(Icons.add, color: Colors.white, size: 20),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SproutSearchBox(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
            ),
            const SizedBox(height: 10),
            FilterChipRow(
              labels: transactionFilterLabels,
              selectedIndex: _selectedFilter,
              onSelected: (index) {
                if (index == 3) {
                  context.push('/activity/review').then((_) {
                    if (mounted) _load();
                  });
                  return;
                }
                setState(() => _selectedFilter = index);
              },
            ),
            const SizedBox(height: 10),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  'Could not load transactions. Pull to refresh.',
                  style: SproutFonts.body(fontSize: 13, color: colors.expense),
                ),
              )
            else if (groups.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  'No transactions match your filters.',
                  style: SproutFonts.body(fontSize: 13, color: colors.inkSoft),
                ),
              )
            else
              for (final group in groups) ...[
                TxDateHeader(label: group.dateLabel),
                SwipeTxGroup(
                  children: [
                    for (final item in group.items)
                      SwipeTxRow(
                        data: item.toTxRowData(colors, showCategoryTag: true),
                        onEdit: () => _openEdit(item),
                        onDelete: () {
                          if (item.amount.abs() >= 500) {
                            _confirmHighStakesDelete(item);
                          } else {
                            _deleteTransaction(item);
                          }
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 14),
              ],
          ],
        ),
      ),
    );
  }
}
