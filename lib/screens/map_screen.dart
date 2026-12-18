import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../data/istanbul_data.dart';
import '../models/district.dart';
import '../state/game_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/game_components.dart';

class MapScreen extends ConsumerStatefulWidget {
  final void Function(String districtId) onOpenJobsForDistrict;

  const MapScreen({super.key, required this.onOpenJobsForDistrict});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  static const _openFreeMapStyle = 'https://tiles.openfreemap.org/styles/dark';

  MapLibreMapController? _mapController;
  District _selectedDistrict = IstanbulData.districts.first;
  bool _offlineCardMode = false;
  bool _isMapLoading = true;
  bool _mapLoadFailed = false;

  void _onMapCreated(MapLibreMapController controller) {
    _mapController = controller;
  }

  Future<void> _onStyleLoaded() async {
    if (mounted) {
      setState(() {
        _isMapLoading = false;
        _mapLoadFailed = false;
      });
    }
    await _syncDistrictMarkers();
  }

  Future<void> _syncDistrictMarkers() async {
    final controller = _mapController;
    if (controller == null) return;

    try {
      await controller.clearCircles();
      for (final district in IstanbulData.districts) {
        final isSelected = district.id == _selectedDistrict.id;
        await controller.addCircle(
          CircleOptions(
            geometry: LatLng(district.latitude, district.longitude),
            circleRadius: isSelected ? 14 : 9,
            circleColor: isSelected ? '#F97316' : '#334155',
            circleStrokeWidth: isSelected ? 3 : 2,
            circleStrokeColor: '#F8FAFC',
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _mapLoadFailed = true);
      }
    }
  }

  Future<void> _focusDistrict(District district) async {
    setState(() => _selectedDistrict = district);
    if (_mapController != null && !_offlineCardMode) {
      await _syncDistrictMarkers();
      await _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(district.latitude, district.longitude),
          13.2,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final gameState = ref.watch(gameControllerProvider);
    final isUnlocked =
        gameState.reputationLevel >= _selectedDistrict.requiredReputationLevel;
    final branchCount = gameState.branches
        .where((b) => b.districtId == _selectedDistrict.id)
        .length;

    return Stack(
      children: [
        if (_offlineCardMode)
          _StylizedIstanbulMapView(
            districts: IstanbulData.districts,
            selected: _selectedDistrict,
            reputationLevel: gameState.reputationLevel,
            branchCounts: {
              for (final d in IstanbulData.districts)
                d.id: gameState.branches
                    .where((b) => b.districtId == d.id)
                    .length,
            },
            onSelect: _focusDistrict,
          )
        else
          MapLibreMap(
            styleString: _openFreeMapStyle,
            initialCameraPosition: CameraPosition(
              target: LatLng(
                _selectedDistrict.latitude,
                _selectedDistrict.longitude,
              ),
              zoom: 12.2,
            ),
            onMapCreated: _onMapCreated,
            onStyleLoadedCallback: _onStyleLoaded,
            myLocationEnabled: false,
            compassEnabled: true,
          ),

        // Hafif üst/alt koyu geçiş
        IgnorePointer(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppTheme.bgPrimary.withValues(alpha: 0.45),
                  Colors.transparent,
                  Colors.transparent,
                ],
                stops: const [0.0, 0.2, 1.0],
              ),
            ),
          ),
        ),

        // Yükleniyor göstergesi
        if (!_offlineCardMode && _isMapLoading)
          const Positioned(
            top: 72,
            left: AppTheme.space16,
            child: StatBadge(
              icon: Icons.satellite_alt_rounded,
              color: AppTheme.infoCyan,
              text: 'Gece haritası yükleniyor...',
            ),
          ),

        // Hata durumu
        if (!_offlineCardMode && _mapLoadFailed)
          Positioned(
            top: 72,
            left: AppTheme.space16,
            right: AppTheme.space16,
            child: StatusStateCard(
              kind: StatusKind.error,
              title: 'Canlı harita yüklenemedi',
              message: 'Stilize gece haritasına geçerek devam edebilirsin.',
              actionLabel: 'Stilize Haritaya Geç',
              onAction: () => setState(() => _offlineCardMode = true),
            ),
          ),

        // Üst seçili ilçe ve mod çubuğu
        Positioned(
          top: AppTheme.space8,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppTheme.space16),
              child: Row(
                children: [
                  ...IstanbulData.districts.map((district) {
                    final selected = district.id == _selectedDistrict.id;
                    final unlocked = gameState.reputationLevel >=
                        district.requiredReputationLevel;
                    return Padding(
                      padding: const EdgeInsets.only(right: AppTheme.space8),
                      child: ChoiceChip(
                        selected: selected,
                        avatar: Icon(
                          unlocked
                              ? Icons.location_on_rounded
                              : Icons.lock_outline_rounded,
                          size: 16,
                          color: selected
                              ? AppTheme.accentOrange
                              : AppTheme.textSecondary,
                        ),
                        label: Text(district.name),
                        onSelected: (_) => _focusDistrict(district),
                      ),
                    );
                  }),
                  ActionChip(
                    avatar: Icon(
                      _offlineCardMode
                          ? Icons.public_rounded
                          : Icons.layers_outlined,
                      size: 16,
                      color: AppTheme.accentOrange,
                    ),
                    label: Text(
                      _offlineCardMode ? 'Canlı Harita' : 'Stilize Harita',
                    ),
                    onPressed: () {
                      setState(() {
                        _offlineCardMode = !_offlineCardMode;
                        if (!_offlineCardMode) _isMapLoading = true;
                      });
                    },
                  ),
                ],
              ),
            ),
          ),
        ),

        // Sürüklenebilir Buzlu Cam İlçe Paneli
        DraggableScrollableSheet(
          initialChildSize: 0.31,
          minChildSize: 0.22,
          maxChildSize: 0.56,
          snap: true,
          snapSizes: const [0.22, 0.31, 0.56],
          builder: (context, scrollController) {
            return ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppTheme.radiusSheet),
              ),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xE614203B), Color(0xF50B1222)],
                    ),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AppTheme.radiusSheet),
                    ),
                    border: Border(
                      top: BorderSide(
                        color: AppTheme.accentOrange.withValues(alpha: 0.35),
                      ),
                    ),
                  ),
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(
                      AppTheme.space16,
                      AppTheme.space8,
                      AppTheme.space16,
                      AppTheme.space16,
                    ),
                    children: [
                      Center(
                        child: Container(
                          width: 44,
                          height: 4,
                          margin: const EdgeInsets.only(
                            bottom: AppTheme.space12Value,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white24,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _selectedDistrict.name,
                              style: AppTheme.screenTitle,
                            ),
                          ),
                          StatBadge(
                            icon: Icons.storefront_rounded,
                            color: AppTheme.accentOrange,
                            text: 'Şube: $branchCount',
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTheme.space8),
                      Text(_selectedDistrict.description, style: AppTheme.body),
                      const SizedBox(height: AppTheme.space16),
                      Row(
                        children: [
                          Expanded(
                            child: _DistrictMetric(
                              label: 'Talep',
                              value: '${_selectedDistrict.demandMultiplier}x',
                              accent: AppTheme.accentAmber,
                            ),
                          ),
                          const SizedBox(width: AppTheme.space8),
                          Expanded(
                            child: _DistrictMetric(
                              label: 'Günlük Kira',
                              value: '${_selectedDistrict.dailyRent} ₺',
                              accent: AppTheme.moneyGreen,
                              isAmount: true,
                            ),
                          ),
                          const SizedBox(width: AppTheme.space8),
                          Expanded(
                            child: _DistrictMetric(
                              label: 'Rekabet',
                              value: _selectedDistrict.competitionLabel,
                              accent: AppTheme.infoCyan,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTheme.space16),
                      if (!isUnlocked)
                        Container(
                          margin: const EdgeInsets.only(
                            bottom: AppTheme.space12Value,
                          ),
                          padding: const EdgeInsets.all(AppTheme.space12Value),
                          decoration: BoxDecoration(
                            color: AppTheme.accentOrange.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color:
                                  AppTheme.accentOrange.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.lock_outline_rounded,
                                color: AppTheme.accentOrange,
                                size: 20,
                              ),
                              const SizedBox(width: AppTheme.space8),
                              Expanded(
                                child: Text(
                                  'Bu ilçeyi açmak için İtibar Seviyesi '
                                  '${_selectedDistrict.requiredReputationLevel} gerekli.',
                                  style: AppTheme.label.copyWith(
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: isUnlocked
                              ? () => widget.onOpenJobsForDistrict(
                                    _selectedDistrict.id,
                                  )
                              : null,
                          icon: Icon(
                            isUnlocked
                                ? Icons.route_rounded
                                : Icons.lock_outline_rounded,
                          ),
                          label: Text(
                            isUnlocked
                                ? '${_selectedDistrict.name} Görevlerini Gör'
                                : 'Kilitli (Sv. ${_selectedDistrict.requiredReputationLevel})',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _DistrictMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;
  final bool isAmount;

  const _DistrictMetric({
    required this.label,
    required this.value,
    required this.accent,
    this.isAmount = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.space12Value),
      decoration: BoxDecoration(
        color: AppTheme.bgElevated.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTheme.label),
          const SizedBox(height: AppTheme.space4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.body.copyWith(
              color: isAmount ? AppTheme.moneyGreen : AppTheme.textPrimary,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _StylizedIstanbulMapView extends StatelessWidget {
  final List<District> districts;
  final District selected;
  final int reputationLevel;
  final Map<String, int> branchCounts;
  final void Function(District) onSelect;

  const _StylizedIstanbulMapView({
    required this.districts,
    required this.selected,
    required this.reputationLevel,
    required this.branchCounts,
    required this.onSelect,
  });

  static const Map<String, Offset> _districtOffsets = {
    'besiktas': Offset(0.35, 0.29),
    'uskudar': Offset(0.64, 0.37),
    'kadikoy': Offset(0.67, 0.54),
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppTheme.bgGradient),
      child: InteractiveViewer(
        minScale: 0.9,
        maxScale: 2.5,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;
            return Stack(
              children: [
                CustomPaint(
                  size: Size(w, h),
                  painter: _IstanbulCoastPainter(),
                ),
                ...districts.map((d) {
                  final rel = _districtOffsets[d.id] ?? const Offset(0.5, 0.5);
                  final unlocked = reputationLevel >= d.requiredReputationLevel;
                  final isSel = d.id == selected.id;
                  final branches = branchCounts[d.id] ?? 0;

                  return Positioned(
                    left: (w * rel.dx - 66).clamp(8.0, w - 144),
                    top: (h * rel.dy - 24).clamp(64.0, h - 180),
                    child: GestureDetector(
                      onTap: () => onSelect(d),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        constraints: const BoxConstraints(
                          minHeight: AppTheme.minTouchTarget,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.space12Value,
                          vertical: AppTheme.space8,
                        ),
                        decoration: BoxDecoration(
                          gradient: isSel
                              ? AppTheme.accentGradient
                              : AppTheme.cardGradient,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSel
                                ? AppTheme.textPrimary
                                : (unlocked
                                    ? AppTheme.accentOrange
                                    : AppTheme.borderSubtle),
                            width: isSel ? 2 : 1.2,
                          ),
                          boxShadow: isSel
                              ? AppTheme.glowShadow(AppTheme.accentOrange)
                              : AppTheme.cardShadow,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              unlocked
                                  ? Icons.location_on_rounded
                                  : Icons.lock_outline_rounded,
                              size: 16,
                              color: isSel
                                  ? AppTheme.bgPrimary
                                  : (unlocked
                                      ? AppTheme.accentOrange
                                      : AppTheme.textMuted),
                            ),
                            const SizedBox(width: AppTheme.space4),
                            Text(
                              branches > 0 ? '${d.name} ($branches)' : d.name,
                              style: AppTheme.label.copyWith(
                                color: isSel
                                    ? AppTheme.bgPrimary
                                    : AppTheme.textPrimary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _IstanbulCoastPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF07152D), Color(0xFF040C1D)],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // Hafif radar ızgarası
    final gridPaint = Paint()
      ..color = const Color(0xFF1E3A5F).withValues(alpha: 0.2)
      ..strokeWidth = 1;
    for (double x = 0; x < w; x += 36) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), gridPaint);
    }
    for (double y = 0; y < h; y += 36) {
      canvas.drawLine(Offset(0, y), Offset(w, y), gridPaint);
    }

    final landPaint = Paint()..color = const Color(0xFF13203A);
    final shorePaint = Paint()
      ..color = AppTheme.infoCyan.withValues(alpha: 0.28)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    // Avrupa Yakası
    final europe = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.45, 0)
      ..quadraticBezierTo(w * 0.49, h * 0.25, w * 0.44, h * 0.45)
      ..quadraticBezierTo(w * 0.38, h * 0.52, w * 0.24, h * 0.56)
      ..quadraticBezierTo(w * 0.14, h * 0.62, 0, h * 0.65)
      ..close();
    canvas.drawPath(europe, landPaint);
    canvas.drawPath(europe, shorePaint);

    // Anadolu Yakası
    final asia = Path()
      ..moveTo(w * 0.56, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.78)
      ..quadraticBezierTo(w * 0.75, h * 0.75, w * 0.60, h * 0.66)
      ..quadraticBezierTo(w * 0.54, h * 0.45, w * 0.55, h * 0.22)
      ..close();
    canvas.drawPath(asia, landPaint);
    canvas.drawPath(asia, shorePaint);

    // Boğaz Köprüleri (parlak turuncu)
    final bridgeGlow = Paint()
      ..color = AppTheme.accentOrange.withValues(alpha: 0.35)
      ..strokeWidth = 8;
    final bridgePaint = Paint()
      ..color = AppTheme.accentAmber
      ..strokeWidth = 2.6;
    canvas.drawLine(
      Offset(w * 0.44, h * 0.29),
      Offset(w * 0.55, h * 0.31),
      bridgeGlow,
    );
    canvas.drawLine(
      Offset(w * 0.44, h * 0.29),
      Offset(w * 0.55, h * 0.31),
      bridgePaint,
    );
    canvas.drawLine(
      Offset(w * 0.46, h * 0.17),
      Offset(w * 0.56, h * 0.18),
      bridgeGlow,
    );
    canvas.drawLine(
      Offset(w * 0.46, h * 0.17),
      Offset(w * 0.56, h * 0.18),
      bridgePaint,
    );

    // Bağlantı hatları
    final roadPaint = Paint()
      ..color = AppTheme.accentOrange.withValues(alpha: 0.32)
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(w * 0.35, h * 0.29),
      Offset(w * 0.64, h * 0.37),
      roadPaint,
    );
    canvas.drawLine(
      Offset(w * 0.64, h * 0.37),
      Offset(w * 0.67, h * 0.54),
      roadPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
