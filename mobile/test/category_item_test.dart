import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sprout_mobile/features/categories/models/category_item.dart';
import 'package:sprout_mobile/shared/widgets/budget_bar.dart';
import 'package:sprout_mobile/shared/widgets/sprout_palette_color.dart';

void main() {
  test('fromSummaryJson normalizes negative expense spend', () {
    final item = CategoryItem.fromSummaryJson({
      'id': 'cat-1',
      'slug': 'coffee',
      'name': 'Coffee',
      'icon': 'coffee',
      'color': '#795548',
      'sortOrder': 15,
      'system': true,
      'monthlyBudget': 200,
      'spentThisMonth': -114,
      'remaining': 86,
      'overAmount': null,
      'budgetStatus': 'ok',
    });

    expect(item.spent, 114);
  });

  test('fromSummaryJson parses spend and budget status', () {
    final item = CategoryItem.fromSummaryJson({
      'id': 'cat-1',
      'slug': 'coffee',
      'name': 'Coffee',
      'icon': 'coffee',
      'color': '#795548',
      'sortOrder': 15,
      'system': true,
      'monthlyBudget': 200,
      'spentThisMonth': 180,
      'remaining': 20,
      'overAmount': null,
      'budgetStatus': 'warn',
    });

    expect(item.spent, 180);
    expect(item.budgetLimit, 200);
    expect(item.status, BudgetFillStatus.warn);
    expect(item.system, isTrue);
  });
}
