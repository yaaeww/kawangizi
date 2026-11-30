import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';

import 'package:kawangizi_mobile/core/network/api_client.dart';
import 'package:kawangizi_mobile/features/scanner/domain/scan_models.dart';

class ScanRepository {
  ScanRepository({required ApiClient api}) : _api = api;

  final ApiClient _api;

  /// Kirim pemindaian ke backend yang sama dengan portal web (POST /api/scans).
  ///
  /// [mode] berisi 'kelayakan' atau 'nutrisi'. [items] berformat
  /// "Nama:gram,Nama2:gram" dan hanya dikirim bila ada. [persist] false membuat
  /// backend hanya menghitung hasil (draft) tanpa menulis riwayat, sama seperti
  /// alur portal web.
  Future<Map<String, dynamic>> upload({
    required XFile image,
    required String mode,
    String boxId = '',
    String batchId = '',
    String items = '',
    bool persist = false,
    int? durationMs,
  }) async {
    final bytes = await image.readAsBytes();
    final form = FormData.fromMap({
      'image': MultipartFile.fromBytes(
        bytes,
        filename: _fileName(image),
        contentType: _contentType(image),
      ),
      'mode': mode,
      if (boxId.trim().isNotEmpty) 'boxId': boxId.trim(),
      if (batchId.trim().isNotEmpty) 'batchId': batchId.trim(),
      if (items.trim().isNotEmpty) 'items': items.trim(),
      'persist': persist ? 'true' : 'false',
      if (durationMs != null) 'durationMs': durationMs.toString(),
    });
    final response = await _api.postForm('/api/scans', form);
    final body = response.data;
    if (body is Map && body['success'] == true && body['data'] is Map) {
      return Map<String, dynamic>.from(body['data'] as Map);
    }
    throw ApiException(
      body is Map
          ? (body['error'] ?? body['message'] ?? 'Pemindaian gagal.').toString()
          : 'Pemindaian gagal.',
    );
  }

  String _fileName(XFile image) {
    final name = image.name.trim();
    if (name.isNotEmpty) return name;
    return 'scan.jpg';
  }

  DioMediaType _contentType(XFile image) {
    final mime = image.mimeType?.toLowerCase() ?? '';
    if (mime.contains('png')) return DioMediaType('image', 'png');
    if (mime.contains('webp')) return DioMediaType('image', 'webp');
    if (mime.contains('heic')) return DioMediaType('image', 'heic');
    final name = image.name.toLowerCase();
    if (name.endsWith('.png')) return DioMediaType('image', 'png');
    if (name.endsWith('.webp')) return DioMediaType('image', 'webp');
    if (name.endsWith('.heic')) return DioMediaType('image', 'heic');
    return DioMediaType('image', 'jpeg');
  }

  /// Riwayat scan terbaru (GET /api/scans/recent).
  Future<List<Map<String, dynamic>>> fetchRecentScans({int limit = 15}) async {
    final response = await _api.get(
      '/api/scans/recent',
      query: {'limit': limit},
    );
    final body = response.data;
    if (body is Map && body['success'] == true) {
      final data = body['data'];
      if (data is List) {
        return data
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      return const [];
    }
    throw ApiException(
      body is Map
          ? (body['error'] ?? body['message'] ?? 'Gagal memuat riwayat pindai.').toString()
          : 'Gagal memuat riwayat pindai.',
    );
  }

  /// Hapus satu catatan riwayat pindai (DELETE /api/scans/:id).
  Future<void> deleteScan(String id) async {
    final response = await _api.delete('/api/scans/$id');
    final body = response.data;
    if (body is Map && body['success'] == false) {
      throw ApiException(
        (body['error'] ?? body['message'] ?? 'Gagal menghapus riwayat.').toString(),
      );
    }
  }

  /// Bersihkan seluruh riwayat pindai hari ini (DELETE /api/scans/all).
  Future<void> deleteAllScans() async {
    final response = await _api.delete('/api/scans/all');
    final body = response.data;
    if (body is Map && body['success'] == false) {
      throw ApiException(
        (body['error'] ?? body['message'] ?? 'Gagal membersihkan riwayat.').toString(),
      );
    }
  }

  /// Cari bahan makanan pada dataset gizi (GET /api/nutrition/items).
  Future<List<NutritionItemSuggestion>> fetchNutritionItems({
    String query = '',
    int limit = 8,
  }) async {
    try {
      final response = await _api.get(
        '/api/nutrition/items',
        query: {'q': query, 'limit': limit},
      );
      final body = response.data;
      if (body is Map && body['success'] == true && body['data'] is List) {
        return (body['data'] as List)
            .whereType<Map>()
            .map((e) => NutritionItemSuggestion.fromJson(
                  Map<String, dynamic>.from(e),
                ))
            .where((e) => e.name.isNotEmpty)
            .toList();
      }
    } catch (_) {
      // Pencarian bersifat opsional; kegagalan tidak boleh memblokir input manual.
    }
    return const [];
  }
}
