import 'package:flame/game.dart';
import 'package:flutter/material.dart';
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
  int _speedKmh = 55;
  int _bonusPoints = 0;

  @override
  void initState() {
    super.initState();
    final district = IstanbulData.districtById(widget.job.districtId);
    _game = IstanbulDrivingGame(
      targetDurationSeconds: widget.job.targetDurationSeconds,
      districtName: district.name,
      onHudUpdate: (progress, collisions, elapsed, kmh, bonus) {
        if (!mounted) return;
        setState(() {
          _progress = progress;
          _collisions = collisions;
          _elapsedSeconds = elapsed;
          _speedKmh = kmh;
          _bonusPoints = bonus;
        });
      },
      onCompleted: _handleCompleted,
    );
  }

  void _handleCompleted(int elapsedSeconds, int collisions) {
    final baseResult = EconomyEngine.calculateDrivingResult(
      job: widget.job,
      elapsedSeconds: elapsedSeconds,
      collisions: collisions,
    );
    final bonusCash = _bonusPoints * 120;
    final result = DrivingResult(
      job: baseResult.job,
      elapsedSeconds: baseResult.elapsedSeconds,
      collisions: baseResult.collisions,
      cashEarned: baseResult.cashEarned + bonusCash,
      reputationEarned: baseResult.reputationEarned + (_bonusPoints * 5),
    );
    ref.read(gameControllerProvider.notifier).completeDrivingJob(result);

    if (!mounted) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Görev Tamamlandı!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.job.title,
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Text('Süre: ${result.elapsedSeconds} sn '
                '(Hedef: ${widget.job.targetDurationSeconds} sn)'),
            Text('Çarpışma: ${result.collisions}'),
            Text('Bonus Halkası: $_bonusPoints (+$bonusCash ₺)'),
            const Divider(height: 20),
            Text(
              'Kazanılan Para: +${result.cashEarned} ₺',
              style: const TextStyle(
                color: Colors.green,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            Text(
              'Kazanılan İtibar: +${result.reputationEarned}',
              style: const TextStyle(
                color: Colors.amber,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
            },
            child: const Text('Haritaya Dön'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          GameWidget(game: _game),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton.filledTonal(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.job.title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            LinearProgressIndicator(
                              value: _progress,
                              minHeight: 8,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '$_speedKmh km/s • ${_elapsedSeconds}s\n'
                          'Hasar: $_collisions • Bonus: $_bonusPoints',
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          _HoldControlButton(
                            icon: Icons.arrow_left,
                            label: 'SOL',
                            onChanged: (down) =>
                                _game.steerDirection = down ? -1 : 0,
                          ),
                          const SizedBox(width: 12),
                          _HoldControlButton(
                            icon: Icons.arrow_right,
                            label: 'SAĞ',
                            onChanged: (down) =>
                                _game.steerDirection = down ? 1 : 0,
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          _HoldControlButton(
                            icon: Icons.pan_tool,
                            label: 'FREN',
                            color: Colors.redAccent,
                            onChanged: (down) => _game.isBrakePressed = down,
                          ),
                          const SizedBox(width: 12),
                          _HoldControlButton(
                            icon: Icons.speed,
                            label: 'GAZ',
                            color: Colors.green,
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

class _HoldControlButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final void Function(bool isDown) onChanged;

  const _HoldControlButton({
    required this.icon,
    required this.label,
    this.color = Colors.blueGrey,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => onChanged(true),
      onPointerUp: (_) => onChanged(false),
      onPointerCancel: (_) => onChanged(false),
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white38),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 28),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
