import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import 'package:kawangizi_mobile/core/theme/app_colors.dart';
import 'package:kawangizi_mobile/core/utils/initials.dart';
import 'package:kawangizi_mobile/shared/widgets/feature_header.dart';
import 'package:kawangizi_mobile/features/auth/presentation/auth_controller.dart';
import 'package:kawangizi_mobile/core/network/api_client.dart';
import 'package:kawangizi_mobile/core/network/api_config.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _showLogoutModal = false;
  bool _isLoggingOut = false;

  static const _availableSchools = [
    {'name': 'SDN Menteng 01 Pagi', 'npsn': '20101234'},
    {'name': 'SDN Menteng 02 Pagi', 'npsn': '20101235'},
    {'name': 'SDN Gondangdia 01', 'npsn': '20101238'},
    {'name': 'SDN Cikini 01 Pagi', 'npsn': '20101240'},
    {'name': 'SMPN 1 Jakarta', 'npsn': '20102001'},
  ];

  void _showSchoolSwitcher(BuildContext context) {
    final currentSchool = context.read<AuthController>().user?.schoolName ?? '';

    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Pilih Sekolah Penugasan',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.text),
                    ),
                    IconButton(
                      icon: const Icon(LucideIcons.x, size: 20),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Beralih sekolah akan menyesuaikan data kuota harian dan daftar kelas validator.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
                ..._availableSchools.map((s) {
                  final isSelected = s['name'] == currentSchool;
                  return InkWell(
                    onTap: () {
                      context.read<AuthController>().switchSchool(
                            schoolName: s['name']!,
                            npsn: s['npsn']!,
                          );
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Sekolah aktif diubah ke ${s['name']}'),
                          backgroundColor: AppColors.primary,
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.primarySoft : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? AppColors.primary : AppColors.border,
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            LucideIcons.school,
                            size: 20,
                            color: isSelected ? AppColors.primaryDark : AppColors.textSecondary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s['name']!,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                                    color: isSelected ? AppColors.primaryDark : AppColors.text,
                                  ),
                                ),
                                Text(
                                  'NPSN: ${s['npsn']}',
                                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          if (isSelected)
                            const Icon(LucideIcons.checkCircle2, color: AppColors.primary, size: 20),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final user = auth.user;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                FeatureHeader(
                  title: 'Profil Pengguna',
                  onOpenProfile: null,
                  onExit: () => context.go('/validator'),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      children: [
                        // Profile card
                        Container(
                          margin: const EdgeInsets.all(16),
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.border)),
                          child: Column(
                            children: [
                              CircleAvatar(
                                radius: 48,
                                backgroundColor: AppColors.primarySoft,
                                child: Text(getInitials(user?.fullName ?? 'User'), style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w800, color: AppColors.primaryDark)),
                              ),
                              const SizedBox(height: 16),
                              Text(user?.fullName ?? 'User', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.text)),
                              const SizedBox(height: 4),
                              const Text(
                                'Validator Lapangan (Guru & Staf)',
                                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(20)),
                                child: const Text('Mode Guru / Validator', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primaryDark)),
                              ),
                            ],
                          ),
                        ),
                        // Info section
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 16),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Informasi Penugasan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text)),
                                  TextButton.icon(
                                    onPressed: () => _showSchoolSwitcher(context),
                                    icon: const Icon(LucideIcons.repeat, size: 14),
                                    label: const Text('Ganti Sekolah', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                                    style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              _InfoRow(icon: LucideIcons.mail, label: 'Email Akun', value: user?.email ?? '-'),
                              _InfoRow(icon: LucideIcons.school, label: 'Sekolah Induk', value: user?.schoolName ?? 'SDN Menteng 01 Pagi'),
                              _InfoRow(icon: LucideIcons.shield, label: 'NPSN', value: user?.npsn ?? '20101234'),
                              _InfoRow(icon: LucideIcons.userCheck, label: 'Dapur SPPG Mitra', value: user?.sppgId ?? 'SPPG Menteng Jaya (Dapur #04)'),
                            ],
),
                          ),
                          const SizedBox(height: 24),
                          // Server settings section
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 16),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text('Pengaturan Server', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text)),
                                    Tooltip(
                                      message: 'Ganti alamat backend tanpa reinstall aplikasi',
                                      child: Icon(LucideIcons.info, size: 18, color: AppColors.textSecondary),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                _ServerUrlRow(
                                  currentUrl: ApiConfig.baseUrl,
                                  onChanged: _showServerUrlDialog,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          // Logout button
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: _isLoggingOut ? null : () => setState(() => _showLogoutModal = true),
                              icon: const Icon(LucideIcons.logOut, size: 20, color: AppColors.red),
                              label: const Text('Keluar dari Aplikasi', style: TextStyle(color: AppColors.red, fontSize: 15, fontWeight: FontWeight.w700)),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.red,
                                side: const BorderSide(color: AppColors.red),
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 110),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_showLogoutModal)
            Positioned.fill(
              child: _LogoutModal(
                onConfirm: _confirmLogout,
                onCancel: () => setState(() => _showLogoutModal = false),
                isLoggingOut: _isLoggingOut,
              ),
            ),
        ],
      ),
    );
  }

  void _showServerUrlDialog() {
    final controller = TextEditingController(text: ApiConfig.baseUrl);
    final messenger = ScaffoldMessenger.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Alamat Server Backend'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'Base URL',
                hintText: 'https://api.kawangizi.my.id',
                border: OutlineInputBorder(),
                prefixIcon: Icon(LucideIcons.server),
              ),
              keyboardType: TextInputType.url,
              autofocus: true,
            ),
            const SizedBox(height: 12),
            Text(
              'Contoh: https://api.kawangizi.my.id atau http://192.168.18.13:8080',
              style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              final url = controller.text.trim();
              if (url.isNotEmpty) {
                await ApiConfig.setBaseUrl(url);
                if (mounted) {
                  try {
                    context.read<ApiClient>().updateBaseUrl(url);
                  } catch (_) {}
                }
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                if (!mounted) return;
                setState(() {});
                messenger.showSnackBar(
                  SnackBar(content: Text('Server diubah ke: $url'), backgroundColor: AppColors.primary),
                );
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout() async {
    setState(() => _isLoggingOut = true);
    try {
      await context.read<AuthController>().logout();
      if (mounted) context.go('/welcome');
} finally {
      if (mounted) setState(() => _isLoggingOut = false);
    }
  }
}

class _ServerUrlRow extends StatelessWidget {
  const _ServerUrlRow({required this.currentUrl, required this.onChanged});
  final String currentUrl;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onChanged,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Icon(LucideIcons.server, size: 20, color: AppColors.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Alamat Server Saat Ini', style: TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
                  Text(currentUrl, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text)),
                ],
              ),
            ),
            Icon(LucideIcons.chevronRight, size: 20, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
                Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.text)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LogoutModal extends StatelessWidget {
  const _LogoutModal({required this.onConfirm, required this.onCancel, required this.isLoggingOut});
  final VoidCallback onConfirm;
  final VoidCallback onCancel;
  final bool isLoggingOut;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoggingOut ? null : onCancel,
      child: Container(
        color: Colors.black.withValues(alpha: 0.4),
        child: Align(
          alignment: Alignment.center,
          child: GestureDetector(
            onTap: () {},
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 24),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(color: AppColors.redSoft, borderRadius: BorderRadius.circular(16)),
                    child: const Icon(LucideIcons.logOut, size: 26, color: AppColors.red),
                  ),
                  const SizedBox(height: 16),
                  const Text('Keluar dari Aplikasi', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.text)),
                  const SizedBox(height: 8),
                  const Text('Apakah Anda yakin ingin mengakhiri sesi akun ini? Anda harus masuk kembali untuk menggunakan aplikasi.', style: TextStyle(fontSize: 13, color: AppColors.textSecondary), textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: isLoggingOut ? null : onCancel,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textSecondary,
                            side: const BorderSide(color: AppColors.border),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('Batal', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: isLoggingOut ? null : onConfirm,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.red,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: isLoggingOut
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Text('Ya, Keluar', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
