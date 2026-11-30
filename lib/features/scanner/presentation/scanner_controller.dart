import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:kawangizi_mobile/core/network/api_client.dart';
import '../data/scan_repository.dart';
import '../domain/scan_models.dart';
import '../domain/yolo_service.dart';

class ScannerController extends ChangeNotifier {
  ScannerController({required ScanRepository scanRepository})
      : _scanRepository = scanRepository {
    loadRecentScans();
  }

  final ScanRepository _scanRepository;

  // UI state
  bool _hasScanned = false;
  String? _capturedPhoto;
  Uint8List? _capturedBytes;
  String _boxId = '';
  ScanResult? _backendScan;
  String? _backendError;
  bool _isAnalyzing = false;
  ScanMode _scanMode = ScanMode.kelayakan;
  bool _disposed = false;

  // Save & History state (matching website ValidatorFoodScanPage)
  bool _isSaved = false;
  String _savedScanId = '';
  bool _isSaving = false;
  List<RecentScanItem> _recentScans = const [];
  bool _isHistoryLoading = false;
  String? _historyError;
  String? _deletingId;

  // Input bahan makanan (dipakai backend untuk menghitung makronutrisi).
  final List<ScanIngredient> _ingredients = [];
  String _ingredientQuery = '';
  String _grams = '100';
  List<NutritionItemSuggestion> _suggestions = const [];
  bool _isLoadingSuggestions = false;
  Timer? _searchDebounce;

  // On-device YOLOv8 detections
  List<YoloDetection> _localDetections = [];

  // Getters
  bool get hasScanned => _hasScanned;
  String? get capturedPhoto => _capturedPhoto;
  Uint8List? get capturedBytes => _capturedBytes;
  bool get hasPhoto => _capturedBytes != null;
  String get boxId => _boxId;
  List<ScanIngredient> get ingredients => List.unmodifiable(_ingredients);
  String get ingredientQuery => _ingredientQuery;
  String get grams => _grams;
  List<NutritionItemSuggestion> get suggestions => _suggestions;
  bool get isLoadingSuggestions => _isLoadingSuggestions;
  String get itemsPayload => _ingredients.map((e) => e.payload).join(',');
  ScanResult? get backendScan => _backendScan;
  String? get backendError => _backendError;
  bool get isAnalyzing => _isAnalyzing;
  ScanMode get scanMode => _scanMode;
  List<YoloDetection> get localDetections => List.unmodifiable(_localDetections);
  bool get isSaved => _isSaved;
  String get savedScanId => _savedScanId;
  bool get isSaving => _isSaving;
  List<RecentScanItem> get recentScans => List.unmodifiable(_recentScans);
  bool get isHistoryLoading => _isHistoryLoading;
  String? get historyError => _historyError;
  String? get deletingId => _deletingId;

  void setScanMode(ScanMode mode) {
    _scanMode = mode;
    _notify();
  }

  void setGrams(String value) {
    _grams = value;
    _notify();
  }

  void setIngredientQuery(String value) {
    _ingredientQuery = value;
    _notify();
    _searchDebounce?.cancel();
    final query = value.trim();
    if (query.isEmpty) {
      _suggestions = const [];
      _isLoadingSuggestions = false;
      _notify();
      return;
    }
    _searchDebounce = Timer(const Duration(milliseconds: 250), () {
      _loadSuggestions(query);
    });
  }

  Future<void> _loadSuggestions(String query) async {
    _isLoadingSuggestions = true;
    _notify();
    final results = await _scanRepository.fetchNutritionItems(query: query);
    if (_disposed || _ingredientQuery.trim() != query) return;
    _suggestions = results;
    _isLoadingSuggestions = false;
    _notify();
  }

  /// Tambahkan bahan (dari saran atau teks manual) memakai gramatur aktif.
  void addIngredient([String? name]) {
    final clean = (name ?? _ingredientQuery).trim();
    final grams = double.tryParse(_grams.replaceAll(',', '.'));
    if (clean.isEmpty || grams == null || grams <= 0) return;
    _ingredients.removeWhere(
      (item) => item.name.toLowerCase() == clean.toLowerCase(),
    );
    _ingredients.add(ScanIngredient(name: clean, grams: grams));
    _ingredientQuery = '';
    _suggestions = const [];
    _notify();
  }

  void removeIngredient(int index) {
    if (index < 0 || index >= _ingredients.length) return;
    _ingredients.removeAt(index);
    _notify();
  }

  void setIngredientGrams(int index, String value) {
    if (index < 0 || index >= _ingredients.length) return;
    final grams = double.tryParse(value.replaceAll(',', '.'));
    if (grams == null || grams <= 0) return;
    _ingredients[index] = ScanIngredient(
      name: _ingredients[index].name,
      grams: grams,
    );
    _notify();
  }

  void clearIngredients() {
    _ingredients.clear();
    _ingredientQuery = '';
    _suggestions = const [];
    _notify();
  }

  /// Alur portal web: setelah pengguna memilih mode + sumber gambar pada modal,
  /// buka kamera/galeri lalu langsung pindai foto yang dipilih.
  Future<void> scanFromSource(
    ImagePicker picker,
    BuildContext context,
    ImageSource source,
  ) async {
    final image = await pickPhoto(picker, context, source);
    if (image == null || !context.mounted) return;
    await analyze(context, mode: _scanMode);
  }

  /// Ambil foto (kamera/galeri) tanpa langsung mengunggah.
  Future<XFile?> pickPhoto(
    ImagePicker picker,
    BuildContext context,
    ImageSource source,
  ) async {
    final image = await _pickImage(picker, context, source);
    if (image == null) return null;

    try {
      _capturedBytes = await image.readAsBytes();
      _capturedPhoto = image.path;
      _boxId = _buildBoxId();
      _hasScanned = false;
      _isSaved = false;
      _savedScanId = '';
      _backendScan = null;
      _backendError = null;
      _localDetections = [];
      _notify();
      return image;
    } catch (e) {
      _backendError = e.toString();
      _notify();
      return null;
    }
  }

  void clearPhoto() {
    _capturedBytes = null;
    _capturedPhoto = null;
    _boxId = '';
    _hasScanned = false;
    _isSaved = false;
    _savedScanId = '';
    _backendScan = null;
    _backendError = null;
    _localDetections = [];
    _notify();
  }

  /// Unggah foto terpilih + bahan ke backend (POST /api/scans) dan simpan
  /// laporan mode kelayakan/nutrisi yang dikembalikan.
  Future<void> analyze(
    BuildContext context, {
    required ScanMode mode,
    String? items,
  }) async {
    final bytes = _capturedBytes;
    if (bytes == null) return;

    final startedAt = DateTime.now();
    _scanMode = mode;
    _isAnalyzing = true;
    _backendError = null;
    _backendScan = null;
    _notify();

    try {
      // 1. Inferensi YOLOv8 on-device (opsional, untuk bounding box pratinjau).
      try {
        _localDetections = await YoloService.instance.detectFromBytes(bytes);
      } catch (e) {
        debugPrint('[ScannerController] Local YOLO error: $e');
      }
      _notify();

      // 2. Kirim ke backend portal web untuk hasil resmi.
      final result = await _scanRepository.upload(
        image: XFile.fromData(
          bytes,
          name: 'scan.jpg',
          mimeType: 'image/jpeg',
        ),
        mode: mode.name,
        boxId: _boxId,
        items: items ?? itemsPayload,
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
      );
      _backendScan = _parseScanResult(result);
      _hasScanned = true;
    } catch (e) {
      _backendError = apiErrorMessage(e);
      _backendScan = null;
    } finally {
      _isAnalyzing = false;
      _notify();
    }
  }

  Future<XFile?> _pickImage(
    ImagePicker picker,
    BuildContext context,
    ImageSource source,
  ) async {
    try {
      final result = await picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1080,
      );
      return result;
    } catch (e) {
      if (context.mounted) {
        _showAlert(
          context,
          'Akses Kamera/Galeri Bermasalah',
          'Terjadi kendala saat mengakses kamera atau galeri. Pastikan izin telah diberikan dan coba lagi.',
        );
      }
      return null;
    }
  }

  String _buildBoxId() {
    final now = DateTime.now();
    final day = '${now.year.toString().substring(2)}'
        '${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}';
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random();
    final suffix = List.generate(4, (_) => chars[random.nextInt(chars.length)]).join();
    return 'BOK-FOTO-$day-$suffix';
  }

  ScanResult _parseScanResult(Map<String, dynamic> data) {
    final mode = ScanMode.values.firstWhere(
      (m) => m.name == (data['scanMode']?.toString() ?? _scanMode.name),
      orElse: () => _scanMode,
    );

    return ScanResult(
      id: data['id']?.toString() ?? 'scn-${DateTime.now().millisecondsSinceEpoch}',
      boxId: data['boxId']?.toString() ?? _boxId,
      qrToken: data['qrToken']?.toString() ?? '',
      batchId: data['batchId']?.toString(),
      menuName: data['menuName']?.toString(),
      menuClass: data['menuClass']?.toString(),
      menuDisplay: data['menuDisplay']?.toString(),
      menuConfidence: (data['menuConfidence'] as num?)?.toDouble(),
      freshnessClass: data['freshnessClass']?.toString(),
      freshnessDisplay: data['freshnessDisplay']?.toString(),
      freshnessConfidence: (data['freshnessConfidence'] as num?)?.toDouble(),
      batchInfo: data['batchInfo'] is Map
          ? _parseBatchInfo(Map<String, dynamic>.from(data['batchInfo'] as Map))
          : null,
      scannedAt: data['scannedAt']?.toString() ?? DateTime.now().toIso8601String(),
      score: (data['score'] as num?)?.toDouble() ?? 0,
      verdict: _parseVerdict(data['verdict']?.toString()),
      verdictLabel: data['verdictLabel']?.toString() ?? '',
      releaseTemp: (data['releaseTemp'] as num?)?.toDouble() ?? 0,
      holdTemp: (data['holdTemp'] as num?)?.toDouble() ?? 0,
      checks: (data['checks'] as List?)?.map((c) {
            final map = Map<String, dynamic>.from(c as Map);
            return ScanCheck(
              label: map['label']?.toString() ?? '',
              ok: map['ok'] as bool? ?? false,
              note: map['note']?.toString() ?? '',
            );
          }).toList() ??
          const [],
      compartments: (data['compartments'] as List?)?.map((c) {
            final map = Map<String, dynamic>.from(c as Map);
            return CompartmentMatch(
              index: map['index'] as int? ?? 0,
              cell: map['cell']?.toString() ?? '',
              bboxNorm: (map['bboxNorm'] as List?)?.map((e) => (e as num).toDouble()).toList(),
              bboxQuad: (map['bboxQuadNorm'] as List?)
                  ?.map((e) => (e as List).map((v) => (v as num).toDouble()).toList())
                  .toList(),
              empty: map['empty'] as bool? ?? false,
              predicted: map['predicted']?.toString(),
              predictedDisplay: map['predictedDisplay']?.toString(),
              component: map['component']?.toString(),
              confidence: (map['confidence'] as num?)?.toDouble() ?? 0,
              mixed: map['mixed'] as bool?,
              status: map['status']?.toString() ?? 'review',
              note: map['note']?.toString() ?? '',
            );
          }).toList() ??
          const [],
      macros: _parseMacros(data['macros']),
      nutrition: (data['nutrition'] as List?)?.map((c) {
            final map = Map<String, dynamic>.from(c as Map);
            return ScanNutritionEntry.fromJson(map);
          }).toList() ??
          const [],
      nutritionNote: data['nutritionNote']?.toString(),
      spoilage: (data['spoilage'] as List?)?.map((c) {
            return _parseSpoilage(Map<String, dynamic>.from(c as Map));
          }).toList() ??
          const [],
      spoilageNote: data['spoilageNote']?.toString(),
      note: data['note']?.toString(),
      aiClass: data['aiClass']?.toString() ?? '',
      aiConfidence: (data['aiConfidence'] as num?)?.toDouble() ?? 0,
      aiLatencyMs: (data['aiLatencyMs'] as num?)?.toDouble(),
      scanMode: mode,
      duplicateImage: data['duplicateImage'] as bool?,
      kelayakan: data['kelayakan'] is Map
          ? _parseKelayakan(Map<String, dynamic>.from(data['kelayakan'] as Map))
          : null,
      nutrisi: data['nutrisi'] is Map
          ? _parseNutrisi(Map<String, dynamic>.from(data['nutrisi'] as Map))
          : null,
    );
  }

  Verdict _parseVerdict(String? raw) {
    switch (raw) {
      case 'layak':
        return Verdict.layak;
      case 'tolak':
        return Verdict.ditolak;
      case 'peringatan':
      default:
        return Verdict.waspada;
    }
  }

  Macros? _parseMacros(dynamic raw) {
    if (raw is! Map) return null;
    final map = Map<String, dynamic>.from(raw);
    return Macros(
      energy: (map['energy'] as num?)?.toDouble() ?? 0,
      protein: (map['protein'] as num?)?.toDouble() ?? 0,
      carbs: (map['carbs'] as num?)?.toDouble() ?? 0,
      fat: (map['fat'] as num?)?.toDouble() ?? 0,
      fiber: (map['fiber'] as num?)?.toDouble() ?? 0,
    );
  }

  ScanBatchInfo _parseBatchInfo(Map<String, dynamic> map) {
    return ScanBatchInfo(
      batchId: map['batchId']?.toString() ?? '',
      sppgName: map['sppgName']?.toString(),
      menuName: map['menuName']?.toString(),
      productionDate: map['productionDate']?.toString(),
      note: map['note']?.toString(),
      components: (map['components'] as List?)?.map((e) => e.toString()).toList(),
      ingredients: (map['ingredients'] as List?)?.map((e) {
        final item = Map<String, dynamic>.from(e as Map);
        return BatchIngredient(
          name: item['name']?.toString() ?? '',
          weightG: (item['weightG'] as num?)?.toDouble() ?? 0,
        );
      }).toList(),
      macros: _parseMacros(map['macros']),
    );
  }

  KelayakanReport _parseKelayakan(Map<String, dynamic> map) {
    return KelayakanReport(
      namaHidangan: (map['nama_hidfangan'] ?? map['nama_hidangan'] ?? '').toString(),
      statusKelayakan: map['status_kelayakan']?.toString() ?? 'Waspada',
      skorKesegaran: (map['skor_kesegaran'] as num?)?.toDouble() ?? 0,
      indikatorVisual:
          (map['indikator_visual'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      peringatanKeamanan: map['peringatan_keamanan']?.toString(),
      rekomendasi: map['rekomendasi']?.toString() ?? '',
      spoilageItems: (map['spoilage_items'] as List?)?.map((e) {
            return _parseSpoilage(Map<String, dynamic>.from(e as Map));
          }).toList() ??
          const [],
    );
  }

  SpoilageInfo _parseSpoilage(Map<String, dynamic> map) {
    return SpoilageInfo(
      className: map['kelas_model']?.toString() ?? '',
      displayName: map['nama_tampil']?.toString() ?? '',
      category: map['category']?.toString(),
      storageTemperature: map['storage_temperature_C']?.toString(),
      maxFridgeDays: (map['max_fridge_days'] as num?)?.toDouble() ?? 0,
      maxFreezerMonths: (map['max_freezer_months'] as num?)?.toDouble() ?? 0,
      visualSigns: map['visual_signs']?.toString(),
      odorSigns: map['odor_signs']?.toString(),
      risk: map['risk']?.toString(),
      guideline: map['guideline']?.toString(),
    );
  }

  NutrisiReport _parseNutrisi(Map<String, dynamic> map) {
    final macroRaw = map['makronutrisi'] is Map
        ? Map<String, dynamic>.from(map['makronutrisi'] as Map)
        : const <String, dynamic>{};
    final bahan = (map['rincian_bahan'] as List?)?.map((e) {
          final item = Map<String, dynamic>.from(e as Map);
          return NutrisiBahan(
            bahan: item['bahan']?.toString() ?? '',
            porsiEstimasi: item['porsi_estimasi']?.toString() ?? '',
            weightG: (item['weight_gram'] as num?)?.toDouble() ?? 0,
          );
        }).toList() ??
        const <NutrisiBahan>[];

    return NutrisiReport(
      namaHidangan: (map['nama_hidfangan'] ?? map['nama_hidangan'] ?? '').toString(),
      estimasiBeratPorsi: map['estimasi_berat_porsi']?.toString() ?? 'tidak tersedia',
      rincianBahan: bahan,
      makronutrisi: MakronutrisiReport(
        kaloriTotal: (macroRaw['kalori_total'] as num?)?.toDouble() ?? 0,
        protein: (macroRaw['protein'] as num?)?.toDouble() ?? 0,
        karbohidrat: (macroRaw['karbohidrat'] as num?)?.toDouble() ?? 0,
        lemak: (macroRaw['lemak'] as num?)?.toDouble() ?? 0,
        serat: (macroRaw['serat'] as num?)?.toDouble() ?? 0,
      ),
      ringkasanGizi: map['ringkasan_gizi']?.toString() ?? '',
    );
  }

  /// Simpan hasil pindai draft saat ini ke riwayat uji sekolah (persist: true).
  Future<bool> saveCurrentScan() async {
    final bytes = _capturedBytes;
    if (bytes == null || _isSaving || _isSaved) return false;

    _isSaving = true;
    _backendError = null;
    _notify();

    try {
      final result = await _scanRepository.upload(
        image: XFile.fromData(
          bytes,
          name: 'scan.jpg',
          mimeType: 'image/jpeg',
        ),
        mode: _scanMode.name,
        boxId: _boxId,
        items: itemsPayload,
        persist: true,
      );
      final parsed = _parseScanResult(result);
      _backendScan = parsed;
      _isSaved = true;
      _savedScanId = parsed.id;
      await loadRecentScans();
      return true;
    } catch (e) {
      _backendError = apiErrorMessage(e);
      return false;
    } finally {
      _isSaving = false;
      _notify();
    }
  }

  /// Hapus hasil yang baru saja disimpan dari riwayat, namun pertahankan draft tampil.
  Future<bool> unsaveCurrentScan() async {
    if (_savedScanId.isEmpty || _isSaving) return false;
    _isSaving = true;
    _backendError = null;
    _notify();
    try {
      await _scanRepository.deleteScan(_savedScanId);
      _isSaved = false;
      _savedScanId = '';
      await loadRecentScans();
      return true;
    } catch (e) {
      _backendError = apiErrorMessage(e);
      return false;
    } finally {
      _isSaving = false;
      _notify();
    }
  }

  /// Muat riwayat uji sampel terbaru dari backend.
  Future<void> loadRecentScans({int limit = 15}) async {
    _isHistoryLoading = true;
    _historyError = null;
    _notify();
    try {
      final rows = await _scanRepository.fetchRecentScans(limit: limit);
      if (_disposed) return;
      _recentScans = rows.map(_parseRecentScanItem).toList();
    } catch (e) {
      if (_disposed) return;
      _historyError = apiErrorMessage(e);
    } finally {
      if (!_disposed) {
        _isHistoryLoading = false;
        _notify();
      }
    }
  }

  Future<bool> deleteRecentScan(String id) async {
    _deletingId = id;
    _historyError = null;
    _notify();
    try {
      await _scanRepository.deleteScan(id);
      if (_savedScanId == id) {
        _isSaved = false;
        _savedScanId = '';
      }
      _recentScans = _recentScans.where((r) => r.id != id).toList();
      return true;
    } catch (e) {
      _historyError = apiErrorMessage(e);
      return false;
    } finally {
      _deletingId = null;
      _notify();
    }
  }

  Future<bool> deleteAllRecentScans() async {
    _isHistoryLoading = true;
    _historyError = null;
    _notify();
    try {
      await _scanRepository.deleteAllScans();
      _isSaved = false;
      _savedScanId = '';
      _recentScans = const [];
      return true;
    } catch (e) {
      _historyError = apiErrorMessage(e);
      return false;
    } finally {
      _isHistoryLoading = false;
      _notify();
    }
  }

  RecentScanItem _parseRecentScanItem(Map<String, dynamic> data) {
    final report = data['report'] is Map
        ? Map<String, dynamic>.from(data['report'] as Map)
        : null;
    final rawMode = (report?['mode'] ?? data['scanMode'] ?? 'kelayakan').toString();
    final mode = rawMode == 'nutrisi' ? ScanMode.nutrisi : ScanMode.kelayakan;

    return RecentScanItem(
      id: data['id']?.toString() ?? '',
      boxId: data['boxId']?.toString() ?? '',
      qrToken: data['qrToken']?.toString() ?? '',
      batchId: data['batchId']?.toString() ?? '',
      imageRef: data['imageRef']?.toString() ?? '',
      aiClass: data['aiClass']?.toString() ?? '',
      aiConfidence: (data['aiConfidence'] as num?)?.toDouble() ?? 0,
      visualScore: (data['visualScore'] as num?)?.toDouble() ?? 0,
      holdingTempC: (data['holdingTempC'] as num?)?.toDouble(),
      releaseTempC: (data['releaseTempC'] as num?)?.toDouble(),
      verdict: _parseVerdict(data['verdict']?.toString()),
      reason: data['reason']?.toString() ?? '',
      createdAt: DateTime.tryParse(data['createdAt']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
      menuName: data['menuName']?.toString() ?? '',
      menuClass: data['menuClass']?.toString() ?? '',
      menuDisplay: data['menuDisplay']?.toString() ?? '',
      scanMode: mode,
      kelayakan: report != null && report['kelayakan'] is Map
          ? _parseKelayakan(Map<String, dynamic>.from(report['kelayakan'] as Map))
          : null,
      nutrisi: report != null && report['nutrisi'] is Map
          ? _parseNutrisi(Map<String, dynamic>.from(report['nutrisi'] as Map))
          : null,
    );
  }

  void resetScan() {
    _hasScanned = false;
    _isSaved = false;
    _savedScanId = '';
    _capturedPhoto = null;
    _capturedBytes = null;
    _boxId = '';
    _backendScan = null;
    _backendError = null;
    _localDetections = [];
    _notify();
  }

  void _notify() {
    if (_disposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _searchDebounce?.cancel();
    super.dispose();
  }

  void _showAlert(BuildContext context, String title, String message) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }
}
