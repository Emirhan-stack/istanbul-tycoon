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
  static const _openFreeMapStyle =
      'https://tiles.openfreemap.org/styles/positron';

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
            circleRadius: isSelected ? 13 : 9,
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

        // Canlı harita yükleniyor göstergesi
        if (!_offlineCardMode && _isMapLoading)
          Positioned(
            top: 72,
            left: AppTheme.space16,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.space12Value,
                vertical: AppTheme.space8,
              ),
              decoration: BoxDecoration(
                color: AppTheme.bgSurface.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                border: Border.all(color: AppTheme.borderSubtle),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator.adaptive(strokeWidth: 2),
                  ),
                  SizedBox(width: AppTheme.space8),
                  Text('Harita yükleniyor...', style: AppTheme.label),
                ],
              ),
            ),
          ),

        // Harita hata durumu banner'ı
        if (!_offlineCardMode && _mapLoadFailed)
          Positioned(
            top: 72,
            left: AppTheme.space16,
            right: AppTheme.space16,
            child: StatusStateCard(
              kind: StatusKind.error,
              title: 'Canlı harita yüklenemedi',
              message: 'Stilize harita görünümüne geçebilirsin.',
              actionLabel: 'Stilize Haritaya Geç',
              onAction: () => setState(() => _offlineCardMode = true),
            ),
          ),

        // Üst seçili ilçe ve mod çubuğu (her zaman görünür)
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

        // Sürüklenebilir alt ilçe paneli
        DraggableScrollableSheet(
          initialChildSize: 0.30,
          minChildSize: 0.22,
          maxChildSize: 0.56,
          snap: true,
          snapSizes: const [0.22, 0.30, 0.56],
          builder: (context, scrollController) {
            return Container(
              decoration: const BoxDecoration(
                color: AppTheme.bgSurface,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(AppTheme.radiusSheet),
                ),
                border: Border(
                  top: BorderSide(color: AppTheme.borderSubtle),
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
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: AppTheme.space12Value),
                      decoration: BoxDecoration(
                        color: AppTheme.borderSubtle,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _selectedDistrict.name,
                          style: AppTheme.cardTitle,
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
                        ),
                      ),
                      const SizedBox(width: AppTheme.space8),
                      Expanded(
                        child: _DistrictMetric(
                          label: 'Günlük Kira',
                          value: '${_selectedDistrict.dailyRent} ₺',
                          isAmount: true,
                        ),
                      ),
                      const SizedBox(width: AppTheme.space8),
                      Expanded(
                        child: _DistrictMetric(
                          label: 'Rekabet',
                          value: _selectedDistrict.competitionLabel,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.space16),
                  if (!isUnlocked)
                    Container(
                      margin: const EdgeInsets.only(bottom: AppTheme.space12Value),
                      padding: const EdgeInsets.all(AppTheme.space12Value),
                      decoration: BoxDecoration(
                        color: AppTheme.bgElevated,
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusSmall),
                        border: Border.all(color: AppTheme.borderSubtle),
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
                            ? Icons.directions_car_rounded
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
  final bool isAmount;

  const _DistrictMetric({
    required this.label,
    required this.value,
    this.isAmount = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.space8),
      decoration: BoxDecoration(
        color: AppTheme.bgElevated,
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        border: Border.all(color: AppTheme.borderSubtle),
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
              fontWeight: isAmount ? FontWeight.w700 : FontWeight.w400,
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
    'besiktas': Offset(0.36, 0.30),
    'uskudar': Offset(0.64, 0.38),
    'kadikoy': Offset(0.68, 0.54),
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.bgPrimary,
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
                    left: (w * rel.dx - 64).clamp(8.0, w - 140),
                    top: (h * rel.dy - 24).clamp(64.0, h - 180),
                    child: GestureDetector(
                      onTap: () => onSelect(d),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: AppTheme.minTouchTarget,
                          minWidth: AppTheme.minTouchTarget,
                        ),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTheme.space12Value,
                            vertical: AppTheme.space8,
                          ),
                          decoration: BoxDecoration(
                            color: isSel
                                ? AppTheme.accentOrange
                                : AppTheme.bgSurface,
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusSmall),
                            border: Border.all(
                              color: isSel
                                  ? AppTheme.textPrimary
                                  : AppTheme.accentOrange,
                              width: isSel ? 2 : 1,
                            ),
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
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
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
      Paint()..color = const Color(0xFF071327),
    );

    final landPaint = Paint()..color = AppTheme.bgElevated;
    final roadPaint = Paint()
      ..color = AppTheme.accentOrange.withValues(alpha: 0.25)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final europe = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.45, 0)
      ..quadraticBezierTo(w * 0.49, h * 0.25, w * 0.44, h * 0.45)
      ..quadraticBezierTo(w * 0.38, h * 0.52, w * 0.24, h * 0.56)
      ..quadraticBezierTo(w * 0.14, h * 0.62, 0, h * 0.65)
      ..close();
    canvas.drawPath(europe, landPaint);

    final asia = Path()
      ..moveTo(w * 0.56, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.78)
      ..quadraticBezierTo(w * 0.75, h * 0.75, w * 0.60, h * 0.66)
      ..quadraticBezierTo(w * 0.54, h * 0.45, w * 0.55, h * 0.22)
      ..close();
    canvas.drawPath(asia, landPaint);

    final bridgePaint = Paint()
      ..color = AppTheme.accentOrange
      ..strokeWidth = 3;
    canvas.drawLine(
      Offset(w * 0.44, h * 0.30),
      Offset(w * 0.55, h * 0.32),
      bridgePaint,
    );
    canvas.drawLine(
      Offset(w * 0.46, h * 0.18),
      Offset(w * 0.56, h * 0.19),
      bridgePaint,
    );

    canvas.drawLine(
      Offset(w * 0.36, h * 0.30),
      Offset(w * 0.64, h * 0.38),
      roadPaint,
    );
    canvas.drawLine(
      Offset(w * 0.64, h * 0.38),
      Offset(w * 0.68, h * 0.54),
      roadPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
