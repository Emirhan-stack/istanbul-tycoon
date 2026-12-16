import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/istanbul_data.dart';
import '../game/istanbul_driving_game.dart';
import '../models/job_offer.dart';
import '../services/economy_engine.dart';
import '../state/game_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/adaptive_ui.dart';

class DrivingScreen extends ConsumerStatefulWidget {
  final JobOffer job;

  const DrivingScreen({super.key, required this.job});

  @override
  ConsumerState<DrivingScreen> createState() => _DrivingScreenState();
}

class _DrivingScreenState extends ConsumerState<DrivingScreen> {
  late final IstanbulDrivingGame _game;
  double _progress = 0;
  int _collisions = 0;
  int _elapsedSeconds = 0;
  int _speedKmh = 65;
  int _bonusPoints = 0;
  int _nearMisses = 0;
  int _remainingMeters = 500;

  @override
  void initState() {
    super.initState();
    final district = IstanbulData.districtById(widget.job.districtId);
    _remainingMeters = widget.job.targetDurationSeconds * 18;
    _game = IstanbulDrivingGame(
      targetDurationSeconds: widget.job.targetDurationSeconds,
      districtName: district.name,
      jobType: widget.job.type,
      onHudUpdate: (
        progress,
        collisions,
        elapsed,
        kmh,
        bonus,
        nearMisses,
        remainingMeters,
      ) {
        if (!mounted) return;
        setState(() {
          _progress = progress;
          _collisions = collisions;
          _elapsedSeconds = elapsed;
          _speedKmh = kmh;
          _bonusPoints = bonus;
          _nearMisses = nearMisses;
          _remainingMeters = remainingMeters;
        });
      },
      onCompleted: _handleCompleted,
    );
  }

  void _handleCompleted(
    int elapsedSeconds,
    int collisions,
    int bonusPoints,
    int nearMisses,
  ) {
    final baseResult = EconomyEngine.calculateDrivingResult(
      job: widget.job,
      elapsedSeconds: elapsedSeconds,
      collisions: collisions,
    );
    final ringCash = bonusPoints * 120;
    final nearMissCash = nearMisses * 50;
    final result = DrivingResult(
      job: baseResult.job,
      elapsedSeconds: baseResult.elapsedSeconds,
      collisions: baseResult.collisions,
      cashEarned: baseResult.cashEarned + ringCash + nearMissCash,
      reputationEarned:
          baseResult.reputationEarned + (bonusPoints * 5) + (nearMisses * 3),
    );
    ref.read(gameControllerProvider.notifier).completeDrivingJob(result);

    if (!mounted) return;
    if (isApplePlatform(context)) {
      showCupertinoDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => CupertinoAlertDialog(
          title: const Text('Görev Tamamlandı!'),
          content: Padding(
            padding: const EdgeInsets.only(top: AppTheme.space8),
            child: Text(
              '${widget.job.title}\n'
              'Süre: ${result.elapsedSeconds} sn • Çarpışma: ${result.collisions}\n'
              'Kazanç: +${result.cashEarned} ₺\n'
              'İtibar: +${result.reputationEarned}',
            ),
          ),
          actions: [
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).pop();
              },
              child: const Text('Haritaya Dön'),
            ),
          ],
        ),
      );
      return;
    }

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Görev Tamamlandı!', style: AppTheme.cardTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.job.title, style: AppTheme.body),
            const SizedBox(height: AppTheme.space12Value),
            _ResultRow(
              label: 'Süre',
              value:
                  '${result.elapsedSeconds} / ${widget.job.targetDurationSeconds} sn',
            ),
            _ResultRow(label: 'Çarpışma', value: '${result.collisions}'),
            _ResultRow(
              label: 'Altın Halka ($bonusPoints)',
              value: '+$ringCash ₺',
            ),
            _ResultRow(
              label: 'Yakın Geçiş ($nearMisses)',
              value: '+$nearMissCash ₺',
            ),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Toplam Kazanç', style: AppTheme.body),
                Text('+${result.cashEarned} ₺', style: AppTheme.amountLarge),
              ],
            ),
            const SizedBox(height: AppTheme.space4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('İtibar', style: AppTheme.body),
                Text(
                  '+${result.reputationEarned}',
                  style: AppTheme.label.copyWith(color: AppTheme.accentOrange),
                ),
              ],
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).pop();
              },
              child: const Text('Haritaya Dön'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgPrimary,
      body: Stack(
        children: [
          GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragUpdate: (details) {
              _game.setDragDelta(details.delta.dx);
            },
            onHorizontalDragEnd: (_) => _game.endDrag(),
            onHorizontalDragCancel: () => _game.endDrag(),
            child: GameWidget(game: _game),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppTheme.space16),
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.space12Value,
                          vertical: AppTheme.space8,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.bgSurface.withValues(alpha: 0.80),
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusCard),
                          border: Border.all(color: AppTheme.borderSubtle),
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              onPressed: () => Navigator.of(context).pop(),
                              tooltip: 'Çık',
                              icon: const Icon(
                                Icons.close_rounded,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(width: AppTheme.space8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          widget.job.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTheme.body.copyWith(
                                            color: AppTheme.textPrimary,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: AppTheme.space8),
                                      Text(
                                        '${_remainingMeters}m',
                                        style: AppTheme.label.copyWith(
                                          color: AppTheme.accentOrange,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppTheme.space8),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: _progress,
                                      minHeight: 7,
                                      backgroundColor: AppTheme.bgElevated,
                                      valueColor:
                                          const AlwaysStoppedAnimation<Color>(
                                        AppTheme.accentOrange,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppTheme.space12Value),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '$_speedKmh',
                                  style: AppTheme.cardTitle,
                                ),
                                const Text('km/s', style: AppTheme.label),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppTheme.space8),
                  Wrap(
                    spacing: AppTheme.space8,
                    runSpacing: AppTheme.space4,
                    alignment: WrapAlignment.center,
                    children: [
                      _HudStatPill(
                        icon: Icons.timer_outlined,
                        text: '${_elapsedSeconds}s',
                        color: AppTheme.textSecondary,
                      ),
                      _HudStatPill(
                        icon: Icons.toll_rounded,
                        text: '$_bonusPoints',
                        color: AppTheme.accentOrange,
                      ),
                      _HudStatPill(
                        icon: Icons.bolt_rounded,
                        text: 'x$_nearMisses',
                        color: AppTheme.moneyGreen,
                      ),
                      _HudStatPill(
                        icon: Icons.warning_amber_rounded,
                        text: '$_collisions',
                        color: _collisions > 0
                            ? AppTheme.dangerRed
                            : AppTheme.textMuted,
                      ),
                    ],
                  ),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          _ArcadeButton(
                            icon: Icons.chevron_left_rounded,
                            label: 'SOL',
                            width: 72,
                            height: 68,
                            onChanged: (down) =>
                                _game.steerDirection = down ? -1 : 0,
                          ),
                          const SizedBox(width: AppTheme.space8),
                          _ArcadeButton(
                            icon: Icons.chevron_right_rounded,
                            label: 'SAĞ',
                            width: 72,
                            height: 68,
                            onChanged: (down) =>
                                _game.steerDirection = down ? 1 : 0,
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          _ArcadeButton(
                            icon: Icons.stop_circle_outlined,
                            label: 'FREN',
                            width: 68,
                            height: 68,
                            accentColor: AppTheme.dangerRed,
                            onChanged: (down) => _game.isBrakePressed = down,
                          ),
                          const SizedBox(width: AppTheme.space8),
                          _ArcadeButton(
                            icon: Icons.speed_rounded,
                            label: 'GAZ',
                            width: 76,
                            height: 80,
                            accentColor: AppTheme.moneyGreen,
                            onChanged: (down) => _game.isGasPressed = down,
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HudStatPill extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;

  const _HudStatPill({
    required this.icon,
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.space8,
        vertical: AppTheme.space4,
      ),
      decoration: BoxDecoration(
        color: AppTheme.bgSurface.withValues(alpha: 0.80),
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: AppTheme.space4),
          Text(
            text,
            style: AppTheme.label.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

class _ArcadeButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final double width;
  final double height;
  final Color accentColor;
  final void Function(bool isDown) onChanged;

  const _ArcadeButton({
    required this.icon,
    required this.label,
    required this.width,
    required this.height,
    this.accentColor = AppTheme.accentOrange,
    required this.onChanged,
  });

  @override
  State<_ArcadeButton> createState() => _ArcadeButtonState();
}

class _ArcadeButtonState extends State<_ArcadeButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
    if (value) HapticFeedback.selectionClick();
    widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 90),
        child: Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: _pressed
                ? widget.accentColor.withValues(alpha: 0.92)
                : AppTheme.bgSurface.withValues(alpha: 0.86),
            borderRadius: BorderRadius.circular(AppTheme.radiusCard),
            border: Border.all(
              color: _pressed ? AppTheme.textPrimary : widget.accentColor,
              width: _pressed ? 2 : 1.4,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(widget.icon, color: AppTheme.textPrimary, size: 28),
              const SizedBox(height: 2),
              Text(
                widget.label,
                style: AppTheme.label.copyWith(color: AppTheme.textPrimary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  final String label;
  final String value;

  const _ResultRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTheme.space4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTheme.label),
          Text(
            value,
            style: AppTheme.body.copyWith(color: AppTheme.textPrimary),
          ),
        ],
      ),
    );
  }
}
