import 'dart:math';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

class IstanbulDrivingGame extends FlameGame {
  final int targetDurationSeconds;
  final String districtName;
  final void Function(int elapsedSeconds, int collisions) onCompleted;
  final void Function(
    double progress,
    int collisions,
    int elapsedSeconds,
    int speedKmh,
    int bonusPoints,
  )? onHudUpdate;

  IstanbulDrivingGame({
    required this.targetDurationSeconds,
    required this.districtName,
    required this.onCompleted,
    this.onHudUpdate,
  });

  final Random _random = Random();

  // Perspektif yol sınırları (ufuktan kameraya doğru genişler)
  late double _horizonY;
  late double _roadTopWidth;
  late double _roadBottomWidth;

  // Oyuncu şerit konumu: -1.0 (en sol) .. +1.0 (en sağ)
  double _playerLanePos = 0.0;
  double _playerTilt = 0.0;

  double _speed = 0.55; // normalize hız (0.25 .. 1.35)
  bool isGasPressed = false;
  bool isBrakePressed = false;
  int steerDirection = 0; // -1, 0, +1

  double _distanceCovered = 0;
  late final double _goalDistance = targetDurationSeconds * 0.62;
  double _elapsedSeconds = 0;
  int _collisions = 0;
  int _bonusPoints = 0;
  double _invulnerableTimer = 0;
  double _spawnTimer = 0;
  double _bonusSpawnTimer = 2.2;
  double _scrollPhase = 0;
  bool _finished = false;

  final List<_RoadEntity> _traffic = [];
  final List<_RoadEntity> _bonuses = [];

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _recomputeLayout();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (size.x > 0 && size.y > 0) {
      _recomputeLayout();
    }
  }

  void _recomputeLayout() {
    _horizonY = size.y * 0.24;
    _roadTopWidth = size.x * 0.16;
    _roadBottomWidth = (size.x * 0.88).clamp(260.0, 560.0);
  }

  double _roadWidthAt(double t) {
    return _roadTopWidth + (_roadBottomWidth - _roadTopWidth) * t;
  }

  double _yAt(double t) {
    // Perspektif sıkıştırma: ufukta daha yavaş, yakında daha hızlı
    final curved = pow(t, 1.35).toDouble();
    return _horizonY + (size.y - _horizonY) * curved;
  }

  double _xAt(double lanePos, double t) {
    final centerX = size.x / 2;
    final halfW = _roadWidthAt(t) / 2;
    return centerX + lanePos * halfW * 0.78;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_finished) return;

    _elapsedSeconds += dt;
    if (_invulnerableTimer > 0) {
      _invulnerableTimer = (_invulnerableTimer - dt).clamp(0.0, 5.0);
    }

    // Hız kontrolü
    if (isGasPressed) {
      _speed = (_speed + 0.75 * dt).clamp(0.25, 1.35);
    } else if (isBrakePressed) {
      _speed = (_speed - 1.15 * dt).clamp(0.22, 1.35);
    } else {
      _speed += (0.62 - _speed) * 1.8 * dt;
    }

    // Direksiyon ve araç yatışı (tilt)
    _playerLanePos =
        (_playerLanePos + steerDirection * 1.45 * dt).clamp(-0.88, 0.88);
    final targetTilt = steerDirection * 0.14;
    _playerTilt += (targetTilt - _playerTilt) * 10 * dt;

    _distanceCovered += _speed * dt;
    _scrollPhase = (_scrollPhase + _speed * 2.4 * dt) % 1.0;

    // Trafik üretimi
    _spawnTimer -= dt;
    if (_spawnTimer <= 0) {
      final lanes = [-0.66, 0.0, 0.66];
      final lane = lanes[_random.nextInt(lanes.length)];
      final colors = [
        const Color(0xFF38BDF8),
        const Color(0xFFF43F5E),
        const Color(0xFF34D399),
        const Color(0xFFA78BFA),
      ];
      _traffic.add(
        _RoadEntity(
          lanePos: lane,
          t: 0.02,
          speedFactor: 0.35 + _random.nextDouble() * 0.25,
          color: colors[_random.nextInt(colors.length)],
        ),
      );
      _spawnTimer = (0.95 - (_speed * 0.25)).clamp(0.45, 1.1);
    }

    // Bonus halkaları
    _bonusSpawnTimer -= dt;
    if (_bonusSpawnTimer <= 0) {
      final lanes = [-0.62, 0.0, 0.62];
      _bonuses.add(
        _RoadEntity(
          lanePos: lanes[_random.nextInt(lanes.length)],
          t: 0.02,
          speedFactor: 0.0,
          color: const Color(0xFFFBBF24),
        ),
      );
      _bonusSpawnTimer = 2.6 + _random.nextDouble() * 1.6;
    }

    // Trafik güncelleme ve çarpışma
    const playerT = 0.84;
    for (final car in _traffic) {
      car.t += (_speed - car.speedFactor) * 0.85 * dt;
      if (_invulnerableTimer <= 0 &&
          (car.t - playerT).abs() < 0.065 &&
          (car.lanePos - _playerLanePos).abs() < 0.34) {
        _collisions += 1;
        _invulnerableTimer = 1.25;
        _speed = 0.32;
      }
    }
    _traffic.removeWhere((c) => c.t > 1.15 || c.t < -0.1);

    // Bonus toplama
    for (final b in _bonuses) {
      b.t += _speed * 0.85 * dt;
      if (!b.collected &&
          (b.t - playerT).abs() < 0.07 &&
          (b.lanePos - _playerLanePos).abs() < 0.36) {
        b.collected = true;
        _bonusPoints += 1;
      }
    }
    _bonuses.removeWhere((b) => b.collected || b.t > 1.15);

    final progress = (_distanceCovered / _goalDistance).clamp(0.0, 1.0);
    final kmh = (_speed * 92).round();
    onHudUpdate?.call(
      progress,
      _collisions,
      _elapsedSeconds.round(),
      kmh,
      _bonusPoints,
    );

    if (progress >= 1.0) {
      _finished = true;
      onCompleted(_elapsedSeconds.round(), _collisions);
    }
  }

  @override
  void render(Canvas canvas) {
    // Gökyüzü gradyanı (İstanbul gün batımı / akşamüstü)
    final skyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF0F172A), Color(0xFF1E293B), Color(0xFF334155)],
      ).createShader(Rect.fromLTWH(0, 0, size.x, _horizonY));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.x, _horizonY), skyPaint);

    // Ufukta Boğaz ve İstanbul silüeti
    _drawSkyline(canvas);

    // Zemin
    canvas.drawRect(
      Rect.fromLTWH(0, _horizonY, size.x, size.y - _horizonY),
      Paint()..color = const Color(0xFF111827),
    );

    // 2.5D Perspektif Yol Poligonu
    final centerX = size.x / 2;
    final topHalf = _roadTopWidth / 2;
    final botHalf = _roadBottomWidth / 2;

    final roadPath = Path()
      ..moveTo(centerX - topHalf, _horizonY)
      ..lineTo(centerX + topHalf, _horizonY)
      ..lineTo(centerX + botHalf, size.y)
      ..lineTo(centerX - botHalf, size.y)
      ..close();
    canvas.drawPath(roadPath, Paint()..color = const Color(0xFF374151));

    // Kaldırım / Bordür çizgileri
    final borderPaint = Paint()
      ..color = const Color(0xFFF59E0B)
      ..strokeWidth = 4;
    canvas.drawLine(
      Offset(centerX - topHalf, _horizonY),
      Offset(centerX - botHalf, size.y),
      borderPaint,
    );
    canvas.drawLine(
      Offset(centerX + topHalf, _horizonY),
      Offset(centerX + botHalf, size.y),
      borderPaint,
    );

    // Perspektif şerit çizgileri ve yol kenarı binaları
    for (int i = 0; i < 8; i++) {
      final t1 = ((i / 8.0) + _scrollPhase / 8.0) % 1.0;
      final t2 = (t1 + 0.055).clamp(0.0, 1.0);
      if (t2 <= t1) continue;

      final y1 = _yAt(t1);
      final y2 = _yAt(t2);
      final w1 = _roadWidthAt(t1);
      final w2 = _roadWidthAt(t2);

      final dashPaint = Paint()
        ..color = Colors.white70
        ..strokeWidth = (1.5 + t1 * 3.0);

      for (final laneFrac in [-0.33, 0.33]) {
        canvas.drawLine(
          Offset(centerX + laneFrac * (w1 / 2), y1),
          Offset(centerX + laneFrac * (w2 / 2), y2),
          dashPaint,
        );
      }

      // Yol kenarı 2.5D blok binalar
      _drawSideBlock(canvas, t1, isLeft: true);
      _drawSideBlock(canvas, t1, isLeft: false);
    }

    // Bonus halkaları
    for (final b in _bonuses) {
      final t = b.t.clamp(0.02, 1.0);
      final x = _xAt(b.lanePos, t);
      final y = _yAt(t);
      final r = 8 + t * 18;
      canvas.drawCircle(
        Offset(x, y),
        r,
        Paint()
          ..color = const Color(0xFFFBBF24)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5,
      );
    }

    // Trafik araçları (uzaktan yakına sıralı çizim)
    final sortedTraffic = [..._traffic]..sort((a, b) => a.t.compareTo(b.t));
    for (final car in sortedTraffic) {
      final t = car.t.clamp(0.02, 1.05);
      _drawPerspectiveCar(
        canvas,
        x: _xAt(car.lanePos, t),
        y: _yAt(t),
        scale: 0.25 + t * 0.95,
        bodyColor: car.color,
        tilt: 0,
        isPlayer: false,
      );
    }

    // Oyuncu Taksisi / Aracı
    if (_invulnerableTimer <= 0 || (_invulnerableTimer * 10).floor().isEven) {
      _drawPerspectiveCar(
        canvas,
        x: _xAt(_playerLanePos, 0.84),
        y: _yAt(0.84),
        scale: 1.05,
        bodyColor: const Color(0xFFFBBF24),
        tilt: _playerTilt,
        isPlayer: true,
      );
    }

    super.render(canvas);
  }

  void _drawSkyline(Canvas canvas) {
    final silhouettePaint = Paint()..color = const Color(0xFF0B1120);
    final buildings = [0.06, 0.14, 0.22, 0.34, 0.58, 0.72, 0.84, 0.92];
    final heights = [36.0, 54.0, 28.0, 46.0, 52.0, 34.0, 60.0, 40.0];
    for (int i = 0; i < buildings.length; i++) {
      final bx = size.x * buildings[i];
      final h = heights[i];
      canvas.drawRect(
        Rect.fromLTWH(bx - 18, _horizonY - h, 36, h),
        silhouettePaint,
      );
    }
    // Köprü silüeti çizgisi
    canvas.drawLine(
      Offset(0, _horizonY - 12),
      Offset(size.x, _horizonY - 12),
      Paint()
        ..color = Colors.amber.withValues(alpha: 0.35)
        ..strokeWidth = 2,
    );
  }

  void _drawSideBlock(Canvas canvas, double t, {required bool isLeft}) {
    final centerX = size.x / 2;
    final halfW = _roadWidthAt(t) / 2;
    final y = _yAt(t);
    final bWidth = 14 + t * 38;
    final bHeight = 18 + t * 56;
    final x = isLeft
        ? centerX - halfW - bWidth - (6 + t * 14)
        : centerX + halfW + (6 + t * 14);

    canvas.drawRect(
      Rect.fromLTWH(x, y - bHeight, bWidth, bHeight),
      Paint()..color = const Color(0xFF1E293B),
    );
  }

  void _drawPerspectiveCar(
    Canvas canvas, {
    required double x,
    required double y,
    required double scale,
    required Color bodyColor,
    required double tilt,
    required bool isPlayer,
  }) {
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(tilt);

    final w = 48 * scale;
    final h = 68 * scale;

    // Gölge
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, 6 * scale), width: w * 1.06, height: h),
        Radius.circular(10 * scale),
      ),
      Paint()..color = Colors.black54,
    );

    // Ana gövde
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: w, height: h),
        Radius.circular(10 * scale),
      ),
      Paint()..color = bodyColor,
    );

    // Kabin / Cam
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(0, -h * 0.1),
          width: w * 0.74,
          height: h * 0.36,
        ),
        Radius.circular(5 * scale),
      ),
      Paint()..color = const Color(0xFF0F172A),
    );

    // Arka stoplar
    final tailPaint = Paint()..color = const Color(0xFFEF4444);
    canvas.drawRect(
      Rect.fromLTWH(-w * 0.42, h * 0.36, w * 0.22, h * 0.08),
      tailPaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.20, h * 0.36, w * 0.22, h * 0.08),
      tailPaint,
    );

    // Taksi tepe tabelası
    if (isPlayer) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(0, -h * 0.02),
            width: w * 0.36,
            height: h * 0.1,
          ),
          Radius.circular(3 * scale),
        ),
        Paint()..color = Colors.white,
      );
    }

    canvas.restore();
  }
}

class _RoadEntity {
  final double lanePos;
  double t;
  final double speedFactor;
  final Color color;
  bool collected = false;

  _RoadEntity({
    required this.lanePos,
    required this.t,
    required this.speedFactor,
    required this.color,
  });
}
