import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/istanbul_data.dart';
import '../models/job_offer.dart';
import '../state/game_controller.dart';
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
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: const Text('Tümü'),
                  selected: _activeFilter == null,
                  onSelected: (_) => setState(() => _activeFilter = null),
                ),
              ),
              ...IstanbulData.districts.map((d) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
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
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: jobs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final job = jobs[index];
              final district = IstanbulData.districtById(job.districtId);
              final districtUnlocked =
                  gameState.reputationLevel >= district.requiredReputationLevel;

              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Chip(
                            label: Text(job.type.label),
                            visualDensity: VisualDensity.compact,
                          ),
                          Text(
                            district.name,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        job.title,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(job.routeDescription),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '~${job.baseReward} ₺ • +${job.baseReputation} İtibar',
                            style: const TextStyle(
                              color: Colors.green,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          FilledButton.icon(
                            onPressed: districtUnlocked
                                ? () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => DrivingScreen(job: job),
                                      ),
                                    );
                                  }
                                : null,
                            icon: Icon(districtUnlocked
                                ? Icons.play_arrow
                                : Icons.lock),
                            label: Text(
                              districtUnlocked
                                  ? 'Sürüşe Başla'
                                  : 'Sv. ${district.requiredReputationLevel}',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
