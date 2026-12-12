import 'package:material_ui/material_ui.dart';

import '../features/tasks/domain/task.dart';

/// Rumbo's "chill" palette: soft violet, peach and mint over calm surfaces.
class AppColors {
  static const violet = Color(0xFF7C6CF2);
  static const peach = Color(0xFFFF9F8A);
  static const mint = Color(0xFF3FCF9F);
  static const coral = Color(0xFFFF6B81);
  static const amber = Color(0xFFFFB547);
  static const sky = Color(0xFF4FB3FF);

  static const gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF8E7CFF), Color(0xFFB57CF2), Color(0xFFFF9F8A)],
  );

  static Color priority(Priority p, ColorScheme scheme) => switch (p) {
    Priority.high => coral,
    Priority.medium => amber,
    Priority.low => sky,
    Priority.none => scheme.outline,
  };
}

class AppTheme {
  static const font = 'Jakarta';

  static ThemeData light() => _build(
    ColorScheme.fromSeed(seedColor: AppColors.violet, brightness: Brightness.light).copyWith(
      primary: AppColors.violet,
      secondary: AppColors.peach,
      tertiary: AppColors.mint,
      surface: const Color(0xFFF7F5FF),
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: const Color(0xFFFFFFFF),
      surfaceContainer: const Color(0xFFEFEBFF),
      surfaceContainerHigh: const Color(0xFFE7E2FA),
      onSurface: const Color(0xFF1E1B33),
      onSurfaceVariant: const Color(0xFF6E6A86),
      outline: const Color(0xFFB9B4CF),
      outlineVariant: const Color(0xFFE4E0F2),
    ),
  );

  static ThemeData dark() => _build(
    ColorScheme.fromSeed(seedColor: AppColors.violet, brightness: Brightness.dark).copyWith(
      primary: const Color(0xFF9D90FF),
      secondary: AppColors.peach,
      tertiary: AppColors.mint,
      surface: const Color(0xFF0F0E1C),
      surfaceContainerLowest: const Color(0xFF0B0A16),
      surfaceContainerLow: const Color(0xFF181628),
      surfaceContainer: const Color(0xFF201E34),
      surfaceContainerHigh: const Color(0xFF2A2742),
      onSurface: const Color(0xFFEDEBFA),
      onSurfaceVariant: const Color(0xFFA19DBB),
      outline: const Color(0xFF5B5775),
      outlineVariant: const Color(0xFF2C2943),
    ),
  );

  static ThemeData _build(ColorScheme scheme) {
    final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: font);
    final text = base.textTheme.apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);
    return base.copyWith(
      scaffoldBackgroundColor: scheme.surface,
      textTheme: text.copyWith(
        headlineMedium: text.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.8),
        headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.5),
        titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.3),
        titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      splashFactory: InkSparkle.splashFactory,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainer,
        hintStyle: TextStyle(color: scheme.onSurfaceVariant),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.onSurface,
        contentTextStyle: TextStyle(color: scheme.surface, fontFamily: font, fontWeight: FontWeight.w600),
        actionTextColor: scheme.primary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()}),
    );
  }
}
