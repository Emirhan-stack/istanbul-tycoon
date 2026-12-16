import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/istanbul_data.dart';
import '../services/economy_engine.dart';
import '../state/game_controller.dart';

class GarageScreen extends ConsumerWidget {
  const GarageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameState = ref.watch(gameControllerProvider);
    final controller = ref.read(gameControllerProvider.notifier);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Mevcut Araçların (${gameState.vehicles.length})',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ...gameState.vehicles.map((vehicle) {
          final repairCost = EconomyEngine.repairCost(vehicle);
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        vehicle.name,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      Text(vehicle.vehicleClass.label),
                    ],
                  ),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: vehicle.condition / 100,
                    color: vehicle.needsMaintenance ? Colors.red : Colors.green,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Kondisyon: %${vehicle.condition} • '
                          'Bakım: ${vehicle.dailyMaintenance} ₺/gün'),
                      OutlinedButton(
                        onPressed: repairCost > 0
                            ? () {
                                final err = controller.repairVehicle(vehicle.id);
                                if (err != null && context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(err)),
                                  );
                                }
                              }
                            : null,
                        child: Text(repairCost > 0
                            ? 'Onar ($repairCost ₺)'
                            : 'Tam Sağlam'),
                      ),
                    ],
                  ),
                  if (gameState.branches.isNotEmpty) ...[
                    const Divider(),
                    DropdownButton<String?>(
                      isExpanded: true,
                      value: vehicle.assignedBranchId,
                      hint: const Text('Şubeye Ata (Serbest)'),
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
        const SizedBox(height: 20),
        Text(
          'Araç Galerisi',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ...IstanbulData.vehicleCatalog.map((tpl) {
          return Card(
            child: ListTile(
              title: Text(tpl.name),
              subtitle: Text(
                '${tpl.vehicleClass.label} • Bakım: ${tpl.dailyMaintenance} ₺/gün',
              ),
              trailing: FilledButton(
                onPressed: () {
                  final err = controller.buyVehicle(tpl);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(err ?? '${tpl.name} satın alındı!'),
                      ),
                    );
                  }
                },
                child: Text('${tpl.price} ₺'),
              ),
            ),
          );
        }),
      ],
    );
  }
}
