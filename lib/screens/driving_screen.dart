import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/istanbul_data.dart';
import '../game/istanbul_driving_game.dart';
import '../models/job_offer.dart';
import '../services/economy_engine.dart';
import '../state/game_controller.dart';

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
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: const Color(0xFF131C31),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: Colors.white12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.emoji_events,
                        color: Colors.amber, size: 28),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Görev Tamamlandı!',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          widget.job.title,
                          style: const TextStyle(
                              color: Colors.white60, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _ResultRow(
                label: 'Süre',
                value:
                    '${result.elapsedSeconds} sn / ${widget.job.targetDurationSeconds} sn',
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
              const Divider(height: 24, color: Colors.white12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Toplam Kazanç',
                    style: TextStyle(color: Colors.white70, fontSize: 15),
                  ),
                  Text(
                    '+${result.cashEarned} ₺',
                    style: const TextStyle(
                      color: Color(0xFF10B981),
                      fontWeight: FontWeight.w900,
                      fontSize: 20,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'İtibar',
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  Text(
                    '+${result.reputationEarned} İtibar',
                    style: const TextStyle(
                      color: Colors.amber,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).pop();
                  },
                  child: const Text(
                    'Haritaya Dön',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Kaydırarak da direksiyon kontrolü yapılabilen oyun alanı
          GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragUpdate: (details) {
              _game.setDragDelta(details.delta.dx);
            },
            onHorizontalDragEnd: (_) => _game.endDrag(),
            onHorizontalDragCancel: () => _game.endDrag(),
            child: GameWidget(game: _game),
          ),

          // Üst Buzlu Cam HUD (Apple HIG güvenli alan uyumlu)
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F172A).withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 44,
                              height: 44,
                              child: IconButton(
                                style: IconButton.styleFrom(
                                  backgroundColor:
                                      Colors.white.withValues(alpha: 0.08),
                                ),
                                onPressed: () => Navigator.of(context).pop(),
                                icon: const Icon(Icons.close,
                                    color: Colors.white),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          widget.job.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '${_remainingMeters}m',
                                        style: const TextStyle(
                                          color: Colors.amber,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: LinearProgressIndicator(
                                      value: _progress,
                                      minHeight: 7,
                                      backgroundColor: Colors.white12,
                                      valueColor:
                                          const AlwaysStoppedAnimation<Color>(
                                              Color(0xFFF59E0B)),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '$_speedKmh',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 20,
                                    height: 1,
                                  ),
                                ),
                                const Text(
                                  'km/s',
                                  style: TextStyle(
                                      color: Colors.white54, fontSize: 10),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _HudStatPill(
                        icon: Icons.timer_outlined,
                        text: '${_elapsedSeconds}s',
                        color: Colors.white70,
                      ),
                      const SizedBox(width: 8),
                      _HudStatPill(
                        icon: Icons.toll,
                        text: '$_bonusPoints',
                        color: Colors.amber,
                      ),
                      const SizedBox(width: 8),
                      _HudStatPill(
                        icon: Icons.bolt,
                        text: 'x$_nearMisses',
                        color: const Color(0xFF38BDF8),
                      ),
                      const SizedBox(width: 8),
                      _HudStatPill(
                        icon: Icons.warning_amber_rounded,
                        text: '$_collisions',
                        color: _collisions > 0
                            ? const Color(0xFFF43F5E)
                            : Colors.white54,
                      ),
                    ],
                  ),
                  const Spacer(),
                  const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: Text(
                      'İpucu: Yola dokunup sağa/sola kaydırarak da yön verebilirsin',
                      style: TextStyle(color: Colors.white54, fontSize: 11),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          _ArcadeButton(
                            icon: Icons.chevron_left_rounded,
                            label: 'SOL',
                            width: 74,
                            height: 68,
                            onChanged: (down) =>
                                _game.steerDirection = down ? -1 : 0,
                          ),
                          const SizedBox(width: 10),
                          _ArcadeButton(
                            icon: Icons.chevron_right_rounded,
                            label: 'SAĞ',
                            width: 74,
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
                            accentColor: const Color(0xFFF43F5E),
                            onChanged: (down) => _game.isBrakePressed = down,
                          ),
                          const SizedBox(width: 10),
                          _ArcadeButton(
                            icon: Icons.speed_rounded,
                            label: 'GAZ',
                            width: 78,
                            height: 82,
                            accentColor: const Color(0xFF10B981),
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A).withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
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
    this.accentColor = const Color(0xFF64748B),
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
                : const Color(0xFF0F172A).withValues(alpha: 0.80),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _pressed ? Colors.white : widget.accentColor,
              width: _pressed ? 2 : 1.4,
            ),
            boxShadow: [
              BoxShadow(
                color: widget.accentColor.withValues(alpha: _pressed ? 0.45 : 0.18),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(widget.icon, color: Colors.white, size: 28),
              const SizedBox(height: 2),
              Text(
                widget.label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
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
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.white60)),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
