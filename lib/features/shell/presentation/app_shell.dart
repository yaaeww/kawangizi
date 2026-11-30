import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:kawangizi_mobile/core/theme/app_colors.dart';
import 'package:kawangizi_mobile/features/auth/presentation/auth_controller.dart';
import '../widgets/custom_bottom_tab_bar.dart';

class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.navigationShell,
    required this.auth,
  });

  final StatefulNavigationShell navigationShell;
  final AuthController auth;

  static const _validatorTabs = [
    TabDef(key: 'home', label: 'Beranda', icon: LucideIcons.home, hint: 'Beranda dan ringkasan kuota Program Gizi Sekolah'),
    TabDef(key: 'scanner', label: 'Skrining', icon: LucideIcons.camera, hint: 'Pindai boks & evaluasi gizi AI'),
    TabDef(key: 'history', label: 'Riwayat', icon: LucideIcons.fileText, hint: 'Riwayat BAST dan presensi kehadiran'),
    TabDef(key: 'community', label: 'Komunitas', icon: LucideIcons.users, hint: 'Forum komunikasi sesama guru validator'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Navigation Shell Screen Body fills space
          Positioned.fill(
            child: navigationShell,
          ),
          // 2. Floating Tab Bar positioned strictly at the bottom
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: CustomBottomTabBar(
              currentIndex: navigationShell.currentIndex,
              onTap: (index) => navigationShell.goBranch(index),
              tabs: _validatorTabs,
            ),
          ),
        ],
      ),
    );
  }
}
