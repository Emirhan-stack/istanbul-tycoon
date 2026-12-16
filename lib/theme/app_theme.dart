import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// İstanbul Tycoon tasarım sistemi: renkler, yazı ölçeği, boşluklar ve Material/Cupertino teması.
class AppTheme {
  AppTheme._();

  // Renk Paleti (Koyu lacivert zemin + tek turuncu vurgu + para yeşili)
  static const Color bgPrimary = Color(0xFF0A1020);
  static const Color bgSurface = Color(0xFF121B30);
  static const Color bgElevated = Color(0xFF18233C);
  static const Color borderSubtle = Color(0xFF263554);

  static const Color accentOrange = Color(0xFFF97316);
  static const Color moneyGreen = Color(0xFF22C55E);
  static const Color dangerRed = Color(0xFFEF4444);

  // Yüksek kontrastlı metin renkleri (en az 4.5:1)
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFFCBD5E1);
  static const Color textMuted = Color(0xFF94A3B8);

  // 8'lik boşluk sistemi
  static const double space4 = 4;
  static const double space8 = 8;
  static const double space16 = 16;
  static const double space24 = 24;
  static const double space32 = 32;

  // Tutarlı köşe yuvarlaklığı
  static const double radiusSmall = 12;
  static const double radiusCard = 16;
  static const double radiusSheet = 20;

  // Minimum dokunma alanı (Apple HIG & Material 3)
  static const double minTouchTarget = 48;

  // Yazı ölçeği: 22 / 17 / 15 / 13
  // Kalın yazı sadece başlık ve tutarlarda kullanılır.
  static const TextStyle screenTitle = TextStyle(
    fontSize: 22,
    height: 1.25,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
    color: textPrimary,
  );

  static const TextStyle cardTitle = TextStyle(
    fontSize: 17,
    height: 1.3,
    fontWeight: FontWeight.w700,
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
    fontWeight: FontWeight.w400,
    color: textMuted,
  );

  static const TextStyle amountLarge = TextStyle(
    fontSize: 17,
    height: 1.2,
    fontWeight: FontWeight.w700,
    color: moneyGreen,
  );

  static const TextStyle amountLabel = TextStyle(
    fontSize: 13,
    height: 1.2,
    fontWeight: FontWeight.w700,
    color: moneyGreen,
  );

  static ThemeData buildDarkTheme() {
    const colorScheme = ColorScheme.dark(
      primary: accentOrange,
      onPrimary: Color(0xFF0A1020),
      secondary: accentOrange,
      onSecondary: Color(0xFF0A1020),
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
        backgroundColor: bgSurface,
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
      dividerTheme: const DividerThemeData(
        color: borderSubtle,
        thickness: 1,
        space: space16,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accentOrange,
          foregroundColor: const Color(0xFF0A1020),
          disabledBackgroundColor: bgElevated,
          disabledForegroundColor: textMuted,
          minimumSize: const Size(minTouchTarget, minTouchTarget),
          padding: const EdgeInsets.symmetric(
            horizontal: space16,
            vertical: space12Value,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusSmall),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          disabledForegroundColor: textMuted,
          side: const BorderSide(color: borderSubtle),
          minimumSize: const Size(minTouchTarget, minTouchTarget),
          padding: const EdgeInsets.symmetric(
            horizontal: space16,
            vertical: space12Value,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusSmall),
          ),
          textStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w400,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(minTouchTarget, minTouchTarget),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: bgElevated,
        selectedColor: accentOrange.withValues(alpha: 0.22),
        side: const BorderSide(color: borderSubtle),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
        ),
        labelStyle: const TextStyle(fontSize: 13, color: textPrimary),
        padding: const EdgeInsets.symmetric(horizontal: space8, vertical: space8),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: bgSurface,
        indicatorColor: accentOrange.withValues(alpha: 0.2),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w400,
            color: selected ? accentOrange : textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? accentOrange : textSecondary,
            size: 24,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: bgElevated,
        contentTextStyle: body.copyWith(color: textPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
          side: const BorderSide(color: borderSubtle),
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
    );
  }

  static const double space12Value = 12;
}
