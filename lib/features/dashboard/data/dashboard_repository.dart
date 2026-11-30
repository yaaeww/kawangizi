import 'package:kawangizi_mobile/core/network/api_client.dart';
import 'package:kawangizi_mobile/features/dashboard/domain/models.dart';

class DashboardRepository {
  DashboardRepository({required ApiClient api}) : _api = api;

  final ApiClient _api;

  Future<ValidatorDashboardBundle> fetchValidatorDashboardBundle({
    String? npsn,
    String? sppgId,
  }) async {
    final query = <String, dynamic>{};
    if (npsn != null && npsn.isNotEmpty) query['npsn'] = npsn;
    if (sppgId != null && sppgId.isNotEmpty) query['sppgId'] = sppgId;

    final response = await _api.get('/api/validator/dashboard', query: query);
    final body = response.data;

    if (body is Map && body['success'] == true && body['data'] is Map) {
      return ValidatorDashboardBundle.fromJson(
        Map<String, dynamic>.from(body['data'] as Map),
      );
    }

    if (body is Map && body['data'] is Map) {
      return ValidatorDashboardBundle.fromJson(
        Map<String, dynamic>.from(body['data'] as Map),
      );
    }

    throw Exception(
      body is Map
          ? (body['error'] ?? body['message'] ?? 'Gagal memuat dashboard').toString()
          : 'Gagal memuat dashboard.',
    );
  }
}