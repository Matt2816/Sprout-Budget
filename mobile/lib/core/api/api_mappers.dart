import 'package:flutter/material.dart';

import '../../shared/widgets/sprout_palette_color.dart';

SproutPaletteColor paletteFromApiColor(String? color) {
  if (color == null || color.isEmpty) {
    return SproutPaletteColor.gold;
  }
  final normalized = color.toUpperCase();
  return switch (normalized) {
    '#4CAF50' || '#00897B' => SproutPaletteColor.income,
    '#2196F3' || '#607D8B' || '#3F51B5' => SproutPaletteColor.slate,
    '#9C27B0' || '#673AB7' || '#795548' => SproutPaletteColor.plum,
    '#F44336' || '#FF5722' => SproutPaletteColor.expense,
    '#FF9800' || '#8D6E63' => SproutPaletteColor.gold,
    _ when normalized.contains('00897') => SproutPaletteColor.income,
    _ when normalized.contains('2196') || normalized.contains('607D') => SproutPaletteColor.slate,
    _ when normalized.contains('9C27') || normalized.contains('673A') => SproutPaletteColor.plum,
    _ => SproutPaletteColor.navy,
  };
}

String paletteToApiColor(SproutPaletteColor palette) {
  return switch (palette) {
    SproutPaletteColor.navy => '#2196F3',
    SproutPaletteColor.income => '#00897B',
    SproutPaletteColor.slate => '#607D8B',
    SproutPaletteColor.gold => '#FF9800',
    SproutPaletteColor.plum => '#9C27B0',
    SproutPaletteColor.expense => '#F44336',
  };
}

IconData iconFromApiName(String? icon) {
  if (icon == null || icon.isEmpty) {
    return Icons.label_outline_rounded;
  }
  return switch (icon) {
    'shopping_cart' => Icons.shopping_cart_outlined,
    'restaurant' => Icons.restaurant_outlined,
    'directions_car' => Icons.directions_car_outlined,
    'shopping_bag' => Icons.shopping_bag_outlined,
    'movie' => Icons.movie_outlined,
    'receipt' => Icons.receipt_long_outlined,
    'local_hospital' => Icons.local_hospital_outlined,
    'payments' => Icons.payments_outlined,
    'more_horiz' => Icons.more_horiz_rounded,
    'coffee' => Icons.coffee_outlined,
    'flight' => Icons.flight_outlined,
    'local_bar' => Icons.local_bar_outlined,
    'subscriptions' => Icons.subscriptions_outlined,
    'local_gas_station' => Icons.local_gas_station_outlined,
    _ => Icons.label_outline_rounded,
  };
}

String iconToApiName(IconData icon) {
  return switch (icon) {
    Icons.home_rounded => 'home',
    Icons.savings_outlined => 'payments',
    Icons.local_shipping_outlined => 'directions_car',
    Icons.shopping_bag_outlined => 'shopping_bag',
    Icons.subscriptions_outlined => 'subscriptions',
    Icons.shopping_cart_outlined => 'shopping_cart',
    _ => 'label',
  };
}
