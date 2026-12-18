import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/istanbul_data.dart';
import '../services/economy_engine.dart';
import '../state/game_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/adaptive_ui.dart';
import '../widgets/game_components.dart';
import '../widgets/game_illustrations.dart';

class GarageScreen extends ConsumerWidget {
  const GarageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameState = ref.watch(gameControllerProvider);
    final controller = ref.read(gameControllerProvider.notifier);

    return ListView(
      padding: const EdgeInsets.all(AppTheme.space16),
      children: [
        Text(
          'Mevcut Araçların (${gameState.vehicles.length})',
          style: AppTheme.cardTitle,
        ),
        const SizedBox(height: AppTheme.space12Value),
        if (gameState.vehicles.isEmpty)
          const StatusStateCard(
            kind: StatusKind.empty,
            title: 'Garajında araç yok',
            message:
                'Aşağıdaki galeriden ilk aracını satın alarak başlayabilirsin.',
          ),
        ...gameState.vehicles.map((vehicle) {
          final repairCost = EconomyEngine.repairCost(vehicle);
          final canRepair = repairCost > 0 && gameState.cash >= repairCost;
          final conditionColor = vehicle.needsMaintenance
              ? AppTheme.dangerRed
              : AppTheme.moneyGreen;

          return Padding(
            padding: const EdgeInsets.only(bottom: AppTheme.space16),
            child: GlassCard(
              borderColor: vehicle.needsMaintenance
                  ? AppTheme.dangerRed.withValues(alpha: 0.45)
                  : AppTheme.borderSubtle,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      VehicleIllustrationBadge(
                        vehicleClass: vehicle.vehicleClass,
                        templateId: vehicle.templateId,
                      ),
                      const SizedBox(width: AppTheme.space12Value),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: AppTheme.space8,
                              runSpacing: AppTheme.space4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(vehicle.name, style: AppTheme.cardTitle),
                                Text(
                                  vehicle.vehicleClass.label,
                                  style: AppTheme.label,
                                ),
                              ],
                            ),
                            const SizedBox(height: AppTheme.space4),
                            Text(
                              'Kondisyon: %${vehicle.condition} • Bakım: ${vehicle.dailyMaintenance} ₺/gün',
                              style: AppTheme.label.copyWith(
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.space12Value),
                  ConditionBar(
                    progress: vehicle.condition / 100,
                    color: conditionColor,
                    height: 9,
                  ),
                  const SizedBox(height: AppTheme.space12Value),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: canRepair
                          ? () {
                              final err = controller.repairVehicle(vehicle.id);
                              if (err != null) {
                                showAppMessage(context, err);
                              } else {
                                showAppMessage(
                                  context,
                                  '${vehicle.name} tamamen onarıldı.',
                                );
                              }
                            }
                          : null,
                      icon: Icon(
                        repairCost == 0
                            ? Icons.check_circle_outline_rounded
                            : Icons.build_outlined,
                      ),
                      label: Text(
                        repairCost == 0
                            ? 'Tam Sağlam'
                            : (canRepair
                                ? 'Onar ($repairCost ₺)'
                                : 'Yetersiz Bakiye ($repairCost ₺)'),
                      ),
                    ),
                  ),
                  if (gameState.branches.isNotEmpty) ...[
                    const Divider(),
                    const Text('Şube Ataması', style: AppTheme.label),
                    const SizedBox(height: AppTheme.space4),
                    DropdownButtonFormField<String?>(
                      initialValue: vehicle.assignedBranchId,
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('Serbest (Bireysel Sürüş)'),
                        ),
                        ...gameState.branches.map((b) {
                          final d = IstanbulData.districtById(b.districtId);
                          return DropdownMenuItem<String?>(
                            value: b.id,
                            child: Text('${d.name} - ${b.type.label}'),
                          );
                        }),
                      ],
                      onChanged: (branchId) {
                        controller.assignVehicleToBranch(vehicle.id, branchId);
                      },
                    ),
                  ],
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: AppTheme.space8),
        const Text('Araç Galerisi', style: AppTheme.cardTitle),
        const SizedBox(height: AppTheme.space12Value),
        ...IstanbulData.vehicleCatalog.map((tpl) {
          final canAfford = gameState.cash >= tpl.price;
          return Padding(
            padding: const EdgeInsets.only(bottom: AppTheme.space12Value),
            child: GlassCard(
              borderColor: canAfford
                  ? AppTheme.borderSubtle
                  : AppTheme.borderSubtle.withValues(alpha: 0.45),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      VehicleIllustrationBadge(
                        vehicleClass: tpl.vehicleClass,
                        templateId: tpl.templateId,
                      ),
                      const SizedBox(width: AppTheme.space12Value),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(tpl.name, style: AppTheme.cardTitle),
                            const SizedBox(height: 2),
                            Text(
                              '${tpl.vehicleClass.label} • Bakım: ${tpl.dailyMaintenance} ₺/gün',
                              style: AppTheme.label.copyWith(
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppTheme.space8),
                      Text(
                        '${tpl.price} ₺',
                        style: AppTheme.amountLarge.copyWith(
                          color: canAfford
                              ? AppTheme.moneyGreen
                              : AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.space12Value),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: canAfford
                          ? () {
                              final err = controller.buyVehicle(tpl);
                              showAppMessage(
                                context,
                                err ?? '${tpl.name} satın alındı!',
                              );
                            }
                          : null,
                      child: Text(
                        canAfford
                            ? 'Satın Al (${tpl.price} ₺)'
                            : 'Yetersiz Bakiye (${tpl.price} ₺)',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
