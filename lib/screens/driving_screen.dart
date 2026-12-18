import 'dart:async';
import 'dart:math';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../data/istanbul_data.dart';
import '../models/job_offer.dart';
import '../services/economy_engine.dart';
import '../state/game_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/adaptive_ui.dart';
import '../widgets/game_components.dart';
import '../widgets/game_illustrations.dart';

class _RouteEventChoice {
  final String label;
  final String effect;
  final int bonusCash;
  final int bonusRep;
  final double progressJump;
  final int collisionsDelta;
  final int secondsDelta;
  final Color color;

  const _RouteEventChoice({
    required this.label,
    required this.effect,
    this.bonusCash = 0,
    this.bonusRep = 0,
    this.progressJump = 0,
    this.collisionsDelta = 0,
    this.secondsDelta = 0,
    this.color = AppTheme.accentOrange,
  });
}

class _RouteEvent {
  final double triggerProgress;
  final IconData icon;
  final String title;
  final String description;
  final _RouteEventChoice left;
  final _RouteEventChoice right;

  const _RouteEvent({
    required this.triggerProgress,
    required this.icon,
    required this.title,
    required this.description,
    required this.left,
    required this.right,
  });
}

class DrivingScreen extends ConsumerStatefulWidget {
  final JobOffer job;

  const DrivingScreen({super.key, required this.job});

  @override
  ConsumerState<DrivingScreen> createState() => _DrivingScreenState();
}

class _DrivingScreenState extends ConsumerState<DrivingScreen> {
  static const _darkMapStyle = 'https://tiles.openfreemap.org/styles/dark';

  static const Map<String, List<LatLng>> _districtWaypoints = {
    'kadikoy': [
      LatLng(40.9929, 29.0235), // Rıhtım
      LatLng(40.9906, 29.0294), // Altıyol
      LatLng(40.9854, 29.0319), // Bahariye
      LatLng(40.9803, 29.0258), // Moda Sahil
    ],
    'uskudar': [
      LatLng(41.0268, 29.0156), // Meydan
      LatLng(41.0222, 29.0079), // Salacak
      LatLng(41.0352, 29.0300), // Kuzguncuk
      LatLng(41.0428, 29.0402), // Beylerbeyi
    ],
    'besiktas': [
      LatLng(41.0423, 29.0067), // Meydan
      LatLng(41.0466, 29.0091), // Barbaros
      LatLng(41.0492, 29.0169), // Yıldız
      LatLng(41.0476, 29.0268), // Ortaköy
    ],
  };

  static const List<_RouteEvent> _events = [
    _RouteEvent(
      triggerProgress: 0.28,
      icon: Icons.traffic_rounded,
      title: 'Trafik Yoğunlaştı',
      description: 'Ana caddede kilitlenme başladı. Nasıl ilerleyelim?',
      left: _RouteEventChoice(
        label: 'Ara Sokağa Gir',
        effect: 'Hızlı +%12 • Düşük risk',
        progressJump: 0.12,
        bonusCash: 100,
        color: AppTheme.accentOrange,
      ),
      right: _RouteEventChoice(
        label: 'Ana Yolda Kal',
        effect: 'Güvenli • +10 İtibar',
        bonusRep: 10,
        color: AppTheme.infoCyan,
      ),
    ),
    _RouteEvent(
      triggerProgress: 0.58,
      icon: Icons.add_box_rounded,
      title: 'Yol Üstü Fırsat',
      description: 'Hemen yanında ekspres bir müşteri/paket bekliyor!',
      left: _RouteEventChoice(
        label: 'Durup Al',
        effect: '+250 ₺ • +2s',
        bonusCash: 250,
        bonusRep: 8,
        secondsDelta: 2,
        color: AppTheme.moneyGreen,
      ),
      right: _RouteEventChoice(
        label: 'Hızla Geç',
        effect: 'Hızlı +%10 • +12 İtibar',
        progressJump: 0.10,
        bonusRep: 12,
        color: AppTheme.accentOrange,
      ),
    ),
    _RouteEvent(
      triggerProgress: 0.82,
      icon: Icons.bolt_rounded,
      title: 'Yeşil Dalga!',
      description: 'Tüm ışıklar yeşile döndü. Tempo artırmaya değer mi?',
      left: _RouteEventChoice(
        label: 'Gazı Köklemeye Devam',
        effect: 'Bitişe yakın • +150 ₺',
        progressJump: 0.14,
        bonusCash: 150,
        color: AppTheme.accentAmber,
      ),
      right: _RouteEventChoice(
        label: 'Konforlu Bitir',
        effect: 'Müşteri memnun • +18 İtibar',
        bonusRep: 18,
        color: AppTheme.infoCyan,
      ),
    ),
  ];

  MapLibreMapController? _mapController;
  Circle? _vehicleCircle;
  bool _useStylizedFallback = false;
  bool _isMapLoading = true;

  Timer? _tickTimer;
  double _progress = 0.0;
  double _elapsedSeconds = 0.0;
  double _turboTimer = 0.0;
  double _turboCooldown = 0.0;
  int _bonusCash = 0;
  int _bonusRep = 0;
  int _collisions = 0;
  int _nextEventIdx = 0;
  _RouteEvent? _activeEvent;
  String? _toastMessage;
  Color _toastColor = AppTheme.accentOrange;
  bool _finished = false;

  late final List<LatLng> _waypoints;

  @override
  void initState() {
    super.initState();
    _waypoints = _districtWaypoints[widget.job.districtId] ??
        _districtWaypoints['kadikoy']!;
    _startRouteLoop();
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    super.dispose();
  }

  void _startRouteLoop() {
    _tickTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (!mounted || _finished || _activeEvent != null) return;

      const dt = 0.1;
      setState(() {
        _elapsedSeconds += dt;
        if (_turboTimer > 0) _turboTimer = max(0, _turboTimer - dt);
        if (_turboCooldown > 0) _turboCooldown = max(0, _turboCooldown - dt);

        // ~18 saniyelik akıcı rota (turbo ile daha hızlı)
        const baseRate = 0.056;
        final speedMult = _turboTimer > 0 ? 1.85 : 1.0;
        _progress = (_progress + baseRate * speedMult * dt).clamp(0.0, 1.0);

        if (_nextEventIdx < _events.length &&
            _progress >= _events[_nextEventIdx].triggerProgress) {
          _activeEvent = _events[_nextEventIdx];
          _nextEventIdx += 1;
          HapticFeedback.lightImpact();
        }
      });

      _updateMapVehicleMarker();

      if (_progress >= 1.0) {
        _finishRoute();
      }
    });
  }

  LatLng _interpolatePosition(double t) {
    if (_waypoints.length < 2) return _waypoints.first;
    final scaled = t.clamp(0.0, 1.0) * (_waypoints.length - 1);
    final idx = scaled.floor().clamp(0, _waypoints.length - 2);
    final localT = scaled - idx;
    final a = _waypoints[idx];
    final b = _waypoints[idx + 1];
    return LatLng(
      a.latitude + (b.latitude - a.latitude) * localT,
      a.longitude + (b.longitude - a.longitude) * localT,
    );
  }

  Future<void> _onStyleLoaded() async {
    if (!mounted) return;
    setState(() => _isMapLoading = false);

    final controller = _mapController;
    if (controller == null) return;

    try {
      await controller.addLine(
        LineOptions(
          geometry: _waypoints,
          lineColor: '#F97316',
          lineWidth: 5.0,
          lineOpacity: 0.9,
        ),
      );
      await controller.addCircle(
        CircleOptions(
          geometry: _waypoints.last,
          circleRadius: 10,
          circleColor: '#22C55E',
          circleStrokeColor: '#FFFFFF',
          circleStrokeWidth: 2,
        ),
      );
      _vehicleCircle = await controller.addCircle(
        CircleOptions(
          geometry: _interpolatePosition(_progress),
          circleRadius: 9,
          circleColor: '#FBBF24',
          circleStrokeColor: '#060B18',
          circleStrokeWidth: 3,
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(() => _useStylizedFallback = true);
      }
    }
  }

  Future<void> _updateMapVehicleMarker() async {
    final controller = _mapController;
    final circle = _vehicleCircle;
    if (controller == null || circle == null || _useStylizedFallback) return;

    try {
      final pos = _interpolatePosition(_progress);
      await controller.updateCircle(
        circle,
        CircleOptions(geometry: pos),
      );
    } catch (_) {
      // Harita güncellemesi sessizce atlanır.
    }
  }

  void _triggerTurbo() {
    if (_turboCooldown > 0 || _activeEvent != null || _finished) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _turboTimer = 2.4;
      _turboCooldown = 4.5;
      _bonusCash += 40;
      _showToast('TURBO AKTİF! +40 ₺', AppTheme.accentAmber);
    });
  }

  void _pickChoice(_RouteEventChoice choice) {
    HapticFeedback.selectionClick();
    setState(() {
      _bonusCash += choice.bonusCash;
      _bonusRep += choice.bonusRep;
      _collisions += choice.collisionsDelta;
      _elapsedSeconds += choice.secondsDelta;
      _progress = (_progress + choice.progressJump).clamp(0.0, 1.0);
      _activeEvent = null;
      _showToast('${choice.label} • ${choice.effect}', choice.color);
    });
    _updateMapVehicleMarker();
    if (_progress >= 1.0) {
      _finishRoute();
    }
  }

  void _showToast(String message, Color color) {
    _toastMessage = message;
    _toastColor = color;
    Future.delayed(const Duration(milliseconds: 1600), () {
      if (mounted && _toastMessage == message) {
        setState(() => _toastMessage = null);
      }
    });
  }

  void _finishRoute() {
    if (_finished) return;
    _finished = true;
    _tickTimer?.cancel();
    HapticFeedback.mediumImpact();

    final baseResult = EconomyEngine.calculateDrivingResult(
      job: widget.job,
      elapsedSeconds: max(1, _elapsedSeconds.round()),
      collisions: _collisions,
    );
    final result = DrivingResult(
      job: baseResult.job,
      elapsedSeconds: baseResult.elapsedSeconds,
      collisions: baseResult.collisions,
      cashEarned: baseResult.cashEarned + _bonusCash,
      reputationEarned: baseResult.reputationEarned + _bonusRep,
    );

    ref.read(gameControllerProvider.notifier).completeDrivingJob(result);

    if (!mounted) return;
    if (isApplePlatform(context)) {
      showCupertinoDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => CupertinoAlertDialog(
          title: const Text('Sefer Tamamlandı!'),
          content: Padding(
            padding: const EdgeInsets.only(top: AppTheme.space8),
            child: Text(
              '${widget.job.title}\n'
              'Süre: ${result.elapsedSeconds} sn\n'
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
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: GlassCard(
          gradient: AppTheme.heroCardGradient,
          borderColor: AppTheme.moneyGreen.withValues(alpha: 0.45),
          padding: const EdgeInsets.all(AppTheme.space24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  JobTypeEmblem(type: widget.job.type, size: 50),
                  const SizedBox(width: AppTheme.space12Value),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Sefer Tamamlandı!', style: AppTheme.cardTitle),
                        Text(widget.job.title, style: AppTheme.label),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.space16),
              _ResultRow(label: 'Süre', value: '${result.elapsedSeconds} sn'),
              _ResultRow(label: 'Ekstra Bonus', value: '+$_bonusCash ₺'),
              _ResultRow(label: 'İtibar', value: '+${result.reputationEarned}'),
              const Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Toplam Kazanç', style: AppTheme.body),
                  Text('+${result.cashEarned} ₺', style: AppTheme.amountLarge),
                ],
              ),
              const SizedBox(height: AppTheme.space16),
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
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final district = IstanbulData.districtById(widget.job.districtId);
    final remainingMeters = max(0, ((1.0 - _progress) * 1400).round());
    final isTurboReady = _turboCooldown <= 0 && _activeEvent == null;

    return Scaffold(
      backgroundColor: AppTheme.bgPrimary,
      body: Stack(
        children: [
          // Canlı Koyu Harita veya Stilize Taktik Harita Yedeği
          if (_useStylizedFallback)
            _LiveStylizedRouteCanvas(
              progress: _progress,
              districtName: district.name,
              isTurbo: _turboTimer > 0,
            )
          else
            MapLibreMap(
              styleString: _darkMapStyle,
              initialCameraPosition: CameraPosition(
                target: _waypoints[1],
                zoom: 13.8,
              ),
              onMapCreated: (c) => _mapController = c,
              onStyleLoadedCallback: _onStyleLoaded,
              myLocationEnabled: false,
              compassEnabled: false,
            ),

          // Harita üstü hafif vinyet (kart okunabilirliği)
          IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppTheme.bgPrimary.withValues(alpha: 0.65),
                    Colors.transparent,
                    Colors.transparent,
                    AppTheme.bgPrimary.withValues(alpha: 0.85),
                  ],
                  stops: const [0.0, 0.2, 0.65, 1.0],
                ),
              ),
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppTheme.space16),
              child: Column(
                children: [
                  // Üst Buzlu Cam Rota HUD
                  GlassCard(
                    blur: true,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.space12Value,
                      vertical: AppTheme.space12Value,
                    ),
                    borderColor: _turboTimer > 0
                        ? AppTheme.accentAmber.withValues(alpha: 0.7)
                        : AppTheme.borderHighlight,
                    child: Column(
                      children: [
                        Row(
                          children: [
                            IconButton(
                              onPressed: () => Navigator.of(context).pop(),
                              tooltip: 'Çık',
                              icon: const Icon(
                                Icons.close_rounded,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(width: AppTheme.space4),
                            JobTypeEmblem(type: widget.job.type, size: 40),
                            const SizedBox(width: AppTheme.space12Value),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.job.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTheme.cardTitle,
                                  ),
                                  Text(
                                    '${district.name} • Kalan: ${remainingMeters}m',
                                    style: AppTheme.label,
                                  ),
                                ],
                              ),
                            ),
                            StatBadge(
                              icon: Icons.payments_rounded,
                              color: AppTheme.moneyGreen,
                              text: '+${widget.job.baseReward + _bonusCash} ₺',
                              boldText: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppTheme.space12Value),
                        ConditionBar(
                          progress: _progress,
                          height: 9,
                          color: _turboTimer > 0
                              ? AppTheme.accentAmber
                              : AppTheme.accentOrange,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppTheme.space8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (!_useStylizedFallback && _isMapLoading)
                        const StatBadge(
                          icon: Icons.satellite_alt_rounded,
                          color: AppTheme.infoCyan,
                          text: 'Harita yükleniyor...',
                        )
                      else
                        StatBadge(
                          icon: Icons.timer_outlined,
                          color: AppTheme.textSecondary,
                          text: '${_elapsedSeconds.round()} sn',
                        ),
                      ActionChip(
                        avatar: Icon(
                          _useStylizedFallback
                              ? Icons.public_rounded
                              : Icons.layers_outlined,
                          size: 16,
                          color: AppTheme.accentOrange,
                        ),
                        label: Text(
                          _useStylizedFallback ? 'Canlı Harita' : 'Radar Modu',
                        ),
                        onPressed: () {
                          setState(
                            () => _useStylizedFallback = !_useStylizedFallback,
                          );
                        },
                      ),
                    ],
                  ),

                  if (_toastMessage != null) ...[
                    const SizedBox(height: AppTheme.space12Value),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.space16,
                        vertical: AppTheme.space8,
                      ),
                      decoration: BoxDecoration(
                        color: _toastColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _toastColor),
                      ),
                      child: Text(
                        _toastMessage!,
                        style: AppTheme.label.copyWith(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],

                  const Spacer(),

                  // Taktik Karar Kartı (Mini Oyun Olayı)
                  if (_activeEvent != null)
                    GlassCard(
                      blur: true,
                      borderColor: AppTheme.accentOrange.withValues(alpha: 0.65),
                      gradient: AppTheme.heroCardGradient,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppTheme.accentOrange
                                      .withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  _activeEvent!.icon,
                                  color: AppTheme.accentOrange,
                                ),
                              ),
                              const SizedBox(width: AppTheme.space12Value),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _activeEvent!.title,
                                      style: AppTheme.cardTitle,
                                    ),
                                    Text(
                                      _activeEvent!.description,
                                      style: AppTheme.label.copyWith(
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppTheme.space16),
                          Row(
                            children: [
                              Expanded(
                                child: _DecisionButton(
                                  choice: _activeEvent!.left,
                                  onTap: () => _pickChoice(_activeEvent!.left),
                                ),
                              ),
                              const SizedBox(width: AppTheme.space8),
                              Expanded(
                                child: _DecisionButton(
                                  choice: _activeEvent!.right,
                                  onTap: () => _pickChoice(_activeEvent!.right),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    )
                  else
                    // Alt Kontrol Paneli (Turbo + Canlı İlerleme)
                    GlassCard(
                      blur: true,
                      borderColor: AppTheme.borderHighlight,
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Rota İlerlemesi %${(_progress * 100).round()}',
                                  style: AppTheme.cardTitle,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _turboTimer > 0
                                      ? 'Yüksek tempo aktif!'
                                      : 'Kısa karar kartlarıyla bonusu artır',
                                  style: AppTheme.label,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppTheme.space12Value),
                          SizedBox(
                            height: 52,
                            child: FilledButton.icon(
                              onPressed: isTurboReady ? _triggerTurbo : null,
                              style: FilledButton.styleFrom(
                                backgroundColor: AppTheme.accentAmber,
                              ),
                              icon: const Icon(Icons.bolt_rounded),
                              label: Text(
                                isTurboReady
                                    ? 'TURBO'
                                    : '${_turboCooldown.ceil()}s',
                              ),
                            ),
                          ),
                        ],
                      ),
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

class _DecisionButton extends StatelessWidget {
  final _RouteEventChoice choice;
  final VoidCallback onTap;

  const _DecisionButton({required this.choice, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 74),
        padding: const EdgeInsets.all(AppTheme.space12Value),
        decoration: BoxDecoration(
          color: choice.color.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: choice.color.withValues(alpha: 0.65)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              choice.label,
              style: AppTheme.body.copyWith(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              choice.effect,
              style: AppTheme.label.copyWith(color: choice.color),
            ),
          ],
        ),
      ),
    );
  }
}

class _LiveStylizedRouteCanvas extends StatelessWidget {
  final double progress;
  final String districtName;
  final bool isTurbo;

  const _LiveStylizedRouteCanvas({
    required this.progress,
    required this.districtName,
    required this.isTurbo,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppTheme.bgGradient),
      child: CustomPaint(
        size: Size.infinite,
        painter: _RadarRoutePainter(progress: progress, isTurbo: isTurbo),
      ),
    );
  }
}

class _RadarRoutePainter extends CustomPainter {
  final double progress;
  final bool isTurbo;

  _RadarRoutePainter({required this.progress, required this.isTurbo});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Taktik ızgara çizgileri
    final gridPaint = Paint()
      ..color = const Color(0xFF1E3A5F).withValues(alpha: 0.25)
      ..strokeWidth = 1;
    for (double x = 0; x < w; x += 36) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), gridPaint);
    }
    for (double y = 0; y < h; y += 36) {
      canvas.drawLine(Offset(0, y), Offset(w, y), gridPaint);
    }

    // Parlak şehir yolu kıvrımı
    final path = Path()
      ..moveTo(w * 0.20, h * 0.68)
      ..cubicTo(w * 0.22, h * 0.45, w * 0.78, h * 0.52, w * 0.78, h * 0.28);

    canvas.drawPath(
      path,
      Paint()
        ..color = AppTheme.borderSubtle
        ..strokeWidth = 12
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );

    final metric = path.computeMetrics().first;
    final activeLen = metric.length * progress.clamp(0.0, 1.0);
    final activePath = metric.extractPath(0, activeLen);

    // Parlayan rota izi
    canvas.drawPath(
      activePath,
      Paint()
        ..color = (isTurbo ? AppTheme.accentAmber : AppTheme.accentOrange)
            .withValues(alpha: 0.35)
        ..strokeWidth = 18
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );
    canvas.drawPath(
      activePath,
      Paint()
        ..color = isTurbo ? AppTheme.accentAmber : AppTheme.accentOrange
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );

    // Başlangıç ve hedef pinleri
    final startPos = metric.getTangentForOffset(0)!.position;
    final endPos = metric.getTangentForOffset(metric.length)!.position;
    final vehiclePos = metric.getTangentForOffset(activeLen)!.position;

    canvas.drawCircle(startPos, 8, Paint()..color = AppTheme.infoCyan);
    canvas.drawCircle(endPos, 11, Paint()..color = AppTheme.moneyGreen);
    canvas.drawCircle(
      endPos,
      20,
      Paint()..color = AppTheme.moneyGreen.withValues(alpha: 0.22),
    );

    // Hareketli araç sinyali
    canvas.drawCircle(
      vehiclePos,
      isTurbo ? 26 : 19,
      Paint()
        ..color = (isTurbo ? AppTheme.accentAmber : AppTheme.accentOrange)
            .withValues(alpha: 0.28),
    );
    canvas.drawCircle(
      vehiclePos,
      10,
      Paint()..color = AppTheme.accentAmber,
    );
    canvas.drawCircle(
      vehiclePos,
      10,
      Paint()
        ..color = AppTheme.textPrimary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(covariant _RadarRoutePainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.isTurbo != isTurbo;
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
