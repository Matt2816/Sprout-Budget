import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/category_repository.dart';
import '../../core/api/merchant_rule_repository.dart';
import '../../core/api/transaction_repository.dart';
import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import '../../shared/widgets/delete_confirm_dialog.dart';
import '../../shared/widgets/merchant_rule_widgets.dart';
import '../../shared/widgets/sprout_toast.dart';
import '../../shared/widgets/sprout_palette_color.dart';
import '../categories/models/category_item.dart';
import '../transactions/models/transaction_item.dart';
import 'models/merchant_rule.dart';

/// Merchant auto-categorization rules backed by `/api/v1/merchant-rules`.
class MerchantRulesScreen extends StatefulWidget {
  const MerchantRulesScreen({super.key});

  @override
  State<MerchantRulesScreen> createState() => _MerchantRulesScreenState();
}

class _MerchantRulesScreenState extends State<MerchantRulesScreen> {
  final _rules = MerchantRuleRepository();
  final _transactions = TransactionRepository();
  final _categories = CategoryRepository();

  var _loading = true;
  var _error = false;
  var _dismissedSuggestion = false;
  MerchantSuggestion? _suggestion;
  List<MerchantRule> _automatic = const [];
  List<MerchantRule> _manual = const [];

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
      final results = await Future.wait([
        _rules.listAll(),
        _transactions.list(limit: 100),
        _categories.list(),
      ]);
      if (!mounted) return;
      final allRules = results[0] as List<MerchantRule>;
      final txs = results[1] as List<TransactionItem>;
      final categories = results[2] as List<CategoryItem>;
      setState(() {
        _automatic = allRules.where((rule) => rule.isAutomatic).toList();
        _manual = allRules.where((rule) => !rule.isAutomatic).toList();
        if (!_dismissedSuggestion) {
          _suggestion = _buildSuggestion(txs, categories);
        }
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

  MerchantSuggestion? _buildSuggestion(
    List<TransactionItem> transactions,
    List<CategoryItem> categories,
  ) {
    final uncategorized =
        transactions.where((tx) => tx.needsReview).toList(growable: false);
    if (uncategorized.isEmpty || categories.isEmpty) return null;

    final counts = <String, int>{};
    for (final tx in uncategorized) {
      final key = tx.name.trim().toUpperCase();
      if (key.isEmpty) continue;
      counts[key] = (counts[key] ?? 0) + 1;
    }
    if (counts.isEmpty) return null;

    final top = counts.entries.reduce(
      (a, b) => a.value >= b.value ? a : b,
    );
    if (top.value < 2) return null;

    final merchantKey = top.key;
    String? categoryId;
    for (final tx in transactions) {
      if (tx.name.trim().toUpperCase() == merchantKey &&
          tx.categoryId != null) {
        categoryId = tx.categoryId;
        break;
      }
    }

    final category = categoryId != null
        ? categories.firstWhere(
            (c) => c.id == categoryId,
            orElse: () => categories.first,
          )
        : categories.first;

    return MerchantSuggestion(
      merchantName: merchantKey,
      categoryName: category.name,
      transactionCount: top.value,
      paletteColor: category.paletteColor,
    );
  }

  void _openNew({MerchantRule? seed}) {
    context
        .push('/settings/merchant-rules/new', extra: seed)
        .then((_) => _load());
  }

  void _openEdit(MerchantRule rule) {
    context
        .push('/settings/merchant-rules/${rule.id}/edit', extra: rule)
        .then((_) => _load());
  }

  Future<void> _deleteRule(MerchantRule rule) async {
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
      await _load();
      if (!mounted) return;
      showSproutToast(
        context,
        const SproutToastData(
          title: 'Rule deleted',
          kind: SproutToastKind.info,
        ),
      );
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

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.chevron_left_rounded),
          iconSize: 26,
          onPressed: () => context.pop(),
        ),
        title: const Text('Merchant rules'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 18),
            child: Center(
              child: TextButton(
                onPressed: () => _openNew(),
                child: Text(
                  'Add',
                  style: SproutFonts.body(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: colors.navy,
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
              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'Could not load merchant rules. Pull to refresh.',
                    style: SproutFonts.body(fontSize: 13, color: colors.expense),
                  ),
                )
              else ...[
                if (_suggestion != null)
                  MerchantSuggestionBanner(
                    transactionCount: _suggestion!.transactionCount,
                    merchantName: _suggestion!.merchantName,
                    categoryName: _suggestion!.categoryName,
                    onDismiss: () => setState(() {
                      _dismissedSuggestion = true;
                      _suggestion = null;
                    }),
                    onAccept: () {
                      final suggestion = _suggestion!;
                      final seed = MerchantRule(
                        id: '',
                        merchantName: suggestion.merchantName,
                        matchLabel: '',
                        categoryName: suggestion.categoryName,
                        categoryId: '',
                        paletteColor: suggestion.paletteColor,
                        isAutomatic: false,
                      );
                      setState(() {
                        _dismissedSuggestion = true;
                        _suggestion = null;
                      });
                      _openNew(seed: seed);
                    },
                  ),
                _RuleGroup(
                  label: 'Automatic — detected',
                  rules: _automatic,
                  onEdit: _openEdit,
                  onDelete: null,
                ),
                _RuleGroup(
                  label: 'Manual — added by you',
                  rules: _manual,
                  onEdit: _openEdit,
                  onDelete: _deleteRule,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RuleGroup extends StatelessWidget {
  const _RuleGroup({
    required this.label,
    required this.rules,
    required this.onEdit,
    this.onDelete,
  });

  final String label;
  final List<MerchantRule> rules;
  final void Function(MerchantRule rule) onEdit;
  final void Function(MerchantRule rule)? onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(0, 18, 0, 8),
          child: Text(
            label.toUpperCase(),
            style: SproutFonts.mono(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: colors.inkSoft,
              letterSpacing: 0.6,
            ),
          ),
        ),
        if (rules.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'No rules yet.',
              style: SproutFonts.body(fontSize: 12.5, color: colors.inkSoft),
            ),
          )
        else
          for (var i = 0; i < rules.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: colors.hair),
            MerchantRuleRow(
              merchantName: rules[i].merchantName,
              matchLabel: rules[i].matchLabel,
              categoryLabel: rules[i].categoryName,
              categoryBackground: rules[i].paletteColor.tagColors(colors).$1,
              categoryForeground: rules[i].paletteColor.tagColors(colors).$2,
              isAutomatic: rules[i].isAutomatic,
              onEdit: () => onEdit(rules[i]),
              onDelete:
                  onDelete != null && !rules[i].isAutomatic
                      ? () => onDelete!(rules[i])
                      : null,
            ),
          ],
      ],
    );
  }
}
