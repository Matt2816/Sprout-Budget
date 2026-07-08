import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

import '../../../core/api/sprout_api_client.dart';
import '../models/import_models.dart';

class ImportRepository {
  ImportRepository({SproutApiClient? client})
      : _client = client ?? SproutApiClient.instance;

  final SproutApiClient _client;
  static const _bulkReceiveTimeout = Duration(minutes: 3);

  Future<BulkImportResult> bulkImport(List<ImportTransactionPayload> rows) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        '/api/v1/transactions/bulk-import',
        data: rows.map((row) => row.toJson()).toList(),
        options: Options(
          receiveTimeout: _bulkReceiveTimeout,
          headers: {'Idempotency-Key': const Uuid().v4()},
        ),
      );
      return BulkImportResult.fromJson(response.data ?? {});
    } on DioException catch (ex) {
      final data = ex.response?.data;
      if (data is Map<String, dynamic>) {
        return BulkImportResult.fromJson(data);
      }
      rethrow;
    }
  }
}
