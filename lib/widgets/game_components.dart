import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Üst barda ve özetlerde kullanılan kesilmeyen rozet.
class StatBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  final bool boldText;

  const StatBadge({
    super.key,
    required this.icon,
    required this.color,
    required this.text,
    this.boldText = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 36),
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.space8,
        vertical: AppTheme.space4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: AppTheme.space4),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.label.copyWith(
                color: color,
                fontWeight: boldText ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// İlk şube hedefini gösteren ince, açılıp kapanabilen ilerleme kartı.
class FirstBranchGoalCard extends StatefulWidget {
  final int reputationLevel;
  final int completedCourierJobs;
  final int cash;

  const FirstBranchGoalCard({
    super.key,
    required this.reputationLevel,
    required this.completedCourierJobs,
    required this.cash,
  });

  @override
  State<FirstBranchGoalCard> createState() => _FirstBranchGoalCardState();
}

class _FirstBranchGoalCardState extends State<FirstBranchGoalCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    const targetLevel = 3;
    const targetJobs = 2;
    const targetCash = 18000;

    final levelMet = widget.reputationLevel >= targetLevel;
    final jobsMet = widget.completedCourierJobs >= targetJobs;
    final cashMet = widget.cash >= targetCash;
    final metCount = (levelMet ? 1 : 0) + (jobsMet ? 1 : 0) + (cashMet ? 1 : 0);

    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.bgSurface,
        border: Border(bottom: BorderSide(color: AppTheme.borderSubtle)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppTheme.minTouchTarget,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.space16,
                  vertical: AppTheme.space8,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.flag_rounded,
                      size: 18,
                      color: AppTheme.accentOrange,
                    ),
                    const SizedBox(width: AppTheme.space8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'İlk Şube Hedefi ($metCount/3 tamam)',
                            style: AppTheme.label.copyWith(
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppTheme.space4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: metCount / 3,
                              minHeight: 5,
                              backgroundColor: AppTheme.bgElevated,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                AppTheme.accentOrange,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppTheme.space8),
                    Icon(
                      _expanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: AppTheme.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppTheme.space16,
                0,
                AppTheme.space16,
                AppTheme.space12Value,
              ),
              child: Column(
                children: [
                  _GoalRequirementRow(
                    label: 'İtibar Seviyesi',
                    progressText:
                        'Sv. ${widget.reputationLevel} / $targetLevel',
                    met: levelMet,
                  ),
                  const SizedBox(height: AppTheme.space8),
                  _GoalRequirementRow(
                    label: 'Kurye Görevi',
                    progressText:
                        '${widget.completedCourierJobs} / $targetJobs',
                    met: jobsMet,
                  ),
                  const SizedBox(height: AppTheme.space8),
                  _GoalRequirementRow(
                    label: 'Açılış Parası',
                    progressText: '${widget.cash} ₺ / $targetCash ₺',
                    met: cashMet,
                    isAmount: true,
                  ),
                ],
              ),
            ),
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 200),
          ),
        ],
      ),
    );
  }
}

class _GoalRequirementRow extends StatelessWidget {
  final String label;
  final String progressText;
  final bool met;
  final bool isAmount;

  const _GoalRequirementRow({
    required this.label,
    required this.progressText,
    required this.met,
    this.isAmount = false,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = met ? AppTheme.moneyGreen : AppTheme.textSecondary;
    return Row(
      children: [
        Icon(
          met ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
          size: 16,
          color: met ? AppTheme.moneyGreen : AppTheme.textMuted,
        ),
        const SizedBox(width: AppTheme.space8),
        Expanded(
          child: Text(label, style: AppTheme.label.copyWith(color: AppTheme.textSecondary)),
        ),
        Text(
          progressText,
          style: AppTheme.label.copyWith(
            color: statusColor,
            fontWeight: isAmount ? FontWeight.w700 : FontWeight.w400,
          ),
        ),
      ],
    );
  }
}

enum StatusKind { loading, empty, locked, error }

/// Yükleniyor, boş, kilitli ve hata durumları için ortak kart bileşeni.
class StatusStateCard extends StatelessWidget {
  final StatusKind kind;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const StatusStateCard({
    super.key,
    required this.kind,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color color) = switch (kind) {
      StatusKind.loading => (Icons.hourglass_top_rounded, AppTheme.accentOrange),
      StatusKind.empty => (Icons.inbox_outlined, AppTheme.accentOrange),
      StatusKind.locked => (Icons.lock_outline_rounded, AppTheme.accentOrange),
      StatusKind.error => (Icons.error_outline_rounded, AppTheme.dangerRed),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.space24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (kind == StatusKind.loading)
              const CircularProgressIndicator.adaptive()
            else
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 28, color: color),
              ),
            const SizedBox(height: AppTheme.space16),
            Text(title, style: AppTheme.cardTitle, textAlign: TextAlign.center),
            const SizedBox(height: AppTheme.space8),
            Text(message, style: AppTheme.body, textAlign: TextAlign.center),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppTheme.space16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: onAction,
                  child: Text(actionLabel!),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Kondisyon veya ilerleme çubuğu.
class ConditionBar extends StatelessWidget {
  final double progress;
  final Color color;

  const ConditionBar({
    super.key,
    required this.progress,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: LinearProgressIndicator(
        value: progress.clamp(0.0, 1.0),
        minHeight: 8,
        backgroundColor: AppTheme.bgElevated,
        valueColor: AlwaysStoppedAnimation<Color>(color),
      ),
    );
  }
}
