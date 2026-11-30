import 'package:flutter/material.dart';

enum UserRole { guru }

class UserProfile {
  const UserProfile({
    required this.id,
    required this.name,
    required this.role,
    required this.roleTitle,
    required this.schoolName,
    required this.npsn,
    required this.assignedSPPG,
  });

  final String id;
  final String name;
  final UserRole role;
  final String roleTitle;
  final String schoolName;
  final String npsn;
  final String assignedSPPG;
}

class DayItem {
  const DayItem({
    required this.id,
    required this.dayName,
    required this.dayNumber,
    required this.hasDelivery,
  });

  final String id;
  final String dayName;
  final int dayNumber;
  final bool hasDelivery;
}

class HeroMealStatus {
  const HeroMealStatus({
    required this.id,
    required this.sessionTitle,
    required this.greeting,
    required this.menuName,
    required this.sideDish,
    required this.fruitAndDrink,
    required this.allergens,
    required this.totalPortions,
    required this.masterTotes,
    required this.armadaStatus,
    required this.etaDelivery,
    required this.fleetPlate,
    required this.driverName,
    this.driverPhone,
    required this.haccpRemainingMinutes,
  });

  final String id;
  final String sessionTitle;
  final String greeting;
  final String menuName;
  final String sideDish;
  final String fruitAndDrink;
  final List<String> allergens;
  final int totalPortions;
  final int masterTotes;
  final ArmadaStatus armadaStatus;
  final String etaDelivery;
  final String fleetPlate;
  final String driverName;
  final String? driverPhone;
  final int haccpRemainingMinutes;
}

enum ArmadaStatus { enRoute, arrived, delayed }

enum Tone { neutral, urgent, safe, warning }

class QuickActionItem {
  const QuickActionItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.tagLeft,
    required this.tagRight,
    required this.tone,
    required this.flow,
    this.targetScreen,
  });

  final String id;
  final String title;
  final String subtitle;
  final String tagLeft;
  final String tagRight;
  final Tone tone;
  final List<String> flow;
  final String? targetScreen; // 'scanner', 'handover', 'incident'
}

class NutrientCapsuleItem {
  const NutrientCapsuleItem({
    required this.id,
    required this.name,
    required this.amount,
    required this.percentage,
    required this.status,
  });

  final String id;
  final String name;
  final String amount;
  final int percentage;
  final NutrientStatus status;
}

enum NutrientStatus { optimal, warning, alert }

class DashboardMetricSummary {
  const DashboardMetricSummary({
    required this.totalTarget,
    required this.juniorTarget,
    required this.seniorTarget,
    required this.completedCount,
    required this.rejectedCount,
  });

  final int totalTarget;
  final int juniorTarget;
  final int seniorTarget;
  final int completedCount;
  final int rejectedCount;
}

class ValidatorSchoolInfo {
  const ValidatorSchoolInfo({
    required this.npsn,
    required this.name,
    required this.level,
    required this.city,
    required this.district,
    required this.address,
    required this.totalStudents,
    required this.sppgId,
  });

  final String npsn;
  final String name;
  final String level;
  final String city;
  final String district;
  final String address;
  final int totalStudents;
  final String sppgId;

  factory ValidatorSchoolInfo.fromJson(Map<String, dynamic> json) {
    return ValidatorSchoolInfo(
      npsn: json['npsn']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      level: json['level']?.toString() ?? '',
      city: json['city']?.toString() ?? '',
      district: json['district']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      totalStudents: (json['totalStudents'] as num?)?.toInt() ?? 0,
      sppgId: json['sppgId']?.toString() ?? '',
    );
  }
}

class ValidatorDashboardFleet {
  const ValidatorDashboardFleet({
    required this.unit,
    required this.licensePlate,
    required this.driver,
    required this.driverPhone,
    required this.departedAt,
    required this.eta,
    required this.status,
    required this.statusLabel,
    this.statusReason,
    required this.masterTotes,
    required this.portions,
    required this.route,
  });

  final String unit;
  final String licensePlate;
  final String driver;
  final String driverPhone;
  final String departedAt;
  final String eta;
  final String status;
  final String statusLabel;
  final String? statusReason;
  final int masterTotes;
  final int portions;
  final String route;

  factory ValidatorDashboardFleet.fromJson(Map<String, dynamic> json) {
    return ValidatorDashboardFleet(
      unit: json['unit']?.toString() ?? '',
      licensePlate: json['licensePlate']?.toString() ?? '',
      driver: json['driver']?.toString() ?? '',
      driverPhone: json['driverPhone']?.toString() ?? '',
      departedAt: json['departedAt']?.toString() ?? '',
      eta: json['eta']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      statusLabel: json['statusLabel']?.toString() ?? '',
      statusReason: json['statusReason']?.toString(),
      masterTotes: (json['masterTotes'] as num?)?.toInt() ?? 0,
      portions: (json['portions'] as num?)?.toInt() ?? 0,
      route: json['route']?.toString() ?? '',
    );
  }
}

class ValidatorDashboardHaccp {
  const ValidatorDashboardHaccp({
    required this.cookedAt,
    required this.deliveredAt,
    required this.lunchTime,
    required this.safeUntil,
    required this.secondsLeft,
    required this.totalSeconds,
    required this.windowMinutes,
    required this.freshnessPercent,
    required this.isSafe,
    required this.statusLabel,
    this.warningMessage,
  });

  final String cookedAt;
  final String deliveredAt;
  final String lunchTime;
  final String safeUntil;
  final int secondsLeft;
  final int totalSeconds;
  final int windowMinutes;
  final double freshnessPercent;
  final bool isSafe;
  final String statusLabel;
  final String? warningMessage;

  factory ValidatorDashboardHaccp.fromJson(Map<String, dynamic> json) {
    return ValidatorDashboardHaccp(
      cookedAt: json['cookedAt']?.toString() ?? '',
      deliveredAt: json['deliveredAt']?.toString() ?? '',
      lunchTime: json['lunchTime']?.toString() ?? '',
      safeUntil: json['safeUntil']?.toString() ?? '',
      secondsLeft: (json['secondsLeft'] as num?)?.toInt() ?? 0,
      totalSeconds: (json['totalSeconds'] as num?)?.toInt() ?? 0,
      windowMinutes: (json['windowMinutes'] as num?)?.toInt() ?? 0,
      freshnessPercent: (json['freshnessPercent'] as num?)?.toDouble() ?? 0.0,
      isSafe: json['isSafe'] as bool? ?? false,
      statusLabel: json['statusLabel']?.toString() ?? '',
      warningMessage: json['warningMessage']?.toString(),
    );
  }

  int get minutesLeft => (secondsLeft / 60).ceil();
}

class StudentBreakdownItem {
  const StudentBreakdownItem({
    required this.label,
    required this.value,
  });

  final String label;
  final int value;

  factory StudentBreakdownItem.fromJson(Map<String, dynamic> json) {
    return StudentBreakdownItem(
      label: json['label']?.toString() ?? '',
      value: (json['value'] as num?)?.toInt() ?? 0,
    );
  }
}

class ValidatorDashboardQuota {
  const ValidatorDashboardQuota({
    required this.targetPortions,
    required this.studentBreakdown,
    required this.validatedPortions,
    required this.rejectedPortions,
    required this.masterTotesReceived,
    required this.masterTotesTotal,
    required this.toteCapacity,
    required this.leftoverPortions,
    required this.surplusStatus,
  });

  final int targetPortions;
  final List<StudentBreakdownItem> studentBreakdown;
  final int validatedPortions;
  final int rejectedPortions;
  final int masterTotesReceived;
  final int masterTotesTotal;
  final int toteCapacity;
  final int leftoverPortions;
  final String surplusStatus;

  factory ValidatorDashboardQuota.fromJson(Map<String, dynamic> json) {
    return ValidatorDashboardQuota(
      targetPortions: (json['targetPortions'] as num?)?.toInt() ?? 0,
      studentBreakdown: (json['studentBreakdown'] as List?)
              ?.map((e) => StudentBreakdownItem.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList() ??
          const [],
      validatedPortions: (json['validatedPortions'] as num?)?.toInt() ?? 0,
      rejectedPortions: (json['rejectedPortions'] as num?)?.toInt() ?? 0,
      masterTotesReceived: (json['masterTotesReceived'] as num?)?.toInt() ?? 0,
      masterTotesTotal: (json['masterTotesTotal'] as num?)?.toInt() ?? 0,
      toteCapacity: (json['toteCapacity'] as num?)?.toInt() ?? 0,
      leftoverPortions: (json['leftoverPortions'] as num?)?.toInt() ?? 0,
      surplusStatus: json['surplusStatus']?.toString() ?? '',
    );
  }

  double get validatedPercent => targetPortions > 0 ? (validatedPortions / targetPortions) * 100 : 0;
}

class ValidatorDashboardMenu {
  const ValidatorDashboardMenu({
    required this.id,
    required this.name,
    required this.dayTitle,
    required this.staple,
    required this.proteinMain,
    required this.sideVeggie,
    required this.fruit,
    required this.dairyDrink,
    required this.calories,
    required this.protein,
    required this.fat,
    required this.carbohydrate,
    required this.halalCert,
    required this.slhsCert,
    required this.allergens,
  });

  final String id;
  final String name;
  final String dayTitle;
  final String staple;
  final String proteinMain;
  final String sideVeggie;
  final String fruit;
  final String dairyDrink;
  final int calories;
  final double protein;
  final double fat;
  final double carbohydrate;
  final String halalCert;
  final String slhsCert;
  final List<String> allergens;

  factory ValidatorDashboardMenu.fromJson(Map<String, dynamic> json) {
    return ValidatorDashboardMenu(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      dayTitle: json['dayTitle']?.toString() ?? '',
      staple: json['staple']?.toString() ?? '',
      proteinMain: json['proteinMain']?.toString() ?? '',
      sideVeggie: json['sideVeggie']?.toString() ?? '',
      fruit: json['fruit']?.toString() ?? '',
      dairyDrink: json['dairyDrink']?.toString() ?? '',
      calories: (json['calories'] as num?)?.toInt() ?? 0,
      protein: (json['protein'] as num?)?.toDouble() ?? 0.0,
      fat: (json['fat'] as num?)?.toDouble() ?? 0.0,
      carbohydrate: (json['carbohydrate'] as num?)?.toDouble() ?? 0.0,
      halalCert: json['halalCert']?.toString() ?? '',
      slhsCert: json['slhsCert']?.toString() ?? '',
      allergens: (json['allergens'] as List?)?.map((e) => e.toString()).toList() ?? const [],
    );
  }
}

class ScanLog {
  const ScanLog({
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
    this.durationMs,
    required this.verdict,
    required this.reason,
    required this.actorId,
    required this.createdAt,
    this.rating,
    this.feedback,
    this.menuName,
    this.menuClass,
    this.menuDisplay,
    this.menuConfidence,
    this.scanMode,
    this.imageMd5,
    this.report,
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
  final int? durationMs;
  final String verdict;
  final String reason;
  final String actorId;
  final DateTime createdAt;
  final int? rating;
  final String? feedback;
  final String? menuName;
  final String? menuClass;
  final String? menuDisplay;
  final double? menuConfidence;
  final String? scanMode;
  final String? imageMd5;
  final dynamic report;

  factory ScanLog.fromJson(Map<String, dynamic> json) {
    return ScanLog(
      id: json['id']?.toString() ?? '',
      boxId: json['boxId']?.toString() ?? '',
      qrToken: json['qrToken']?.toString() ?? '',
      batchId: json['batchId']?.toString() ?? '',
      imageRef: json['imageRef']?.toString() ?? '',
      aiClass: json['aiClass']?.toString() ?? '',
      aiConfidence: (json['aiConfidence'] as num?)?.toDouble() ?? 0.0,
      visualScore: (json['visualScore'] as num?)?.toDouble() ?? 0.0,
      holdingTempC: (json['holdingTempC'] as num?)?.toDouble(),
      releaseTempC: (json['releaseTempC'] as num?)?.toDouble(),
      durationMs: (json['durationMs'] as num?)?.toInt(),
      verdict: json['verdict']?.toString() ?? '',
      reason: json['reason']?.toString() ?? '',
      actorId: json['actorId']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
      rating: (json['rating'] as num?)?.toInt(),
      feedback: json['feedback']?.toString(),
      menuName: json['menuName']?.toString(),
      menuClass: json['menuClass']?.toString(),
      menuDisplay: json['menuDisplay']?.toString(),
      menuConfidence: (json['menuConfidence'] as num?)?.toDouble(),
      scanMode: json['scanMode']?.toString(),
      imageMd5: json['imageMd5']?.toString(),
      report: json['report'],
    );
  }

  String get formattedTime {
    return '${createdAt.hour.toString().padLeft(2, '0')}:${createdAt.minute.toString().padLeft(2, '0')} WIB';
  }

  String get verdictLabel {
    switch (verdict) {
      case 'layak':
        return 'Layak Konsumsi';
      case 'peringatan':
        return 'Uji Lanjutan';
      case 'tolak':
        return 'Karantina';
      default:
        return 'Tidak Diketahui';
    }
  }

  Color get verdictColor {
    switch (verdict) {
      case 'layak':
        return const Color(0xFF10B981);
      case 'peringatan':
        return const Color(0xFFF59E0B);
      case 'tolak':
        return const Color(0xFFEF4444);
      default:
        return const Color(0xFF64748B);
    }
  }
}

class ValidatorDashboardScanSummary {
  const ValidatorDashboardScanSummary({
    required this.totalScans,
    required this.rejectedScans,
    required this.warningScans,
    required this.verifiedScans,
    required this.averageConfidence,
    this.averageHoldingTemp,
    required this.recentScans,
  });

  final int totalScans;
  final int rejectedScans;
  final int warningScans;
  final int verifiedScans;
  final int averageConfidence;
  final double? averageHoldingTemp;
  final List<ScanLog> recentScans;

  factory ValidatorDashboardScanSummary.fromJson(Map<String, dynamic> json) {
    return ValidatorDashboardScanSummary(
      totalScans: (json['totalScans'] as num?)?.toInt() ?? 0,
      rejectedScans: (json['rejectedScans'] as num?)?.toInt() ?? 0,
      warningScans: (json['warningScans'] as num?)?.toInt() ?? 0,
      verifiedScans: (json['verifiedScans'] as num?)?.toInt() ?? 0,
      averageConfidence: (json['averageConfidence'] as num?)?.toInt() ?? 0,
      averageHoldingTemp: (json['averageHoldingTemp'] as num?)?.toDouble(),
      recentScans: (json['recentScans'] as List?)
              ?.map((e) => ScanLog.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList() ??
          const [],
    );
  }
}

class ValidatorDashboardBundle {
  const ValidatorDashboardBundle({
    required this.school,
    required this.gateWindow,
    required this.fleet,
    required this.haccp,
    required this.quota,
    required this.menu,
    required this.scanSummary,
    this.availableSchools = const [],
    required this.lastUpdated,
  });

  final ValidatorSchoolInfo school;
  final String gateWindow;
  final ValidatorDashboardFleet fleet;
  final ValidatorDashboardHaccp haccp;
  final ValidatorDashboardQuota quota;
  final ValidatorDashboardMenu menu;
  final ValidatorDashboardScanSummary scanSummary;
  final List<dynamic> availableSchools;
  final DateTime lastUpdated;

  factory ValidatorDashboardBundle.fromJson(Map<String, dynamic> json) {
    return ValidatorDashboardBundle(
      school: ValidatorSchoolInfo.fromJson(Map<String, dynamic>.from(json['school'] as Map? ?? {})),
      gateWindow: json['gateWindow']?.toString() ?? '',
      fleet: ValidatorDashboardFleet.fromJson(Map<String, dynamic>.from(json['fleet'] as Map? ?? {})),
      haccp: ValidatorDashboardHaccp.fromJson(Map<String, dynamic>.from(json['haccp'] as Map? ?? {})),
      quota: ValidatorDashboardQuota.fromJson(Map<String, dynamic>.from(json['quota'] as Map? ?? {})),
      menu: ValidatorDashboardMenu.fromJson(Map<String, dynamic>.from(json['menu'] as Map? ?? {})),
      scanSummary: ValidatorDashboardScanSummary.fromJson(Map<String, dynamic>.from(json['scanSummary'] as Map? ?? {})),
      availableSchools: (json['availableSchools'] as List?)?.map((e) => e).toList() ?? const [],
      lastUpdated: DateTime.tryParse(json['lastUpdated']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}
