import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/istanbul_data.dart';
import '../services/economy_engine.dart';
import '../state/game_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/adaptive_ui.dart';
import '../widgets/game_components.dart';
import '../widgets/game_illustrations.dart';

class SummaryScreen extends ConsumerWidget {
  const SummaryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameState = ref.watch(gameControllerProvider);
    final controller = ref.read(gameControllerProvider.notifier);
    final dailyNet = EconomyEngine.totalDailyNetProfit(gameState);

    return ListView(
      padding: const EdgeInsets.all(AppTheme.space16),
      children: [
        if (gameState.lastOfflineNetProfit != 0)
          Padding(
            padding: const EdgeInsets.only(bottom: AppTheme.space16),
            child: GlassCard(
              borderColor: AppTheme.moneyGreen.withValues(alpha: 0.45),
              child: Row(
                children: [
                  const Icon(
                    Icons.nightlight_round,
                    color: AppTheme.accentAmber,
                  ),
                  const SizedBox(width: AppTheme.space12Value),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Çevrimdışı Kazanç', style: AppTheme.label),
                        Text(
                          '${gameState.lastOfflineNetProfit} ₺',
                          style: AppTheme.amountLarge,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    tooltip: 'Kapat',
                    onPressed: controller.clearOfflineBanner,
                  ),
                ],
              ),
            ),
          ),

        // Hero Şirket Kartı (İstanbul silüetli)
        GlassCard(
          gradient: AppTheme.heroCardGradient,
          borderColor: AppTheme.accentOrange.withValues(alpha: 0.4),
          padding: EdgeInsets.zero,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radiusCard),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppTheme.space16,
                    AppTheme.space16,
                    AppTheme.space16,
                    AppTheme.space8,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Şirket Özeti', style: AppTheme.screenTitle),
                      const SizedBox(height: AppTheme.space4),
                      Text(
                        'Toplam Kasa: ${gameState.cash} ₺',
                        style: AppTheme.amountLarge,
                      ),
                    ],
                  ),
                ),
                const IstanbulSkylineStrip(height: 52),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppTheme.space16),

        _TwoColumnStatRow(
          leftTitle: 'Kasa',
          leftValue: '${gameState.cash} ₺',
          leftColor: AppTheme.moneyGreen,
          leftIsAmount: true,
          rightTitle: 'Günlük Net Kâr',
          rightValue: '$dailyNet ₺',
          rightColor: dailyNet >= 0 ? AppTheme.moneyGreen : AppTheme.dangerRed,
          rightIsAmount: true,
        ),
        const SizedBox(height: AppTheme.space8),
        _TwoColumnStatRow(
          leftTitle: 'İtibar Seviyesi',
          leftValue: 'Sv. ${gameState.reputationLevel}',
          leftColor: AppTheme.accentOrange,
          rightTitle: 'Filo ve Ekip',
          rightValue:
              '${gameState.vehicles.length} Araç • ${gameState.employees.length} Kişi',
          rightColor: AppTheme.textPrimary,
        ),
        const SizedBox(height: AppTheme.space16),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('İtibar İlerlemesi', style: AppTheme.cardTitle),
                  ),
                  Text(
                    '${gameState.reputationProgressInLevel}/100',
                    style: AppTheme.label.copyWith(color: AppTheme.accentAmber),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.space12Value),
              ConditionBar(
                progress: gameState.reputationProgressInLevel / 100,
                color: AppTheme.accentOrange,
                height: 10,
              ),
              if (kDebugMode) ...[
                const SizedBox(height: AppTheme.space16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      final net = controller.simulateOneDay();
                      showAppMessage(
                        context,
                        '1 oyun günü simüle edildi: $net ₺',
                      );
                    },
                    icon: const Icon(Icons.fast_forward_rounded),
                    label: const Text('1 Gün İlerlet (Ekonomi Testi)'),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppTheme.space16),
        const Text('Tamamlanan Görevler', style: AppTheme.cardTitle),
        const SizedBox(height: AppTheme.space8),
        _TwoColumnStatRow(
          leftTitle: 'Taksi & Kurye',
          leftValue:
              '${gameState.completedTaxiJobs} Taksi • ${gameState.completedCourierJobs} Kurye',
          leftColor: AppTheme.textPrimary,
          rightTitle: 'Kiralık Teslim & Şube',
          rightValue:
              '${gameState.completedRentalJobs} Teslim • ${gameState.branches.length} Şube',
          rightColor: AppTheme.textPrimary,
        ),
        const SizedBox(height: AppTheme.space16),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('İstanbul İlçeleri', style: AppTheme.cardTitle),
              const SizedBox(height: AppTheme.space12Value),
              ...IstanbulData.districts.map((d) {
                final open =
                    gameState.reputationLevel >= d.requiredReputationLevel;
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppTheme.space8),
                  child: Row(
                    children: [
                      Icon(
                        open
                            ? Icons.check_circle_rounded
                            : Icons.lock_outline_rounded,
                        size: 20,
                        color: open ? AppTheme.moneyGreen : AppTheme.textMuted,
                      ),
                      const SizedBox(width: AppTheme.space12Value),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              d.name,
                              style: AppTheme.body.copyWith(
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            Text(
                              open
                                  ? 'Açık • Kira: ${d.dailyRent} ₺/gün'
                                  : 'Kilitli • İtibar Sv. ${d.requiredReputationLevel} gerekli',
                              style: AppTheme.label,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }
}

class _TwoColumnStatRow extends StatelessWidget {
  final String leftTitle;
  final String leftValue;
  final Color leftColor;
  final bool leftIsAmount;
  final String rightTitle;
  final String rightValue;
  final Color rightColor;
  final bool rightIsAmount;

  const _TwoColumnStatRow({
    required this.leftTitle,
    required this.leftValue,
    required this.leftColor,
    this.leftIsAmount = false,
    required this.rightTitle,
    required this.rightValue,
    required this.rightColor,
    this.rightIsAmount = false,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _StatGridCard(
              title: leftTitle,
              value: leftValue,
              color: leftColor,
              isAmount: leftIsAmount,
            ),
          ),
          const SizedBox(width: AppTheme.space8),
          Expanded(
            child: _StatGridCard(
              title: rightTitle,
              value: rightValue,
              color: rightColor,
              isAmount: rightIsAmount,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatGridCard extends StatelessWidget {
  final String title;
  final String value;
  final Color color;
  final bool isAmount;

  const _StatGridCard({
    required this.title,
    required this.value,
    required this.color,
    this.isAmount = false,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: AppTheme.label),
          const SizedBox(height: AppTheme.space8),
          Text(
            value,
            style: (isAmount ? AppTheme.amountLarge : AppTheme.cardTitle)
                .copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
