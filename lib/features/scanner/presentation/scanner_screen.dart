import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import 'package:kawangizi_mobile/core/network/api_config.dart';
import 'package:kawangizi_mobile/core/theme/app_colors.dart';
import 'package:kawangizi_mobile/shared/widgets/feature_header.dart';
import '../data/scan_repository.dart';
import '../domain/scan_models.dart';
import 'scanner_controller.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  late final ScannerController _controller;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _controller = ScannerController(scanRepository: context.read<ScanRepository>());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _controller,
      child: Consumer<ScannerController>(
        builder: (context, controller, _) => _ScannerView(
          controller: controller,
          picker: _picker,
          onOpenProfile: null,
        ),
      ),
    );
  }
}

class _ScannerView extends StatelessWidget {
  const _ScannerView({
    required this.controller,
    required this.picker,
    required this.onOpenProfile,
  });

  final ScannerController controller;
  final ImagePicker picker;
  final VoidCallback? onOpenProfile;

  Future<void> _startScan(BuildContext context) async {
    final selection = await showDialog<_ScanSelection>(
      context: context,
      barrierDismissible: true,
      builder: (_) => const _ScanModeDialog(),
    );
    if (selection == null || !context.mounted) return;
    controller.setScanMode(selection.mode);
    await controller.scanFromSource(picker, context, selection.source);
  }

  void _showGuide(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Panduan Pemindaian Porsi'),
        content: const Text(
          '1. Tekan "Mulai Pindai Porsi".\n'
          '2. Pilih fokus analisis: Scanning Kelayakan (keamanan & kesegaran) '
          'atau Scanning Makronutrisi (kalori, protein, karbohidrat, lemak, serat).\n'
          '3. Pilih sumber gambar: nyalakan kamera atau unggah foto nampan.\n'
          '4. Foto langsung dikirim ke model YOLOv8 dan hasilnya tampil sesuai mode.',
          style: TextStyle(height: 1.45, fontSize: 13),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scan = controller.backendScan;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                FeatureHeader(
                  title: 'Pindai Boks',
                  onOpenProfile: onOpenProfile,
                  onExit: null,
                ),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.only(top: 12, bottom: 110),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _CapturePanel(
                          controller: controller,
                          onStart: () => _startScan(context),
                          onClear: controller.clearPhoto,
                          onHelp: () => _showGuide(context),
                        ),
                        if (!controller.hasScanned) ...[
                          const SizedBox(height: 14),
                          _IngredientsCard(controller: controller),
                        ],
                        if (controller.backendError != null) ...[
                          const SizedBox(height: 14),
                          _ErrorCard(
                            error: controller.backendError!,
                            onRetry: () => _startScan(context),
                          ),
                        ],
                        if (scan != null) ...[
                          const SizedBox(height: 16),
                          _SaveDraftBanner(controller: controller),
                          const SizedBox(height: 14),
                          _ModeResultCard(scan: scan, photo: controller.capturedBytes),
                          const SizedBox(height: 12),
                          _MetaCard(scan: scan),
                        ] else if (!controller.isAnalyzing &&
                            controller.backendError == null) ...[
                          const SizedBox(height: 16),
                          const _EmptyPromptCard(),
                        ],
                        const SizedBox(height: 18),
                        _RecentScansSection(controller: controller),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (controller.isAnalyzing)
              const Positioned.fill(child: _ScanningOverlay()),
          ],
        ),
      ),
    );
  }
}

// ===================== Capture Panel =====================
class _CapturePanel extends StatelessWidget {
  const _CapturePanel({
    required this.controller,
    required this.onStart,
    required this.onClear,
    required this.onHelp,
  });

  final ScannerController controller;
  final VoidCallback onStart;
  final VoidCallback onClear;
  final VoidCallback onHelp;

  @override
  Widget build(BuildContext context) {
    final bytes = controller.capturedBytes;
    final busy = controller.isAnalyzing;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFF123624),
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: const Icon(LucideIcons.camera, size: 22, color: Color(0xFF6EE7B7)),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pemindai Visual Kelayakan & Makronutrien AI',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.text),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Arahkan kamera ke porsi hidangan untuk skrining visual kebusukan instan serta kalkulasi otomatis karbohidrat, protein, & lemak porsi anak.',
                      style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary, height: 1.4),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: onHelp,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.surfaceMuted,
                  ),
                  alignment: Alignment.center,
                  child: const Icon(LucideIcons.helpCircle, size: 17, color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _PanelBadge(icon: Icons.auto_awesome, label: 'YOLOv8 Edge AI'),
              _PanelBadge(icon: Icons.bolt, label: 'Latensi ~45ms'),
            ],
          ),
          const SizedBox(height: 14),
          if (bytes == null)
            _PrimaryButton(
              icon: LucideIcons.scan,
              label: 'Mulai Pindai Porsi',
              onTap: busy ? null : onStart,
            )
          else ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                children: [
                  Image.memory(
                    bytes,
                    width: double.infinity,
                    height: 220,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: InkWell(
                      onTap: onClear,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(LucideIcons.x, size: 13, color: Colors.white),
                            SizedBox(width: 4),
                            Text(
                              'Hapus',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _PrimaryButton(
                    icon: LucideIcons.camera,
                    label: 'Ganti Foto',
                    onTap: busy ? null : onStart,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _PrimaryButton(
                    icon: LucideIcons.scan,
                    label: 'Pindai Ulang',
                    onTap: busy ? null : onStart,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          const Text(
            'Arahkan kamera tegak lurus ke nampan hidangan agar terdeteksi akurat.',
            style: TextStyle(fontSize: 11, color: AppColors.textMuted, height: 1.35),
          ),
        ],
      ),
    );
  }
}

class _PanelBadge extends StatelessWidget {
  const _PanelBadge({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.primaryDark),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      width: double.infinity,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF185338),
          foregroundColor: Colors.white,
          elevation: 0,
          disabledBackgroundColor: const Color(0xFF94A3B8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        onPressed: onTap,
        icon: Icon(icon, size: 18, color: Colors.white),
        label: Text(
          label,
          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Colors.white),
        ),
      ),
    );
  }
}

// ===================== Ingredients Card =====================
class _IngredientsCard extends StatefulWidget {
  const _IngredientsCard({required this.controller});

  final ScannerController controller;

  @override
  State<_IngredientsCard> createState() => _IngredientsCardState();
}

class _IngredientsCardState extends State<_IngredientsCard> {
  late final TextEditingController _query;
  late final TextEditingController _grams;

  @override
  void initState() {
    super.initState();
    _query = TextEditingController(text: widget.controller.ingredientQuery);
    _grams = TextEditingController(text: widget.controller.grams);
  }

  @override
  void dispose() {
    _query.dispose();
    _grams.dispose();
    super.dispose();
  }

  void _add(String name) {
    final value = name.trim();
    if (value.isEmpty) return;
    widget.controller.setGrams(_grams.text);
    widget.controller.addIngredient(value);
    _query.clear();
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final suggestions = controller.suggestions;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(LucideIcons.salad, size: 16, color: AppColors.primaryDark),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Bahan makanan (opsional)',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.text),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Isi bahan dan gramatur bila ingin makronutrisi dihitung dari dataset gizi nasional.',
            style: TextStyle(fontSize: 11, color: AppColors.textSecondary, height: 1.35),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    controller: _query,
                    onChanged: controller.setIngredientQuery,
                    textInputAction: TextInputAction.search,
                    onSubmitted: _add,
                    decoration: const InputDecoration(
                      hintText: 'Cari bahan, mis. nasi, ayam goreng…',
                      hintStyle: TextStyle(fontSize: 12, color: AppColors.textMuted),
                      prefixIcon: Icon(LucideIcons.search, size: 17, color: AppColors.textMuted),
                      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                    style: const TextStyle(fontSize: 12.5, color: AppColors.text),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 74,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    controller: _grams,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    onChanged: controller.setGrams,
                    textAlign: TextAlign.center,
                    decoration: const InputDecoration(
                      hintText: 'gram',
                      hintStyle: TextStyle(fontSize: 12, color: AppColors.textMuted),
                      contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 12),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                    style: const TextStyle(fontSize: 12.5, color: AppColors.text),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 44,
                height: 42,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF185338),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size(44, 42),
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => _add(_query.text),
                  child: const Icon(LucideIcons.plus, size: 18, color: Colors.white),
                ),
              ),
            ],
          ),
          if (controller.isLoadingSuggestions)
            const Padding(
              padding: EdgeInsets.only(top: 8, left: 4),
              child: SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryDark),
              ),
            ),
          if (suggestions.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 6),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: suggestions
                    .map(
                      (s) => InkWell(
                        onTap: () => _add(s.name),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  s.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12, color: AppColors.text),
                                ),
                              ),
                              Text(
                                '${_fmt(s.calories)} kkal/100g',
                                style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          if (controller.ingredients.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...List.generate(controller.ingredients.length, (index) {
              final item = controller.ingredients[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.text),
                      ),
                    ),
                    Text(
                      '${_fmt(item.grams)} g',
                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                    ),
                    const SizedBox(width: 4),
                    InkWell(
                      onTap: () => controller.removeIngredient(index),
                      borderRadius: BorderRadius.circular(16),
                      child: const Padding(
                        padding: EdgeInsets.all(3),
                        child: Icon(LucideIcons.x, size: 15, color: AppColors.red),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

// ===================== Two-step Scan Modal =====================
class _ScanSelection {
  const _ScanSelection(this.mode, this.source);

  final ScanMode mode;
  final ImageSource source;
}

class _ScanModeDialog extends StatefulWidget {
  const _ScanModeDialog();

  @override
  State<_ScanModeDialog> createState() => _ScanModeDialogState();
}

class _ScanModeDialogState extends State<_ScanModeDialog> {
  int _step = 0;
  ScanMode _mode = ScanMode.kelayakan;

  bool get _isNutrisi => _mode == ScanMode.nutrisi;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _header(context),
              if (_step == 0) _modeStep() else _sourceStep(),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                decoration: const BoxDecoration(
                  color: Color(0xFFF8FAFC),
                  border: Border(top: BorderSide(color: Color(0xFFF1F5F9))),
                ),
                child: Text(
                  _step == 0
                      ? 'Kedua mode membaca foto yang sama. Nutrisi dihitung dari dataset gizi resmi, bukan ditebak dari gambar.'
                      : 'Tips: ambil foto tegak lurus ke nampan agar sekat lebih akurat terdeteksi.',
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, height: 1.4),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 10, 16),
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_step == 1)
            InkWell(
              onTap: () => setState(() => _step = 0),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: const Icon(Icons.arrow_back, size: 18, color: AppColors.text),
              ),
            )
          else
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFF123624),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: const Icon(LucideIcons.camera, size: 19, color: Color(0xFF6EE7B7)),
            ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _step == 0 ? 'Pilih Jenis Pemindaian' : 'Pilih Sumber Gambar',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.text),
                ),
                const SizedBox(height: 2),
                Text(
                  _step == 0
                      ? 'Tentukan fokus analisis sebelum foto dipindai.'
                      : 'Mode dipilih: Scanning ${_isNutrisi ? 'Makronutrisi' : 'Kelayakan'}',
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: () => Navigator.pop(context),
            borderRadius: BorderRadius.circular(10),
            child: const Padding(
              padding: EdgeInsets.all(6),
              child: Icon(LucideIcons.x, size: 18, color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeStep() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _ModeOptionCard(
            icon: LucideIcons.shieldCheck,
            title: 'Scanning Kelayakan',
            tagline: 'Cek keamanan & kesegaran',
            description:
                'Menganalisis tanda pembusukan, jamur, dan perubahan warna, lalu menilai apakah makanan aman disajikan ke siswa.',
            bullets: const [
              'Status layak / waspada / tidak layak',
              'Skor kesegaran 1-100',
              'Rekomendasi tindakan',
            ],
            accent: const Color(0xFF185338),
            soft: const Color(0xFFEBF7F0),
            border: const Color(0xFF6EE7B7),
            onTap: () => setState(() {
              _mode = ScanMode.kelayakan;
              _step = 1;
            }),
          ),
          const SizedBox(height: 12),
          _ModeOptionCard(
            icon: LucideIcons.salad,
            title: 'Scanning Makronutrisi',
            tagline: 'Hitung gizi per porsi',
            description:
                'Menghitung kalori, protein, karbohidrat, lemak, dan serat per porsi dari komposisi bahan pada resep batch.',
            bullets: const [
              'Estimasi berat porsi',
              'Rincian bahan per komponen',
              'Kalori, protein, karbohidrat, lemak, serat',
            ],
            accent: AppColors.primaryDark,
            soft: const Color(0xFFFEF5E7),
            border: const Color(0xFFFCD34D),
            onTap: () => setState(() {
              _mode = ScanMode.nutrisi;
              _step = 1;
            }),
          ),
        ],
      ),
    );
  }

  Widget _sourceStep() {
    final accent = _isNutrisi ? AppColors.primaryDark : const Color(0xFF185338);
    final soft = _isNutrisi ? const Color(0xFFFEF5E7) : const Color(0xFFEBF7F0);
    final border = _isNutrisi ? const Color(0xFFFCD34D) : const Color(0xFF6EE7B7);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _SourceOptionCard(
            icon: LucideIcons.camera,
            title: 'Nyalakan Kamera',
            description: 'Ambil foto langsung memakai kamera, otomatis memakai kamera belakang di HP.',
            accent: accent,
            soft: soft,
            border: border,
            onTap: () => Navigator.pop(
              context,
              _ScanSelection(_mode, ImageSource.camera),
            ),
          ),
          const SizedBox(height: 12),
          _SourceOptionCard(
            icon: LucideIcons.image,
            title: 'Upload Gambar',
            description: 'Pilih foto nampan dari galeri atau berkas yang sudah ada di perangkat.',
            accent: accent,
            soft: soft,
            border: border,
            onTap: () => Navigator.pop(
              context,
              _ScanSelection(_mode, ImageSource.gallery),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeOptionCard extends StatelessWidget {
  const _ModeOptionCard({
    required this.icon,
    required this.title,
    required this.tagline,
    required this.description,
    required this.bullets,
    required this.accent,
    required this.soft,
    required this.border,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String tagline;
  final String description;
  final List<String> bullets;
  final Color accent;
  final Color soft;
  final Color border;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: soft,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: border, width: 1.6),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, size: 20, color: Colors.white),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    tagline,
                    style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.text),
            ),
            const SizedBox(height: 4),
            Text(
              description,
              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, height: 1.4),
            ),
            const SizedBox(height: 8),
            ...bullets.map(
              (b) => Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.auto_awesome, size: 11, color: accent),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        b,
                        style: const TextStyle(fontSize: 11, color: AppColors.text, height: 1.3),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Divider(height: 1, color: Color(0x14000000)),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  'Pilih mode pemindaian ini',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: accent),
                ),
                const Spacer(),
                Icon(Icons.arrow_forward, size: 14, color: accent),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SourceOptionCard extends StatelessWidget {
  const _SourceOptionCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.accent,
    required this.soft,
    required this.border,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final Color accent;
  final Color soft;
  final Color border;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: soft,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: border, width: 1.6),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 20, color: Colors.white),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.text),
            ),
            const SizedBox(height: 3),
            Text(
              description,
              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, height: 1.4),
            ),
            const SizedBox(height: 10),
            const Divider(height: 1, color: Color(0x14000000)),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  'Gunakan sumber ini',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: accent),
                ),
                const Spacer(),
                Icon(Icons.arrow_forward, size: 14, color: accent),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ===================== Result Cards =====================
class _ModeResultCard extends StatelessWidget {
  const _ModeResultCard({required this.scan, required this.photo});

  final ScanResult scan;
  final Uint8List? photo;

  @override
  Widget build(BuildContext context) {
    if (scan.scanMode == ScanMode.nutrisi) {
      return _NutrisiResultCard(scan: scan);
    }
    return _KelayakanResultCard(scan: scan, photo: photo);
  }
}

class _KelayakanResultCard extends StatelessWidget {
  const _KelayakanResultCard({required this.scan, required this.photo});

  final ScanResult scan;
  final Uint8List? photo;

  @override
  Widget build(BuildContext context) {
    final report = scan.kelayakan;
    if (report == null) {
      return const _EmptyReportCard(
        title: 'Laporan kelayakan',
        message: 'Backend tidak mengembalikan laporan kelayakan untuk pemindaian ini.',
      );
    }

    final tone = _statusTone(report.statusKelayakan);
    final score = report.skorKesegaran.clamp(0, 100).toDouble();
    final compartments = scan.compartments ?? const <CompartmentMatch>[];
    final title = report.namaHidangan.trim().isNotEmpty
        ? report.namaHidangan
        : (scan.menuDisplay ?? 'Hidangan tidak teridentifikasi');

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ResultHeader(
            background: const Color(0xFF123624),
            accent: const Color(0xFF6EE7B7),
            icon: LucideIcons.shieldCheck,
            eyebrow: 'MODE KELAYAKAN',
            title: title,
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: tone.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: tone.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: tone.chip,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(tone.icon, size: 13, color: tone.chipText),
                                const SizedBox(width: 4),
                                Text(
                                  report.statusKelayakan,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: tone.chipText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${score.round()}',
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              color: AppColors.text,
                            ),
                          ),
                          const Text(
                            '/100',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          height: 7,
                          color: Colors.white.withValues(alpha: 0.7),
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: (score / 100).clamp(0.0, 1.0),
                            child: Container(color: tone.bar),
                          ),
                        ),
                      ),
                      const SizedBox(height: 7),
                      const Text(
                        'Skor kesegaran visual',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                if (report.peringatanKeamanan != null &&
                    report.peringatanKeamanan!.trim().isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _WarningBox(
                    title: 'Peringatan Keamanan',
                    message: report.peringatanKeamanan!,
                    danger: tone.isDanger,
                  ),
                ],
                const SizedBox(height: 14),
                const _ResultLabel('Indikator Visual'),
                const SizedBox(height: 6),
                if (report.indikatorVisual.isEmpty)
                  const Text(
                    'Tidak ada indikator tambahan.',
                    style: TextStyle(fontSize: 11.5, fontStyle: FontStyle.italic, color: AppColors.textMuted),
                  )
                else
                  ...report.indikatorVisual.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 5),
                            child: Icon(Icons.circle, size: 5, color: AppColors.textMuted),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              item,
                              style: const TextStyle(fontSize: 12, color: AppColors.text, height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (report.spoilageItems.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Expanded(child: _ResultLabel('Panduan Penyimpanan per Bahan')),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${report.spoilageItems.length} Bahan',
                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...report.spoilageItems.map((s) => _SpoilageTile(info: s)),
                  const SizedBox(height: 4),
                  const Text(
                    'Nilai acuan dataset spoilage; bukan penetapan layak atau tidak layak konsumsi.',
                    style: TextStyle(fontSize: 10, fontStyle: FontStyle.italic, color: AppColors.textMuted),
                  ),
                ],
                if (compartments.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Expanded(child: _ResultLabel('Pemeriksaan Visual Sekat Nampan')),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${compartments.length} Sekat',
                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _TrayOverlay(photo: photo, compartments: compartments),
                  const SizedBox(height: 8),
                  ...compartments.map((c) => _CompartmentTile(compartment: c)),
                ],
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFA7F3D0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'REKOMENDASI',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFF047857)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        report.rekomendasi.trim().isEmpty
                            ? 'Tidak ada rekomendasi tambahan.'
                            : report.rekomendasi,
                        style: const TextStyle(fontSize: 12, color: Color(0xFF064E3B), height: 1.45),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NutrisiResultCard extends StatelessWidget {
  const _NutrisiResultCard({required this.scan});

  final ScanResult scan;

  @override
  Widget build(BuildContext context) {
    final report = scan.nutrisi;
    if (report == null) {
      return const _EmptyReportCard(
        title: 'Laporan makronutrisi',
        message: 'Backend tidak mengembalikan laporan makronutrisi untuk pemindaian ini.',
      );
    }

    final macro = report.makronutrisi;
    final fallback = scan.macros;
    final kalori = macro.kaloriTotal > 0 ? macro.kaloriTotal : (fallback?.energy ?? 0);
    final protein = macro.protein > 0 ? macro.protein : (fallback?.protein ?? 0);
    final karbo = macro.karbohidrat > 0 ? macro.karbohidrat : (fallback?.carbs ?? 0);
    final lemak = macro.lemak > 0 ? macro.lemak : (fallback?.fat ?? 0);
    final serat = macro.serat > 0 ? macro.serat : (fallback?.fiber ?? 0);
    final title = report.namaHidangan.trim().isNotEmpty
        ? report.namaHidangan
        : (scan.menuDisplay ?? 'Hidangan tidak teridentifikasi');

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ResultHeader(
            background: AppColors.primaryDark,
            accent: const Color(0xFFFDE68A),
            icon: LucideIcons.salad,
            eyebrow: 'MODE MAKRONUTRISI',
            title: title,
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF5E7),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ESTIMASI BERAT PORSI',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.amber),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        report.estimasiBeratPorsi.trim().isEmpty ? 'tidak tersedia' : report.estimasiBeratPorsi,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.text),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const _ResultLabel('Makronutrisi'),
                const SizedBox(height: 8),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final width = (constraints.maxWidth - 16) / 3;
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _MacroTile(label: 'Kalori', value: kalori, unit: 'kkal', color: AppColors.primaryDark, width: width),
                        _MacroTile(label: 'Protein', value: protein, unit: 'g', color: const Color(0xFF059669), width: width),
                        _MacroTile(label: 'Karbohidrat', value: karbo, unit: 'g', color: const Color(0xFF0284C7), width: width),
                        _MacroTile(label: 'Lemak', value: lemak, unit: 'g', color: const Color(0xFFE11D48), width: width),
                        _MacroTile(label: 'Serat', value: serat, unit: 'g', color: const Color(0xFF7C3AED), width: width),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 14),
                const _ResultLabel('Standar AKG Per Porsi Siswa'),
                const SizedBox(height: 8),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final width = (constraints.maxWidth - 8) / 2;
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _AkgTile(label: 'Energi Total', value: kalori, unit: 'kkal', target: '550', width: width),
                        _AkgTile(label: 'Protein', value: protein, unit: 'g', target: '25-35', width: width),
                        _AkgTile(label: 'Karbohidrat', value: karbo, unit: 'g', target: '65-75', width: width),
                        _AkgTile(label: 'Lemak Sehat', value: lemak, unit: 'g', target: '12-18', width: width),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 14),
                const _ResultLabel('Rincian Bahan'),
                const SizedBox(height: 6),
                if (report.rincianBahan.isEmpty)
                  const Text(
                    'Rincian bahan tidak tersedia. Pastikan resep atau komposisi tercatat pada batch.',
                    style: TextStyle(fontSize: 11.5, fontStyle: FontStyle.italic, color: AppColors.textMuted),
                  )
                else
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: report.rincianBahan.map((b) {
                        final index = report.rincianBahan.indexOf(b);
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: index == 0
                                ? null
                                : const Border(top: BorderSide(color: Color(0xFFF1F5F9))),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  b.bahan,
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.text),
                                ),
                              ),
                              Text(
                                b.weightG > 0 ? '${_fmt(b.weightG)} g' : (b.porsiEstimasi.isEmpty ? '-' : b.porsiEstimasi),
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.amber),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFBFDBFE)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.info_outline, size: 14, color: Color(0xFF2563EB)),
                          SizedBox(width: 6),
                          Text(
                            'RINGKASAN GIZI',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFF1D4ED8)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        report.ringkasanGizi.trim().isEmpty ? 'Ringkasan gizi tidak tersedia.' : report.ringkasanGizi,
                        style: const TextStyle(fontSize: 12, color: Color(0xFF1E3A8A), height: 1.45),
                      ),
                    ],
                  ),
                ),
                if (scan.nutritionNote != null && scan.nutritionNote!.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    scan.nutritionNote!,
                    style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted, height: 1.4),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultHeader extends StatelessWidget {
  const _ResultHeader({
    required this.background,
    required this.accent,
    required this.icon,
    required this.eyebrow,
    required this.title,
  });

  final Color background;
  final Color accent;
  final IconData icon;
  final String eyebrow;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      color: background,
      child: Row(
        children: [
          Icon(icon, size: 20, color: accent),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eyebrow,
                  style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: accent, letterSpacing: 1.2),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultLabel extends StatelessWidget {
  const _ResultLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontSize: 9.5,
        fontWeight: FontWeight.w800,
        color: AppColors.textMuted,
        letterSpacing: 1.1,
      ),
    );
  }
}

class _MacroTile extends StatelessWidget {
  const _MacroTile({
    required this.label,
    required this.value,
    required this.unit,
    required this.color,
    required this.width,
  });

  final String label;
  final double value;
  final String unit;
  final Color color;
  final double width;

  @override
  Widget build(BuildContext context) {
    final has = value > 0;
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Text(
            has ? _fmt(value) : '-',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: has ? color : AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            '$label/$unit',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _AkgTile extends StatelessWidget {
  const _AkgTile({
    required this.label,
    required this.value,
    required this.unit,
    required this.target,
    required this.width,
  });

  final String label;
  final double value;
  final String unit;
  final String target;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: AppColors.textMuted),
                ),
              ),
              Text(
                'Target: $target',
                style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: value > 0 ? _fmt(value) : '-',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: AppColors.text),
                ),
                TextSpan(
                  text: ' $unit',
                  style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SpoilageTile extends StatelessWidget {
  const _SpoilageTile({required this.info});

  final SpoilageInfo info;

  @override
  Widget build(BuildContext context) {
    final risk = (info.risk ?? '').toLowerCase();
    final riskColor = risk.contains('tinggi') || risk.contains('high')
        ? const Color(0xFFBE123C)
        : risk.contains('sedang') || risk.contains('medium')
            ? const Color(0xFFB45309)
            : const Color(0xFF047857);
    final riskSoft = risk.contains('tinggi') || risk.contains('high')
        ? const Color(0xFFFFE4E6)
        : risk.contains('sedang') || risk.contains('medium')
            ? const Color(0xFFFEF3C7)
            : const Color(0xFFD1FAE5);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                info.label,
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.text),
              ),
              if (info.category != null && info.category!.trim().isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    info.category!.toUpperCase(),
                    style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                  ),
                ),
              if (info.risk != null && info.risk!.trim().isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: riskSoft,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: riskColor.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    'risiko ${info.risk}',
                    style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: riskColor),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 5),
          Wrap(
            spacing: 12,
            runSpacing: 3,
            children: [
              _DetailText('Suhu simpan', info.storageTemperature ?? '-'),
              _DetailText('Kulkas', info.maxFridgeDays > 0 ? '${_fmt(info.maxFridgeDays)} hari' : '-'),
              _DetailText('Freezer', info.maxFreezerMonths > 0 ? '${_fmt(info.maxFreezerMonths)} bulan' : '-'),
            ],
          ),
          if ((info.visualSigns ?? '').trim().isNotEmpty || (info.odorSigns ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              [
                if ((info.visualSigns ?? '').trim().isNotEmpty) 'Tanda visual: ${info.visualSigns}',
                if ((info.odorSigns ?? '').trim().isNotEmpty) 'Aroma: ${info.odorSigns}',
              ].join(' · '),
              style: const TextStyle(fontSize: 10, color: AppColors.textSecondary, height: 1.4),
            ),
          ],
          if ((info.guideline ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              'ACUAN: ${info.guideline}',
              style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: AppColors.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailText extends StatelessWidget {
  const _DetailText(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$label: ',
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.textMuted),
          ),
          TextSpan(
            text: value,
            style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _CompartmentTile extends StatelessWidget {
  const _CompartmentTile({required this.compartment});

  final CompartmentMatch compartment;

  @override
  Widget build(BuildContext context) {
    final tone = _compartmentTone(compartment.status);
    final predicted = (compartment.predictedDisplay ?? compartment.predicted ?? '').replaceAll('_', ' ');
    final confidence = (compartment.confidence * 100).round();

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSoft),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: tone.stroke),
            ),
            child: Text(
              compartment.cell,
              style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: tone.stroke),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 5,
                  runSpacing: 3,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: tone.badgeBg,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: tone.stroke.withValues(alpha: 0.35)),
                      ),
                      child: Text(
                        tone.label.toUpperCase(),
                        style: TextStyle(fontSize: 8, fontWeight: FontWeight.w800, color: tone.stroke),
                      ),
                    ),
                    if (predicted.isNotEmpty)
                      Text(
                        predicted,
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.text),
                      ),
                    if (predicted.isNotEmpty && compartment.confidence > 0)
                      Text(
                        '$confidence%',
                        style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: AppColors.textMuted),
                      ),
                  ],
                ),
                if (compartment.note.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    '${compartment.note}'
                    '${(compartment.component ?? '').trim().isNotEmpty ? ' · komponen: ${compartment.component}' : ''}',
                    style: const TextStyle(fontSize: 10, color: AppColors.textSecondary, height: 1.35),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TrayOverlay extends StatelessWidget {
  const _TrayOverlay({required this.photo, required this.compartments});

  final Uint8List? photo;
  final List<CompartmentMatch> compartments;

  @override
  Widget build(BuildContext context) {
    if (photo == null || compartments.isEmpty) return const SizedBox.shrink();

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        height: 340,
        color: const Color(0xFF020617),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Image.memory(
              photo!,
              width: double.infinity,
              height: 340,
              fit: BoxFit.contain,
              gaplessPlayback: true,
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _CompartmentPainter(compartments: compartments),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompartmentPainter extends CustomPainter {
  const _CompartmentPainter({required this.compartments});

  final List<CompartmentMatch> compartments;

  @override
  void paint(Canvas canvas, Size size) {
    for (final compartment in compartments) {
      final quad = _quad(compartment);
      if (quad == null) continue;
      final tone = _compartmentTone(compartment.status);

      final path = Path();
      for (var i = 0; i < quad.length; i++) {
        final x = quad[i][0].clamp(0.0, 1.0) * size.width;
        final y = quad[i][1].clamp(0.0, 1.0) * size.height;
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      path.close();

      canvas.drawPath(path, Paint()..color = tone.fill..style = PaintingStyle.fill);
      canvas.drawPath(
        path,
        Paint()
          ..color = tone.stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4,
      );

      final centerX = quad.map((e) => e[0].clamp(0.0, 1.0)).reduce((a, b) => a + b) / quad.length;
      final centerY = quad.map((e) => e[1].clamp(0.0, 1.0)).reduce((a, b) => a + b) / quad.length;

      final painter = TextPainter(
        text: TextSpan(
          text: compartment.cell,
          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: tone.stroke),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      final offset = Offset(
        centerX * size.width - painter.width / 2,
        centerY * size.height - painter.height / 2,
      );
      final badgeRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          offset.dx - 4,
          offset.dy - 2,
          painter.width + 8,
          painter.height + 4,
        ),
        const Radius.circular(8),
      );
      canvas.drawRRect(badgeRect, Paint()..color = Colors.white.withValues(alpha: 0.95));
      canvas.drawRRect(
        badgeRect,
        Paint()
          ..color = tone.stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
      painter.paint(canvas, offset);
    }
  }

  List<List<double>>? _quad(CompartmentMatch compartment) {
    final quad = compartment.bboxQuad;
    if (quad != null && quad.length == 4) return quad;
    final box = compartment.bboxNorm;
    if (box != null && box.length == 4) {
      return [
        [box[0], box[1]],
        [box[2], box[1]],
        [box[2], box[3]],
        [box[0], box[3]],
      ];
    }
    return null;
  }

  @override
  bool shouldRepaint(covariant _CompartmentPainter oldDelegate) {
    return oldDelegate.compartments != compartments;
  }
}

// ===================== Meta & support cards =====================
class _MetaCard extends StatelessWidget {
  const _MetaCard({required this.scan});

  final ScanResult scan;

  @override
  Widget build(BuildContext context) {
    final failed = scan.checks.where((c) => !c.ok).toList();
    final title = scan.menuDisplay ??
        scan.menuName ??
        scan.batchInfo?.menuName ??
        'Nasi & Lauk Pauk Bergizi';
    final sppg = scan.batchInfo?.sppgName;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (failed.isNotEmpty) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: scan.verdict == Verdict.ditolak ? AppColors.redSoft : AppColors.amberSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: scan.verdict == Verdict.ditolak
                      ? const Color(0xFFFCA5A5)
                      : const Color(0xFFFCD34D),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    scan.verdict == Verdict.ditolak
                        ? 'ALASAN KARANTINA / TIDAK LAYAK'
                        : 'ALASAN PERLU VERIFIKASI',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: scan.verdict == Verdict.ditolak ? AppColors.red : AppColors.amber,
                    ),
                  ),
                  const SizedBox(height: 4),
                  ...failed.map(
                    (c) => Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text(
                        '${c.label} · ${c.note}',
                        style: const TextStyle(fontSize: 11, color: AppColors.text, height: 1.35),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          const Text(
            'MENU HIDANGAN TERDAFTAR',
            style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: AppColors.textMuted, letterSpacing: 1.1),
          ),
          const SizedBox(height: 3),
          Text(
            title,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.text),
          ),
          if (sppg != null && sppg.trim().isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              'Dapur: $sppg',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF047857)),
            ),
          ],
        ],
      ),
    );
  }
}

class _WarningBox extends StatelessWidget {
  const _WarningBox({required this.title, required this.message, required this.danger});

  final String title;
  final String message;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? AppColors.red : AppColors.amber;
    final bg = danger ? AppColors.redSoft : AppColors.amberSoft;
    final border = danger ? const Color(0xFFFCA5A5) : const Color(0xFFFCD34D);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(LucideIcons.alertTriangle, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title.toUpperCase(),
                  style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: color, letterSpacing: 1),
                ),
                const SizedBox(height: 3),
                Text(
                  message,
                  style: const TextStyle(fontSize: 11.5, color: AppColors.text, height: 1.45),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyReportCard extends StatelessWidget {
  const _EmptyReportCard({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.text),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _EmptyPromptCard extends StatelessWidget {
  const _EmptyPromptCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFA7F3D0)),
            ),
            alignment: Alignment.center,
            child: const Icon(Icons.restaurant, size: 26, color: Color(0xFF185338)),
          ),
          const SizedBox(height: 14),
          const Text(
            'Siap Memeriksa Makanan',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.text),
          ),
          const SizedBox(height: 5),
          const Text(
            'Ambil foto nampan hidangan matang melalui kamera di atas untuk memverifikasi kelayakan dan makronutrisinya.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PROSEDUR UJI SAMPEL SEKOLAH',
                  style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: AppColors.text, letterSpacing: 1),
                ),
                SizedBox(height: 8),
                _StepRow(number: '1', text: 'Ambil 1 nampan acak dari master tote teratas.'),
                SizedBox(height: 6),
                _StepRow(number: '2', text: 'Ukur suhu inti hidangan dengan termometer tusuk (min 60°C).'),
                SizedBox(height: 6),
                _StepRow(number: '3', text: 'Foto nampan tegak lurus agar sekatnya terbaca jelas.'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.number, required this.text});

  final String number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 18,
          height: 18,
          decoration: const BoxDecoration(
            color: Color(0xFF185338),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            number,
            style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Colors.white),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, height: 1.35),
          ),
        ),
      ],
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.error, required this.onRetry});

  final String error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.redSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFCA5A5)),
      ),
      child: Row(
        children: [
          const Icon(LucideIcons.alertTriangle, size: 20, color: AppColors.red),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              error,
              style: const TextStyle(fontSize: 12, color: AppColors.red, height: 1.35),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text(
              'Coba Lagi',
              style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.red),
            ),
          ),
        ],
      ),
    );
  }
}

// ===================== Scanning overlay =====================
class _ScanningOverlay extends StatelessWidget {
  const _ScanningOverlay();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF123624).withValues(alpha: 0.96),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: const Color(0xFF185338),
                borderRadius: BorderRadius.circular(24),
              ),
              alignment: Alignment.center,
              child: const Icon(LucideIcons.scan, size: 38, color: Color(0xFF6EE7B7)),
            ),
            const SizedBox(height: 22),
            const SizedBox(
              width: 40,
              height: 40,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: Color(0xFF34D399),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Memproses Pindai Visual AI YOLOv8...',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white),
            ),
            const SizedBox(height: 6),
            const Text(
              'Mendeteksi sekat 5 bintang gizi & parameter kesegaran',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Color(0xFFA7F3D0), height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

// ===================== Tone helpers =====================
class _StatusTone {
  const _StatusTone({
    required this.card,
    required this.border,
    required this.chip,
    required this.chipText,
    required this.bar,
    required this.icon,
    required this.isDanger,
  });

  final Color card;
  final Color border;
  final Color chip;
  final Color chipText;
  final Color bar;
  final IconData icon;
  final bool isDanger;
}

_StatusTone _statusTone(String status) {
  final value = status.toLowerCase();
  if (value.contains('tidak') || value.contains('tolak')) {
    return const _StatusTone(
      card: Color(0xFFFFF1F2),
      border: Color(0xFFFECDD3),
      chip: Color(0xFFFFE4E6),
      chipText: Color(0xFFBE123C),
      bar: Color(0xFFF43F5E),
      icon: LucideIcons.alertTriangle,
      isDanger: true,
    );
  }
  if (value.contains('layak')) {
    return const _StatusTone(
      card: Color(0xFFECFDF5),
      border: Color(0xFFA7F3D0),
      chip: Color(0xFFD1FAE5),
      chipText: Color(0xFF047857),
      bar: Color(0xFF10B981),
      icon: LucideIcons.checkCircle2,
      isDanger: false,
    );
  }
  return const _StatusTone(
    card: Color(0xFFFFFBEB),
    border: Color(0xFFFDE68A),
    chip: Color(0xFFFEF3C7),
    chipText: Color(0xFFB45309),
    bar: Color(0xFFF59E0B),
    icon: LucideIcons.alertTriangle,
    isDanger: false,
  );
}

class _CompartmentTone {
  const _CompartmentTone({
    required this.stroke,
    required this.fill,
    required this.badgeBg,
    required this.label,
  });

  final Color stroke;
  final Color fill;
  final Color badgeBg;
  final String label;
}

_CompartmentTone _compartmentTone(String status) {
  switch (status) {
    case 'match':
      return _CompartmentTone(
        stroke: const Color(0xFF185338),
        fill: const Color(0xFF185338).withValues(alpha: 0.20),
        badgeBg: const Color(0xFFECFDF5),
        label: 'Sesuai Standar',
      );
    case 'mismatch':
      return _CompartmentTone(
        stroke: const Color(0xFFE11D48),
        fill: const Color(0xFFE11D48).withValues(alpha: 0.18),
        badgeBg: const Color(0xFFFFF1F2),
        label: 'Tidak Sesuai',
      );
    case 'empty':
      return _CompartmentTone(
        stroke: const Color(0xFF94A3B8),
        fill: const Color(0xFF94A3B8).withValues(alpha: 0.14),
        badgeBg: const Color(0xFFF1F5F9),
        label: 'Sekat Kosong',
      );
    default:
      return _CompartmentTone(
        stroke: const Color(0xFFD97706),
        fill: const Color(0xFFD97706).withValues(alpha: 0.18),
        badgeBg: const Color(0xFFFFFBEB),
        label: 'Perlu Verifikasi',
      );
  }
}

String _fmt(double value) {
  if (value == value.roundToDouble()) return value.toInt().toString();
  return value.toStringAsFixed(1);
}

// ===================== Save / Discard Banner =====================
class _SaveDraftBanner extends StatelessWidget {
  const _SaveDraftBanner({required this.controller});

  final ScannerController controller;

  Future<void> _handleSave(BuildContext context) async {
    final ok = await controller.saveCurrentScan();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Hasil pindai berhasil disimpan ke riwayat uji sekolah.'
              : (controller.backendError ?? 'Gagal menyimpan hasil pindai.'),
        ),
        backgroundColor: ok ? const Color(0xFF185338) : const Color(0xFFDC2626),
      ),
    );
  }

  Future<void> _handleUnsave(BuildContext context) async {
    final ok = await controller.unsaveCurrentScan();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Catatan pindai dihapus dari riwayat uji sekolah.'
              : (controller.backendError ?? 'Gagal menghapus riwayat.'),
        ),
        backgroundColor: ok ? const Color(0xFF185338) : const Color(0xFFDC2626),
      ),
    );
  }

  void _handleDiscard(BuildContext context) {
    controller.clearPhoto();
    controller.clearIngredients();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Hasil pindai dibatalkan dan tidak disimpan ke riwayat.'),
        backgroundColor: Color(0xFF475569),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final saved = controller.isSaved;
    final busy = controller.isSaving || controller.isAnalyzing;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: saved ? const Color(0xFFECFDF5) : const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: saved ? const Color(0xFFA7F3D0) : const Color(0xFFFDE68A),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                saved ? LucideIcons.checkCircle2 : LucideIcons.info,
                size: 18,
                color: saved ? const Color(0xFF047857) : const Color(0xFFB45309),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      saved
                          ? 'Hasil pindai tersimpan di riwayat'
                          : 'Hasil pindai belum disimpan',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: saved
                            ? const Color(0xFF065F46)
                            : const Color(0xFF92400E),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      saved
                          ? 'Catatan pindai ini sudah masuk ke riwayat uji sekolah.'
                          : 'Tekan Simpan untuk masukkan hasil ini ke riwayat uji sekolah, atau Batalkan untuk membuangnya.',
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.4,
                        color: saved
                            ? const Color(0xFF047857)
                            : const Color(0xFF92400E),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (saved)
                OutlinedButton.icon(
                  onPressed: busy ? null : () => _handleUnsave(context),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFFE11D48),
                    side: const BorderSide(color: Color(0xFFFDA4AF)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  ),
                  icon: busy
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(LucideIcons.trash2, size: 14),
                  label: Text(
                    busy ? 'Memproses...' : 'Hapus dari Riwayat',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                )
              else ...[
                FilledButton.icon(
                  onPressed: busy ? null : () => _handleSave(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF185338),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  ),
                  icon: busy
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(LucideIcons.checkCircle2, size: 14),
                  label: Text(
                    busy ? 'Menyimpan...' : 'Simpan Hasil Pindai',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: busy ? null : () => _handleDiscard(context),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF334155),
                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  ),
                  icon: const Icon(LucideIcons.x, size: 14),
                  label: const Text(
                    'Batalkan',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
              OutlinedButton.icon(
                onPressed: busy
                    ? null
                    : () {
                        controller.clearPhoto();
                        controller.clearIngredients();
                      },
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF334155),
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                ),
                icon: const Icon(LucideIcons.plus, size: 14),
                label: const Text(
                  'Pindai Foto Lain',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ===================== Riwayat Uji Sampel Nampan =====================
class _RecentScansSection extends StatefulWidget {
  const _RecentScansSection({required this.controller});

  final ScannerController controller;

  @override
  State<_RecentScansSection> createState() => _RecentScansSectionState();
}

class _RecentScansSectionState extends State<_RecentScansSection> {
  String _filter = 'all'; // all | layak | peringatan | tolak
  String _search = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<RecentScanItem> _filtered(List<RecentScanItem> rows) {
    final q = _search.trim().toLowerCase();
    return rows.where((row) {
      final matchesFilter = switch (_filter) {
        'layak' => row.verdict == Verdict.layak,
        'peringatan' => row.verdict == Verdict.waspada,
        'tolak' => row.verdict == Verdict.ditolak,
        _ => true,
      };
      if (!matchesFilter) return false;
      if (q.isEmpty) return true;
      return [
        row.boxId,
        row.batchId,
        row.displayTitle,
        row.menuClass,
      ].any((v) => v.toLowerCase().contains(q));
    }).toList();
  }

  Future<void> _confirmDeleteRow(BuildContext context, RecentScanItem row) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Hapus riwayat ${row.boxId.isNotEmpty ? row.boxId : row.id}?',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'Catatan hasil uji sampel ini akan dihapus permanen dari daftar riwayat Food Scan sekolah.',
          style: TextStyle(fontSize: 13, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE11D48)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus Riwayat'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final ok = await widget.controller.deleteRecentScan(row.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Catatan sampel ${row.boxId.isNotEmpty ? row.boxId : row.id} telah dihapus.'
              : (widget.controller.historyError ?? 'Gagal menghapus riwayat.'),
        ),
        backgroundColor: ok ? const Color(0xFF185338) : const Color(0xFFDC2626),
      ),
    );
  }

  Future<void> _confirmDeleteAll(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Bersihkan seluruh riwayat?',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'Seluruh catatan hasil uji sampel hari ini akan dihapus dari daftar riwayat Food Scan.',
          style: TextStyle(fontSize: 13, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE11D48)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Bersihkan Semua'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final ok = await widget.controller.deleteAllRecentScans();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Seluruh riwayat pindai hari ini telah dibersihkan.'
              : (widget.controller.historyError ?? 'Gagal membersihkan riwayat.'),
        ),
        backgroundColor: ok ? const Color(0xFF185338) : const Color(0xFFDC2626),
      ),
    );
  }

  void _openDetail(BuildContext context, RecentScanItem row) {
    showDialog(
      context: context,
      builder: (ctx) => _ScanDetailModal(
        row: row,
        deleting: widget.controller.deletingId == row.id,
        onClose: () => Navigator.pop(ctx),
        onDelete: () async {
          Navigator.pop(ctx);
          await _confirmDeleteRow(context, row);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final rows = controller.recentScans;
    final filtered = _filtered(rows);
    final passedCount = rows.where((r) => r.verdict == Verdict.layak).length;
    final warningCount = rows.where((r) => r.verdict == Verdict.waspada).length;
    final quarantineCount = rows.where((r) => r.verdict == Verdict.ditolak).length;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Flexible(
                          child: Text(
                            'Riwayat Uji Sampel Nampan',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppColors.text,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${rows.length} Sampel',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Log visual boks hidangan yang telah diverifikasi kelayakannya hari ini',
                      style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: controller.isHistoryLoading
                    ? null
                    : () => controller.loadRecentScans(),
                tooltip: 'Segarkan Riwayat',
                icon: controller.isHistoryLoading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF185338),
                        ),
                      )
                    : const Icon(LucideIcons.refreshCw, size: 16, color: Color(0xFF185338)),
              ),
              if (rows.isNotEmpty)
                IconButton(
                  onPressed: () => _confirmDeleteAll(context),
                  tooltip: 'Bersihkan Riwayat',
                  icon: const Icon(LucideIcons.trash2, size: 16, color: Color(0xFFE11D48)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _search = v),
            decoration: InputDecoration(
              hintText: 'Cari boks/menu...',
              hintStyle: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
              prefixIcon: const Icon(LucideIcons.search, size: 15, color: Color(0xFF94A3B8)),
              suffixIcon: _search.isNotEmpty
                  ? IconButton(
                      icon: const Icon(LucideIcons.x, size: 14),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _search = '');
                      },
                    )
                  : null,
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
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
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _HistoryFilterPill(
                  label: 'Semua (${rows.length})',
                  active: _filter == 'all',
                  activeColor: const Color(0xFF185338),
                  onTap: () => setState(() => _filter = 'all'),
                ),
                const SizedBox(width: 6),
                _HistoryFilterPill(
                  label: 'Lolos ($passedCount)',
                  active: _filter == 'layak',
                  activeColor: const Color(0xFF185338),
                  onTap: () => setState(() => _filter = 'layak'),
                ),
                if (warningCount > 0) ...[
                  const SizedBox(width: 6),
                  _HistoryFilterPill(
                    label: 'Perlu Verifikasi ($warningCount)',
                    active: _filter == 'peringatan',
                    activeColor: const Color(0xFFD97706),
                    onTap: () => setState(() => _filter = 'peringatan'),
                  ),
                ],
                if (quarantineCount > 0) ...[
                  const SizedBox(width: 6),
                  _HistoryFilterPill(
                    label: 'Karantina ($quarantineCount)',
                    active: _filter == 'tolak',
                    activeColor: const Color(0xFFE11D48),
                    onTap: () => setState(() => _filter = 'tolak'),
                  ),
                ],
              ],
            ),
          ),
          if (controller.historyError != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Text(
                controller.historyError!,
                style: const TextStyle(fontSize: 11.5, color: Color(0xFF92400E)),
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (controller.isHistoryLoading && rows.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: CircularProgressIndicator(color: Color(0xFF185338)),
              ),
            )
          else if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Column(
                  children: [
                    const Icon(LucideIcons.scanLine, size: 32, color: Color(0xFFCBD5E1)),
                    const SizedBox(height: 8),
                    Text(
                      rows.isNotEmpty
                          ? 'Tidak ada sampel yang cocok dengan filter'
                          : 'Belum Ada Riwayat Uji Sampel',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF475569),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      rows.isNotEmpty
                          ? 'Coba ubah kata kunci pencarian atau reset filter.'
                          : 'Tekan "Simpan Hasil Pindai" setelah memindai untuk mencatat ke riwayat.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 11.5, color: Color(0xFF94A3B8)),
                    ),
                  ],
                ),
              ),
            )
          else
            Column(
              children: filtered
                  .map(
                    (row) => _RecentScanCard(
                      row: row,
                      isDeleting: controller.deletingId == row.id,
                      onView: () => _openDetail(context, row),
                      onDelete: () => _confirmDeleteRow(context, row),
                    ),
                  )
                  .toList(),
            ),
        ],
      ),
    );
  }
}

class _HistoryFilterPill extends StatelessWidget {
  const _HistoryFilterPill({
    required this.label,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  final String label;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: active ? activeColor : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: active ? activeColor : AppColors.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : const Color(0xFF475569),
          ),
        ),
      ),
    );
  }
}

class _RecentScanCard extends StatelessWidget {
  const _RecentScanCard({
    required this.row,
    required this.isDeleting,
    required this.onView,
    required this.onDelete,
  });

  final RecentScanItem row;
  final bool isDeleting;
  final VoidCallback onView;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isLayak = row.verdict == Verdict.layak;
    final isTolak = row.verdict == Verdict.ditolak;
    final verdictColor = isTolak
        ? const Color(0xFFE11D48)
        : (isLayak ? const Color(0xFF185338) : const Color(0xFFD97706));
    final verdictBg = isTolak
        ? const Color(0xFFFFF1F2)
        : (isLayak ? const Color(0xFFECFDF5) : const Color(0xFFFFFBEB));
    final verdictLabel = isTolak
        ? 'Karantina / Tidak Layak'
        : (isLayak ? 'Lolos Verifikasi' : 'Perlu Verifikasi');

    final isNutrisi = row.scanMode == ScanMode.nutrisi;
    final timeStr = DateFormat('dd MMM, HH.mm', 'id_ID').format(row.createdAt);
    final imageUrl = row.imageRef.isNotEmpty
        ? '${ApiConfig.baseUrl}/uploads/${Uri.encodeComponent(row.imageRef)}'
        : '';

    return InkWell(
      onTap: onView,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 46,
                    height: 46,
                    color: const Color(0xFFE2E8F0),
                    child: imageUrl.isNotEmpty
                        ? Image.network(
                            imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(
                              LucideIcons.utensils,
                              size: 18,
                              color: Color(0xFF64748B),
                            ),
                          )
                        : const Icon(
                            LucideIcons.utensils,
                            size: 18,
                            color: Color(0xFF64748B),
                          ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        row.boxId.isNotEmpty ? row.boxId : row.id,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.text,
                        ),
                      ),
                      Text(
                        row.displayTitle,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF475569),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onView,
                  tooltip: 'Lihat Detail',
                  icon: const Icon(LucideIcons.eye, size: 17, color: Color(0xFF475569)),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                ),
                IconButton(
                  onPressed: isDeleting ? null : onDelete,
                  tooltip: 'Hapus Riwayat',
                  icon: isDeleting
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(LucideIcons.trash2, size: 16, color: Color(0xFFE11D48)),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: verdictBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    verdictLabel,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: verdictColor,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isNutrisi ? const Color(0xFFFFFBEB) : const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isNutrisi ? const Color(0xFFFDE68A) : const Color(0xFFA7F3D0),
                    ),
                  ),
                  child: Text(
                    isNutrisi ? 'Makronutrisi' : 'Kelayakan',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: isNutrisi ? const Color(0xFFB45309) : const Color(0xFF047857),
                    ),
                  ),
                ),
                if (row.holdingTempC != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${row.holdingTempC!.toStringAsFixed(1)}°C',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF047857),
                      ),
                    ),
                  ),
                Text(
                  timeStr,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ===================== Scan Detail Modal (Mirrors Website) =====================
class _ScanDetailModal extends StatelessWidget {
  const _ScanDetailModal({
    required this.row,
    required this.deleting,
    required this.onClose,
    required this.onDelete,
  });

  final RecentScanItem row;
  final bool deleting;
  final VoidCallback onClose;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isLayak = row.verdict == Verdict.layak;
    final isTolak = row.verdict == Verdict.ditolak;
    final headerBg = isTolak
        ? const Color(0xFFBE123C)
        : (isLayak ? const Color(0xFF185338) : const Color(0xFFD97706));
    final headerIcon = isTolak
        ? LucideIcons.xCircle
        : (isLayak ? LucideIcons.checkCircle2 : LucideIcons.alertTriangle);
    final verdictLabel = isTolak
        ? 'Karantina / Tidak Layak'
        : (isLayak ? 'Lolos Verifikasi SOP' : 'Perlu Verifikasi Petugas');
    final isNutrisi = row.scanMode == ScanMode.nutrisi;
    final imageUrl = row.imageRef.isNotEmpty
        ? '${ApiConfig.baseUrl}/uploads/${Uri.encodeComponent(row.imageRef)}'
        : '';
    final timeStr = DateFormat('dd MMM yyyy, HH.mm', 'id_ID').format(row.createdAt);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 520),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Colored header
            Container(
              color: headerBg,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Row(
                children: [
                  Icon(headerIcon, color: Colors.white, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          verdictLabel,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          '${row.id} · ${row.boxId}',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: onClose,
                    icon: const Icon(LucideIcons.x, color: Colors.white, size: 18),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.2),
                    ),
                  ),
                ],
              ),
            ),
            // Scrollable body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Photo
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        width: double.infinity,
                        height: 200,
                        color: const Color(0xFF0F172A),
                        child: imageUrl.isNotEmpty
                            ? Image.network(
                                imageUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Center(
                                  child: Icon(LucideIcons.scanLine, color: Colors.white54, size: 32),
                                ),
                              )
                            : const Center(
                                child: Text(
                                  'Foto hidangan tidak tersimpan',
                                  style: TextStyle(color: Colors.white70, fontSize: 12),
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'HASIL PINDAI',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: isNutrisi
                                ? const Color(0xFFFFFBEB)
                                : const Color(0xFFECFDF5),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isNutrisi
                                  ? const Color(0xFFFDE68A)
                                  : const Color(0xFFA7F3D0),
                            ),
                          ),
                          child: Text(
                            isNutrisi ? 'Makronutrisi' : 'Kelayakan',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: isNutrisi
                                  ? const Color(0xFFB45309)
                                  : const Color(0xFF047857),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Reuse existing _ModeResultCard (without outer horizontal margin)
                    _ModeResultCard(scan: row.toScanResult(), photo: null),
                    const SizedBox(height: 12),
                    // Metadata grid
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'NAMA MENU',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            row.displayTitle,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.text,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 12,
                            runSpacing: 8,
                            children: [
                              _DetailMetaChip(label: 'Boks', value: row.boxId.isNotEmpty ? row.boxId : '-'),
                              _DetailMetaChip(label: 'Batch', value: row.batchId.isNotEmpty ? row.batchId : '-'),
                              _DetailMetaChip(label: 'Token QR', value: row.qrToken.isNotEmpty ? row.qrToken : 'QR-VERIFIED'),
                              _DetailMetaChip(label: 'Waktu Scan', value: timeStr),
                              _DetailMetaChip(
                                label: 'Suhu Holding',
                                value: row.holdingTempC != null ? '${row.holdingTempC!.toStringAsFixed(1)}°C' : '—',
                              ),
                              _DetailMetaChip(
                                label: 'Suhu Lepas Dapur',
                                value: row.releaseTempC != null ? '${row.releaseTempC!.toStringAsFixed(1)}°C' : '—',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (row.reason.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          row.reason,
                          style: const TextStyle(
                            fontSize: 11.5,
                            height: 1.45,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: deleting ? null : onDelete,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFE11D48),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                        icon: const Icon(LucideIcons.trash2, size: 15),
                        label: const Text(
                          'Hapus Catatan Sampel',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailMetaChip extends StatelessWidget {
  const _DetailMetaChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 140,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: Color(0xFF94A3B8),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
