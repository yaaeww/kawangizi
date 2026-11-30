class SurplusOptionItem {
  const SurplusOptionItem({required this.id, required this.label});

  final String id;
  final String label;
}

const List<SurplusOptionItem> kSurplusOptions = [
  SurplusOptionItem(
    id: 'staff',
    label: 'Diserahkan kepada staf kebersihan / penjaga sekolah',
  ),
  SurplusOptionItem(
    id: 'afternoon',
    label: 'Disimpan SOP untuk program makanan tambahan sore hari',
  ),
  SurplusOptionItem(
    id: 'redistribute',
    label: 'Dialokasikan ke kelas dengan siswa berkebutuhan khusus',
  ),
  SurplusOptionItem(
    id: 'dispose',
    label: 'Dimusnahkan (porsi tidak layak simpan)',
  ),
];

class HistorySummaryTotals {
  const HistorySummaryTotals({
    required this.totalScans,
    required this.boxesScanned,
    required this.present,
    required this.quota,
    required this.handed,
    required this.leftover,
    required this.attendancePct,
    required this.reviewRate,
  });

  final int totalScans;
  final int boxesScanned;
  final int present;
  final int quota;
  final int handed;
  final int leftover;
  final double attendancePct;
  final double reviewRate;

  factory HistorySummaryTotals.fromJson(Map<String, dynamic> json) {
    final boxes = (json['boxesScanned'] as num?)?.toInt() ?? 0;
    final total = (json['totalScans'] as num?)?.toInt() ?? boxes;
    return HistorySummaryTotals(
      totalScans: total,
      boxesScanned: boxes,
      present: (json['present'] as num?)?.toInt() ?? 0,
      quota: (json['quota'] as num?)?.toInt() ?? 0,
      handed: (json['handed'] as num?)?.toInt() ?? 0,
      leftover: (json['leftover'] as num?)?.toInt() ?? 0,
      attendancePct: (json['attendancePct'] as num?)?.toDouble() ?? 0,
      reviewRate: (json['reviewRate'] as num?)?.toDouble() ?? 0,
    );
  }
}

class HistoryScanLog {
  const HistoryScanLog({
    required this.id,
    required this.boxId,
    required this.batchId,
    required this.qrToken,
    required this.menuName,
    required this.classTarget,
    this.holdingTempC,
    this.releaseTempC,
    this.aiConfidence,
    this.visualScore,
    required this.verdict,
    this.reason,
    required this.createdAt,
  });

  final String id;
  final String boxId;
  final String batchId;
  final String qrToken;
  final String menuName;
  final String classTarget;
  final double? holdingTempC;
  final double? releaseTempC;
  final double? aiConfidence;
  final double? visualScore;
  final String verdict;
  final String? reason;
  final DateTime createdAt;

  double? get effectiveTemp => holdingTempC ?? releaseTempC;

  int? get effectiveScorePct {
    if (aiConfidence != null) return (aiConfidence! * 100).round();
    if (visualScore != null) return visualScore!.round();
    return null;
  }

  factory HistoryScanLog.fromJson(Map<String, dynamic> json) {
    final createdRaw = json['createdAt']?.toString();
    final created = createdRaw != null ? DateTime.tryParse(createdRaw) : null;
    return HistoryScanLog(
      id: json['id']?.toString() ?? '',
      boxId: json['boxId']?.toString() ?? 'BOK-GIZI',
      batchId: json['batchId']?.toString() ?? '',
      qrToken: json['qrToken']?.toString() ?? '',
      menuName: json['menuName']?.toString() ?? '',
      classTarget: json['classTarget']?.toString() ?? '',
      holdingTempC: (json['holdingTempC'] as num?)?.toDouble(),
      releaseTempC: (json['releaseTempC'] as num?)?.toDouble(),
      aiConfidence: (json['aiConfidence'] as num?)?.toDouble(),
      visualScore: (json['visualScore'] as num?)?.toDouble(),
      verdict: json['verdict']?.toString() ?? 'terima',
      reason: json['reason']?.toString(),
      createdAt: created ?? DateTime.now(),
    );
  }
}

class ClassAttendanceRecord {
  const ClassAttendanceRecord({
    required this.className,
    required this.quota,
    required this.present,
    required this.sick,
    required this.permit,
    required this.handed,
    required this.leftover,
    this.surplusOption,
  });

  final String className;
  final int quota;
  final int present;
  final int sick;
  final int permit;
  final int handed;
  final int leftover;
  final String? surplusOption;

  ClassAttendanceRecord copyWith({String? surplusOption}) {
    return ClassAttendanceRecord(
      className: className,
      quota: quota,
      present: present,
      sick: sick,
      permit: permit,
      handed: handed,
      leftover: leftover,
      surplusOption: surplusOption ?? this.surplusOption,
    );
  }

  factory ClassAttendanceRecord.fromJson(Map<String, dynamic> json) {
    return ClassAttendanceRecord(
      className: json['className']?.toString() ?? '-',
      quota: (json['quota'] as num?)?.toInt() ?? 0,
      present: (json['present'] as num?)?.toInt() ?? 0,
      sick: (json['sick'] as num?)?.toInt() ?? 0,
      permit: (json['permit'] as num?)?.toInt() ?? 0,
      handed: (json['handed'] as num?)?.toInt() ?? 0,
      leftover: (json['leftover'] as num?)?.toInt() ?? 0,
      surplusOption: json['surplusOption']?.toString(),
    );
  }
}

class ValidatorHistoryBundle {
  const ValidatorHistoryBundle({
    required this.schoolName,
    required this.schoolNpsn,
    required this.sppgName,
    required this.sppgCode,
    required this.activeBatch,
    required this.date,
    required this.totals,
    required this.scans,
    required this.classRecap,
    required this.surplusSelections,
  });

  final String schoolName;
  final String schoolNpsn;
  final String sppgName;
  final String sppgCode;
  final String activeBatch;
  final String date;
  final HistorySummaryTotals totals;
  final List<HistoryScanLog> scans;
  final List<ClassAttendanceRecord> classRecap;
  final Map<String, String> surplusSelections;

  factory ValidatorHistoryBundle.fromJson(
    Map<String, dynamic> json, {
    HistorySummaryTotals? summaryOverride,
  }) {
    final school = json['school'] is Map
        ? Map<String, dynamic>.from(json['school'] as Map)
        : const <String, dynamic>{};
    final sppg = json['parentSppg'] is Map
        ? Map<String, dynamic>.from(json['parentSppg'] as Map)
        : const <String, dynamic>{};
    final totalsJson = json['totals'] is Map
        ? Map<String, dynamic>.from(json['totals'] as Map)
        : const <String, dynamic>{};
    final scansRaw = json['scans'] as List? ?? const [];
    final classRaw = json['classRecap'] as List? ?? const [];
    final surplusRaw = json['surplusSelections'] is Map
        ? Map<String, dynamic>.from(json['surplusSelections'] as Map)
        : const <String, dynamic>{};

    return ValidatorHistoryBundle(
      schoolName: school['name']?.toString() ?? 'Sekolah MBG',
      schoolNpsn: school['npsn']?.toString() ?? '',
      sppgName: sppg['name']?.toString() ?? 'Dapur Sentral SPPG',
      sppgCode: sppg['code']?.toString() ?? '',
      activeBatch: json['activeBatch']?.toString() ?? '',
      date: json['date']?.toString() ?? '',
      totals: summaryOverride ?? HistorySummaryTotals.fromJson(totalsJson),
      scans: scansRaw
          .map((e) => HistoryScanLog.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      classRecap: classRaw
          .map((e) => ClassAttendanceRecord.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      surplusSelections: surplusRaw.map((k, v) => MapEntry(k, v?.toString() ?? '')),
    );
  }
}
