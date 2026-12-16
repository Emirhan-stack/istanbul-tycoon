import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/istanbul_data.dart';
import '../models/branch.dart';
import '../services/economy_engine.dart';
import '../state/game_controller.dart';

class BranchesScreen extends ConsumerWidget {
  const BranchesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameState = ref.watch(gameControllerProvider);
    final controller = ref.read(gameControllerProvider.notifier);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        FilledButton.icon(
          onPressed: () => _showOpenBranchSheet(context, ref),
          icon: const Icon(Icons.add_business),
          label: const Text('Yeni Şube Aç'),
        ),
        const SizedBox(height: 16),
        if (gameState.branches.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Henüz bir şuben yok. İlk hedefin: Kadıköy\'de Kurye Şubesi açmak '
                '(18.000 ₺, İtibar Sv. 3 ve 2 kurye görevi).',
              ),
            ),
          ),
        ...gameState.branches.map((branch) {
          final district = IstanbulData.districtById(branch.districtId);
          final forecast = EconomyEngine.forecastBranch(
            branch: branch,
            allVehicles: gameState.vehicles,
            allEmployees: gameState.employees,
            reputationLevel: gameState.reputationLevel,
          );
          final branchEmployees = gameState.employees
              .where((e) => e.assignedBranchId == branch.id)
              .toList();
          final branchVehicles = gameState.vehicles
              .where((v) => v.assignedBranchId == branch.id)
              .toList();

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${district.name} • ${branch.type.label}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      Chip(label: Text('Sv. ${branch.level}')),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('Talep: ${forecast.dailyDemand} iş/gün • '
                      'Kapasite: ${forecast.dailyCapacity} iş/gün'),
                  Text('Araç: ${branchVehicles.length} • '
                      'Çalışan: ${branchEmployees.length}'),
                  const Divider(height: 16),
                  Text('Tahmini Gelir: +${forecast.estimatedRevenue} ₺/gün'),
                  Text('Giderler (Maaş/Bakım/Kira): -${forecast.totalExpense} ₺/gün'),
                  Text(
                    'Günlük Net Kâr: ${forecast.netProfit} ₺',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: forecast.netProfit >= 0 ? Colors.green : Colors.red,
                    ),
                  ),
                  if (branchEmployees.isNotEmpty) ...[
                    const Divider(height: 16),
                    const Text(
                      'Şube Çalışanları',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    ...branchEmployees.map(
                      (emp) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text('${emp.name} (${emp.tier.label})'),
                        subtitle: Text(
                          'Hız:${emp.speed} Dikkat:${emp.care} İlişki:${emp.hospitality} • '
                          '${emp.dailySalary} ₺/gün',
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.person_remove,
                              color: Colors.redAccent),
                          tooltip: 'İşten Çıkar',
                          onPressed: () => controller.fireEmployee(emp.id),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () =>
                            _showHireSheet(context, ref, branch.id),
                        icon: const Icon(Icons.person_add, size: 18),
                        label: const Text('Çalışan Al'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => controller.upgradeBranch(branch.id),
                        icon: const Icon(Icons.upgrade, size: 18),
                        label: Text('Yükselt (${branch.level * 10000} ₺)'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () =>
                            _showMoveBranchDialog(context, ref, branch),
                        icon: const Icon(Icons.drive_file_move, size: 18),
                        label: const Text('Taşı (4.000 ₺)'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => controller.closeBranch(branch.id),
                        icon: const Icon(Icons.close,
                            size: 18, color: Colors.redAccent),
                        label: const Text('Kapat (%50 İade)'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  DropdownButton<SalaryPolicy>(
                    isExpanded: true,
                    value: branch.salaryPolicy,
                    items: SalaryPolicy.values
                        .map((p) => DropdownMenuItem(
                              value: p,
                              child: Text('Maaş Politikası: ${p.label}'),
                            ))
                        .toList(),
                    onChanged: (p) {
                      if (p != null) {
                        controller.updateSalaryPolicy(branch.id, p);
                      }
                    },
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  void _showMoveBranchDialog(
    BuildContext context,
    WidgetRef ref,
    Branch branch,
  ) {
    final otherDistricts = IstanbulData.districts
        .where((d) => d.id != branch.districtId)
        .toList();
    showDialog<void>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Şubeyi Başka Semte Taşı (4.000 ₺)'),
        children: otherDistricts.map((d) {
          return SimpleDialogOption(
            onPressed: () {
              final err = ref
                  .read(gameControllerProvider.notifier)
                  .moveBranch(branch.id, d.id);
              Navigator.of(ctx).pop();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(err ?? 'Şube ${d.name} semtine taşındı.')),
                );
              }
            },
            child: Text('${d.name} (Kira: ${d.dailyRent} ₺ • Sv. ${d.requiredReputationLevel})'),
          );
        }).toList(),
      ),
    );
  }

  void _showOpenBranchSheet(BuildContext context, WidgetRef ref) {
    String selectedDistrict = IstanbulData.districts.first.id;
    BusinessType selectedType = BusinessType.courier;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final req = IstanbulData.branchRequirements[selectedType]!;
          final district = IstanbulData.districtById(selectedDistrict);
          final state = ref.read(gameControllerProvider);
          final previewForecast = EconomyEngine.forecastBranch(
            branch: Branch(
              id: 'preview',
              districtId: selectedDistrict,
              type: selectedType,
            ),
            allVehicles: const [],
            allEmployees: const [],
            reputationLevel: state.reputationLevel,
          );

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Yeni Şube Aç',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedDistrict,
                  decoration: const InputDecoration(labelText: 'Semt'),
                  items: IstanbulData.districts
                      .map((d) => DropdownMenuItem(
                            value: d.id,
                            child: Text(
                              '${d.name} (Kira: ${d.dailyRent} ₺, Sv.${d.requiredReputationLevel})',
                            ),
                          ))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setModalState(() => selectedDistrict = val);
                    }
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<BusinessType>(
                  initialValue: selectedType,
                  decoration: const InputDecoration(labelText: 'İşletme Türü'),
                  items: BusinessType.values
                      .map((t) => DropdownMenuItem(
                            value: t,
                            child: Text(t.label),
                          ))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setModalState(() => selectedType = val);
                    }
                  },
                ),
                const SizedBox(height: 12),
                Text('Açılış Bedeli: ${req.openingCost} ₺'),
                Text('Gerekli İtibar: Sv. ${req.requiredReputationLevel} '
                    '(Semt için Sv. ${district.requiredReputationLevel})'),
                Text('Gerekli Sürüş Görevi: ${req.requiredCompletedJobs}'),
                Text(
                  'Bölge Talebi: ${previewForecast.dailyDemand} iş/gün • '
                  'Kira: ${previewForecast.rentExpense} ₺/gün',
                  style: const TextStyle(color: Colors.amber),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      final err =
                          ref.read(gameControllerProvider.notifier).openBranch(
                                districtId: selectedDistrict,
                                type: selectedType,
                              );
                      Navigator.of(ctx).pop();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(err ?? 'Şube açıldı!'),
                          ),
                        );
                      }
                    },
                    child: const Text('Şubeyi Kur'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showHireSheet(BuildContext context, WidgetRef ref, String branchId) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Çalışan Adayları (İşe alım ücreti: 500 ₺)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          ...IstanbulData.hiringCandidates.map((cand) {
            return Card(
              child: ListTile(
                title: Text('${cand.name} (${cand.tier.label})'),
                subtitle: Text(
                  'Hız: ${cand.speed} • Dikkat: ${cand.care} • İlişki: ${cand.hospitality}\n'
                  'Maaş: ${cand.dailySalary} ₺/gün',
                ),
                trailing: FilledButton(
                  onPressed: () {
                    final err = ref
                        .read(gameControllerProvider.notifier)
                        .hireEmployee(cand, branchId);
                    Navigator.of(ctx).pop();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(err ?? '${cand.name} işe alındı!'),
                        ),
                      );
                    }
                  },
                  child: const Text('İşe Al'),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
