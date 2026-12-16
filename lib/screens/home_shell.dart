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
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Row(
              children: [
                const Icon(Icons.account_balance_wallet,
                    size: 18, color: Colors.green),
                const SizedBox(width: 4),
                Text(
                  '${gameState.cash} ₺',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 12),
                const Icon(Icons.star, size: 18, color: Colors.amber),
                const SizedBox(width: 2),
                Text(
                  'Sv.${gameState.reputationLevel}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (gameState.branches.isEmpty)
            Container(
              width: double.infinity,
              color: const Color(0xFF1E293B),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Text(
                'İlk Şube Hedefi (Kadıköy Kurye): '
                'İtibar Sv.${gameState.reputationLevel}/3 • '
                'Kurye Görevi ${gameState.completedCourierJobs}/2 • '
                '18.000 ₺',
                style: const TextStyle(
                  color: Colors.amberAccent,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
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
          NavigationDestination(icon: Icon(Icons.map), label: 'Harita'),
          NavigationDestination(icon: Icon(Icons.assignment), label: 'Görevler'),
          NavigationDestination(
              icon: Icon(Icons.directions_car), label: 'Garaj'),
          NavigationDestination(icon: Icon(Icons.store), label: 'İşletme'),
          NavigationDestination(icon: Icon(Icons.analytics), label: 'Özet'),
        ],
      ),
    );
  }
}
