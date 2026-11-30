import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import 'package:kawangizi_mobile/core/network/api_client.dart';
import 'package:kawangizi_mobile/core/theme/app_colors.dart';
import 'package:kawangizi_mobile/features/auth/presentation/auth_controller.dart';
import 'package:kawangizi_mobile/shared/widgets/feature_header.dart' show ProfileAvatarButton;
import '../data/dashboard_repository.dart';
import '../domain/models.dart';
import '../utils/haccp.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  ValidatorDashboardBundle? _bundle;
  bool _loading = true;
  bool _refreshing = false;
  String? _loadError;
  Timer? _pollTimer;
  bool _showContactModal = false;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
    _startPolling();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  void _startPolling() {
    _pollTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted && !_refreshing) {
        _loadDashboard(silent: true);
      }
    });
  }

  Future<void> _loadDashboard({bool silent = false}) async {
    if (!silent) {
      setState(() => _loading = true);
    } else {
      setState(() => _refreshing = true);
    }
    setState(() => _loadError = null);

    try {
      final api = context.read<ApiClient>();
      final repo = DashboardRepository(api: api);
      final auth = context.read<AuthController>();
      final npsn = auth.user?.npsn;

      final bundle = await repo.fetchValidatorDashboardBundle(npsn: npsn);
      if (mounted) {
        setState(() {
          _bundle = bundle;
          _loading = false;
          _refreshing = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadError = e.toString();
          _loading = false;
          _refreshing = false;
        });
      }
    }
  }

  void _copyEmergencyContacts() {
    setState(() => _showContactModal = false);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final authUser = auth.user;
    final userName = authUser?.fullName ?? 'Ibu Siti Aminah, S.Pd.';
    final schoolName = _bundle?.school.name ?? authUser?.schoolName ?? 'SDN Menteng 01 Pagi';

    final quota = _bundle?.quota;
    final fleet = _bundle?.fleet;
    final haccp = _bundle?.haccp;
    final menu = _bundle?.menu;
    final scanSummary = _bundle?.scanSummary;
    final school = _bundle?.school;

    final targetPortions = quota?.targetPortions ?? 650;
    final validatedPortions = quota?.validatedPortions ?? 0;
    final rejectedPortions = quota?.rejectedPortions ?? 0;
    final masterTotesReceived = quota?.masterTotesReceived ?? 0;
    final masterTotesTotal = quota?.masterTotesTotal ?? 13;
    final validatedPct = targetPortions > 0 ? ((validatedPortions / targetPortions) * 100).round() : 0;
    final holdingTemp = scanSummary?.averageHoldingTemp ?? 63.8;

    final haccpView = haccp != null
        ? HaccpView(
            minutes: haccp.minutesLeft,
            label: haccp.statusLabel,
            color: haccp.isSafe ? Colors.green : (haccp.minutesLeft > 30 ? Colors.orange : Colors.red),
            guidance: haccp.warningMessage ?? 'Hitung mundur 4 jam sejak makanan selesai dimasak',
            ratio: haccp.totalSeconds > 0 ? (1 - haccp.secondsLeft / haccp.totalSeconds).clamp(0.0, 1.0) : 0.0,
            state: haccp.isSafe ? HaccpState.safe : (haccp.minutesLeft > 0 ? HaccpState.warning : HaccpState.critical),
          )
        : getHaccpView(164);
    final scanLocked = haccpView.state == HaccpState.critical;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top App Bar
            _DashboardHeader(
              userName: userName,
              schoolName: schoolName,
              onOpenProfile: () => context.go('/validator/profile'),
              onRefresh: _loadDashboard,
              refreshing: _refreshing,
            ),

            // Scrollable Body
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : RefreshIndicator(
                      onRefresh: _loadDashboard,
                      color: AppColors.primary,
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.only(bottom: 100),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Error/Warning Banner
                            if (_loadError != null) _buildErrorBanner(),

                            // Section 1: 4 Metric Cards
                            _buildMetricCards(
                              targetPortions: targetPortions,
                              validatedPortions: validatedPortions,
                              validatedPct: validatedPct,
                              masterTotesReceived: masterTotesReceived,
                              masterTotesTotal: masterTotesTotal,
                              holdingTemp: holdingTemp,
                              rejectedPortions: rejectedPortions,
                            ),

                            const SizedBox(height: 20),

                            // Section 2: HACCP & Fleet Status Row
                            _buildHaccpFleetRow(
                              haccpView: haccpView,
                              fleet: fleet,
                              menu: menu,
                              school: school,
                              validatedPortions: validatedPortions,
                              targetPortions: targetPortions,
                            ),

                            const SizedBox(height: 20),

                            // Section 3: Menu & Nutrition
                            if (menu != null) _buildMenuSection(menu: menu, quota: quota),

                            const SizedBox(height: 20),

                            // Section 4: Recent Scans Log
                            _buildRecentScansSection(scanSummary: scanSummary, menu: menu),

                            const SizedBox(height: 20),

                            // Section 5: Team & Emergency Contacts
                            _buildTeamSection(
                              userName: userName,
                              fleet: fleet,
                              school: school,
                              onContactTap: () => setState(() => _showContactModal = true),
                            ),

                            const SizedBox(height: 20),

                            // Action Button
                            _buildActionButton(
                              scanLocked: scanLocked,
                              haccpView: haccpView,
                            ),

                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
      // Emergency Contacts Modal
      endDrawer: _showContactModal
          ? _EmergencyContactsDrawer(
              onClose: () => setState(() => _showContactModal = false),
              onCopy: _copyEmergencyContacts,
            )
          : null,
    );
  }

  Widget _buildErrorBanner() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.amber[50],
        border: Border.all(color: Colors.amber[200]!),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.alertTriangle, color: Colors.amber[700], size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Sinkronisasi data gagal: $_loadError. Menampilkan data terakhir.',
              style: TextStyle(fontSize: 12, color: Colors.amber[900], fontWeight: FontWeight.w500),
            ),
          ),
          TextButton(
            onPressed: _loadDashboard,
            child: Text('Muat Ulang', style: TextStyle(color: Colors.amber[900], fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCards({
    required int targetPortions,
    required int validatedPortions,
    required int validatedPct,
    required int masterTotesReceived,
    required int masterTotesTotal,
    required double holdingTemp,
    required int rejectedPortions,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  title: 'Target Kuota Siswa',
                  value: targetPortions.toString(),
                  subtitle: 'Porsi Siswa Terdaftar Hari Ini',
                  badge: 'BGN',
                  badgeColor: AppColors.primary,
                  icon: LucideIcons.target,
                  iconBgColor: AppColors.primary.withValues(alpha: 0.15),
                  iconColor: AppColors.primary,
                  onTap: () => context.go('/validator/history'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricCard(
                  title: 'Porsi Lolos Uji',
                  value: validatedPortions.toString(),
                  subtitle: 'Lolos Uji Suhu & Organoleptik',
                  badge: '$validatedPct%',
                  badgeColor: Colors.green,
                  icon: LucideIcons.checkCircle2,
                  iconBgColor: Colors.green.withValues(alpha: 0.15),
                  iconColor: Colors.green,
                  onTap: () => context.go('/validator/handover'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  title: 'Master Tote Termal',
                  value: '$masterTotesReceived / $masterTotesTotal',
                  subtitle: 'Suhu Rata-rata Kontainer',
                  badge: '${holdingTemp.toStringAsFixed(1)}°C',
                  badgeColor: Colors.blue,
                  icon: LucideIcons.box,
                  iconBgColor: Colors.blue.withValues(alpha: 0.15),
                  iconColor: Colors.blue,
                  onTap: () => context.go('/validator/scan'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricCard(
                  title: 'Porsi Karantina / Rusak',
                  value: rejectedPortions.toString(),
                  subtitle: rejectedPortions == 0 ? 'Nihil Cacat Mutu Pangan' : '$rejectedPortions Porsi Perlu Karantina',
                  badge: rejectedPortions == 0 ? 'Aman' : 'Perhatian',
                  badgeColor: rejectedPortions == 0 ? Colors.green : Colors.red,
                  icon: LucideIcons.alertTriangle,
                  iconBgColor: (rejectedPortions == 0 ? Colors.green : Colors.red).withValues(alpha: 0.15),
                  iconColor: rejectedPortions == 0 ? Colors.green : Colors.red,
                  onTap: () => context.go('/validator/incidents'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHaccpFleetRow({
    required HaccpView haccpView,
    required ValidatorDashboardFleet? fleet,
    required ValidatorDashboardMenu? menu,
    required ValidatorSchoolInfo? school,
    required int validatedPortions,
    required int targetPortions,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          // HACCP Circular Gauge
          Expanded(
            flex: 2,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  SizedBox(
                    width: 100,
                    height: 100,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CustomPaint(
                          size: const Size(100, 100),
                          painter: _CircularGaugePainter(
                            ratio: haccpView.ratio,
                            color: haccpView.color,
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${haccpView.minutes}',
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color: AppColors.text,
                                letterSpacing: -1,
                              ),
                            ),
                            const Text('menit', style: TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(width: 8, height: 8, decoration: BoxDecoration(color: haccpView.color, shape: BoxShape.circle)),
                      const SizedBox(width: 6),
                      Text(
                        haccpView.label,
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: haccpView.color),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Batas aman konsumsi',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.text),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    haccpView.guidance,
                    style: const TextStyle(fontSize: 11, color: Color(0xFF475569), height: 1.3),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Fleet & Menu Info
          Expanded(
            flex: 3,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Fleet Status
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _getFleetStatusColor(fleet?.status).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _getFleetStatusIcon(fleet?.status),
                              size: 12,
                              color: _getFleetStatusColor(fleet?.status),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              fleet?.statusLabel ?? 'Menuju Sekolah',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: _getFleetStatusColor(fleet?.status),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'ETA ${fleet?.eta ?? '07:10 WIB'}',
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.text),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    menu?.name ?? 'Nasi Ayam Panggang Madu & Capcay',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.text),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${fleet?.unit ?? 'Armada B-9281-KBA'} · ${fleet?.driver ?? 'Bpk. Mulyono'}',
                    style: const TextStyle(fontSize: 11, color: Color(0xFF475569), fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 12),
                  // Progress
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '$validatedPortions dari $targetPortions porsi',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.text),
                      ),
                      Text(
                        'tervalidasi',
                        style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  LayoutBuilder(
                    builder: (context, constraints) => Container(
                      height: 6,
                      width: constraints.maxWidth,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(3),
                      ),
                      alignment: Alignment.centerLeft,
                      child: Container(
                        height: 6,
                        width: constraints.maxWidth * (validatedPortions / (targetPortions > 0 ? targetPortions : 1)).clamp(0.0, 1.0),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuSection({
    required ValidatorDashboardMenu menu,
    required ValidatorDashboardQuota? quota,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Rincian Menu ${menu.dayTitle}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text),
                ),
                InkWell(
                  onTap: () => context.go('/validator/scan'),
                  child: const Text(
                    'Pindai Sampel',
                    style: TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _MenuItemChip(label: 'Nasi', value: menu.staple, color: Colors.amber),
                _MenuItemChip(label: 'Protein', value: menu.proteinMain, color: Colors.red),
                _MenuItemChip(label: 'Sayur', value: menu.sideVeggie, color: Colors.green),
                _MenuItemChip(label: 'Buah', value: menu.fruit, color: Colors.orange),
                _MenuItemChip(label: 'Susu', value: menu.dairyDrink, color: Colors.blue),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _NutrientChip(label: 'Kalori', value: '${menu.calories} kkal', color: Colors.amber),
                const SizedBox(width: 8),
                _NutrientChip(label: 'Protein', value: '${menu.protein.toStringAsFixed(0)} g', color: Colors.red),
                const SizedBox(width: 8),
                _NutrientChip(label: 'Karbo', value: '${menu.carbohydrate.toStringAsFixed(0)} g', color: Colors.orange),
                const SizedBox(width: 8),
                _NutrientChip(label: 'Lemak', value: '${menu.fat.toStringAsFixed(0)} g', color: Colors.blue),
              ],
            ),
            if (menu.allergens.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: menu.allergens
                    .map((a) => Chip(
                          label: Text(a, style: const TextStyle(fontSize: 9, color: Colors.red)),
                          backgroundColor: Colors.red.withValues(alpha: 0.1),
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
                        ))
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRecentScansSection({
    required ValidatorDashboardScanSummary? scanSummary,
    required ValidatorDashboardMenu? menu,
  }) {
    final recentScans = scanSummary?.recentScans ?? [];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Log Verifikasi Sensorik & AI Terbaru',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text),
              ),
              TextButton.icon(
                onPressed: () => context.go('/validator/history'),
                icon: const Icon(LucideIcons.arrowRight, size: 14),
                label: const Text('Selengkapnya', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: recentScans.isEmpty
                ? _buildEmptyScans()
                : Column(
                    children: recentScans.take(5).map((scan) => _ScanLogTile(scan: scan, menuName: menu?.name)).toList(),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyScans() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Icon(LucideIcons.scanLine, size: 48, color: AppColors.textSecondary.withValues(alpha: 0.5)),
          const SizedBox(height: 12),
          Text(
            'Belum ada pemindaian hari ini',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 4),
          Text(
            'Mulai pindai nampan untuk melihat log verifikasi di sini',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => context.go('/validator/scan'),
            icon: const Icon(LucideIcons.scanLine, size: 16),
            label: const Text('Mulai Pindai', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTeamSection({
    required String userName,
    required ValidatorDashboardFleet? fleet,
    required ValidatorSchoolInfo? school,
    required VoidCallback onContactTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Tim Pelaksana Posko',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text),
              ),
              TextButton.icon(
                onPressed: onContactTap,
                icon: const Icon(LucideIcons.plus, size: 14),
                label: const Text('Kontak Siaga', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                _TeamMemberTile(
                  name: userName,
                  role: 'Guru Piket · Validator Mutu Nampan',
                  avatarBgColor: Colors.green,
                  avatarText: userName.split(' ').map((e) => e[0]).take(2).join(),
                  status: 'Siaga',
                  statusColor: Colors.green,
                ),
                _TeamMemberTile(
                  name: fleet?.driver ?? 'Bpk. Mulyono',
                  role: 'Kurir Logistik · ${fleet?.licensePlate ?? 'Armada B-9281-KBA'}',
                  avatarBgColor: Colors.amber,
                  avatarText: (fleet?.driver ?? 'HS').split(' ').map((e) => e[0]).take(2).join(),
                  status: fleet?.status == 'arrived' ? 'Telah Tiba' : 'Dalam Rute',
                  statusColor: fleet?.status == 'arrived' ? Colors.green : Colors.amber,
                ),
                _TeamMemberTile(
                  name: 'dr. Ratna Wulandari',
                  role: 'Puskesmas ${school?.district ?? 'Kecamatan'} · Pengawasan Alergen',
                  avatarBgColor: Colors.blue,
                  avatarText: 'PW',
                  status: 'Siaga',
                  statusColor: Colors.blue,
                ),
                _TeamMemberTile(
                  name: 'Kepala Sekolah ${school?.name ?? 'SDN Menteng 01 Pagi'}',
                  role: 'Penanggung Jawab · Otorisator BAST',
                  avatarBgColor: Colors.purple,
                  avatarText: 'KS',
                  status: 'Otorisator',
                  statusColor: Colors.purple,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onContactTap,
              icon: const Icon(LucideIcons.phone, size: 18),
              label: const Text('Salin Kontak Darurat Satgas MBG', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.text,
                side: BorderSide(color: AppColors.border),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required bool scanLocked,
    required HaccpView haccpView,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: ElevatedButton.icon(
          onPressed: scanLocked
              ? null
              : () => context.go('/validator/scan'),
          icon: const Icon(LucideIcons.scanLine, size: 20),
          label: Text(
            scanLocked
                ? 'Jam aman konsumsi habis. Scan boks dikunci.'
                : 'Mulai Validasi Porsi Kelas',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            disabledBackgroundColor: AppColors.border,
            disabledForegroundColor: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Color _getFleetStatusColor(String? status) {
    switch (status) {
      case 'arrived':
        return Colors.green;
      case 'delayed':
        return Colors.red;
      case 'rescheduled':
        return Colors.purple;
      default:
        return Colors.blue;
    }
  }

  IconData _getFleetStatusIcon(String? status) {
    switch (status) {
      case 'arrived':
        return LucideIcons.checkCircle2;
      case 'delayed':
        return LucideIcons.alertTriangle;
      case 'rescheduled':
        return LucideIcons.rotateCcw;
      default:
        return LucideIcons.truck;
    }
  }
}

// ===================== Reusable Components =====================

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({
    required this.userName,
    required this.schoolName,
    required this.onOpenProfile,
    required this.onRefresh,
    required this.refreshing,
  });

  final String userName;
  final String schoolName;
  final VoidCallback onOpenProfile;
  final VoidCallback onRefresh;
  final bool refreshing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
      ),
      child: Row(
        children: [
          // Left: Logo + Title
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.asset(
                  'assets/images/kawangizi-logo.webp',
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'KawanGizi',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.text, letterSpacing: -0.5),
              ),
            ],
          ),
          const Spacer(),
          // Center: School info (compact)
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                schoolName,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.text),
              ),
              Text(
                'Dashboard Validator',
                style: const TextStyle(fontSize: 9, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
              ),
            ],
          ),
          const Spacer(),
          // Right: Refresh + Profile
          Row(
            children: [
              IconButton(
                onPressed: refreshing ? null : onRefresh,
                icon: refreshing
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary))
                    : const Icon(LucideIcons.refreshCw, size: 20, color: AppColors.text),
                tooltip: 'Muat ulang data',
              ),
              const SizedBox(width: 4),
              ProfileAvatarButton(name: userName, onTap: onOpenProfile),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.badge,
    required this.badgeColor,
    required this.icon,
    required this.iconBgColor,
    required this.iconColor,
    this.onTap,
  });

  final String title;
  final String value;
  final String subtitle;
  final String badge;
  final Color badgeColor;
  final IconData icon;
  final Color iconBgColor;
  final Color iconColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: iconBgColor, borderRadius: BorderRadius.circular(12)),
                  child: Icon(icon, size: 20, color: iconColor),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    badge,
                    style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: badgeColor),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.text, letterSpacing: -0.5),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 10, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuItemChip extends StatelessWidget {
  const _MenuItemChip({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: color),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.text),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _NutrientChip extends StatelessWidget {
  const _NutrientChip({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: color),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.text),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScanLogTile extends StatelessWidget {
  const _ScanLogTile({
    required this.scan,
    this.menuName,
  });

  final ScanLog scan;
  final String? menuName;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border.withValues(alpha: 0.5))),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: scan.verdictColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(LucideIcons.scanLine, size: 18, color: scan.verdictColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      scan.boxId,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.text, fontFamily: 'monospace'),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '·',
                      style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        scan.menuName ?? menuName ?? 'Menu tidak diketahui',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    _ScanDetail(text: 'Suhu: ${scan.holdingTempC?.toStringAsFixed(1) ?? '—'}°C', color: Colors.blue),
                    const SizedBox(width: 12),
                    _ScanDetail(text: 'AI: ${scan.aiConfidence.toStringAsFixed(0)}%', color: Colors.purple),
                    const SizedBox(width: 12),
                    _ScanDetail(text: scan.formattedTime, color: AppColors.textSecondary),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: scan.verdictColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: scan.verdictColor.withValues(alpha: 0.3)),
            ),
            child: Text(
              scan.verdictLabel,
              style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: scan.verdictColor),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScanDetail extends StatelessWidget {
  const _ScanDetail({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: color),
    );
  }
}

class _TeamMemberTile extends StatelessWidget {
  const _TeamMemberTile({
    required this.name,
    required this.role,
    required this.avatarBgColor,
    required this.avatarText,
    required this.status,
    required this.statusColor,
  });

  final String name;
  final String role;
  final Color avatarBgColor;
  final String avatarText;
  final String status;
  final Color statusColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: avatarBgColor.withValues(alpha: 0.15),
            child: Text(
              avatarText,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: avatarBgColor),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.text),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 1),
                Text(
                  role,
                  style: const TextStyle(fontSize: 9, color: AppColors.textSecondary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: statusColor.withValues(alpha: 0.3)),
            ),
            child: Text(
              status,
              style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: statusColor),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmergencyContactsDrawer extends StatelessWidget {
  const _EmergencyContactsDrawer({
    required this.onClose,
    required this.onCopy,
  });

  final VoidCallback onClose;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Jalur Eskalasi Darurat', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.text)),
                  IconButton(onPressed: onClose, icon: const Icon(LucideIcons.x, size: 24)),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _ContactTile(
                    label: 'Kontak Darurat Dapur SPPG',
                    value: '0812-3456-7890',
                    note: 'Kurir dan petugas logistik dapur',
                    icon: LucideIcons.truck,
                    iconColor: Colors.blue,
                  ),
                  _ContactTile(
                    label: 'Satgas MBG Pusat',
                    value: '0811-9988-7766',
                    note: 'Koordinator Wilayah MBG',
                    icon: LucideIcons.shield,
                    iconColor: Colors.purple,
                  ),
                  _ContactTile(
                    label: 'Puskesmas Pembina',
                    value: '0812-8800-4411',
                    note: 'Tim medis & pengawas gizi',
                    icon: LucideIcons.heartPulse,
                    iconColor: Colors.red,
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    onCopy();
                    onClose();
                  },
                  icon: const Icon(LucideIcons.copy, size: 18),
                  label: const Text('Salin Semua Nomor', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContactTile extends StatelessWidget {
  const _ContactTile({
    required this.label,
    required this.value,
    required this.note,
    required this.icon,
    required this.iconColor,
  });

  final String label;
  final String value;
  final String note;
  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.text)),
                Text(note, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
              ],
            ),
          ),
          Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.text, fontFamily: 'monospace')),
        ],
      ),
    );
  }
}

class _CircularGaugePainter extends CustomPainter {
  _CircularGaugePainter({required this.ratio, required this.color});

  final double ratio;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 10.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = const Color(0xFFE7E9EC)
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, radius, trackPaint);

    final arcPaint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final sweepAngle = 2 * 3.14159 * ratio;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -3.14159 / 2,
      sweepAngle,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CircularGaugePainter oldDelegate) {
    return oldDelegate.ratio != ratio || oldDelegate.color != color;
  }
}