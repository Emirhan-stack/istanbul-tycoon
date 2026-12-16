import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/game_controller.dart';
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
        title: const Text('İstanbul Tycoon'),
        actions: [
          _TopStatBadge(
            icon: Icons.account_balance_wallet_rounded,
            color: const Color(0xFF10B981),
            label: '${gameState.cash} ₺',
          ),
          const SizedBox(width: 8),
          _TopStatBadge(
            icon: Icons.star_rounded,
            color: const Color(0xFFF59E0B),
            label: 'Sv.${gameState.reputationLevel}',
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Column(
        children: [
          if (gameState.branches.isEmpty)
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Color(0xFF131C31),
                border: Border(
                  bottom: BorderSide(color: Color(0xFF1E293B)),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.flag_rounded,
                      size: 16, color: Colors.amber),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'İlk Şube Hedefi (Kadıköy Kurye): '
                      'Sv.${gameState.reputationLevel}/3 • '
                      'Kurye ${gameState.completedCourierJobs}/2 • '
                      '18.000 ₺',
                      style: const TextStyle(
                        color: Colors.amberAccent,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(child: pages[_tabIndex]),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) {
          setState(() {
            if (idx != 1) _districtFilter = null;
            _tabIndex = idx;
          });
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.map_outlined), label: 'Harita'),
          NavigationDestination(
              icon: Icon(Icons.assignment_outlined), label: 'Görevler'),
          NavigationDestination(
              icon: Icon(Icons.directions_car_outlined), label: 'Garaj'),
          NavigationDestination(
              icon: Icon(Icons.storefront_outlined), label: 'İşletme'),
          NavigationDestination(
              icon: Icon(Icons.analytics_outlined), label: 'Özet'),
        ],
      ),
    );
  }
}

class _TopStatBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;

  const _TopStatBadge({
    required this.icon,
    required this.color,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
