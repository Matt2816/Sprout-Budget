import 'package:flutter/material.dart';

import '../../../core/api/api_mappers.dart';
import '../../../shared/widgets/budget_bar.dart';
import '../../../shared/widgets/sprout_palette_color.dart';

/// Budget category with monthly limit and spend tracking.
@immutable
class CategoryItem {
  const CategoryItem({
    required this.id,
    required this.name,
    required this.paletteColor,
    required this.icon,
    required this.spent,
    required this.budgetLimit,
    required this.status,
    this.overAmount,
    this.system = false,
    this.slug,
    this.sortOrder = 0,
  });

  final String id;
  final String name;
  final SproutPaletteColor paletteColor;
  final IconData icon;
  final double spent;
  final double budgetLimit;
  final BudgetFillStatus status;
  final double? overAmount;
  final bool system;
  final String? slug;
  final int sortOrder;

  factory CategoryItem.fromJson(Map<String, dynamic> json) {
    final palette = paletteFromApiColor(json['color'] as String?);
    final monthlyBudget = (json['monthlyBudget'] as num?)?.toDouble() ?? 0;
    return CategoryItem(
      id: json['id'] as String,
      name: json['name'] as String,
      slug: json['slug'] as String?,
      paletteColor: palette,
      icon: iconFromApiName(json['icon'] as String?),
      spent: 0,
      budgetLimit: monthlyBudget,
      status: BudgetFillStatus.ok,
      system: json['system'] as bool? ?? false,
      sortOrder: json['sortOrder'] as int? ?? 0,
    );
  }

  factory CategoryItem.fromSummaryJson(Map<String, dynamic> json) {
    final palette = paletteFromApiColor(json['color'] as String?);
    final spent = ((json['spentThisMonth'] as num?)?.toDouble() ?? 0).abs();
    final budget = (json['monthlyBudget'] as num?)?.toDouble() ?? 0;
    return CategoryItem(
      id: json['id'] as String,
      name: json['name'] as String,
      slug: json['slug'] as String?,
      paletteColor: palette,
      icon: iconFromApiName(json['icon'] as String?),
      spent: spent,
      budgetLimit: budget,
      status: _statusFromApi(json['budgetStatus'] as String?),
      overAmount: (json['overAmount'] as num?)?.toDouble(),
      system: json['system'] as bool? ?? false,
      sortOrder: json['sortOrder'] as int? ?? 0,
    );
  }

  static BudgetFillStatus _statusFromApi(String? raw) {
    switch (raw) {
      case 'warn':
        return BudgetFillStatus.warn;
      case 'over':
        return BudgetFillStatus.over;
      default:
        return BudgetFillStatus.ok;
    }
  }

  CategoryItem copyWith({
    String? name,
    SproutPaletteColor? paletteColor,
    IconData? icon,
    double? spent,
    double? budgetLimit,
    BudgetFillStatus? status,
    double? overAmount,
    bool? system,
    String? slug,
  }) {
    return CategoryItem(
      id: id,
      name: name ?? this.name,
      paletteColor: paletteColor ?? this.paletteColor,
      icon: icon ?? this.icon,
      spent: spent ?? this.spent,
      budgetLimit: budgetLimit ?? this.budgetLimit,
      status: status ?? this.status,
      overAmount: overAmount ?? this.overAmount,
      system: system ?? this.system,
      slug: slug ?? this.slug,
    );
  }

  static BudgetFillStatus statusFor(double spent, double limit) {
    if (limit <= 0) return BudgetFillStatus.ok;
    final ratio = spent / limit;
    if (ratio > 1) return BudgetFillStatus.over;
    if (ratio >= 0.9) return BudgetFillStatus.warn;
    return BudgetFillStatus.ok;
  }

  /// Placeholder for the uncategorized spending bucket in Insights drill-down.
  factory CategoryItem.uncategorized() {
    return const CategoryItem(
      id: 'uncategorized',
      name: 'Uncategorized',
      paletteColor: SproutPaletteColor.slate,
      icon: Icons.label_off_outlined,
      spent: 0,
      budgetLimit: 0,
      status: BudgetFillStatus.ok,
    );
  }

  static double? overAmountFor(double spent, double limit) {
    if (spent <= limit) return null;
    return spent - limit;
  }
}
