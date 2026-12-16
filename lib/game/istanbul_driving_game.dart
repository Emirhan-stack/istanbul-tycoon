import 'dart:math';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/job_offer.dart';

class IstanbulDrivingGame extends FlameGame {
  final int targetDurationSeconds;
  final String districtName;
  final JobType jobType;
  final void Function(
    int elapsedSeconds,
    int collisions,
    int bonusPoints,
    int nearMisses,
  ) onCompleted;
  final void Function(
    double progress,
    int collisions,
    int elapsedSeconds,
    int speedKmh,
    int bonusPoints,
    int nearMisses,
    int remainingMeters,
  )? onHudUpdate;

  IstanbulDrivingGame({
    required this.targetDurationSeconds,
    required this.districtName,
    required this.jobType,
    required this.onCompleted,
    this.onHudUpdate,
  });

  final Random _random = Random();

  late double _horizonY;
  late double _roadTopWidth;
  late double _roadBottomWidth;

  double _playerLanePos = 0.0;
  double _targetDragLanePos = 0.0;
  bool _useDragTarget = false;
  double _playerTilt = 0.0;

  double _speed = 0.62;
  bool isGasPressed = false;
  bool isBrakePressed = false;
  int steerDirection = 0;

  double _distanceCovered = 0;
  late final double _goalDistance = targetDurationSeconds * 0.64;
  double _elapsedSeconds = 0;
  int _collisions = 0;
  int _bonusPoints = 0;
  int _nearMisses = 0;

  double _invulnerableTimer = 0;
  double _shakeTimer = 0;
  double _spawnTimer = 0.4;
  double _bonusSpawnTimer = 2.0;
  double _scrollPhase = 0;
  bool _finished = false;

  final List<_RoadEntity> _traffic = [];
  final List<_RoadEntity> _bonuses = [];
  final List<_FloatingText> _floatingTexts = [];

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
    _horizonY = size.y * 0.25;
    _roadTopWidth = size.x * 0.14;
    _roadBottomWidth = (size.x * 0.92).clamp(270.0, 600.0);
  }

  void setDragDelta(double dx) {
    if (size.x <= 0) return;
    _useDragTarget = true;
    _targetDragLanePos =
        (_playerLanePos + (dx / (size.x * 0.34))).clamp(-0.86, 0.86);
    _playerLanePos = _targetDragLanePos;
  }

  void endDrag() {
    _useDragTarget = false;
  }

  double _roadWidthAt(double t) =>
      _roadTopWidth + (_roadBottomWidth - _roadTopWidth) * t;

  double _yAt(double t) {
    final curved = pow(t, 1.42).toDouble();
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
    if (_shakeTimer > 0) {
      _shakeTimer = (_shakeTimer - dt).clamp(0.0, 1.0);
    }

    // Hız fiziği
    if (isGasPressed) {
      _speed = (_speed + 0.85 * dt).clamp(0.25, 1.45);
    } else if (isBrakePressed) {
      _speed = (_speed - 1.30 * dt).clamp(0.22, 1.45);
    } else {
      _speed += (0.68 - _speed) * 2.0 * dt;
    }

    // Direksiyon fiziği
    if (!_useDragTarget) {
      _playerLanePos =
          (_playerLanePos + steerDirection * 1.55 * dt).clamp(-0.86, 0.86);
    }
    final targetTilt = steerDirection * 0.14;
    _playerTilt += (targetTilt - _playerTilt) * 12 * dt;

    _distanceCovered += _speed * dt;
    _scrollPhase = (_scrollPhase + _speed * 2.6 * dt) % 1.0;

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
        const Color(0xFFE2E8F0),
      ];
      _traffic.add(
        _RoadEntity(
          lanePos: lane,
          t: 0.02,
          speedFactor: 0.34 + _random.nextDouble() * 0.24,
          color: colors[_random.nextInt(colors.length)],
        ),
      );
      _spawnTimer = (0.90 - (_speed * 0.25)).clamp(0.42, 1.05);
    }

    // Altın bonus halkaları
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
      _bonusSpawnTimer = 2.4 + _random.nextDouble() * 1.5;
    }

    // Trafik çarpışma ve yakın geçiş (near-miss)
    const playerT = 0.83;
    for (final car in _traffic) {
      car.t += (_speed - car.speedFactor) * 0.88 * dt;
      final dT = (car.t - playerT).abs();
      final dLane = (car.lanePos - _playerLanePos).abs();

      if (_invulnerableTimer <= 0 && dT < 0.062 && dLane < 0.32) {
        _collisions += 1;
        _invulnerableTimer = 1.25;
        _shakeTimer = 0.32;
        _speed = 0.30;
        HapticFeedback.heavyImpact();
        _spawnFloatingText('HASAR!', const Color(0xFFF43F5E));
      } else if (!car.nearMissAwarded &&
          car.t > playerT + 0.06 &&
          dT < 0.14 &&
          dLane >= 0.32 &&
          dLane < 0.62 &&
          _speed > 0.72) {
        car.nearMissAwarded = true;
        _nearMisses += 1;
        HapticFeedback.lightImpact();
        _spawnFloatingText('YAKIN GEÇİŞ! +50 ₺', const Color(0xFF38BDF8));
      }
    }
    _traffic.removeWhere((c) => c.t > 1.15 || c.t < -0.1);

    // Bonus toplama
    for (final b in _bonuses) {
      b.t += _speed * 0.88 * dt;
      if (!b.collected &&
          (b.t - playerT).abs() < 0.07 &&
          (b.lanePos - _playerLanePos).abs() < 0.36) {
        b.collected = true;
        _bonusPoints += 1;
        HapticFeedback.lightImpact();
        _spawnFloatingText('+120 ₺', const Color(0xFFFBBF24));
      }
    }
    _bonuses.removeWhere((b) => b.collected || b.t > 1.15);

    for (final ft in _floatingTexts) {
      ft.life -= dt;
      ft.y -= 48 * dt;
    }
    _floatingTexts.removeWhere((ft) => ft.life <= 0);

    final progress = (_distanceCovered / _goalDistance).clamp(0.0, 1.0);
    final kmh = (_speed * 95).round();
    final remainingMeters =
        ((1.0 - progress) * targetDurationSeconds * 18).round();

    onHudUpdate?.call(
      progress,
      _collisions,
      _elapsedSeconds.round(),
      kmh,
      _bonusPoints,
      _nearMisses,
      remainingMeters,
    );

    if (progress >= 1.0) {
      _finished = true;
      HapticFeedback.mediumImpact();
      onCompleted(
        _elapsedSeconds.round(),
        _collisions,
        _bonusPoints,
        _nearMisses,
      );
    }
  }

  void _spawnFloatingText(String text, Color color) {
    _floatingTexts.add(
      _FloatingText(
        text: text,
        x: _xAt(_playerLanePos, 0.83),
        y: _yAt(0.83) - 55,
        color: color,
      ),
    );
  }

  @override
  void render(Canvas canvas) {
    canvas.save();
    if (_shakeTimer > 0) {
      final mag = _shakeTimer * 18;
      canvas.translate(
        (_random.nextDouble() - 0.5) * mag,
        (_random.nextDouble() - 0.5) * mag,
      );
    }

    // 1. Gün batımı / gece gökyüzü gradyanı
    final skyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF070B19),
          Color(0xFF172554),
          Color(0xFF312E81),
          Color(0xFF7C2D12),
        ],
        stops: [0.0, 0.5, 0.82, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, size.x, _horizonY));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.x, _horizonY), skyPaint);

    // 2. İstanbul silüeti (Galata, Köprü, Cami kubbesi)
    _drawIstanbulSkyline(canvas);

    // 3. Zemin
    canvas.drawRect(
      Rect.fromLTWH(0, _horizonY, size.x, size.y - _horizonY),
      Paint()..color = const Color(0xFF0B1120),
    );

    // 4. 2.5D Perspektif Yol
    final centerX = size.x / 2;
    final topHalf = _roadTopWidth / 2;
    final botHalf = _roadBottomWidth / 2;

    final roadPath = Path()
      ..moveTo(centerX - topHalf, _horizonY)
      ..lineTo(centerX + topHalf, _horizonY)
      ..lineTo(centerX + botHalf, size.y)
      ..lineTo(centerX - botHalf, size.y)
      ..close();
    canvas.drawPath(
      roadPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1E293B), Color(0xFF334155)],
        ).createShader(Rect.fromLTWH(0, _horizonY, size.x, size.y - _horizonY)),
    );

    // 5. Perspektif şeritler, bordürler, sokak lambaları ve pencereli binalar
    for (int i = 0; i < 9; i++) {
      final t1 = ((i / 9.0) + _scrollPhase / 9.0) % 1.0;
      final t2 = (t1 + 0.055).clamp(0.0, 1.0);
      if (t2 <= t1) continue;

      final y1 = _yAt(t1);
      final y2 = _yAt(t2);
      final w1 = _roadWidthAt(t1);
      final w2 = _roadWidthAt(t2);

      // Kırmızı-beyaz yarış/şehir bordürü
      final kerbColor = i.isEven
          ? const Color(0xFFF59E0B)
          : const Color(0xFFE2E8F0);
      final kerbPaint = Paint()
        ..color = kerbColor
        ..strokeWidth = (2 + t1 * 5);
      canvas.drawLine(
        Offset(centerX - w1 / 2, y1),
        Offset(centerX - w2 / 2, y2),
        kerbPaint,
      );
      canvas.drawLine(
        Offset(centerX + w1 / 2, y1),
        Offset(centerX + w2 / 2, y2),
        kerbPaint,
      );

      // Şerit çizgileri
      final dashPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.75)
        ..strokeWidth = (1.5 + t1 * 3.2);
      for (final laneFrac in [-0.33, 0.33]) {
        canvas.drawLine(
          Offset(centerX + laneFrac * (w1 / 2), y1),
          Offset(centerX + laneFrac * (w2 / 2), y2),
          dashPaint,
        );
      }

      _drawSideBuildingAndLamp(canvas, t1, isLeft: true);
      _drawSideBuildingAndLamp(canvas, t1, isLeft: false);
    }

    // 6. Altın Bonus Halkaları (parıltılı)
    for (final b in _bonuses) {
      final t = b.t.clamp(0.02, 1.0);
      final x = _xAt(b.lanePos, t);
      final y = _yAt(t);
      final r = 7 + t * 18;
      canvas.drawCircle(
        Offset(x, y),
        r + 4,
        Paint()
          ..color = const Color(0xFFFBBF24).withValues(alpha: 0.25)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6,
      );
      canvas.drawCircle(
        Offset(x, y),
        r,
        Paint()
          ..color = const Color(0xFFFBBF24)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }

    // 7. Trafik Araçları (uzaktan yakına sıralı)
    final sortedTraffic = [..._traffic]..sort((a, b) => a.t.compareTo(b.t));
    for (final car in sortedTraffic) {
      final t = car.t.clamp(0.02, 1.05);
      _drawDetailedCar(
        canvas,
        x: _xAt(car.lanePos, t),
        y: _yAt(t),
        scale: 0.24 + t * 0.96,
        bodyColor: car.color,
        tilt: 0,
        isPlayer: false,
        isBraking: false,
      );
    }

    // 8. Oyuncu Aracı
    final playerColor = switch (jobType) {
      JobType.taxi => const Color(0xFFFBBF24),
      JobType.courier => const Color(0xFFFB923C),
      JobType.rentalDelivery => const Color(0xFF38BDF8),
    };
    if (_invulnerableTimer <= 0 || (_invulnerableTimer * 10).floor().isEven) {
      _drawDetailedCar(
        canvas,
        x: _xAt(_playerLanePos, 0.83),
        y: _yAt(0.83),
        scale: 1.08,
        bodyColor: playerColor,
        tilt: _playerTilt,
        isPlayer: true,
        isBraking: isBrakePressed,
      );
    }

    // 9. Hız çizgileri (yüksek hızda)
    if (_speed > 0.95) {
      final speedAlpha = ((_speed - 0.95) * 0.5).clamp(0.05, 0.25);
      final speedPaint = Paint()
        ..color = Colors.white.withValues(alpha: speedAlpha)
        ..strokeWidth = 2;
      for (int i = 0; i < 6; i++) {
        final sx = i.isEven ? 12.0 + i * 6 : size.x - 12.0 - i * 6;
        final sy = _horizonY + ((_scrollPhase * 300 + i * 90) % (size.y - _horizonY));
        canvas.drawLine(Offset(sx, sy), Offset(sx, sy + 42), speedPaint);
      }
    }

    // 10. Yüzen +₺ / HASAR metinleri
    for (final ft in _floatingTexts) {
      final tp = TextPainter(
        text: TextSpan(
          text: ft.text,
          style: TextStyle(
            color: ft.color.withValues(alpha: ft.life.clamp(0.0, 1.0)),
            fontWeight: FontWeight.w900,
            fontSize: 16,
            shadows: const [Shadow(color: Colors.black, blurRadius: 6)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(ft.x - tp.width / 2, ft.y));
    }

    canvas.restore();
    super.render(canvas);
  }

  void _drawIstanbulSkyline(Canvas canvas) {
    final silPaint = Paint()..color = const Color(0xFF090E1A);
    // Yıldızlar
    final starPaint = Paint()..color = Colors.white54;
    for (int i = 0; i < 12; i++) {
      canvas.drawCircle(
        Offset(size.x * ((i * 0.13 + 0.05) % 0.95), _horizonY * ((i * 0.19 + 0.1) % 0.65)),
        1.2,
        starPaint,
      );
    }

    // Binalar + Galata Kulesi silüeti
    final xs = [0.06, 0.16, 0.27, 0.42, 0.60, 0.72, 0.85, 0.94];
    final hs = [34.0, 58.0, 28.0, 44.0, 48.0, 32.0, 62.0, 38.0];
    for (int i = 0; i < xs.length; i++) {
      canvas.drawRect(
        Rect.fromLTWH(size.x * xs[i] - 18, _horizonY - hs[i], 36, hs[i]),
        silPaint,
      );
    }
    // Boğaz Köprüsü ışıklı halatları
    final bridgePaint = Paint()
      ..color = const Color(0xFFF59E0B).withValues(alpha: 0.45)
      ..strokeWidth = 1.6;
    canvas.drawLine(
      Offset(size.x * 0.30, _horizonY - 14),
      Offset(size.x * 0.70, _horizonY - 14),
      bridgePaint,
    );
  }

  void _drawSideBuildingAndLamp(
    Canvas canvas,
    double t, {
    required bool isLeft,
  }) {
    final centerX = size.x / 2;
    final halfW = _roadWidthAt(t) / 2;
    final y = _yAt(t);
    final bWidth = 16 + t * 44;
    final bHeight = 20 + t * 66;
    final x = isLeft
        ? centerX - halfW - bWidth - (8 + t * 18)
        : centerX + halfW + (8 + t * 18);

    // Bina gövdesi
    canvas.drawRect(
      Rect.fromLTWH(x, y - bHeight, bWidth, bHeight),
      Paint()..color = const Color(0xFF162032),
    );

    // Işıklı pencere noktaları
    if (t > 0.25) {
      canvas.drawRect(
        Rect.fromLTWH(
          x + bWidth * 0.25,
          y - bHeight * 0.72,
          bWidth * 0.2,
          bHeight * 0.16,
        ),
        Paint()..color = const Color(0xFFFBBF24).withValues(alpha: 0.55),
      );
    }

    // Sokak lambası ışık konisi
    final lampX = isLeft ? centerX - halfW - 4 : centerX + halfW + 4;
    canvas.drawCircle(
      Offset(lampX, y - 10 - t * 28),
      2 + t * 5,
      Paint()..color = const Color(0xFFFDE68A).withValues(alpha: 0.65),
    );
  }

  void _drawDetailedCar(
    Canvas canvas, {
    required double x,
    required double y,
    required double scale,
    required Color bodyColor,
    required double tilt,
    required bool isPlayer,
    required bool isBraking,
  }) {
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(tilt);

    final w = 52 * scale;
    final h = 72 * scale;

    // Oyuncu far hüzmesi
    if (isPlayer) {
      final beamPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            const Color(0xFFFEF08A).withValues(alpha: 0.30),
            Colors.transparent,
          ],
        ).createShader(Rect.fromLTWH(-w * 0.9, -h * 2.2, w * 1.8, h * 1.8));
      final beamPath = Path()
        ..moveTo(-w * 0.34, -h * 0.45)
        ..lineTo(-w * 0.85, -h * 2.1)
        ..lineTo(w * 0.85, -h * 2.1)
        ..lineTo(w * 0.34, -h * 0.45)
        ..close();
      canvas.drawPath(beamPath, beamPaint);
    }

    // Zemin gölgesi
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(0, 6 * scale), width: w * 1.08, height: h),
        Radius.circular(11 * scale),
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.55),
    );

    // Tekerlekler
    final wheelPaint = Paint()..color = const Color(0xFF090D16);
    canvas.drawRect(
      Rect.fromLTWH(-w * 0.54, h * 0.12, w * 0.12, h * 0.28),
      wheelPaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.42, h * 0.12, w * 0.12, h * 0.28),
      wheelPaint,
    );

    // Ana gövde
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: w, height: h),
        Radius.circular(10 * scale),
      ),
      Paint()..color = bodyColor,
    );

    // Cam / Kabin
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(0, -h * 0.12),
          width: w * 0.76,
          height: h * 0.38,
        ),
        Radius.circular(6 * scale),
      ),
      Paint()..color = const Color(0xFF0F172A),
    );

    // Arka stoplar (fren yapınca parlar)
    final tailColor =
        isBraking ? const Color(0xFFFF1E42) : const Color(0xFFDC2626);
    final tailPaint = Paint()..color = tailColor;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-w * 0.42, h * 0.35, w * 0.24, h * 0.09),
        Radius.circular(2 * scale),
      ),
      tailPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.18, h * 0.35, w * 0.24, h * 0.09),
        Radius.circular(2 * scale),
      ),
      tailPaint,
    );

    // Tepe tabelası
    if (isPlayer) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(0, -h * 0.02),
            width: w * 0.38,
            height: h * 0.11,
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
  bool nearMissAwarded = false;

  _RoadEntity({
    required this.lanePos,
    required this.t,
    required this.speedFactor,
    required this.color,
  });
}

class _FloatingText {
  final String text;
  final double x;
  double y;
  final Color color;
  double life = 1.0;

  _FloatingText({
    required this.text,
    required this.x,
    required this.y,
    required this.color,
  });
}
