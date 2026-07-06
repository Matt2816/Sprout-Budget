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

  factory CategoryItem.fromJson(Map<String, dynamic> json) {
    final palette = paletteFromApiColor(json['color'] as String?);
    return CategoryItem(
      id: json['id'] as String,
      name: json['name'] as String,
      slug: json['slug'] as String?,
      paletteColor: palette,
      icon: iconFromApiName(json['icon'] as String?),
      spent: 0,
      budgetLimit: 0,
      status: BudgetFillStatus.ok,
      system: json['system'] as bool? ?? false,
    );
  }

  CategoryItem copyWith({
    String? name,
    SproutPaletteColor? paletteColor,
    IconData? icon,
    double? spent,
    double? budgetLimit,
    BudgetFillStatus? status,
    double? overAmount,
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
    );
  }

  static BudgetFillStatus statusFor(double spent, double limit) {
    if (limit <= 0) return BudgetFillStatus.ok;
    final ratio = spent / limit;
    if (ratio > 1) return BudgetFillStatus.over;
    if (ratio >= 0.9) return BudgetFillStatus.warn;
    return BudgetFillStatus.ok;
  }

  static double? overAmountFor(double spent, double limit) {
    if (spent <= limit) return null;
    return spent - limit;
  }
}
