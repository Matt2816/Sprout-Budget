import 'package:flutter/material.dart';

import '../../../core/theme/sprout_colors.dart';
import '../../../core/utils/money_amount.dart';
import '../../../core/utils/sprout_dates.dart';
import '../../../shared/widgets/recurring_card.dart';

/// Broad category used to pick a recurring item's icon glyph + accent color
/// family — mirrors the per-item icon coloring in
/// `Sprout Budget — Dashboard & Activity.htm` (income teal, housing navy-solid,
/// plum for subscriptions, slate for everything else).
enum RecurringCategory { income, housing, subscription, health, other }

/// A single recurring income/expense rule from `/api/v1/recurring`.
@immutable
class RecurringItem {
  const RecurringItem({
    required this.id,
    required this.name,
    required this.type,
    required this.amount,
    required this.frequency,
    required this.nextDate,
    required this.isActive,
    this.currency,
    this.categoryId,
    this.categoryName,
    this.categorySlug,
  });

  final String id;
  final String name;

  /// `INCOME` or `EXPENSE`.
  final String type;

  /// Absolute amount from the API (always positive).
  final double amount;

  /// `WEEKLY`, `MONTHLY`, or `YEARLY`.
  final String frequency;

  final DateTime nextDate;
  final bool isActive;
  final String? currency;
  final String? categoryId;
  final String? categoryName;
  final String? categorySlug;

  bool get isIncome => type.toUpperCase() == 'INCOME';

  /// Signed amount for list display — positive income, negative expense.
  double get signedAmount => isIncome ? amount : -amount;

  String get frequencyLabel => frequency.toUpperCase();

  String get metaText {
    final named = categoryName?.trim();
    if (named != null && named.isNotEmpty) return named;
    final slug = categorySlug?.trim();
    if (slug != null && slug.isNotEmpty) {
      return slug[0].toUpperCase() + slug.substring(1);
    }
    return isIncome ? 'Direct deposit' : 'Expense';
  }

  String get nextLabel => isActive
      ? SproutDates.formatRecurringNextLabel(nextDate)
      : 'Paused';

  RecurringCategory get category {
    final haystack =
        '${name.toLowerCase()} ${(categorySlug ?? '').toLowerCase()} ${(categoryName ?? '').toLowerCase()}';
    if (isIncome) return RecurringCategory.income;
    if (haystack.contains('rent') || haystack.contains('housing')) {
      return RecurringCategory.housing;
    }
    if (haystack.contains('netflix') || haystack.contains('subscription')) {
      return RecurringCategory.subscription;
    }
    if (haystack.contains('gym') || haystack.contains('health')) {
      return RecurringCategory.health;
    }
    return RecurringCategory.other;
  }

  factory RecurringItem.fromJson(Map<String, dynamic> json) {
    final type = (json['type'] as String? ?? 'EXPENSE').toUpperCase();
    final nextRaw = json['nextDueDate'] as String? ?? json['anchorDate'] as String?;
    return RecurringItem(
      id: json['id'] as String,
      name: json['name'] as String,
      type: type,
      amount: parseMoneyAmount(json['amount']).abs(),
      frequency: (json['frequency'] as String? ?? 'MONTHLY').toUpperCase(),
      nextDate: nextRaw != null
          ? SproutDates.parseApiDate(nextRaw) ?? DateTime.now()
          : DateTime.now(),
      isActive: json['active'] as bool? ?? true,
      currency: json['currency'] as String?,
      categoryId: json['categoryId'] as String?,
      categoryName: json['categoryName'] as String?,
      categorySlug: json['categorySlug'] as String?,
    );
  }

  RecurringItem copyWith({
    bool? isActive,
    DateTime? nextDate,
  }) {
    return RecurringItem(
      id: id,
      name: name,
      type: type,
      amount: amount,
      frequency: frequency,
      nextDate: nextDate ?? this.nextDate,
      isActive: isActive ?? this.isActive,
      currency: currency,
      categoryId: categoryId,
      categoryName: categoryName,
      categorySlug: categorySlug,
    );
  }

  IconData get _icon {
    switch (category) {
      case RecurringCategory.income:
        return Icons.arrow_upward_rounded;
      case RecurringCategory.housing:
        return Icons.home_rounded;
      case RecurringCategory.subscription:
        return Icons.subscriptions_rounded;
      case RecurringCategory.health:
        return Icons.fitness_center_rounded;
      case RecurringCategory.other:
        return Icons.repeat_rounded;
    }
  }

  (Color background, Color foreground) _iconColors(SproutColors colors) {
    switch (category) {
      case RecurringCategory.income:
        return (colors.incomeTint, colors.income);
      case RecurringCategory.housing:
        return (colors.navy, Colors.white);
      case RecurringCategory.subscription:
        return (colors.plumTint, colors.plum);
      case RecurringCategory.health:
      case RecurringCategory.other:
        return (colors.slateTint, colors.slate);
    }
  }

  RecurringListItemData toListItemData(SproutColors colors) {
    final (background, foreground) = _iconColors(colors);
    return RecurringListItemData(
      id: id,
      name: name,
      icon: _icon,
      iconBackground: background,
      iconForeground: foreground,
      frequencyLabel: frequencyLabel,
      metaText: metaText,
      amount: signedAmount,
      nextLabel: nextLabel,
      isActive: isActive,
    );
  }
}

/// List payload from `GET /api/v1/recurring`.
@immutable
class RecurringSummary {
  const RecurringSummary({
    required this.monthlyRecurringIn,
    required this.monthlyRecurringOut,
    required this.items,
  });

  final double monthlyRecurringIn;
  final double monthlyRecurringOut;
  final List<RecurringItem> items;

  factory RecurringSummary.fromJson(Map<String, dynamic> json) {
    final items = (json['items'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>()
        .map(RecurringItem.fromJson)
        .toList();
    return RecurringSummary(
      monthlyRecurringIn: (json['monthlyRecurringIn'] as num?)?.toDouble() ?? 0,
      monthlyRecurringOut: (json['monthlyRecurringOut'] as num?)?.toDouble() ?? 0,
      items: items,
    );
  }
}
