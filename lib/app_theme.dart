import 'package:flutter/material.dart';

class AppPalette {
  static const Color lightBgTop = Color(0xFFF5F7FF);
  static const Color lightBgBottom = Color(0xFFFBF8F4);
  static const Color lightSurface = Color(0xFFFDFCFB);
  static const Color lightBorder = Color(0xFFE7E2DC);
  static const Color lightInk = Color(0xFF171417);
  static const Color lightMuted = Color(0xFF807A82);

  static const Color bgTop = lightBgTop;
  static const Color bgBottom = lightBgBottom;
  static const Color surface = lightSurface;
  static const Color border = lightBorder;
  static const Color ink = lightInk;
  static const Color muted = lightMuted;

  static const Color darkBgTop = Color(0xFF000000);
  static const Color darkBgBottom = Color(0xFF000000);
  static const Color darkSurface = Color(0xFF000000);
  static const Color darkBorder = Color(0xFF1D1D1F);
  static const Color darkInk = Color(0xFFF4F6FB);
  static const Color darkMuted = Color(0xFFABB3C4);

  static const Color accent = Color(0xFF1270E3);
  static const Color warning = Color(0xFFFFA71C);
  static const Color carb = Color(0xFFEA356C);
  static const Color protein = Color(0xFFE6A700);
  static const Color fat = Color(0xFFB033E2);
  static const Color fiber = Color(0xFF2F8F5B);
  static const Color sugar = Color(0xFFD15A36);
  static const Color sodium = Color(0xFF4D6BD6);
  static const Color danger = Color(0xFFD54444);

  static bool isDark(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark;
  }

  static Color bgTopFor(BuildContext context) {
    return isDark(context) ? darkBgTop : lightBgTop;
  }

  static Color bgBottomFor(BuildContext context) {
    return isDark(context) ? darkBgBottom : lightBgBottom;
  }

  static Color surfaceFor(BuildContext context) {
    return isDark(context) ? darkSurface : lightSurface;
  }

  static Color borderFor(BuildContext context) {
    return isDark(context) ? darkBorder : lightBorder;
  }

  static Color inkFor(BuildContext context) {
    return isDark(context) ? darkInk : lightInk;
  }

  static Color mutedFor(BuildContext context) {
    return isDark(context) ? darkMuted : lightMuted;
  }
}

TextTheme _buildPrimaryTextTheme(TextTheme base, Color color) {
  final themed = base.apply(
    fontFamily: 'Calibri',
    displayColor: color,
    bodyColor: color,
  );

  return themed.copyWith(
    displayLarge: themed.displayLarge?.copyWith(fontSize: 44, height: 1.06),
    displayMedium: themed.displayMedium?.copyWith(fontSize: 36, height: 1.08),
    displaySmall: themed.displaySmall?.copyWith(fontSize: 30, height: 1.1),
    headlineLarge: themed.headlineLarge?.copyWith(fontSize: 28, height: 1.12),
    headlineMedium: themed.headlineMedium?.copyWith(fontSize: 24, height: 1.14),
    headlineSmall: themed.headlineSmall?.copyWith(fontSize: 21, height: 1.16),
    titleLarge: themed.titleLarge?.copyWith(fontSize: 18, height: 1.18),
    titleMedium: themed.titleMedium?.copyWith(fontSize: 15, height: 1.2),
    titleSmall: themed.titleSmall?.copyWith(fontSize: 13, height: 1.2),
    bodyLarge: themed.bodyLarge?.copyWith(fontSize: 14, height: 1.32),
    bodyMedium: themed.bodyMedium?.copyWith(fontSize: 13, height: 1.3),
    bodySmall: themed.bodySmall?.copyWith(fontSize: 12, height: 1.28),
    labelLarge: themed.labelLarge?.copyWith(fontSize: 12, height: 1.2),
    labelMedium: themed.labelMedium?.copyWith(fontSize: 11, height: 1.18),
    labelSmall: themed.labelSmall?.copyWith(fontSize: 10, height: 1.16),
  );
}

ThemeData buildAppTheme() {
  final base = ThemeData.light(useMaterial3: true);
  final cambriaTextTheme = _buildPrimaryTextTheme(
    base.textTheme,
    AppPalette.lightInk,
  );

  return base.copyWith(
    scaffoldBackgroundColor: Colors.transparent,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppPalette.accent,
      primary: AppPalette.accent,
      surface: AppPalette.lightSurface,
      brightness: Brightness.light,
    ),
    textTheme: cambriaTextTheme,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: AppPalette.lightInk,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      surfaceTintColor: Colors.transparent,
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

ThemeData buildDarkAppTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  final cambriaTextTheme = _buildPrimaryTextTheme(
    base.textTheme,
    AppPalette.darkInk,
  );

  return base.copyWith(
    scaffoldBackgroundColor: Colors.transparent,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppPalette.accent,
      primary: AppPalette.accent,
      surface: AppPalette.darkSurface,
      brightness: Brightness.dark,
    ),
    textTheme: cambriaTextTheme,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: AppPalette.darkInk,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      surfaceTintColor: Colors.transparent,
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

TextStyle secondaryTextStyle(
  BuildContext context, {
  double? size,
  FontWeight? weight,
  Color? color,
  double? height,
}) {
  return (Theme.of(context).textTheme.bodyMedium ?? const TextStyle()).copyWith(
    fontFamily: 'Calibri',
    fontSize: size,
    fontWeight: weight,
    color: color ?? AppPalette.mutedFor(context),
    height: height,
  );
}
