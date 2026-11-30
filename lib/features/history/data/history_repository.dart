import 'package:kawangizi_mobile/core/network/api_client.dart';
import '../domain/history_models.dart';

class HistoryRepository {
  HistoryRepository({required ApiClient api}) : _api = api;

  final ApiClient _api;

  Future<ValidatorHistoryBundle> fetchHistoryBundle({
    String? npsn,
    int limit = 100,
  }) async {
    final query = <String, dynamic>{
      if (npsn != null && npsn.isNotEmpty) 'npsn': npsn,
      'limit': limit,
    };
    final summaryQuery = <String, dynamic>{
      if (npsn != null && npsn.isNotEmpty) 'npsn': npsn,
    };

    HistorySummaryTotals? summaryOverride;
    try {
      final summaryRes = await _api.get('/api/v1/history/summary', query: summaryQuery);
      final summaryData = summaryRes.data is Map ? summaryRes.data['data'] : null;
      if (summaryData is Map) {
        summaryOverride = HistorySummaryTotals.fromJson(
          Map<String, dynamic>.from(summaryData),
        );
      }
    } catch (_) {
      // Fallback to bundle totals below
    }

    try {
      final bundleRes = await _api.get('/api/validator/history/bundle', query: query);
      final data = bundleRes.data is Map ? bundleRes.data['data'] : null;
      if (data is Map) {
        return ValidatorHistoryBundle.fromJson(
          Map<String, dynamic>.from(data),
          summaryOverride: summaryOverride,
        );
      }
    } catch (_) {
      // Fall back to individual endpoints if bundle fails
    }

    final results = await Future.wait([
      _api.get('/api/v1/scans/logs', query: {'limit': limit}),
      _api.get('/api/v1/attendance'),
    ]);

    final logsRaw = results[0].data is Map && results[0].data['data'] is List
        ? results[0].data['data'] as List
        : const [];
    final attendanceRaw = results[1].data is Map && results[1].data['data'] is List
        ? results[1].data['data'] as List
        : const [];

    final scans = logsRaw
        .map((e) => HistoryScanLog.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final classRecap = attendanceRaw
        .map((e) => ClassAttendanceRecord.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    final quota = classRecap.fold<int>(0, (s, c) => s + c.quota);
    final present = classRecap.fold<int>(0, (s, c) => s + c.present);
    final handed = classRecap.fold<int>(0, (s, c) => s + c.handed);
    final leftover = classRecap.fold<int>(0, (s, c) => s + c.leftover);

    return ValidatorHistoryBundle(
      schoolName: 'Sekolah MBG',
      schoolNpsn: npsn ?? '',
      sppgName: 'Dapur Sentral SPPG',
      sppgCode: '',
      activeBatch: '',
      date: '',
      totals: summaryOverride ??
          HistorySummaryTotals(
            totalScans: scans.length,
            boxesScanned: scans.length,
            present: present,
            quota: quota,
            handed: handed,
            leftover: leftover,
            attendancePct: quota > 0 ? (present / quota) * 100 : 0,
            reviewRate: 0,
          ),
      scans: scans,
      classRecap: classRecap,
      surplusSelections: {
        for (final c in classRecap)
          if (c.surplusOption != null && c.surplusOption!.isNotEmpty)
            c.className: c.surplusOption!,
      },
    );
  }

  Future<String> allocateSurplus({
    required String npsn,
    required String className,
    required String option,
    required int leftoverPortions,
  }) async {
    final res = await _api.post('/api/validator/history/surplus', data: {
      'npsn': npsn,
      'className': className,
      'option': option,
      'leftoverPortions': leftoverPortions > 0 ? leftoverPortions : 1,
      'notes': 'Alokasi porsi sisa $className via aplikasi validator KawanGizi',
    });
    final data = res.data is Map ? res.data['data'] : null;
    if (data is Map && data['message'] != null) {
      return data['message'].toString();
    }
    return 'Alokasi porsi sisa $className berhasil disimpan.';
  }
}
