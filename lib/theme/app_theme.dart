import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// İstanbul Tycoon modern karanlık oyun tasarım sistemi.
class AppTheme {
  AppTheme._();

  // Katmanlı gece / obsidyen zemin paleti
  static const Color bgPrimary = Color(0xFF060B18);
  static const Color bgSurface = Color(0xFF0F172A);
  static const Color bgElevated = Color(0xFF17223B);
  static const Color bgGlass = Color(0xCC111B33);
  static const Color borderSubtle = Color(0xFF263554);
  static const Color borderHighlight = Color(0x33F8FAFC);

  // Vurgu renkleri
  static const Color accentOrange = Color(0xFFF97316);
  static const Color accentAmber = Color(0xFFFBBF24);
  static const Color moneyGreen = Color(0xFF22C55E);
  static const Color moneyEmerald = Color(0xFF10B981);
  static const Color infoCyan = Color(0xFF38BDF8);
  static const Color dangerRed = Color(0xFFEF4444);

  // Yüksek kontrastlı metin renkleri
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFFCBD5E1);
  static const Color textMuted = Color(0xFF94A3B8);

  // Degrade yüzeyler ve butonlar
  static const LinearGradient bgGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF091228), Color(0xFF060B18), Color(0xFF0B1424)],
  );

  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF9A2F), Color(0xFFF97316)],
  );

  static const LinearGradient moneyGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF34D399), Color(0xFF16A34A)],
  );

  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xE6141F38), Color(0xE60D1528)],
  );

  static const LinearGradient heroCardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1D2C4D), Color(0xFF10192E)],
  );

  // 8'lik boşluk sistemi
  static const double space4 = 4;
  static const double space8 = 8;
  static const double space12Value = 12;
  static const double space16 = 16;
  static const double space24 = 24;
  static const double space32 = 32;

  // Tutarlı köşe yuvarlaklığı
  static const double radiusSmall = 12;
  static const double radiusCard = 18;
  static const double radiusSheet = 24;

  // Minimum dokunma alanı (Apple HIG & Material 3)
  static const double minTouchTarget = 48;

  static const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

  // Yazı ölçeği: 22 / 17 / 15 / 13
  static const TextStyle screenTitle = TextStyle(
    fontSize: 22,
    height: 1.2,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.4,
    color: textPrimary,
  );

  static const TextStyle cardTitle = TextStyle(
    fontSize: 17,
    height: 1.28,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
    color: textPrimary,
  );

  static const TextStyle body = TextStyle(
    fontSize: 15,
    height: 1.4,
    fontWeight: FontWeight.w400,
    color: textSecondary,
  );

  static const TextStyle label = TextStyle(
    fontSize: 13,
    height: 1.3,
    fontWeight: FontWeight.w500,
    color: textMuted,
  );

  static const TextStyle amountLarge = TextStyle(
    fontSize: 18,
    height: 1.2,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.2,
    color: moneyGreen,
    fontFeatures: _tabular,
  );

  static const TextStyle amountLabel = TextStyle(
    fontSize: 13,
    height: 1.2,
    fontWeight: FontWeight.w700,
    color: moneyGreen,
    fontFeatures: _tabular,
  );

  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x55000000),
      blurRadius: 18,
      offset: Offset(0, 8),
    ),
  ];

  static List<BoxShadow> glowShadow(Color color, {double opacity = 0.28}) => [
        BoxShadow(
          color: color.withValues(alpha: opacity),
          blurRadius: 18,
          spreadRadius: 0,
          offset: const Offset(0, 6),
        ),
      ];

  static BoxDecoration glassDecoration({
    double radius = radiusCard,
    Color? borderColor,
    Gradient? gradient,
    bool elevated = false,
  }) {
    return BoxDecoration(
      gradient: gradient ?? cardGradient,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: borderColor ?? borderSubtle.withValues(alpha: 0.9),
        width: 1,
      ),
      boxShadow: elevated ? cardShadow : null,
    );
  }

  static ThemeData buildDarkTheme() {
    const colorScheme = ColorScheme.dark(
      primary: accentOrange,
      onPrimary: Color(0xFF060B18),
      secondary: accentAmber,
      onSecondary: Color(0xFF060B18),
      surface: bgSurface,
      onSurface: textPrimary,
      error: dangerRed,
      onError: textPrimary,
      outline: borderSubtle,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: bgPrimary,
      cupertinoOverrideTheme: const CupertinoThemeData(
        brightness: Brightness.dark,
        primaryColor: accentOrange,
        scaffoldBackgroundColor: bgPrimary,
        barBackgroundColor: bgSurface,
      ),
      textTheme: const TextTheme(
        titleLarge: screenTitle,
        titleMedium: cardTitle,
        bodyMedium: body,
        bodySmall: label,
        labelLarge: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: textPrimary,
        ),
        labelMedium: label,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF091022),
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: screenTitle,
      ),
      cardTheme: CardThemeData(
        color: bgSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          side: const BorderSide(color: borderSubtle),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: borderSubtle.withValues(alpha: 0.7),
        thickness: 1,
        space: space16,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accentOrange,
          foregroundColor: const Color(0xFF060B18),
          disabledBackgroundColor: bgElevated,
          disabledForegroundColor: textMuted,
          minimumSize: const Size(minTouchTarget, minTouchTarget),
          padding: const EdgeInsets.symmetric(
            horizontal: space16,
            vertical: space12Value,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          disabledForegroundColor: textMuted,
          side: const BorderSide(color: borderSubtle),
          backgroundColor: const Color(0x6617223B),
          minimumSize: const Size(minTouchTarget, minTouchTarget),
          padding: const EdgeInsets.symmetric(
            horizontal: space16,
            vertical: space12Value,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(minTouchTarget, minTouchTarget),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: const Color(0xCC111B33),
        selectedColor: accentOrange.withValues(alpha: 0.24),
        side: const BorderSide(color: borderSubtle),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        labelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: space12Value,
          vertical: space8,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xEB0A1124),
        indicatorColor: accentOrange.withValues(alpha: 0.22),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? accentOrange : textMuted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? accentOrange : textMuted,
            size: 23,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: bgElevated,
        contentTextStyle: body.copyWith(
          color: textPrimary,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: accentOrange.withValues(alpha: 0.45)),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: bgSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(radiusSheet)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: bgSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          side: const BorderSide(color: borderSubtle),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: bgElevated,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: space12Value,
          vertical: space12Value,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: accentOrange, width: 1.5),
        ),
      ),
    );
  }
}
