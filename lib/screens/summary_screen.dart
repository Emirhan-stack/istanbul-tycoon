import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/istanbul_data.dart';
import '../services/economy_engine.dart';
import '../state/game_controller.dart';

class SummaryScreen extends ConsumerWidget {
  const SummaryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameState = ref.watch(gameControllerProvider);
    final controller = ref.read(gameControllerProvider.notifier);
    final dailyNet = EconomyEngine.totalDailyNetProfit(gameState);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (gameState.lastOfflineNetProfit != 0)
          Card(
            color: Colors.amber.shade100,
            child: ListTile(
              leading: const Icon(Icons.nightlight_round),
              title: Text(
                'Çevrimdışı Kazanç: ${gameState.lastOfflineNetProfit} ₺',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              trailing: IconButton(
                icon: const Icon(Icons.close),
                onPressed: controller.clearOfflineBanner,
              ),
            ),
          ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Şirket Özeti',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Text('Kasa: ${gameState.cash} ₺'),
                Text('İtibar Seviyesi: ${gameState.reputationLevel} '
                    '(${gameState.reputationProgressInLevel}/100)'),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: gameState.reputationProgressInLevel / 100,
                ),
                const SizedBox(height: 10),
                Text('Günlük Tahmini Net Kâr: $dailyNet ₺'),
                Text('Araç Sayısı: ${gameState.vehicles.length}'),
                Text('Çalışan Sayısı: ${gameState.employees.length}'),
                Text('Şube Sayısı: ${gameState.branches.length}'),
                const SizedBox(height: 12),
                FilledButton.tonalIcon(
                  onPressed: () {
                    final net = controller.simulateOneDay();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('1 oyun günü simüle edildi: $net ₺'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.fast_forward),
                  label: const Text('1 Gün İlerlet (Ekonomi Testi)'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tamamlanan Sürüş Görevleri',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text('Taksi: ${gameState.completedTaxiJobs}'),
                Text('Kurye: ${gameState.completedCourierJobs}'),
                Text('Araç Teslimi: ${gameState.completedRentalJobs}'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'İstanbul Semt Durumu',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ...IstanbulData.districts.map((d) {
                  final open =
                      gameState.reputationLevel >= d.requiredReputationLevel;
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      open ? Icons.check_circle : Icons.lock_outline,
                      color: open ? Colors.green : Colors.grey,
                    ),
                    title: Text(d.name),
                    subtitle: Text(
                      open
                          ? 'Açık (Kira: ${d.dailyRent} ₺)'
                          : 'Kilitli (İtibar Sv. ${d.requiredReputationLevel})',
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
