import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/istanbul_data.dart';
import '../models/branch.dart';
import '../models/game_state.dart';
import '../services/economy_engine.dart';
import '../state/game_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/adaptive_ui.dart';
import '../widgets/game_components.dart';

class BranchesScreen extends ConsumerWidget {
  const BranchesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameState = ref.watch(gameControllerProvider);
    final controller = ref.read(gameControllerProvider.notifier);

    return ListView(
      padding: const EdgeInsets.all(AppTheme.space16),
      children: [
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () => _showOpenBranchSheet(context, ref),
            icon: const Icon(Icons.add_business_rounded),
            label: const Text('Yeni Şube Aç'),
          ),
        ),
        const SizedBox(height: AppTheme.space16),
        if (gameState.branches.isEmpty) ...[
          const StatusStateCard(
            kind: StatusKind.empty,
            title: 'Henüz aktif şuben yok',
            message:
                'Sürüş görevlerinden sermaye ve itibar biriktirip ilk şubeni açabilirsin.',
          ),
          const SizedBox(height: AppTheme.space16),
          _BranchRequirementsCard(gameState: gameState),
        ],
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
          final upgradeCost = branch.level * 10000;
          final canUpgrade = gameState.cash >= upgradeCost;

          return Padding(
            padding: const EdgeInsets.only(bottom: AppTheme.space16),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.space16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${district.name} • ${branch.type.label}',
                            style: AppTheme.cardTitle,
                          ),
                        ),
                        StatBadge(
                          icon: Icons.layers_rounded,
                          color: AppTheme.accentOrange,
                          text: 'Sv. ${branch.level}',
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTheme.space12Value),
                    Wrap(
                      spacing: AppTheme.space16,
                      runSpacing: AppTheme.space4,
                      children: [
                        Text(
                          'Talep: ${forecast.dailyDemand}/gün',
                          style: AppTheme.body,
                        ),
                        Text(
                          'Kapasite: ${forecast.dailyCapacity}/gün',
                          style: AppTheme.body,
                        ),
                        Text(
                          'Araç: ${branchVehicles.length} • Çalışan: ${branchEmployees.length}',
                          style: AppTheme.body,
                        ),
                      ],
                    ),
                    const Divider(),
                    _FinanceRow(
                      label: 'Tahmini Günlük Gelir',
                      value: '+${forecast.estimatedRevenue} ₺',
                      color: AppTheme.moneyGreen,
                    ),
                    const SizedBox(height: AppTheme.space4),
                    _FinanceRow(
                      label: 'Giderler (Maaş/Bakım/Kira)',
                      value: '-${forecast.totalExpense} ₺',
                      color: AppTheme.textSecondary,
                    ),
                    const SizedBox(height: AppTheme.space4),
                    _FinanceRow(
                      label: 'Günlük Net Kâr',
                      value: '${forecast.netProfit} ₺',
                      color: forecast.netProfit >= 0
                          ? AppTheme.moneyGreen
                          : AppTheme.dangerRed,
                    ),
                    if (branchEmployees.isNotEmpty) ...[
                      const Divider(),
                      const Text('Şube Çalışanları', style: AppTheme.cardTitle),
                      const SizedBox(height: AppTheme.space8),
                      ...branchEmployees.map(
                        (emp) => Padding(
                          padding: const EdgeInsets.only(bottom: AppTheme.space8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${emp.name} (${emp.tier.label})',
                                      style: AppTheme.body.copyWith(
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      'Hız:${emp.speed} Dikkat:${emp.care} İlişki:${emp.hospitality} • ${emp.dailySalary} ₺/gün',
                                      style: AppTheme.label,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.person_remove_outlined,
                                  color: AppTheme.dangerRed,
                                ),
                                tooltip: 'İşten Çıkar',
                                onPressed: () async {
                                  final ok = await showAdaptiveConfirmDialog(
                                    context,
                                    title: 'Çalışanı Çıkar',
                                    message:
                                        '${emp.name} şubeden çıkarılsın mı?',
                                    confirmLabel: 'Çıkar',
                                    isDestructive: true,
                                  );
                                  if (ok) {
                                    controller.fireEmployee(emp.id);
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const Divider(),
                    Wrap(
                      spacing: AppTheme.space8,
                      runSpacing: AppTheme.space8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () =>
                              _showHireSheet(context, ref, branch.id),
                          icon: const Icon(Icons.person_add_outlined, size: 18),
                          label: const Text('Çalışan Al'),
                        ),
                        OutlinedButton.icon(
                          onPressed: canUpgrade
                              ? () => controller.upgradeBranch(branch.id)
                              : null,
                          icon: const Icon(Icons.upgrade_rounded, size: 18),
                          label: Text('Yükselt ($upgradeCost ₺)'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () =>
                              _showMoveBranchPicker(context, ref, branch),
                          icon: const Icon(
                            Icons.drive_file_move_outlined,
                            size: 18,
                          ),
                          label: const Text('Taşı (4.000 ₺)'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final ok = await showAdaptiveConfirmDialog(
                              context,
                              title: 'Şubeyi Kapat',
                              message:
                                  'Açılış bedelinin %50\'si iade edilir ve bağlı araç/çalışanlar serbest kalır.',
                              confirmLabel: 'Kapat',
                              isDestructive: true,
                            );
                            if (ok) {
                              controller.closeBranch(branch.id);
                            }
                          },
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: AppTheme.dangerRed,
                          ),
                          label: const Text('Kapat (%50 İade)'),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTheme.space12Value),
                    DropdownButtonFormField<SalaryPolicy>(
                      initialValue: branch.salaryPolicy,
                      decoration: InputDecoration(
                        labelText: 'Maaş Politikası',
                        filled: true,
                        fillColor: AppTheme.bgElevated,
                        border: OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusSmall),
                          borderSide: const BorderSide(
                            color: AppTheme.borderSubtle,
                          ),
                        ),
                      ),
                      items: SalaryPolicy.values
                          .map(
                            (p) => DropdownMenuItem(
                              value: p,
                              child: Text(p.label),
                            ),
                          )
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
            ),
          );
        }),
      ],
    );
  }

  Future<void> _showMoveBranchPicker(
    BuildContext context,
    WidgetRef ref,
    Branch branch,
  ) async {
    final otherDistricts = IstanbulData.districts
        .where((d) => d.id != branch.districtId)
        .toList();
    final targetId = await showAdaptiveActionPicker<String>(
      context,
      title: 'Şubeyi Başka İlçeye Taşı',
      subtitle: 'Taşıma bedeli: 4.000 ₺',
      options: otherDistricts
          .map(
            (d) => AdaptiveSheetOption<String>(
              value: d.id,
              title: d.name,
              subtitle:
                  'Kira: ${d.dailyRent} ₺/gün • Sv. ${d.requiredReputationLevel}',
              icon: Icons.location_on_outlined,
            ),
          )
          .toList(),
    );
    if (targetId == null || !context.mounted) return;
    final err = ref
        .read(gameControllerProvider.notifier)
        .moveBranch(branch.id, targetId);
    final movedDistrict = IstanbulData.districtById(targetId);
    showAppMessage(
      context,
      err ?? 'Şube ${movedDistrict.name} ilçesine taşındı.',
    );
  }

  void _showOpenBranchSheet(BuildContext context, WidgetRef ref) {
    String selectedDistrict = IstanbulData.districts.first.id;
    BusinessType selectedType = BusinessType.courier;

    showAdaptiveFormSheet(
      context,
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

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppTheme.space16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Yeni Şube Aç', style: AppTheme.screenTitle),
                const SizedBox(height: AppTheme.space16),
                DropdownButtonFormField<String>(
                  initialValue: selectedDistrict,
                  decoration: const InputDecoration(labelText: 'İlçe'),
                  items: IstanbulData.districts
                      .map(
                        (d) => DropdownMenuItem(
                          value: d.id,
                          child: Text(
                            '${d.name} (Kira: ${d.dailyRent} ₺, Sv.${d.requiredReputationLevel})',
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setModalState(() => selectedDistrict = val);
                    }
                  },
                ),
                const SizedBox(height: AppTheme.space12Value),
                DropdownButtonFormField<BusinessType>(
                  initialValue: selectedType,
                  decoration: const InputDecoration(labelText: 'İşletme Türü'),
                  items: BusinessType.values
                      .map(
                        (t) => DropdownMenuItem(
                          value: t,
                          child: Text(t.label),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setModalState(() => selectedType = val);
                    }
                  },
                ),
                const SizedBox(height: AppTheme.space16),
                Text('Açılış Bedeli: ${req.openingCost} ₺', style: AppTheme.amountLarge),
                const SizedBox(height: AppTheme.space4),
                Text(
                  'Gerekli İtibar: Sv. ${req.requiredReputationLevel} '
                  '(İlçe için Sv. ${district.requiredReputationLevel})',
                  style: AppTheme.body,
                ),
                Text(
                  'Gerekli Sürüş Görevi: ${req.requiredCompletedJobs}',
                  style: AppTheme.body,
                ),
                Text(
                  'Bölge Talebi: ${previewForecast.dailyDemand} iş/gün • '
                  'Kira: ${previewForecast.rentExpense} ₺/gün',
                  style: AppTheme.label.copyWith(color: AppTheme.accentOrange),
                ),
                const SizedBox(height: AppTheme.space16),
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
                      showAppMessage(context, err ?? 'Şube açıldı!');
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
    showAdaptiveFormSheet(
      context,
      builder: (ctx) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(AppTheme.space16),
        children: [
          const Text(
            'Çalışan Adayları (İşe alım: 500 ₺)',
            style: AppTheme.cardTitle,
          ),
          const SizedBox(height: AppTheme.space12Value),
          ...IstanbulData.hiringCandidates.map((cand) {
            final canHire = ref.read(gameControllerProvider).cash >= 500;
            return Padding(
              padding: const EdgeInsets.only(bottom: AppTheme.space12Value),
              child: Card(
                color: AppTheme.bgElevated,
                child: Padding(
                  padding: const EdgeInsets.all(AppTheme.space12Value),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${cand.name} (${cand.tier.label})',
                              style: AppTheme.cardTitle,
                            ),
                          ),
                          Text(
                            '${cand.dailySalary} ₺/gün',
                            style: AppTheme.amountLabel,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTheme.space4),
                      Text(
                        'Hız: ${cand.speed} • Dikkat: ${cand.care} • İlişki: ${cand.hospitality}',
                        style: AppTheme.body,
                      ),
                      const SizedBox(height: AppTheme.space8),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: canHire
                              ? () {
                                  final err = ref
                                      .read(gameControllerProvider.notifier)
                                      .hireEmployee(cand, branchId);
                                  Navigator.of(ctx).pop();
                                  showAppMessage(
                                    context,
                                    err ?? '${cand.name} işe alındı!',
                                  );
                                }
                              : null,
                          child: Text(
                            canHire ? 'İşe Al (500 ₺)' : 'Yetersiz Bakiye',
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
      ),
    );
  }
}

class _BranchRequirementsCard extends StatelessWidget {
  final GameState gameState;

  const _BranchRequirementsCard({required this.gameState});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Şube Açılış Şartları', style: AppTheme.cardTitle),
            const SizedBox(height: AppTheme.space12Value),
            ...IstanbulData.branchRequirements.values.map((req) {
              final doneJobs = switch (req.type) {
                BusinessType.courier => gameState.completedCourierJobs,
                BusinessType.taxi => gameState.completedTaxiJobs,
                BusinessType.rental => gameState.completedRentalJobs,
              };
              final repOk =
                  gameState.reputationLevel >= req.requiredReputationLevel;
              final jobOk = doneJobs >= req.requiredCompletedJobs;
              final cashOk = gameState.cash >= req.openingCost;
              final allOk = repOk && jobOk && cashOk;

              return Padding(
                padding: const EdgeInsets.only(bottom: AppTheme.space12Value),
                child: Container(
                  padding: const EdgeInsets.all(AppTheme.space12Value),
                  decoration: BoxDecoration(
                    color: AppTheme.bgElevated,
                    borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                    border: Border.all(
                      color: allOk
                          ? AppTheme.moneyGreen.withValues(alpha: 0.5)
                          : AppTheme.borderSubtle,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            allOk
                                ? Icons.check_circle_rounded
                                : Icons.lock_outline_rounded,
                            size: 18,
                            color: allOk
                                ? AppTheme.moneyGreen
                                : AppTheme.accentOrange,
                          ),
                          const SizedBox(width: AppTheme.space8),
                          Expanded(
                            child: Text(
                              req.type.label,
                              style: AppTheme.cardTitle,
                            ),
                          ),
                          Text(
                            '${req.openingCost} ₺',
                            style: AppTheme.amountLarge.copyWith(
                              color: cashOk
                                  ? AppTheme.moneyGreen
                                  : AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTheme.space8),
                      Text(
                        'İtibar: Sv. ${gameState.reputationLevel}/${req.requiredReputationLevel} • '
                        'Görev: $doneJobs/${req.requiredCompletedJobs}',
                        style: AppTheme.label.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _FinanceRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _FinanceRow({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label, style: AppTheme.body)),
        Text(
          value,
          style: AppTheme.body.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
