import 'package:flutter/material.dart';

import '../models/branch.dart';
import '../models/job_offer.dart';
import '../models/vehicle.dart';
import '../theme/app_theme.dart';

/// Oyun kartlarında kullanılan özel vektör araç illüstrasyonu.
class VehicleIllustrationBadge extends StatelessWidget {
  final VehicleClass vehicleClass;
  final String? templateId;
  final double size;

  const VehicleIllustrationBadge({
    super.key,
    required this.vehicleClass,
    this.templateId,
    this.size = 56,
  });

  @override
  Widget build(BuildContext context) {
    final (Color accent, IconData glyph) = switch (vehicleClass) {
      VehicleClass.taxi => (AppTheme.accentAmber, Icons.local_taxi_rounded),
      VehicleClass.courier => (
          AppTheme.accentOrange,
          templateId == 'light_van'
              ? Icons.local_shipping_rounded
              : Icons.two_wheeler_rounded,
        ),
      VehicleClass.rental => (AppTheme.infoCyan, Icons.directions_car_rounded),
    };

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: 0.28),
            accent.withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.55)),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.2),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            right: -6,
            bottom: -6,
            child: Container(
              width: size * 0.55,
              height: size * 0.55,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: 0.14),
              ),
            ),
          ),
          Icon(glyph, color: accent, size: size * 0.52),
        ],
      ),
    );
  }
}

/// Görev türüne göre parlak rozet ikonu.
class JobTypeEmblem extends StatelessWidget {
  final JobType type;
  final double size;

  const JobTypeEmblem({
    super.key,
    required this.type,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    final (Color accent, IconData icon) = switch (type) {
      JobType.taxi => (AppTheme.accentAmber, Icons.local_taxi_rounded),
      JobType.courier => (AppTheme.accentOrange, Icons.bolt_rounded),
      JobType.rentalDelivery => (AppTheme.infoCyan, Icons.vpn_key_rounded),
    };

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: 0.3),
            accent.withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.55)),
      ),
      child: Icon(icon, color: accent, size: size * 0.52),
    );
  }
}

/// Şube türüne göre parlak bina rozeti.
class BranchEmblem extends StatelessWidget {
  final BusinessType type;
  final double size;

  const BranchEmblem({
    super.key,
    required this.type,
    this.size = 48,
  });

  @override
  Widget build(BuildContext context) {
    final (Color accent, IconData icon) = switch (type) {
      BusinessType.courier => (
          AppTheme.accentOrange,
          Icons.local_shipping_rounded,
        ),
      BusinessType.taxi => (AppTheme.accentAmber, Icons.local_taxi_rounded),
      BusinessType.rental => (AppTheme.infoCyan, Icons.car_rental_rounded),
    };

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: 0.28),
            accent.withValues(alpha: 0.06),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.55)),
      ),
      child: Icon(icon, color: accent, size: size * 0.54),
    );
  }
}

/// İstanbul Boğazı silüet şeridi (Summary ve Hero kartlarında atmosferik arka plan).
class IstanbulSkylineStrip extends StatelessWidget {
  final double height;

  const IstanbulSkylineStrip({super.key, this.height = 56});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _SkylineStripPainter()),
    );
  }
}

class _SkylineStripPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final glow = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppTheme.accentOrange.withValues(alpha: 0.0),
          AppTheme.accentOrange.withValues(alpha: 0.14),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), glow);

    final sil = Paint()..color = const Color(0xFF0A1429);
    final path = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.7)
      ..lineTo(w * 0.08, h * 0.7)
      ..lineTo(w * 0.08, h * 0.45)
      ..lineTo(w * 0.14, h * 0.45)
      ..lineTo(w * 0.14, h * 0.65)
      // Galata kulesi silüeti
      ..lineTo(w * 0.24, h * 0.65)
      ..lineTo(w * 0.24, h * 0.25)
      ..lineTo(w * 0.265, h * 0.12)
      ..lineTo(w * 0.29, h * 0.25)
      ..lineTo(w * 0.29, h * 0.65)
      ..lineTo(w * 0.40, h * 0.65)
      // Köprü kulesi 1
      ..lineTo(w * 0.43, h * 0.18)
      ..lineTo(w * 0.445, h * 0.18)
      ..lineTo(w * 0.46, h * 0.68)
      // Köprü orta açıklık
      ..lineTo(w * 0.68, h * 0.68)
      // Köprü kulesi 2
      ..lineTo(w * 0.695, h * 0.18)
      ..lineTo(w * 0.71, h * 0.18)
      ..lineTo(w * 0.73, h * 0.65)
      // Cami kubbesi silüeti
      ..lineTo(w * 0.80, h * 0.65)
      ..quadraticBezierTo(w * 0.86, h * 0.28, w * 0.92, h * 0.65)
      ..lineTo(w, h * 0.65)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(path, sil);

    final cable = Paint()
      ..color = AppTheme.accentAmber.withValues(alpha: 0.45)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;
    final bridgeArc = Path()
      ..moveTo(w * 0.438, h * 0.2)
      ..quadraticBezierTo(w * 0.57, h * 0.64, w * 0.702, h * 0.2);
    canvas.drawPath(bridgeArc, cable);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
