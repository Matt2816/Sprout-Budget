import 'package:flutter/material.dart';

import '../../../shared/widgets/sprout_palette_color.dart';

enum MerchantMatchType { contains, exact }

/// Merchant auto-categorization rule.
@immutable
class MerchantRule {
  const MerchantRule({
    required this.id,
    required this.merchantName,
    required this.matchLabel,
    required this.categoryName,
    required this.categoryId,
    required this.paletteColor,
    required this.isAutomatic,
    this.matchType = MerchantMatchType.contains,
    this.applyToPast = false,
    this.matchedTransactionCount,
    this.enabled = true,
  });

  final String id;
  final String merchantName;
  final String matchLabel;
  final String categoryName;
  final String categoryId;
  final SproutPaletteColor paletteColor;
  final bool isAutomatic;
  final MerchantMatchType matchType;
  final bool applyToPast;
  final int? matchedTransactionCount;
  final bool enabled;

  factory MerchantRule.fromJson(
    Map<String, dynamic> json, {
    required Map<String, String> categoryNames,
    required Map<String, SproutPaletteColor> categoryColors,
  }) {
    final categoryId = json['categoryId'] as String;
    final pattern = json['pattern'] as String;
    final matchTypeRaw = json['matchType'] as String? ?? 'CONTAINS';
    final matchType = switch (matchTypeRaw) {
      'EXACT' => MerchantMatchType.exact,
      _ => MerchantMatchType.contains,
    };
    final rule = MerchantRule(
      id: '',
      merchantName: pattern,
      matchLabel: '',
      categoryName: categoryNames[categoryId] ?? 'Category',
      categoryId: categoryId,
      paletteColor: categoryColors[categoryId] ?? SproutPaletteColor.gold,
      isAutomatic: json['global'] as bool? ?? false,
      matchType: matchType,
      enabled: json['enabled'] as bool? ?? true,
    );
    return rule.copyWith(
      id: json['id'] as String,
      matchLabel: rule.matchLabelForType(matchType, pattern),
    );
  }

  MerchantRule copyWith({
    String? id,
    String? merchantName,
    String? matchLabel,
    String? categoryName,
    String? categoryId,
    SproutPaletteColor? paletteColor,
    bool? isAutomatic,
    MerchantMatchType? matchType,
    bool? applyToPast,
    int? matchedTransactionCount,
    bool? enabled,
  }) {
    return MerchantRule(
      id: id ?? this.id,
      merchantName: merchantName ?? this.merchantName,
      matchLabel: matchLabel ?? this.matchLabel,
      categoryName: categoryName ?? this.categoryName,
      categoryId: categoryId ?? this.categoryId,
      paletteColor: paletteColor ?? this.paletteColor,
      isAutomatic: isAutomatic ?? this.isAutomatic,
      matchType: matchType ?? this.matchType,
      applyToPast: applyToPast ?? this.applyToPast,
      matchedTransactionCount:
          matchedTransactionCount ?? this.matchedTransactionCount,
      enabled: enabled ?? this.enabled,
    );
  }

  String matchLabelForType(MerchantMatchType type, String pattern) {
    final normalized = pattern.trim();
    return switch (type) {
      MerchantMatchType.exact => 'exact match',
      MerchantMatchType.contains =>
        'contains "${normalized.toLowerCase()}"',
    };
  }
}

class MerchantSuggestion {
  const MerchantSuggestion({
    required this.merchantName,
    required this.categoryName,
    required this.transactionCount,
    required this.paletteColor,
  });

  final String merchantName;
  final String categoryName;
  final int transactionCount;
  final SproutPaletteColor paletteColor;
}
