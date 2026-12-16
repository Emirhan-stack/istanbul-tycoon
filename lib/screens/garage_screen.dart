import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/istanbul_data.dart';
import '../services/economy_engine.dart';
import '../state/game_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/adaptive_ui.dart';
import '../widgets/game_components.dart';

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
        const SizedBox(height: AppTheme.space8),
        if (gameState.vehicles.isEmpty)
          const StatusStateCard(
            kind: StatusKind.empty,
            title: 'Garajında araç yok',
            message: 'Aşağıdaki galeriden ilk aracını satın alarak başlayabilirsin.',
          ),
        ...gameState.vehicles.map((vehicle) {
          final repairCost = EconomyEngine.repairCost(vehicle);
          final canRepair = repairCost > 0 && gameState.cash >= repairCost;
          final conditionColor = vehicle.needsMaintenance
              ? AppTheme.dangerRed
              : AppTheme.moneyGreen;

          return Padding(
            padding: const EdgeInsets.only(bottom: AppTheme.space16),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.space16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppTheme.space8,
                      runSpacing: AppTheme.space4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(vehicle.name, style: AppTheme.cardTitle),
                        Text(vehicle.vehicleClass.label, style: AppTheme.label),
                      ],
                    ),
                    const SizedBox(height: AppTheme.space8),
                    ConditionBar(
                      progress: vehicle.condition / 100,
                      color: conditionColor,
                    ),
                    const SizedBox(height: AppTheme.space8),
                    Wrap(
                      spacing: AppTheme.space16,
                      runSpacing: AppTheme.space4,
                      children: [
                        Text(
                          'Kondisyon: %${vehicle.condition}',
                          style: AppTheme.body,
                        ),
                        Text(
                          'Bakım: ${vehicle.dailyMaintenance} ₺/gün',
                          style: AppTheme.body,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTheme.space12Value),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: canRepair
                            ? () {
                                final err =
                                    controller.repairVehicle(vehicle.id);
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
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: AppTheme.bgElevated,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: AppTheme.space12Value,
                            vertical: AppTheme.space12Value,
                          ),
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusSmall),
                            borderSide: const BorderSide(
                              color: AppTheme.borderSubtle,
                            ),
                          ),
                        ),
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
                          controller.assignVehicleToBranch(
                            vehicle.id,
                            branchId,
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: AppTheme.space8),
        const Text('Araç Galerisi', style: AppTheme.cardTitle),
        const SizedBox(height: AppTheme.space8),
        ...IstanbulData.vehicleCatalog.map((tpl) {
          final canAfford = gameState.cash >= tpl.price;
          return Padding(
            padding: const EdgeInsets.only(bottom: AppTheme.space12Value),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.space16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(tpl.name, style: AppTheme.cardTitle),
                        ),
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
                    const SizedBox(height: AppTheme.space4),
                    Text(
                      '${tpl.vehicleClass.label} • Günlük Bakım: ${tpl.dailyMaintenance} ₺',
                      style: AppTheme.body,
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
            ),
          );
        }),
      ],
    );
  }
}
