import 'package:flutter/material.dart';

/// Uygulama renkleri. Açık ve koyu temada farklı olan renkler
/// [AppColors.apply] ile o anki temaya göre ayarlanır; uygulama kökü tema
/// değişince ağacı yeniden kurar.
class AppColors {
  static const Color brand = Color(0xFF0E7C66); // ana teal
  static const Color brandSoft = Color(0xFF4FB89E); // açık teal (gradient)
  static const Color accent = Color(0xFFFF7A59); // sıcak vurgu

  static bool dark = false;

  static Color bg = _light.bg;
  static Color card = _light.card;
  static Color text = _light.text;
  static Color textMuted = _light.textMuted;
  static Color faint = _light.faint;
  static Color track = _light.track;

  /// Koyu zeminde ana renk yazı ve simgede biraz açılır ki okunsun.
  static Color brandOnSurface = brand;

  static void apply(Brightness brightness) {
    dark = brightness == Brightness.dark;
    final p = dark ? _dark : _light;
    bg = p.bg;
    card = p.card;
    text = p.text;
    textMuted = p.textMuted;
    faint = p.faint;
    track = p.track;
    brandOnSurface = dark ? brandSoft : brand;
  }

  static const _light = _Palette(
    bg: Color(0xFFF4F7F6),
    card: Colors.white,
    text: Color(0xDD000000),
    textMuted: Color(0xFF6B7280),
    faint: Color(0x42000000),
    track: Color(0xFFE6ECEA),
  );

  static const _dark = _Palette(
    bg: Color(0xFF0B1714),
    card: Color(0xFF15241F),
    text: Color(0xFFEAF2EF),
    textMuted: Color(0xFF94A3A0),
    faint: Color(0x47FFFFFF),
    track: Color(0xFF243630),
  );
}

class _Palette {
  final Color bg;
  final Color card;
  final Color text;
  final Color textMuted;
  final Color faint;
  final Color track;

  const _Palette({
    required this.bg,
    required this.card,
    required this.text,
    required this.textMuted,
    required this.faint,
    required this.track,
  });
}

class AppRadius {
  static const double card = 24;
}

class AppShadows {
  static List<BoxShadow> get soft => AppColors.dark
      ? const []
      : const [
          BoxShadow(
            color: Color(0x14000000), // ~%8 siyah
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ];
}

class AppTheme {
  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final p = isDark ? AppColors._dark : AppColors._light;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.brand,
      brightness: brightness,
    ).copyWith(
      primary: isDark ? AppColors.brandSoft : AppColors.brand,
      surface: p.card,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: brightness,
    );

    return base.copyWith(
      scaffoldBackgroundColor: p.bg,
      appBarTheme: AppBarTheme(
        centerTitle: true,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: p.text,
        ),
      ),
      cardTheme: CardThemeData(
        color: p.card,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 64,
        indicatorColor: AppColors.brand.withValues(alpha: isDark ? 0.35 : 0.12),
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}
