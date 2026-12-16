import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../data/istanbul_data.dart';
import '../models/district.dart';
import '../state/game_controller.dart';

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

  void _onMapCreated(MapLibreMapController controller) {
    _mapController = controller;
  }

  Future<void> _onStyleLoaded() async {
    final controller = _mapController;
    if (controller == null) return;

    for (final district in IstanbulData.districts) {
      await controller.addCircle(
        CircleOptions(
          geometry: LatLng(district.latitude, district.longitude),
          circleRadius: 11,
          circleColor:
              district.id == _selectedDistrict.id ? '#F59E0B' : '#2563EB',
          circleStrokeWidth: 2,
          circleStrokeColor: '#FFFFFF',
        ),
      );
    }
  }

  Future<void> _focusDistrict(District district) async {
    setState(() => _selectedDistrict = district);
    if (_mapController != null && !_offlineCardMode) {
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
            initialCameraPosition: const CameraPosition(
              target: LatLng(41.015, 29.018),
              zoom: 11.6,
            ),
            onMapCreated: _onMapCreated,
            onStyleLoadedCallback: _onStyleLoaded,
            myLocationEnabled: false,
            compassEnabled: true,
          ),

        // Üst semt hızlı seçim çubuğu
        Positioned(
          top: 12,
          left: 12,
          right: 12,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ...IstanbulData.districts.map((district) {
                  final selected = district.id == _selectedDistrict.id;
                  final unlocked = gameState.reputationLevel >=
                      district.requiredReputationLevel;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      selected: selected,
                      avatar: Icon(
                        unlocked ? Icons.location_city : Icons.lock_outline,
                        size: 16,
                      ),
                      label: Text(district.name),
                      onSelected: (_) => _focusDistrict(district),
                    ),
                  );
                }),
                ActionChip(
                  avatar: Icon(
                    _offlineCardMode ? Icons.map : Icons.cloud_off,
                    size: 16,
                  ),
                  label: Text(
                      _offlineCardMode ? 'Canlı Harita' : 'Stilize Harita'),
                  onPressed: () =>
                      setState(() => _offlineCardMode = !_offlineCardMode),
                ),
              ],
            ),
          ),
        ),

        // Alt semt bilgi kartı
        Positioned(
          left: 12,
          right: 12,
          bottom: 12,
          child: Card(
            elevation: 6,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _selectedDistrict.name,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      Chip(
                        label: Text('Şube: $branchCount'),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(_selectedDistrict.description),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    children: [
                      Text('Talep: ${_selectedDistrict.demandMultiplier}x'),
                      Text('Kira: ${_selectedDistrict.dailyRent} ₺/gün'),
                      Text('Rekabet: ${_selectedDistrict.competitionLabel}'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: isUnlocked
                          ? () =>
                              widget.onOpenJobsForDistrict(_selectedDistrict.id)
                          : null,
                      icon: Icon(isUnlocked ? Icons.directions_car : Icons.lock),
                      label: Text(
                        isUnlocked
                            ? '${_selectedDistrict.name} Görevlerini Gör'
                            : 'İtibar Sv. ${_selectedDistrict.requiredReputationLevel} Gerekli',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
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
    'besiktas': Offset(0.36, 0.34),
    'uskudar': Offset(0.64, 0.43),
    'kadikoy': Offset(0.68, 0.64),
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0A192F),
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
                    left: w * rel.dx - 54,
                    top: h * rel.dy - 36,
                    child: GestureDetector(
                      onTap: () => onSelect(d),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: isSel
                              ? const Color(0xFFF59E0B)
                              : const Color(0xFF1E293B),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSel ? Colors.white : Colors.amberAccent,
                            width: isSel ? 2.2 : 1.2,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black54,
                              blurRadius: 8,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              unlocked ? Icons.location_on : Icons.lock,
                              size: 16,
                              color: isSel
                                  ? Colors.black
                                  : (unlocked ? Colors.amber : Colors.grey),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              branches > 0 ? '${d.name} ($branches)' : d.name,
                              style: TextStyle(
                                color: isSel ? Colors.black : Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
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

    // Deniz arka planı
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..color = const Color(0xFF0C2340),
    );

    final landPaint = Paint()..color = const Color(0xFF1E293B);
    final roadPaint = Paint()
      ..color = Colors.amber.withValues(alpha: 0.25)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    // Avrupa Yakası (Sol)
    final europe = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.45, 0)
      ..quadraticBezierTo(w * 0.49, h * 0.25, w * 0.44, h * 0.45)
      ..quadraticBezierTo(w * 0.38, h * 0.52, w * 0.24, h * 0.56)
      ..quadraticBezierTo(w * 0.14, h * 0.62, 0, h * 0.65)
      ..close();
    canvas.drawPath(europe, landPaint);

    // Anadolu Yakası (Sağ)
    final asia = Path()
      ..moveTo(w * 0.56, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.78)
      ..quadraticBezierTo(w * 0.75, h * 0.75, w * 0.60, h * 0.66)
      ..quadraticBezierTo(w * 0.54, h * 0.45, w * 0.55, h * 0.22)
      ..close();
    canvas.drawPath(asia, landPaint);

    // Boğaz Köprüleri (15 Temmuz & FSM)
    final bridgePaint = Paint()
      ..color = const Color(0xFFF59E0B)
      ..strokeWidth = 3;
    canvas.drawLine(
      Offset(w * 0.44, h * 0.34),
      Offset(w * 0.55, h * 0.36),
      bridgePaint,
    );
    canvas.drawLine(
      Offset(w * 0.46, h * 0.20),
      Offset(w * 0.56, h * 0.21),
      bridgePaint,
    );

    // Ana bağlantı arterleri
    canvas.drawLine(
      Offset(w * 0.36, h * 0.34),
      Offset(w * 0.64, h * 0.43),
      roadPaint,
    );
    canvas.drawLine(
      Offset(w * 0.64, h * 0.43),
      Offset(w * 0.68, h * 0.64),
      roadPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
