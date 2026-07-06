import '../../shared/widgets/sprout_palette_color.dart';
import 'sprout_api_client.dart';
import '../../features/merchant_rules/models/merchant_rule.dart';
import 'category_repository.dart';

class MerchantRuleRepository {
  MerchantRuleRepository({
    SproutApiClient? client,
    CategoryRepository? categories,
  })  : _client = client ?? SproutApiClient.instance,
        _categories = categories ?? CategoryRepository();

  final SproutApiClient _client;
  final CategoryRepository _categories;

  Future<List<MerchantRule>> listAll() async {
    final categoryNames = await _categories.nameLookup();
    final categoryColors = await _categoryPaletteLookup();
    final response = await _client.get<List<dynamic>>('/api/v1/merchant-rules');
    final data = response.data ?? [];
    return data
        .cast<Map<String, dynamic>>()
        .map(
          (json) => MerchantRule.fromJson(
            json,
            categoryNames: categoryNames,
            categoryColors: categoryColors,
          ),
        )
        .toList();
  }

  Future<MerchantRule> get(String id) async {
    final categoryNames = await _categories.nameLookup();
    final categoryColors = await _categoryPaletteLookup();
    final response =
        await _client.get<Map<String, dynamic>>('/api/v1/merchant-rules/$id');
    return MerchantRule.fromJson(
      response.data!,
      categoryNames: categoryNames,
      categoryColors: categoryColors,
    );
  }

  Future<MerchantRule> create({
    required String pattern,
    required String categoryId,
    required MerchantMatchType matchType,
    int priority = 100,
  }) async {
    final categoryNames = await _categories.nameLookup();
    final categoryColors = await _categoryPaletteLookup();
    final response = await _client.post<Map<String, dynamic>>(
      '/api/v1/merchant-rules',
      data: {
        'pattern': pattern,
        'categoryId': categoryId,
        'matchType': _apiMatchType(matchType),
        'priority': priority,
      },
    );
    return MerchantRule.fromJson(
      response.data!,
      categoryNames: categoryNames,
      categoryColors: categoryColors,
    );
  }

  Future<MerchantRule> update(
    String id, {
    String? pattern,
    String? categoryId,
    MerchantMatchType? matchType,
    int? priority,
    bool? enabled,
  }) async {
    final categoryNames = await _categories.nameLookup();
    final categoryColors = await _categoryPaletteLookup();
    final response = await _client.put<Map<String, dynamic>>(
      '/api/v1/merchant-rules/$id',
      data: {
        if (pattern != null) 'pattern': pattern,
        if (categoryId != null) 'categoryId': categoryId,
        if (matchType != null) 'matchType': _apiMatchType(matchType),
        if (priority != null) 'priority': priority,
        if (enabled != null) 'enabled': enabled,
      },
    );
    return MerchantRule.fromJson(
      response.data!,
      categoryNames: categoryNames,
      categoryColors: categoryColors,
    );
  }

  Future<void> delete(String id) async {
    await _client.delete<void>('/api/v1/merchant-rules/$id');
  }

  Future<Map<String, SproutPaletteColor>> _categoryPaletteLookup() async {
    final categories = await _categories.list();
    return {for (final c in categories) c.id: c.paletteColor};
  }

  static String _apiMatchType(MerchantMatchType type) {
    return switch (type) {
      MerchantMatchType.exact => 'EXACT',
      MerchantMatchType.contains => 'CONTAINS',
    };
  }
}
