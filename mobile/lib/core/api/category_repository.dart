import 'package:flutter/material.dart';

import 'api_mappers.dart';
import 'sprout_api_client.dart';
import '../../features/categories/models/category_item.dart';
import '../../shared/widgets/sprout_palette_color.dart';

class CategoryRepository {
  CategoryRepository({SproutApiClient? client})
      : _client = client ?? SproutApiClient.instance;

  final SproutApiClient _client;

  Future<List<CategoryItem>> list() async {
    final response = await _client.get<List<dynamic>>('/api/v1/categories');
    final data = response.data ?? [];
    return data
        .cast<Map<String, dynamic>>()
        .map(CategoryItem.fromJson)
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  Future<CategoryItem> get(String id) async {
    final response =
        await _client.get<Map<String, dynamic>>('/api/v1/categories/$id');
    return CategoryItem.fromJson(response.data!);
  }

  Future<List<CategoryItem>> summary({DateTime? month}) async {
    final queryParameters = <String, dynamic>{};
    if (month != null) {
      final monthPart = month.month.toString().padLeft(2, '0');
      queryParameters['month'] = '${month.year}-$monthPart';
    }
    final response = await _client.get<Map<String, dynamic>>(
      '/api/v1/categories/summary',
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
    );
    final categories = (response.data?['categories'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
    return categories.map(CategoryItem.fromSummaryJson).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  Future<CategoryItem> create({
    required String name,
    required SproutPaletteColor paletteColor,
    required IconData icon,
    int sortOrder = 100,
    double? monthlyBudget,
  }) async {
    final response = await _client.post<Map<String, dynamic>>(
      '/api/v1/categories',
      data: {
        'name': name,
        'icon': iconToApiName(icon),
        'color': paletteToApiColor(paletteColor),
        'sortOrder': sortOrder,
        if (monthlyBudget != null) 'monthlyBudget': monthlyBudget,
      },
    );
    return CategoryItem.fromJson(response.data!);
  }

  Future<CategoryItem> update(
    String id, {
    String? name,
    SproutPaletteColor? paletteColor,
    IconData? icon,
    int? sortOrder,
    double? monthlyBudget,
  }) async {
    final response = await _client.put<Map<String, dynamic>>(
      '/api/v1/categories/$id',
      data: {
        if (name != null) 'name': name,
        if (paletteColor != null) 'color': paletteToApiColor(paletteColor),
        if (icon != null) 'icon': iconToApiName(icon),
        if (sortOrder != null) 'sortOrder': sortOrder,
        if (monthlyBudget != null) 'monthlyBudget': monthlyBudget,
      },
    );
    return CategoryItem.fromJson(response.data!);
  }

  Future<void> delete(String id) async {
    await _client.delete<void>('/api/v1/categories/$id');
  }

  Future<Map<String, String>> nameLookup() async {
    final categories = await list();
    return {for (final c in categories) c.id: c.name};
  }
}
