import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/sprout_colors.dart';
import '../../../core/utils/money_amount.dart';
import '../../../core/utils/sprout_dates.dart';
import '../../../shared/widgets/tx_row.dart';

/// Category used to pick icon + accent colors for a transaction row.
enum TransactionCategory {
  income,
  groceries,
  subscriptions,
  transport,
  review,
}

/// Row layout for [TransactionItem.toTxRowData] on Insights drill-down screens.
enum TxRowLayout {
  default_,
  categoryDetail,
  merchantDetail,
}

/// Transaction displayed in activity, dashboard, and forms.
@immutable
class TransactionItem {
  const TransactionItem({
    required this.id,
    required this.name,
    required this.amount,
    required this.category,
    this.source,
    this.categoryLabel,
    this.categoryId,
    this.dateLabel,
    this.transactionDate,
    this.needsReview = false,
  });

  final String id;
  final String name;
  final double amount;
  final TransactionCategory category;
  final String? source;
  final String? categoryLabel;
  final String? categoryId;
  final String? dateLabel;
  final DateTime? transactionDate;
  final bool needsReview;

  factory TransactionItem.fromJson(
    Map<String, dynamic> json, {
    Map<String, String>? categoryNames,
  }) {
    final amount = parseMoneyAmount(json['amount']);
    final categoryId = json['categoryId'] as String?;
    final needsReview = json['needsCategoryRule'] as bool? ?? categoryId == null;
    final normalizedMerchant = (json['normalizedMerchant'] as String?)?.trim();
    final rawMerchant = (json['rawMerchant'] as String?)?.trim();
    final description = (json['description'] as String?)?.trim();
    final name = displayName(
      normalizedMerchant: normalizedMerchant,
      rawMerchant: rawMerchant,
      description: description,
    );
    final dateRaw = json['transactionDate'] as String?;
    final transactionDate = SproutDates.parseApiDate(dateRaw);
    final categoryLabel = categoryId != null && categoryNames != null
        ? categoryNames[categoryId]
        : null;

    return TransactionItem(
      id: json['id'] as String,
      name: name,
      amount: amount,
      category: _categoryFor(amount, needsReview, categoryLabel),
      source: json['source'] as String?,
      categoryLabel: categoryLabel,
      categoryId: categoryId,
      dateLabel: transactionDate != null
          ? DateFormat('MMMM d, yyyy').format(transactionDate)
          : null,
      transactionDate: transactionDate,
      needsReview: needsReview,
    );
  }

  /// Prefer cleaned [normalizedMerchant] over raw bank strings / descriptions.
  @visibleForTesting
  static String displayName({
    String? normalizedMerchant,
    String? rawMerchant,
    String? description,
  }) {
    final preferred = _firstNonEmpty(normalizedMerchant) ??
        _firstNonEmpty(rawMerchant) ??
        _firstNonEmpty(description) ??
        'Transaction';
    return _toDisplayCase(preferred);
  }

  static String? _firstNonEmpty(String? value) {
    if (value == null || value.isEmpty) return null;
    return value;
  }

  /// Title-case ALL CAPS / lowercase normalizer output; leave mixed case alone.
  static String _toDisplayCase(String value) {
    if (value != value.toUpperCase() && value != value.toLowerCase()) {
      return value;
    }
    return value
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .map((word) {
          if (word.isEmpty) return word;
          return '${word[0].toUpperCase()}${word.substring(1)}';
        })
        .join(' ');
  }

  static TransactionCategory _categoryFor(
    double amount,
    bool needsReview,
    String? categoryLabel,
  ) {
    if (needsReview) return TransactionCategory.review;
    final label = categoryLabel?.toLowerCase() ?? '';
    if (amount >= 0 && (categoryLabel == null || label == 'income')) {
      return TransactionCategory.income;
    }
    if (label.contains('grocer')) return TransactionCategory.groceries;
    if (label.contains('subscri')) return TransactionCategory.subscriptions;
    if (label.contains('transit') || label.contains('transport')) {
      return TransactionCategory.transport;
    }
    return TransactionCategory.groceries;
  }

  TransactionItem copyWith({
    String? name,
    double? amount,
    String? categoryLabel,
    String? categoryId,
    bool? needsReview,
    TransactionCategory? category,
  }) {
    return TransactionItem(
      id: id,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      source: source,
      categoryLabel: categoryLabel ?? this.categoryLabel,
      categoryId: categoryId ?? this.categoryId,
      dateLabel: dateLabel,
      transactionDate: transactionDate,
      needsReview: needsReview ?? this.needsReview,
    );
  }

  TxRowData toTxRowData(
    SproutColors colors, {
    bool showCategoryTag = false,
    TxRowLayout layout = TxRowLayout.default_,
  }) {
    final (icon, bg, fg) = _iconSpec(category, colors);

    switch (layout) {
      case TxRowLayout.categoryDetail:
        final shortDate = transactionDate != null
            ? DateFormat('MMM d').format(transactionDate!)
            : dateLabel;
        return TxRowData(
          name: name,
          amount: amount,
          icon: icon,
          iconBackground: bg,
          iconForeground: fg,
          category: shortDate,
          categoryBackground: colors.goldTint,
          categoryForeground: colors.gold,
          source: needsReview ? null : source,
          needsReview: needsReview,
          dashedReviewIcon: needsReview,
        );
      case TxRowLayout.merchantDetail:
        final primaryDate = transactionDate != null
            ? DateFormat('MMM d').format(transactionDate!)
            : (dateLabel ?? name);
        final catLabel = categoryLabel ?? _defaultCategoryLabel(category);
        return TxRowData(
          name: primaryDate,
          amount: amount,
          icon: icon,
          iconBackground: bg,
          iconForeground: fg,
          category: catLabel,
          categoryBackground: colors.goldTint,
          categoryForeground: colors.gold,
          source: needsReview ? null : source,
          needsReview: needsReview,
          dashedReviewIcon: needsReview,
        );
      case TxRowLayout.default_:
        break;
    }

    final catLabel = categoryLabel ?? _defaultCategoryLabel(category);

    return TxRowData(
      name: name,
      amount: amount,
      icon: icon,
      iconBackground: bg,
      iconForeground: fg,
      category: showCategoryTag ? catLabel : null,
      categoryBackground: showCategoryTag ? bg : null,
      categoryForeground: showCategoryTag ? fg : null,
      source: needsReview ? null : source,
      needsReview: needsReview,
      dashedReviewIcon: needsReview,
    );
  }
}

(IconData, Color, Color) _iconSpec(
  TransactionCategory category,
  SproutColors colors,
) {
  return switch (category) {
    TransactionCategory.income => (
        Icons.arrow_upward_rounded,
        colors.incomeTint,
        colors.income,
      ),
    TransactionCategory.groceries => (
        Icons.shopping_bag_outlined,
        colors.goldTint,
        colors.gold,
      ),
    TransactionCategory.subscriptions => (
        Icons.subscriptions_outlined,
        colors.plumTint,
        colors.plum,
      ),
    TransactionCategory.transport => (
        Icons.local_shipping_outlined,
        colors.slateTint,
        colors.slate,
      ),
    TransactionCategory.review => (
        Icons.error_outline_rounded,
        colors.paper,
        colors.gold,
      ),
  };
}

String _defaultCategoryLabel(TransactionCategory category) {
  return switch (category) {
    TransactionCategory.income => 'Income',
    TransactionCategory.groceries => 'Groceries',
    TransactionCategory.subscriptions => 'Subscriptions',
    TransactionCategory.transport => 'Transport',
    TransactionCategory.review => 'Review',
  };
}

@immutable
class TransactionGroup {
  const TransactionGroup({required this.dateLabel, required this.items});

  final String dateLabel;
  final List<TransactionItem> items;
}

List<TransactionGroup> groupTransactionsByDate(List<TransactionItem> items) {
  final sorted = List<TransactionItem>.of(items)
    ..sort((a, b) {
      final aDate = a.transactionDate ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bDate = b.transactionDate ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bDate.compareTo(aDate);
    });

  final grouped = <String, List<TransactionItem>>{};
  for (final item in sorted) {
    final label = item.transactionDate != null
        ? DateFormat('MMM d').format(item.transactionDate!).toUpperCase()
        : 'UNKNOWN';
    grouped.putIfAbsent(label, () => []).add(item);
  }

  return grouped.entries
      .map((entry) => TransactionGroup(dateLabel: entry.key, items: entry.value))
      .toList();
}

const transactionFilterLabels = [
  'All',
  'Income',
  'Expenses',
  'Needs review',
  'This month ▾',
];
