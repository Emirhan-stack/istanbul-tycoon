import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Buzlu cam efektli modern oyun kartı.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;
  final Gradient? gradient;
  final bool blur;
  final VoidCallback? onTap;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppTheme.space16),
    this.borderColor,
    this.gradient,
    this.blur = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: padding,
      decoration: AppTheme.glassDecoration(
        borderColor: borderColor,
        gradient: gradient,
        elevated: true,
      ),
      child: child,
    );

    final wrapped = blur
        ? ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radiusCard),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: content,
            ),
          )
        : content;

    if (onTap == null) return wrapped;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        onTap: onTap,
        child: wrapped,
      ),
    );
  }
}

/// Üst barda ve özetlerde kullanılan parlak rozet.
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
        horizontal: AppTheme.space8 + 2,
        vertical: AppTheme.space4,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: 0.22),
            color.withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: AppTheme.space4),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.label.copyWith(
                color: color,
                fontWeight: boldText ? FontWeight.w800 : FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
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
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.bgSurface.withValues(alpha: 0.96),
            const Color(0xFF141E38),
          ],
        ),
        border: Border(
          bottom: BorderSide(
            color: metCount == 3
                ? AppTheme.moneyGreen.withValues(alpha: 0.5)
                : AppTheme.accentOrange.withValues(alpha: 0.3),
          ),
        ),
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
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppTheme.accentOrange.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.flag_rounded,
                        size: 16,
                        color: AppTheme.accentOrange,
                      ),
                    ),
                    const SizedBox(width: AppTheme.space12Value),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'İlk Şube Hedefi ($metCount/3 tamam)',
                            style: AppTheme.label.copyWith(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 5),
                          ConditionBar(
                            progress: metCount / 3,
                            color: metCount == 3
                                ? AppTheme.moneyGreen
                                : AppTheme.accentOrange,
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
            duration: const Duration(milliseconds: 220),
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
          child: Text(
            label,
            style: AppTheme.label.copyWith(color: AppTheme.textSecondary),
          ),
        ),
        Text(
          progressText,
          style: AppTheme.label.copyWith(
            color: statusColor,
            fontWeight: isAmount ? FontWeight.w700 : FontWeight.w500,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

enum StatusKind { loading, empty, locked, error }

/// Yükleniyor, boş, kilitli ve hata durumları için modern cam kart.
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
      StatusKind.empty => (Icons.storefront_outlined, AppTheme.accentOrange),
      StatusKind.locked => (Icons.lock_outline_rounded, AppTheme.accentOrange),
      StatusKind.error => (Icons.error_outline_rounded, AppTheme.dangerRed),
    };

    return GlassCard(
      padding: const EdgeInsets.all(AppTheme.space24),
      borderColor: color.withValues(alpha: 0.35),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (kind == StatusKind.loading)
            const CircularProgressIndicator.adaptive()
          else
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    color.withValues(alpha: 0.28),
                    color.withValues(alpha: 0.08),
                  ],
                ),
                shape: BoxShape.circle,
                border: Border.all(color: color.withValues(alpha: 0.5)),
              ),
              child: Icon(icon, size: 30, color: color),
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
    );
  }
}

/// Parlak efektli kondisyon / ilerleme çubuğu.
class ConditionBar extends StatelessWidget {
  final double progress;
  final Color color;
  final double height;

  const ConditionBar({
    super.key,
    required this.progress,
    required this.color,
    this.height = 8,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF0A1326),
        borderRadius: BorderRadius.circular(height),
        border: Border.all(color: AppTheme.borderSubtle.withValues(alpha: 0.6)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final fillWidth = constraints.maxWidth * clamped;
          return Align(
            alignment: Alignment.centerLeft,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              width: fillWidth,
              height: height,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [color.withValues(alpha: 0.8), color],
                ),
                borderRadius: BorderRadius.circular(height),
                boxShadow: clamped > 0.05
                    ? [
                        BoxShadow(
                          color: color.withValues(alpha: 0.45),
                          blurRadius: 8,
                        ),
                      ]
                    : null,
              ),
            ),
          );
        },
      ),
    );
  }
}
