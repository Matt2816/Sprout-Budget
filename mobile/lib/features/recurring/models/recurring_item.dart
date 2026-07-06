import 'package:flutter/material.dart';

import '../../../core/theme/sprout_colors.dart';
import '../../../shared/widgets/recurring_card.dart';

/// Broad category used to pick a recurring item's icon glyph + accent color
/// family — mirrors the per-item icon coloring in
/// `screens-dashboard-activity.html` (income teal, housing navy-solid, plum
/// for subscriptions, slate for everything else).
enum RecurringCategory { income, housing, subscription, health, other }

/// A single recurring income/expense rule.
///
/// Mock/fixture-backed model for the UI layer until the ingest + budgets API
/// is wired (Phase 1 sprint 1.4 — see `RecurringFixtures`). Recurring
/// *detection* is a Phase 2 feature; Phase 1 only manages user-declared rules.
@immutable
class RecurringItem {
  const RecurringItem({
    required this.id,
    required this.name,
    required this.category,
    required this.frequencyLabel,
    required this.metaText,
    required this.amount,
    required this.nextLabel,
    required this.isActive,
  });

  final String id;
  final String name;
  final RecurringCategory category;

  /// e.g. `MONTHLY`, `WEEKLY`.
  final String frequencyLabel;

  /// e.g. `Direct deposit`, `Housing`, `Subscriptions`.
  final String metaText;

  /// Signed amount — positive for income, negative for expense.
  final double amount;

  /// e.g. `Next: Jul 1`, or `Paused` when [isActive] is false.
  final String nextLabel;

  final bool isActive;

  RecurringItem copyWith({bool? isActive}) {
    return RecurringItem(
      id: id,
      name: name,
      category: category,
      frequencyLabel: frequencyLabel,
      metaText: metaText,
      amount: amount,
      nextLabel: nextLabel,
      isActive: isActive ?? this.isActive,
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

  /// Maps this domain entity to the presentation contract the shared
  /// [RecurringCard] widget renders — keeps the shared widget free of any
  /// feature-specific model dependency.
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
      amount: amount,
      nextLabel: nextLabel,
      isActive: isActive,
    );
  }
}
