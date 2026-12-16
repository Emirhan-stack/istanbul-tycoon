import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istanbul_tycoon/screens/branches_screen.dart';
import 'package:istanbul_tycoon/screens/garage_screen.dart';
import 'package:istanbul_tycoon/screens/jobs_screen.dart';
import 'package:istanbul_tycoon/screens/summary_screen.dart';
import 'package:istanbul_tycoon/theme/app_theme.dart';
import 'package:istanbul_tycoon/widgets/adaptive_ui.dart';
import 'package:istanbul_tycoon/widgets/game_components.dart';

Widget _wrap360(Widget child, {double textScale = 1.35}) {
  return ProviderScope(
    child: MaterialApp(
      theme: AppTheme.buildDarkTheme(),
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(360, 720),
          textScaler: TextScaler.linear(textScale),
        ),
        child: Scaffold(body: child),
      ),
    ),
  );
}

void main() {
  group('360dp & Büyük Yazı Responsive UI Testleri', () {
    testWidgets('JobsScreen taşma olmadan çizilir ve ödül + buton gösterir',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(_wrap360(const JobsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Sürüşe Başla'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('GarageScreen yetersiz bakiyede satın al butonunu pasif yapar',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(_wrap360(const GarageScreen()));
      await tester.pumpAndSettle();

      // Başlangıç 25.000 ₺ ile 38.000 ₺ SUV satın alınamaz (pasif buton).
      final disabledFinder = find.widgetWithText(
        FilledButton,
        'Yetersiz Bakiye (38000 ₺)',
      );
      await tester.scrollUntilVisible(disabledFinder, 200);
      final button = tester.widget<FilledButton>(disabledFinder);
      expect(button.onPressed, isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('BranchesScreen boş durum ve şube şartlarını gösterir',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(_wrap360(const BranchesScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Henüz aktif şuben yok'), findsOneWidget);
      expect(find.text('Şube Açılış Şartları'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SummaryScreen 2 sütunlu kartları ve debug test butonunu gösterir',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(_wrap360(const SummaryScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Şirket Özeti'), findsOneWidget);
      expect(find.text('Kasa'), findsOneWidget);
      expect(find.text('Günlük Net Kâr'), findsOneWidget);
      expect(
        find.text('1 Gün İlerlet (Ekonomi Testi)'),
        kDebugMode ? findsOneWidget : findsNothing,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('FirstBranchGoalCard açıldığında 3 şartı ayrı gösterir',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        _wrap360(
          const FirstBranchGoalCard(
            reputationLevel: 1,
            completedCourierJobs: 0,
            cash: 25000,
          ),
        ),
      );

      await tester.tap(find.textContaining('İlk Şube Hedefi'));
      await tester.pumpAndSettle();

      expect(find.text('İtibar Seviyesi'), findsOneWidget);
      expect(find.text('Kurye Görevi'), findsOneWidget);
      expect(find.text('Açılış Parası'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AdaptiveBottomNavigation iOS üzerinde CupertinoTabBar kullanır',
        (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.buildDarkTheme(),
          home: Scaffold(
            bottomNavigationBar: AdaptiveBottomNavigation(
              currentIndex: 0,
              onTap: (_) {},
              items: const [
                AdaptiveNavItem(
                  icon: Icons.map_outlined,
                  activeIcon: Icons.map,
                  label: 'Harita',
                ),
                AdaptiveNavItem(
                  icon: Icons.assignment_outlined,
                  activeIcon: Icons.assignment,
                  label: 'Görevler',
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.byType(CupertinoTabBar), findsOneWidget);
    });
  });
}
