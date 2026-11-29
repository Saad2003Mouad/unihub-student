import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// نظام الألوان والتصميم الراقي لتطبيق UniHub Student - تجربة هاتف أصلية فاخرة
class AppColors {
  AppColors._();

  // لوحة ألوان الهوية الجامعة (UniHub Royal Palette)
  static const Color primary = Color(0xFF3B82F6);
  static const Color primaryLight = Color(0xFF60A5FA);
  static const Color primaryDark = Color(0xFF1D4ED8);
  static const Color secondary = Color(0xFF10B981);
  static const Color secondaryDark = Color(0xFF059669);
  static const Color violet = Color(0xFF8B5CF6);
  static const Color violetDark = Color(0xFF6D28D9);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFF43F5E);
  static const Color info = Color(0xFF06B6D4);

  // أسطح الوضع الليلي الفاخر (Deep Cosmic OLED)
  static const Color darkBg = Color(0xFF080D1A);
  static const Color darkCanvas = Color(0xFF0C1324);
  static const Color darkSurface = Color(0xFF121B30);
  static const Color darkSurfaceElevated = Color(0xFF182440);
  static const Color darkBorder = Color(0xFF1E2F52);
  static const Color darkBorderSubtle = Color(0xFF16233D);
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFF94A3B8);
  static const Color darkTextMuted = Color(0xFF64748B);

  // أسطح الوضع الفاتح (Modern Crisp Clean)
  static const Color lightBg = Color(0xFFF4F7FC);
  static const Color lightCanvas = Color(0xFFEDF2F9);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFF8FAFC);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color lightBorderSubtle = Color(0xFFEEF2F6);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF475569);
  static const Color lightTextMuted = Color(0xFF94A3B8);

  // تدرجات لونية عصرية (Premium Mobile Gradients)
  static const List<Color> heroGradient = [
    Color(0xFF1D4ED8),
    Color(0xFF3B82F6),
    Color(0xFF6366F1),
  ];

  static const List<Color> emeraldGradient = [
    Color(0xFF047857),
    Color(0xFF10B981),
  ];

  static const List<Color> violetGradient = [
    Color(0xFF6D28D9),
    Color(0xFF8B5CF6),
  ];

  static const List<Color> amberGradient = [
    Color(0xFFB45309),
    Color(0xFFF59E0B),
  ];

  static const List<Color> roseGradient = [
    Color(0xFFBE123C),
    Color(0xFFF43F5E),
  ];

  static const List<Color> darkCardGradient = [
    Color(0xFF141F38),
    Color(0xFF0F172A),
  ];

  static const List<Color> darkCardElevatedGradient = [
    Color(0xFF1A284A),
    Color(0xFF121B32),
  ];

  static const List<Color> lightCardGradient = [
    Color(0xFFFFFFFF),
    Color(0xFFF8FAFC),
  ];
}

/// أنماط زخرفية مسبقة لبطاقات التطبيق ذات المظهر الزجاجي الفاخر
class AppDecorations {
  AppDecorations._();

  static BoxDecoration card({
    required bool isDark,
    BorderRadius? borderRadius,
    List<Color>? gradientColors,
    bool elevated = false,
  }) {
    final radius = borderRadius ?? BorderRadius.circular(22);
    if (isDark) {
      return BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          colors: gradientColors ??
              (elevated
                  ? AppColors.darkCardElevatedGradient
                  : AppColors.darkCardGradient),
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: elevated ? 0.12 : 0.07),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: elevated ? 20 : 12,
            offset: const Offset(0, 6),
          ),
        ],
      );
    } else {
      return BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          colors: gradientColors ?? AppColors.lightCardGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: AppColors.lightBorder,
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF64748B).withValues(alpha: 0.08),
            blurRadius: elevated ? 16 : 8,
            offset: const Offset(0, 4),
          ),
        ],
      );
    }
  }

  static BoxDecoration glowContainer({
    required Color color,
    double radius = 18,
    double alpha = 0.35,
  }) {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      boxShadow: [
        BoxShadow(
          color: color.withValues(alpha: alpha),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ],
    );
  }
}

class AppTheme {
  AppTheme._();

  static ThemeData get dark {
    final base = ThemeData.dark(useMaterial3: true);
    final textTheme = _cairoTextTheme(
      AppColors.darkTextPrimary,
      AppColors.darkTextSecondary,
      AppColors.darkTextMuted,
    );

    return base.copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.darkBg,
      canvasColor: AppColors.darkCanvas,
      textTheme: textTheme,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary,
        secondary: AppColors.secondary,
        error: AppColors.error,
        surface: AppColors.darkSurface,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: AppColors.darkTextPrimary,
        outline: AppColors.darkBorder,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.darkTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.cairo(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: AppColors.darkTextPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: Colors.white.withValues(alpha: 0.08),
            width: 1.1,
          ),
        ),
        margin: EdgeInsets.zero,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.darkBorderSubtle,
        thickness: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.error, width: 1.4),
        ),
        hintStyle: GoogleFonts.cairo(color: AppColors.darkTextMuted, fontSize: 13),
        labelStyle: GoogleFonts.cairo(color: AppColors.darkTextSecondary, fontSize: 13),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 54),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.cairo(
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.darkTextPrimary,
          minimumSize: const Size(double.infinity, 52),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.14), width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.cairo(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.darkSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.darkSurfaceElevated,
        contentTextStyle: GoogleFonts.cairo(color: Colors.white, fontSize: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  static ThemeData get light {
    final base = ThemeData.light(useMaterial3: true);
    final textTheme = _cairoTextTheme(
      AppColors.lightTextPrimary,
      AppColors.lightTextSecondary,
      AppColors.lightTextMuted,
    );

    return base.copyWith(
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.lightBg,
      canvasColor: AppColors.lightCanvas,
      textTheme: textTheme,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        secondary: AppColors.secondary,
        error: AppColors.error,
        surface: AppColors.lightSurface,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: AppColors.lightTextPrimary,
        outline: AppColors.lightBorder,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.lightTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.cairo(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: AppColors.lightTextPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.lightSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: AppColors.lightBorder, width: 1.1),
        ),
        margin: EdgeInsets.zero,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.lightBorderSubtle,
        thickness: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.lightSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.error, width: 1.4),
        ),
        hintStyle: GoogleFonts.cairo(color: AppColors.lightTextMuted, fontSize: 13),
        labelStyle: GoogleFonts.cairo(color: AppColors.lightTextSecondary, fontSize: 13),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 54),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.cairo(
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.lightTextPrimary,
          minimumSize: const Size(double.infinity, 52),
          side: const BorderSide(color: AppColors.lightBorder, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.cairo(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.lightSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  static TextTheme _cairoTextTheme(Color primary, Color secondary, Color muted) {
    return TextTheme(
      displayLarge: GoogleFonts.cairo(fontSize: 28, fontWeight: FontWeight.w900, color: primary),
      displayMedium: GoogleFonts.cairo(fontSize: 24, fontWeight: FontWeight.w800, color: primary),
      displaySmall: GoogleFonts.cairo(fontSize: 22, fontWeight: FontWeight.w800, color: primary),
      headlineMedium: GoogleFonts.cairo(fontSize: 20, fontWeight: FontWeight.w800, color: primary),
      headlineSmall: GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.w700, color: primary),
      titleLarge: GoogleFonts.cairo(fontSize: 16.5, fontWeight: FontWeight.w700, color: primary),
      titleMedium: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w600, color: primary),
      titleSmall: GoogleFonts.cairo(fontSize: 13.5, fontWeight: FontWeight.w600, color: secondary),
      bodyLarge: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w400, color: primary, height: 1.5),
      bodyMedium: GoogleFonts.cairo(fontSize: 13.5, fontWeight: FontWeight.w400, color: primary, height: 1.45),
      bodySmall: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.w400, color: secondary, height: 1.4),
      labelLarge: GoogleFonts.cairo(fontSize: 13.5, fontWeight: FontWeight.w700, color: primary),
      labelMedium: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.w600, color: secondary),
      labelSmall: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.w500, color: muted),
    );
  }
}
