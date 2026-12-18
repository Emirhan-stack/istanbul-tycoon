import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/istanbul_data.dart';
import '../state/game_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/adaptive_ui.dart';
import '../widgets/game_components.dart';
import '../widgets/game_illustrations.dart';
import 'driving_screen.dart';

class JobsScreen extends ConsumerStatefulWidget {
  final String? selectedDistrictFilter;

  const JobsScreen({super.key, this.selectedDistrictFilter});

  @override
  ConsumerState<JobsScreen> createState() => _JobsScreenState();
}

class _JobsScreenState extends ConsumerState<JobsScreen> {
  String? _activeFilter;

  @override
  void initState() {
    super.initState();
    _activeFilter = widget.selectedDistrictFilter;
  }

  @override
  void didUpdateWidget(covariant JobsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedDistrictFilter != oldWidget.selectedDistrictFilter) {
      _activeFilter = widget.selectedDistrictFilter;
    }
  }

  @override
  Widget build(BuildContext context) {
    final gameState = ref.watch(gameControllerProvider);
    final jobs = IstanbulData.generateJobs(districtFilter: _activeFilter);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(
            AppTheme.space16,
            AppTheme.space16,
            AppTheme.space16,
            AppTheme.space8,
          ),
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: AppTheme.space8),
                child: ChoiceChip(
                  label: const Text('Tümü'),
                  selected: _activeFilter == null,
                  onSelected: (_) => setState(() => _activeFilter = null),
                ),
              ),
              ...IstanbulData.districts.map((d) {
                return Padding(
                  padding: const EdgeInsets.only(right: AppTheme.space8),
                  child: ChoiceChip(
                    label: Text(d.name),
                    selected: _activeFilter == d.id,
                    onSelected: (_) => setState(() => _activeFilter = d.id),
                  ),
                );
              }),
            ],
          ),
        ),
        Expanded(
          child: jobs.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppTheme.space16),
                    child: StatusStateCard(
                      kind: StatusKind.empty,
                      title: 'Bu ilçede görev bulunamadı',
                      message:
                          'Diğer ilçelerdeki görevleri görmek için filtreyi temizle.',
                      actionLabel: 'Tüm Görevleri Göster',
                      onAction: () => setState(() => _activeFilter = null),
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(AppTheme.space16),
                  itemCount: jobs.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppTheme.space16),
                  itemBuilder: (context, index) {
                    final job = jobs[index];
                    final district = IstanbulData.districtById(job.districtId);
                    final districtUnlocked = gameState.reputationLevel >=
                        district.requiredReputationLevel;

                    return GlassCard(
                      borderColor: districtUnlocked
                          ? AppTheme.borderSubtle
                          : AppTheme.borderSubtle.withValues(alpha: 0.45),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Ödül üstte (yeşil kalın tutar + itibar + ilçe)
                          Wrap(
                            spacing: AppTheme.space8,
                            runSpacing: AppTheme.space8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                '+${job.baseReward} ₺',
                                style: AppTheme.amountLarge,
                              ),
                              Text(
                                '+${job.baseReputation} İtibar',
                                style: AppTheme.label.copyWith(
                                  color: AppTheme.accentOrange,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppTheme.space8,
                                  vertical: AppTheme.space4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.bgElevated,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: AppTheme.borderSubtle,
                                  ),
                                ),
                                child: Text(
                                  '${district.name} • ${job.type.label}',
                                  style: AppTheme.label.copyWith(
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppTheme.space12Value),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              JobTypeEmblem(type: job.type),
                              const SizedBox(width: AppTheme.space12Value),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(job.title, style: AppTheme.cardTitle),
                                    const SizedBox(height: AppTheme.space4),
                                    Text(
                                      job.routeDescription,
                                      style: AppTheme.body,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppTheme.space16),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: districtUnlocked
                                  ? () {
                                      Navigator.of(context).push(
                                        adaptivePageRoute<void>(
                                          context,
                                          builder: (_) =>
                                              DrivingScreen(job: job),
                                        ),
                                      );
                                    }
                                  : null,
                              icon: Icon(
                                districtUnlocked
                                    ? Icons.route_rounded
                                    : Icons.lock_outline_rounded,
                              ),
                              label: Text(
                                districtUnlocked
                                    ? 'Sürüşe Başla'
                                    : 'Kilitli (İtibar Sv. ${district.requiredReputationLevel} Gerekli)',
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
