enum ScanMode { kelayakan, nutrisi }

enum Verdict { layak, waspada, ditolak }

/// Satu bahan menu yang diinput pengguna (nama + gramatur) untuk dihitung
/// makronutrisinya oleh backend dari dataset gizi nasional.
class ScanIngredient {
  const ScanIngredient({required this.name, required this.grams});

  final String name;
  final double grams;

  String get payload =>
      '$name:${grams == grams.roundToDouble() ? grams.toInt() : grams}';
}

/// Saran bahan makanan dari GET /api/nutrition/items.
class NutritionItemSuggestion {
  const NutritionItemSuggestion({required this.name, this.calories = 0});

  final String name;
  final double calories;

  factory NutritionItemSuggestion.fromJson(Map<String, dynamic> json) {
    return NutritionItemSuggestion(
      name: json['name']?.toString() ?? '',
      calories: (json['calories'] as num?)?.toDouble() ?? 0,
    );
  }
}

/// Satu baris hasil pencocokan bahan ke dataset gizi (field `nutrition`).
class ScanNutritionEntry {
  const ScanNutritionEntry({
    required this.name,
    required this.matchedTo,
    required this.weightG,
    required this.energy,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  final String name;
  final String matchedTo;
  final double weightG;
  final double energy;
  final double protein;
  final double carbs;
  final double fat;

  factory ScanNutritionEntry.fromJson(Map<String, dynamic> json) {
    return ScanNutritionEntry(
      name: json['name']?.toString() ?? '',
      matchedTo: json['matchedTo']?.toString() ?? '',
      weightG: (json['weightG'] as num?)?.toDouble() ?? 0,
      energy: (json['energy'] as num?)?.toDouble() ?? 0,
      protein: (json['protein'] as num?)?.toDouble() ?? 0,
      carbs: (json['carbs'] as num?)?.toDouble() ?? 0,
      fat: (json['fat'] as num?)?.toDouble() ?? 0,
    );
  }
}

class ScanCheck {
  const ScanCheck({required this.label, required this.ok, required this.note});
  final String label;
  final bool ok;
  final String note;
}

class Macros {
  const Macros({
    required this.energy,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.fiber,
  });
  final double energy;
  final double protein;
  final double carbs;
  final double fat;
  final double fiber;
}

class CompartmentMatch {
  const CompartmentMatch({
    required this.index,
    required this.cell,
    this.bboxNorm,
    this.bboxQuad,
    required this.empty,
    this.predicted,
    this.predictedDisplay,
    this.component,
    required this.confidence,
    this.mixed,
    required this.status,
    required this.note,
  });
  final int index;
  final String cell;
  final List<double>? bboxNorm;
  final List<List<double>>? bboxQuad;
  final bool empty;
  final String? predicted;
  final String? predictedDisplay;
  final String? component;
  final double confidence;
  final bool? mixed;
  final String status;
  final String note;
}

class BatchIngredient {
  const BatchIngredient({required this.name, required this.weightG});
  final String name;
  final double weightG;
}

class ScanBatchInfo {
  const ScanBatchInfo({
    required this.batchId,
    this.sppgName,
    this.menuName,
    this.productionDate,
    this.note,
    this.components,
    this.ingredients,
    this.macros,
  });
  final String batchId;
  final String? sppgName;
  final String? menuName;
  final String? productionDate;
  final String? note;
  final List<String>? components;
  final List<BatchIngredient>? ingredients;
  final Macros? macros;
}

class SpoilageInfo {
  const SpoilageInfo({
    required this.className,
    required this.displayName,
    this.category,
    this.storageTemperature,
    this.maxFridgeDays = 0,
    this.maxFreezerMonths = 0,
    this.visualSigns,
    this.odorSigns,
    this.risk,
    this.guideline,
  });

  final String className;
  final String displayName;
  final String? category;
  final String? storageTemperature;
  final double maxFridgeDays;
  final double maxFreezerMonths;
  final String? visualSigns;
  final String? odorSigns;
  final String? risk;
  final String? guideline;

  String get label => displayName.trim().isNotEmpty
      ? displayName.trim()
      : className.replaceAll('_', ' ');
}

class KelayakanReport {
  const KelayakanReport({
    required this.namaHidangan,
    required this.statusKelayakan,
    required this.skorKesegaran,
    required this.indikatorVisual,
    this.peringatanKeamanan,
    required this.rekomendasi,
    this.spoilageItems = const [],
  });
  final String namaHidangan;
  final String statusKelayakan;
  final double skorKesegaran;
  final List<String> indikatorVisual;
  final String? peringatanKeamanan;
  final String rekomendasi;
  final List<SpoilageInfo> spoilageItems;
}

class NutrisiBahan {
  const NutrisiBahan({
    String? bahan,
    String? nama,
    String? porsiEstimasi,
    double? weightG,
    double? gram,
    this.kalori,
    this.kategori,
  })  : bahan = bahan ?? nama ?? '',
        porsiEstimasi = porsiEstimasi ?? '',
        weightG = weightG ?? gram ?? 0.0;

  final String bahan;
  final String porsiEstimasi;
  final double weightG;
  final num? kalori;
  final String? kategori;
}

class MakronutrisiReport {
  const MakronutrisiReport({
    required this.kaloriTotal,
    required this.protein,
    required this.karbohidrat,
    required this.lemak,
    required this.serat,
  });
  final double kaloriTotal;
  final double protein;
  final double karbohidrat;
  final double lemak;
  final double serat;

  static const defaultReport = MakronutrisiReport(
    kaloriTotal: 580.0,
    protein: 32.0,
    karbohidrat: 68.0,
    lemak: 14.0,
    serat: 7.0,
  );
}

class NutrisiReport {
  const NutrisiReport({
    this.namaHidangan = 'Paket Nasi Ayam Geprek',
    this.estimasiBeratPorsi = '450g',
    this.rincianBahan = const [],
    this.makronutrisi = MakronutrisiReport.defaultReport,
    this.ringkasanGizi = 'Gizi seimbang',
    this.daftarBahan,
    this.kaloriTotal,
    this.proteinTotal,
    this.karbohidratTotal,
    this.lemakTotal,
    this.seratTotal,
  });

  final String namaHidangan;
  final String estimasiBeratPorsi;
  final List<NutrisiBahan> rincianBahan;
  final MakronutrisiReport makronutrisi;
  final String ringkasanGizi;
  final List<NutrisiBahan>? daftarBahan;
  final double? kaloriTotal;
  final double? proteinTotal;
  final double? karbohidratTotal;
  final double? lemakTotal;
  final double? seratTotal;
}

class ScanResult {
  const ScanResult({
    required this.id,
    required this.boxId,
    required this.qrToken,
    this.batchId,
    this.menuName,
    this.menuClass,
    this.menuDisplay,
    this.menuConfidence,
    this.freshnessClass,
    this.freshnessDisplay,
    this.freshnessConfidence,
    this.batchInfo,
    required this.scannedAt,
    required this.score,
    required this.verdict,
    required this.verdictLabel,
    required this.releaseTemp,
    required this.holdTemp,
    required this.checks,
    this.compartments,
    this.macros,
    this.nutrition,
    this.nutritionNote,
    this.spoilage = const [],
    this.spoilageNote,
    this.rating,
    this.feedback,
    this.note,
    this.aiClass = 'tray_lengkap',
    this.aiConfidence = 0.95,
    this.aiLatencyMs,
    this.scanMode = ScanMode.kelayakan,
    this.duplicateImage,
    this.kelayakan,
    this.nutrisi,
  });

  final String id;
  final String boxId;
  final String qrToken;
  final String? batchId;
  final String? menuName;
  final String? menuClass;
  final String? menuDisplay;
  final double? menuConfidence;
  final String? freshnessClass;
  final String? freshnessDisplay;
  final double? freshnessConfidence;
  final ScanBatchInfo? batchInfo;
  final String scannedAt;
  final double score;
  final Verdict verdict;
  final String verdictLabel;
  final double releaseTemp;
  final double holdTemp;
  final List<ScanCheck> checks;
  final List<CompartmentMatch>? compartments;
  final Macros? macros;
  final List<ScanNutritionEntry>? nutrition;
  final String? nutritionNote;
  final List<SpoilageInfo> spoilage;
  final String? spoilageNote;
  final int? rating;
  final String? feedback;
  final String? note;
  final String aiClass;
  final double aiConfidence;
  final double? aiLatencyMs;
  final ScanMode scanMode;
  final bool? duplicateImage;
  final KelayakanReport? kelayakan;
  final NutrisiReport? nutrisi;
}

class DetectedFoodItem {
  const DetectedFoodItem({
    required this.id,
    required this.name,
    this.bbox,
    required this.confidence,
    required this.category,
    this.status,
    this.note,
  });
  final String id;
  final String name;
  final List<double>? bbox;
  final double confidence;
  final String category;
  final String? status;
  final String? note;
}

class QrPayload {
  const QrPayload({
    required this.code,
    required this.producer,
    required this.slhs,
    required this.school,
    required this.cookFinishedAt,
    required this.coreTempC,
  });
  final String code;
  final String producer;
  final String slhs;
  final String school;
  final String cookFinishedAt;
  final int coreTempC;
}

class QrCheck {
  const QrCheck({
    required this.key,
    required this.label,
    required this.value,
    required this.passed,
    required this.requirement,
  });
  final String key;
  final String label;
  final String value;
  final bool passed;
  final String requirement;
}

class QrVerdict {
  const QrVerdict({required this.valid, required this.checks, required this.failures});
  final bool valid;
  final List<QrCheck> checks;
  final List<String> failures;
}

class RecentScanItem {
  const RecentScanItem({
    required this.id,
    required this.boxId,
    required this.qrToken,
    required this.batchId,
    required this.imageRef,
    required this.aiClass,
    required this.aiConfidence,
    required this.visualScore,
    this.holdingTempC,
    this.releaseTempC,
    required this.verdict,
    required this.reason,
    required this.createdAt,
    required this.menuName,
    required this.menuClass,
    required this.menuDisplay,
    required this.scanMode,
    this.kelayakan,
    this.nutrisi,
  });

  final String id;
  final String boxId;
  final String qrToken;
  final String batchId;
  final String imageRef;
  final String aiClass;
  final double aiConfidence;
  final double visualScore;
  final double? holdingTempC;
  final double? releaseTempC;
  final Verdict verdict;
  final String reason;
  final DateTime createdAt;
  final String menuName;
  final String menuClass;
  final String menuDisplay;
  final ScanMode scanMode;
  final KelayakanReport? kelayakan;
  final NutrisiReport? nutrisi;

  String get displayTitle {
    if (menuName.trim().isNotEmpty) return menuName.trim();
    if (menuDisplay.trim().isNotEmpty) return menuDisplay.trim();
    if (menuClass.trim().isNotEmpty) return menuClass.replaceAll('_', ' ');
    return 'Nasi & Lauk Nutrisi';
  }

  ScanResult toScanResult() {
    return ScanResult(
      id: id,
      boxId: boxId,
      qrToken: qrToken,
      batchId: batchId.isEmpty ? null : batchId,
      menuName: menuName.isEmpty ? null : menuName,
      menuClass: menuClass.isEmpty ? null : menuClass,
      menuDisplay: menuDisplay.isEmpty ? null : menuDisplay,
      scannedAt: createdAt.toIso8601String(),
      score: visualScore,
      verdict: verdict,
      verdictLabel: '',
      releaseTemp: releaseTempC ?? 0,
      holdTemp: holdingTempC ?? 0,
      checks: const [],
      note: reason.isEmpty ? null : reason,
      aiClass: aiClass,
      aiConfidence: aiConfidence,
      scanMode: scanMode,
      kelayakan: kelayakan,
      nutrisi: nutrisi,
    );
  }
}
