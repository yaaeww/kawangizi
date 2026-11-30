import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import 'package:kawangizi_mobile/core/network/api_client.dart';
import 'package:kawangizi_mobile/core/theme/app_colors.dart';
import 'package:kawangizi_mobile/features/auth/presentation/auth_controller.dart';
import 'package:kawangizi_mobile/shared/widgets/feature_header.dart';
import '../data/history_repository.dart';
import '../domain/history_models.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  ValidatorHistoryBundle? _bundle;
  bool _loading = true;
  bool _refreshing = false;
  String? _error;

  String _filter = 'today'; // today | yesterday | 7d | month
  String _query = '';
  String _activeTabMode = 'log_pindaian'; // log_pindaian | presensi
  String? _savingSurplusClass;
  final Map<String, String> _surplusSelections = {};
  final TextEditingController _searchController = TextEditingController();

  static const _filters = [
    ('today', 'Hari Ini'),
    ('yesterday', 'Kemarin'),
    ('7d', '7 Hari Lalu'),
    ('month', 'Bulan Ini'),
  ];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadHistory({bool silent = false}) async {
    if (!silent) {
      setState(() => _loading = true);
    } else {
      setState(() => _refreshing = true);
    }
    setState(() => _error = null);

    try {
      final api = context.read<ApiClient>();
      final auth = context.read<AuthController>();
      final repo = HistoryRepository(api: api);
      final bundle = await repo.fetchHistoryBundle(
        npsn: auth.user?.npsn,
        limit: 100,
      );
      if (!mounted) return;
      setState(() {
        _bundle = bundle;
        _surplusSelections
          ..clear()
          ..addAll(bundle.surplusSelections);
        for (final c in bundle.classRecap) {
          if (c.surplusOption != null && c.surplusOption!.isNotEmpty) {
            _surplusSelections[c.className] = c.surplusOption!;
          }
        }
        _loading = false;
        _refreshing = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = apiErrorMessage(e);
        _loading = false;
        _refreshing = false;
      });
    }
  }

  Future<void> _handleSetSurplus(
    ClassAttendanceRecord record,
    String optionId,
  ) async {
    if (optionId.isEmpty) return;
    setState(() => _savingSurplusClass = record.className);
    try {
      final api = context.read<ApiClient>();
      final auth = context.read<AuthController>();
      final repo = HistoryRepository(api: api);
      final npsn = _bundle?.schoolNpsn.isNotEmpty == true
          ? _bundle!.schoolNpsn
          : (auth.user?.npsn ?? '');
      final msg = await repo.allocateSurplus(
        npsn: npsn,
        className: record.className,
        option: optionId,
        leftoverPortions: record.leftover,
      );
      if (!mounted) return;
      setState(() {
        _surplusSelections[record.className] = optionId;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: const Color(0xFF185338),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan alokasi: ${apiErrorMessage(e)}'),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    } finally {
      if (mounted) setState(() => _savingSurplusClass = null);
    }
  }

  List<HistoryScanLog> get _filteredScans {
    final scans = _bundle?.scans ?? const <HistoryScanLog>[];
    final q = _query.trim().toLowerCase();
    final now = DateTime.now();
    final startToday = DateTime(now.year, now.month, now.day);
    final startYesterday = startToday.subtract(const Duration(days: 1));
    final startWeek = startToday.subtract(const Duration(days: 6));

    return scans.where((row) {
      final day = DateTime(
        row.createdAt.year,
        row.createdAt.month,
        row.createdAt.day,
      );
      final matchesFilter = switch (_filter) {
        'today' => !day.isBefore(startToday),
        'yesterday' => !day.isBefore(startYesterday) && day.isBefore(startToday),
        '7d' => !day.isBefore(startWeek),
        _ => row.createdAt.month == now.month && row.createdAt.year == now.year,
      };

      if (!matchesFilter) return false;
      if (q.isEmpty) return true;

      return [
        row.boxId,
        row.batchId,
        row.qrToken,
        row.menuName,
        row.classTarget,
        row.verdict,
        row.reason ?? '',
      ].any((v) => v.toLowerCase().contains(q));
    }).toList();
  }

  void _showReportPreview() {
    final totals = _bundle?.totals;
    final schoolName = _bundle?.schoolName ??
        context.read<AuthController>().user?.schoolName ??
        'Sekolah MBG';
    final sppg = _bundle?.sppgName ?? 'Dapur Sentral SPPG';
    final batch = _bundle?.activeBatch ?? '-';
    final dateStr = _bundle?.date.isNotEmpty == true
        ? _bundle!.date
        : DateFormat('yyyy-MM-dd').format(DateTime.now());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Berita Acara Rekonsiliasi MBG',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Sekolah: $schoolName\n'
          'SPPG: $sppg\n'
          'Batch: $batch\n'
          'Tanggal: $dateStr\n\n'
          '• Total Boks Dipindai: ${totals?.totalScans ?? 0}\n'
          '• Siswa Hadir: ${totals?.present ?? 0} / ${totals?.quota ?? 0} (${(totals?.attendancePct ?? 0).toStringAsFixed(1)}%)\n'
          '• Porsi Diserahkan: ${totals?.handed ?? 0} porsi\n'
          '• Porsi Sisa Terdata: ${totals?.leftover ?? 0} porsi\n'
          '• Kelas Dialokasikan: ${_surplusSelections.length} kelas',
          style: const TextStyle(height: 1.45, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final schoolName = _bundle?.schoolName.isNotEmpty == true
        ? _bundle!.schoolName
        : (auth.user?.schoolName ?? 'Sekolah MBG');
    final sppgName = _bundle?.sppgName ?? 'Dapur Sentral SPPG';
    final dateLabel = _bundle?.date.isNotEmpty == true
        ? _bundle!.date
        : DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(DateTime.now());
    final totals = _bundle?.totals;
    final classes = _bundle?.classRecap ?? const <ClassAttendanceRecord>[];
    final filteredScans = _filteredScans;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            FeatureHeader(
              title: 'Riwayat & Presensi',
              onOpenProfile: () => context.go('/validator/profile'),
            ),
            Expanded(
              child: _loading && _bundle == null
                  ? const Center(
                      child: CircularProgressIndicator(color: AppColors.primary),
                    )
                  : RefreshIndicator(
                      onRefresh: () => _loadHistory(silent: true),
                      color: AppColors.primary,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: const EdgeInsets.only(bottom: 110),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_error != null) _buildErrorBanner(),
                            _buildSchoolSubHeader(
                              schoolName: schoolName,
                              sppgName: sppgName,
                              dateLabel: dateLabel,
                            ),
                            _buildSummaryGrid(totals),
                            _buildFilterToolbar(),
                            _buildSubTabSwitcher(
                              scansCount: filteredScans.length,
                              classesCount: classes.length,
                            ),
                            if (_activeTabMode == 'log_pindaian')
                              _buildScanLogsSection(filteredScans)
                            else
                              _buildClassAttendanceSection(classes, totals),
                          ],
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.amber.shade200),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.alertTriangle, size: 18, color: Colors.amber.shade800),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Gagal memuat data riwayat: $_error',
              style: TextStyle(fontSize: 12, color: Colors.amber.shade900, fontWeight: FontWeight.w600),
            ),
          ),
          TextButton(
            onPressed: _loadHistory,
            child: const Text('Coba Lagi', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _buildSchoolSubHeader({
    required String schoolName,
    required String sppgName,
    required String dateLabel,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.shieldCheck, size: 15, color: Color(0xFF10B981)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '$schoolName · $sppgName',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.text),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                onPressed: _refreshing ? null : () => _loadHistory(silent: true),
                tooltip: 'Segarkan Data',
                icon: _refreshing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF185338)),
                      )
                    : const Icon(LucideIcons.refreshCw, size: 16, color: Color(0xFF185338)),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFF185338)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                ),
                onPressed: _showReportPreview,
                icon: const Icon(LucideIcons.fileText, size: 14, color: Color(0xFF185338)),
                label: const Text(
                  'BAST',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF185338)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(LucideIcons.calendar, size: 13, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Text(
                dateLabel,
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryGrid(HistorySummaryTotals? totals) {
    final totalScans = totals?.totalScans ?? 0;
    final present = totals?.present ?? 0;
    final quota = totals?.quota ?? 0;
    final attendancePct = (totals?.attendancePct ?? 0).toStringAsFixed(1);
    final handed = totals?.handed ?? 0;
    final leftover = totals?.leftover ?? 0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _SummaryStatCard(
                  title: 'Hasil Pindai Hari Ini',
                  value: '$totalScans',
                  badge: 'Boks nampan terverifikasi AI',
                  dark: true,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SummaryStatCard(
                  title: 'Presensi Siswa Hadir',
                  value: '$present / $quota',
                  badge: '$attendancePct% Hadir di Kelas',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _SummaryStatCard(
                  title: 'Porsi Diserahkan',
                  value: '$handed',
                  badge: 'Sesuai BAST Digital',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SummaryStatCard(
                  title: 'Porsi Sisa Terdata',
                  value: '$leftover',
                  badge: leftover > 0 ? 'Perlu Alokasi Nutrisi' : 'Distribusi Bersih',
                  warning: leftover > 0,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterToolbar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _filters.map((item) {
                final active = _filter == item.$1;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    onTap: () => setState(() => _filter = item.$1),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: active ? const Color(0xFF185338) : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        item.$2,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: active ? Colors.white : const Color(0xFF475569),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'Cari ID boks, batch, atau menu...',
              hintStyle: const TextStyle(fontSize: 12.5, color: Color(0xFF94A3B8)),
              prefixIcon: const Icon(LucideIcons.search, size: 16, color: Color(0xFF94A3B8)),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(LucideIcons.x, size: 16),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubTabSwitcher({
    required int scansCount,
    required int classesCount,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SubTabPill(
              icon: LucideIcons.scan,
              label: 'Log Boks ($scansCount)',
              active: _activeTabMode == 'log_pindaian',
              onTap: () => setState(() => _activeTabMode = 'log_pindaian'),
            ),
          ),
          Expanded(
            child: _SubTabPill(
              icon: LucideIcons.users,
              label: 'Presensi Kelas ($classesCount)',
              active: _activeTabMode == 'presensi',
              onTap: () => setState(() => _activeTabMode = 'presensi'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScanLogsSection(List<HistoryScanLog> logs) {
    if (logs.isEmpty) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            const Icon(LucideIcons.history, size: 34, color: Color(0xFFCBD5E1)),
            const SizedBox(height: 10),
            Text(
              (_bundle?.scans.isEmpty ?? true)
                  ? 'Belum ada catatan log pemindaian di database'
                  : 'Tidak ada catatan scan yang cocok dengan filter',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.text),
            ),
            const SizedBox(height: 4),
            const Text(
              'Lakukan pemindaian boks di menu Skrining atau ubah filter tanggal di atas.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: logs.map((log) => _ScanLogCard(log: log)).toList(),
      ),
    );
  }

  Widget _buildClassAttendanceSection(
    List<ClassAttendanceRecord> classes,
    HistorySummaryTotals? totals,
  ) {
    if (classes.isEmpty) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: const Column(
          children: [
            Icon(LucideIcons.users, size: 34, color: Color(0xFFCBD5E1)),
            SizedBox(height: 10),
            Text(
              'Belum ada data rekonsiliasi presensi kelas',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.text),
            ),
            SizedBox(height: 4),
            Text(
              'Data presensi harian per kelas dan serah terima makan akan muncul setelah data diinput.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }

    final totalQuota = totals?.quota ?? classes.fold<int>(0, (s, c) => s + c.quota);
    final totalPresent = totals?.present ?? classes.fold<int>(0, (s, c) => s + c.present);
    final totalHanded = totals?.handed ?? classes.fold<int>(0, (s, c) => s + c.handed);
    final totalLeftover = totals?.leftover ?? classes.fold<int>(0, (s, c) => s + c.leftover);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          ...classes.map((c) {
            final selectedOption = _surplusSelections[c.className] ?? c.surplusOption ?? '';
            final isSaving = _savingSurplusClass == c.className;
            return _ClassAttendanceCard(
              record: c,
              selectedOption: selectedOption,
              isSaving: isSaving,
              onSelectSurplus: (opt) => _handleSetSurplus(c, opt),
            );
          }),
          Container(
            margin: const EdgeInsets.only(top: 4),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total Keseluruhan',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.text),
                ),
                Text(
                  'Kuota $totalQuota · Hadir $totalPresent · Serah $totalHanded · Sisa $totalLeftover',
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF185338)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryStatCard extends StatelessWidget {
  const _SummaryStatCard({
    required this.title,
    required this.value,
    required this.badge,
    this.dark = false,
    this.warning = false,
  });

  final String title;
  final String value;
  final String badge;
  final bool dark;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF185338) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: dark ? const Color(0xFF185338) : AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: dark ? Colors.white.withValues(alpha: 0.85) : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: dark ? Colors.white : AppColors.text,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: dark
                  ? Colors.white.withValues(alpha: 0.14)
                  : (warning ? const Color(0xFFFEF3C7) : const Color(0xFFECFDF5)),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              badge,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: dark
                    ? Colors.white
                    : (warning ? const Color(0xFF92400E) : const Color(0xFF047857)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SubTabPill extends StatelessWidget {
  const _SubTabPill({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          boxShadow: active
              ? [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 2))]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: active ? const Color(0xFF185338) : AppColors.textSecondary),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? AppColors.text : AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScanLogCard extends StatelessWidget {
  const _ScanLogCard({required this.log});

  final HistoryScanLog log;

  @override
  Widget build(BuildContext context) {
    final isReject = log.verdict == 'tolak';
    final isWarn = log.verdict == 'peringatan';
    final statusColor = isReject
        ? const Color(0xFFDC2626)
        : (isWarn ? const Color(0xFFD97706) : const Color(0xFF185338));
    final statusBg = isReject
        ? const Color(0xFFFEE2E2)
        : (isWarn ? const Color(0xFFFEF3C7) : const Color(0xFFECFDF5));
    final statusLabel = isReject
        ? 'Ditahan untuk pemeriksaan'
        : (isWarn ? 'Perlu verifikasi petugas' : 'Lolos Verifikasi SOP');
    final statusIcon = isReject
        ? LucideIcons.xCircle
        : (isWarn ? LucideIcons.alertTriangle : LucideIcons.checkCircle2);

    final timeStr = '${DateFormat('HH:mm').format(log.createdAt)} WIB';
    final temp = log.effectiveTemp;
    final score = log.effectiveScorePct;
    final dish = log.menuName.isNotEmpty
        ? log.menuName
        : (log.classTarget.isNotEmpty ? log.classTarget : 'Nasi & Lauk Nutrisi');

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                log.boxId,
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.text),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(10)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, size: 12, color: statusColor),
                    const SizedBox(width: 4),
                    Text(
                      statusLabel,
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: statusColor),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                timeStr,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            dish,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF334155)),
          ),
          if (log.reason != null && log.reason!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              log.reason!,
              style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              if (log.qrToken.isNotEmpty || log.batchId.isNotEmpty)
                Expanded(
                  child: Text(
                    log.qrToken.isNotEmpty ? log.qrToken : log.batchId,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                  ),
                )
              else
                const Spacer(),
              Text(
                temp != null ? 'Suhu ${temp.toStringAsFixed(1)}°C' : 'Suhu —',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: (temp != null && temp < 60) ? const Color(0xFFDC2626) : const Color(0xFF185338),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Skor ${score ?? 96}%',
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF475569)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ClassAttendanceCard extends StatelessWidget {
  const _ClassAttendanceCard({
    required this.record,
    required this.selectedOption,
    required this.isSaving,
    required this.onSelectSurplus,
  });

  final ClassAttendanceRecord record;
  final String selectedOption;
  final bool isSaving;
  final ValueChanged<String> onSelectSurplus;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                record.className,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.text),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: record.leftover > 0 ? const Color(0xFFFEF3C7) : const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  record.leftover > 0 ? 'Sisa ${record.leftover} porsi' : 'Nol Porsi Sisa',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: record.leftover > 0 ? const Color(0xFF92400E) : const Color(0xFF185338),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _MiniStat(label: 'Kuota', value: '${record.quota}'),
              _MiniStat(label: 'Hadir', value: '${record.present}'),
              _MiniStat(label: 'Sakit/Izin', value: '${record.sick}/${record.permit}'),
              _MiniStat(label: 'Diserahkan', value: '${record.handed}', highlight: true),
            ],
          ),
          if (record.leftover > 0) ...[
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: kSurplusOptions.any((o) => o.id == selectedOption) ? selectedOption : null,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Alokasi Porsi Sisa',
                labelStyle: const TextStyle(fontSize: 12),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                suffixIcon: isSaving
                    ? const Padding(
                        padding: EdgeInsets.all(10),
                        child: SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
                      )
                    : null,
              ),
              hint: const Text('Pilih alokasi resmi...', style: TextStyle(fontSize: 12)),
              items: kSurplusOptions
                  .map(
                    (o) => DropdownMenuItem(
                      value: o.id,
                      child: Text(o.label, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                    ),
                  )
                  .toList(),
              onChanged: isSaving
                  ? null
                  : (val) {
                      if (val != null) onSelectSurplus(val);
                    },
            ),
          ],
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value, this.highlight = false});

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: highlight ? const Color(0xFF185338) : AppColors.text,
          ),
        ),
      ],
    );
  }
}
