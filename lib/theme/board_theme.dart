import 'package:flutter/material.dart';

enum AppBoardTheme { blueBoard, beigeBoard, standard }

class BoardThemeData {
  final Color background;
  final Color primary;
  final Color secondary;
  final Color card;
  final Color textPrimary;
  final Color textSecondary;
  final Color border;
  final Color divider;
  final Color dialog;
  final Color bottomNav;
  final Color refreshIndicator;
  final Color shimmerBase;
  final Color shimmerHighlight;

  const BoardThemeData({
    required this.background,
    required this.primary,
    required this.secondary,
    required this.card,
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
    required this.divider,
    required this.dialog,
    required this.bottomNav,
    required this.refreshIndicator,
    required this.shimmerBase,
    required this.shimmerHighlight,
  });

  static BoardThemeData blueBoard() {
    return const BoardThemeData(
      background: Color(0xFF020617),
      primary: Color(0xFFFF7A00),
      secondary: Color(0xFF1C2541),
      card: Color(0xFF0F172A),
      textPrimary: Colors.white,
      textSecondary: Color(0xFF94A3B8),
      border: Color(0xFF1E293B),
      divider: Color(0xFF1E293B),
      dialog: Color(0xFF0F172A),
      bottomNav: Color(0xFF0F172A),
      refreshIndicator: Color(0xFFFF7A00),
      shimmerBase: Color(0xFF0F172A),
      shimmerHighlight: Color(0xFF1E293B),
    );
  }

  static BoardThemeData beigeBoard() {
    return const BoardThemeData(
      background: Color(0xFFF8FAFC),
      primary: Color(0xFFFF7A00),
      secondary: Color(0xFF0F172A),
      card: Colors.white,
      textPrimary: Color(0xFF0F172A),
      textSecondary: Color(0xFF475569),
      border: Color(0xFFE2E8F0),
      divider: Color(0xFFE2E8F0),
      dialog: Colors.white,
      bottomNav: Colors.white,
      refreshIndicator: Color(0xFFFF7A00),
      shimmerBase: Color(0xFFE2E8F0),
      shimmerHighlight: Color(0xFFF8FAFC),
    );
  }

  static BoardThemeData standard() => beigeBoard();

  ThemeData toThemeData() {
    final isLight = background.computeLuminance() > 0.5;
    final brightness = isLight ? Brightness.light : Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      primaryColor: primary,
      scaffoldBackgroundColor: background,
      cardColor: card,
      dividerColor: divider,
      dialogTheme: DialogThemeData(
        backgroundColor: dialog,
        surfaceTintColor: Colors.transparent,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: textPrimary,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: border),
        ),
      ),
      textTheme: TextTheme(
        headlineSmall: TextStyle(
          color: textPrimary,
          fontWeight: FontWeight.w800,
        ),
        titleLarge: TextStyle(
          color: textPrimary,
          fontWeight: FontWeight.w800,
        ),
        titleMedium: TextStyle(
          color: textPrimary,
          fontWeight: FontWeight.w700,
        ),
        bodyLarge: TextStyle(color: textPrimary),
        bodyMedium: TextStyle(color: textPrimary),
        bodySmall: TextStyle(color: textSecondary),
      ),
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        brightness: brightness,
      ).copyWith(
        primary: primary,
        onPrimary: Colors.white,
        secondary: secondary,
        surface: card,
        onSurface: textPrimary,
        outline: border,
      ),
    );
  }
}
