import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/game_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/adaptive_ui.dart';
import '../widgets/game_components.dart';
import 'branches_screen.dart';
import 'garage_screen.dart';
import 'jobs_screen.dart';
import 'map_screen.dart';
import 'summary_screen.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _tabIndex = 0;
  String? _districtFilter;

  static const _navItems = [
    AdaptiveNavItem(
      icon: Icons.map_outlined,
      activeIcon: Icons.map_rounded,
      label: 'Harita',
    ),
    AdaptiveNavItem(
      icon: Icons.assignment_outlined,
      activeIcon: Icons.assignment_rounded,
      label: 'Görevler',
    ),
    AdaptiveNavItem(
      icon: Icons.directions_car_outlined,
      activeIcon: Icons.directions_car_rounded,
      label: 'Garaj',
    ),
    AdaptiveNavItem(
      icon: Icons.storefront_outlined,
      activeIcon: Icons.storefront_rounded,
      label: 'İşletme',
    ),
    AdaptiveNavItem(
      icon: Icons.analytics_outlined,
      activeIcon: Icons.analytics_rounded,
      label: 'Özet',
    ),
  ];

  void _openJobsForDistrict(String districtId) {
    setState(() {
      _districtFilter = districtId;
      _tabIndex = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final gameState = ref.watch(gameControllerProvider);

    final pages = [
      MapScreen(onOpenJobsForDistrict: _openJobsForDistrict),
      JobsScreen(selectedDistrictFilter: _districtFilter),
      const GarageScreen(),
      const BranchesScreen(),
      const SummaryScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        titleSpacing: AppTheme.space16,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: AppTheme.borderSubtle.withValues(alpha: 0.7),
          ),
        ),
        title: Row(
          children: [
            const Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text('İstanbul Tycoon', style: AppTheme.screenTitle),
              ),
            ),
            const SizedBox(width: AppTheme.space8),
            StatBadge(
              icon: Icons.account_balance_wallet_rounded,
              color: AppTheme.moneyGreen,
              text: '${gameState.cash} ₺',
              boldText: true,
            ),
            const SizedBox(width: AppTheme.space8),
            StatBadge(
              icon: Icons.star_rounded,
              color: AppTheme.accentOrange,
              text: 'Sv.${gameState.reputationLevel}',
            ),
          ],
        ),
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppTheme.bgGradient),
        child: Column(
          children: [
            if (gameState.branches.isEmpty)
              FirstBranchGoalCard(
                reputationLevel: gameState.reputationLevel,
                completedCourierJobs: gameState.completedCourierJobs,
                cash: gameState.cash,
              ),
            Expanded(child: pages[_tabIndex]),
          ],
        ),
      ),
      bottomNavigationBar: AdaptiveBottomNavigation(
        currentIndex: _tabIndex,
        items: _navItems,
        onTap: (idx) {
          setState(() {
            if (idx != 1) _districtFilter = null;
            _tabIndex = idx;
          });
        },
      ),
    );
  }
}
