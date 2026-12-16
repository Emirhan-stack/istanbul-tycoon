import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'screens/home_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: IstanbulTycoonApp()));
}

class IstanbulTycoonApp extends StatelessWidget {
  const IstanbulTycoonApp({super.key});

  @override
  Widget build(BuildContext context) {
    const surfaceDark = Color(0xFF0B1120);
    const cardDark = Color(0xFF131C31);
    const goldAccent = Color(0xFFF59E0B);

    return MaterialApp(
      title: 'İstanbul Tycoon',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: surfaceDark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: goldAccent,
          brightness: Brightness.dark,
          surface: surfaceDark,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0F172A),
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: Colors.white,
          ),
        ),
        cardTheme: CardThemeData(
          color: cardDark,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFF1E293B)),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            textStyle: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        navigationBarTheme: const NavigationBarThemeData(
          backgroundColor: Color(0xFF0F172A),
          indicatorColor: Color(0x33F59E0B),
          height: 70,
        ),
      ),
      home: const HomeShell(),
    );
  }
}
