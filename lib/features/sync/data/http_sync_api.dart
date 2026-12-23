import 'package:dio/dio.dart';

import '../../../core/network/api_call.dart';
import '../domain/sync_api.dart';
import '../domain/sync_models.dart';

class HttpSyncApi implements SyncApi {
  HttpSyncApi(this._dio);

  final Dio _dio;

  @override
  Future<List<PushResult>> push(List<OutgoingChange> changes) async {
    final response = await apiCall(
      () => _dio.post<Map<String, dynamic>>(
        '/sync/push',
        data: {
          'changes': [for (final c in changes) c.toJson()],
        },
      ),
    );
    return [
      for (final item in response.data!['results'] as List)
        PushResult.fromJson(item as Map<String, dynamic>),
    ];
  }

  @override
  Future<PullPage> pull({String? since, int limit = 200}) async {
    // A map lets Dio encode the query, so a "+" in a time is not lost.
    final response = await apiCall(
      () => _dio.get<Map<String, dynamic>>(
        '/sync/pull',
        queryParameters: {'since': ?since, 'limit': limit},
      ),
    );
    return PullPage.fromJson(response.data!);
  }
}
