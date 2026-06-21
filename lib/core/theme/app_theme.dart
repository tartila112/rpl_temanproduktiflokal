// lib/core/theme/app_theme.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// ═══════════════════════════════════════════════════════
// WARNA PERSIS SESUAI WIREFRAME
// ═══════════════════════════════════════════════════════
class AppColors {
  AppColors._();
  // Pembeli → Green
  static const green      = Color(0xFF1D9E75);
  static const greenLight = Color(0xFFE1F5EE);
  static const greenDark  = Color(0xFF085041);
  static const greenMid   = Color(0xFF0F6E56);
  // Pengrajin → Blue
  static const blue       = Color(0xFF185FA5);
  static const blueLight  = Color(0xFFE6F1FB);
  static const blueDark   = Color(0xFF0C447C);
  // Pemerintah → Purple
  static const purple      = Color(0xFF534AB7);
  static const purpleLight = Color(0xFFEEEDFE);
  static const purpleDark  = Color(0xFF3C3489);
  // Status
  static const amber      = Color(0xFFBA7517);
  static const amberLight = Color(0xFFFAEEDA);
  static const red        = Color(0xFFA32D2D);
  static const redLight   = Color(0xFFFCEBEB);
  // Neutral
  static const white      = Color(0xFFFFFFFF);
  static const gray50     = Color(0xFFFAFAFA);
  static const gray100    = Color(0xFFF5F5F5);
  static const gray200    = Color(0xFFEEEEEE);
  static const gray400    = Color(0xFF9E9E9E);
  static const gray600    = Color(0xFF666666);
  static const gray700    = Color(0xFF616161);
  static const gray900    = Color(0xFF212121);
  static const bg         = Color(0xFFF8F9FA);
  static const borderMd   = Color(0xFFE0E0E0);

  static const textSecondary = Color(0xFF666666);
  static const primary = green;
  static const surface = white;
  static const error = red;

  // Aliases
  static const g50  = gray50;
  static const g100 = gray100;
  static const g200 = gray200;
  static const g400 = gray400;
  static const g700 = gray700;
  static const g900 = gray900;
  static const background = bg;
  static const border = borderMd;
  static const borderMed = borderMd;

  static Color roleColor(String role) {
    switch (role) {
      case 'pengrajin': return AppColors.blue;
      case 'pemerintah': return AppColors.purple;
      default: return AppColors.green;
    }
  }

  static Color roleLightColor(String role) {
    switch (role) {
      case 'pengrajin': return AppColors.blueLight;
      case 'pemerintah': return AppColors.purpleLight;
      default: return AppColors.greenLight;
    }
  }
}

// ═══════════════════════════════════════════════════════
// INPUT DECORATION FACTORY
// ═══════════════════════════════════════════════════════
InputDecoration tplInput({
  required String label,
  String? hint,
  Widget? prefix,
  Widget? suffix,
  Color accent = AppColors.green,
}) =>
    InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: GoogleFonts.plusJakartaSans(
        fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.gray400,
      ),
      hintStyle: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.gray200),
      prefixIcon: prefix != null
          ? Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: prefix)
          : null,
      prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
      suffixIcon: suffix,
      filled: true,
      fillColor: AppColors.gray50,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.borderMd, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.borderMd, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: accent, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.red, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.red, width: 1.5),
      ),
      errorStyle: GoogleFonts.plusJakartaSans(fontSize: 10, color: AppColors.red),
    );

// ═══════════════════════════════════════════════════════
// INPUT DECORATION CLASS
// ═══════════════════════════════════════════════════════
class AppInputDecoration {
  static InputDecoration field({
    required String label,
    String? hint,
    Widget? prefix,
    Widget? suffix,
    Widget? prefixIcon,
    Widget? suffixIcon,
    Color? accent,
  }) => tplInput(
    label: label,
    hint: hint,
    prefix: prefix,
    suffix: suffix,
    accent: accent ?? AppColors.green,
  ).copyWith(prefixIcon: prefixIcon, suffixIcon: suffixIcon);
}

// ═══════════════════════════════════════════════════════
// TEXT STYLES
// ═══════════════════════════════════════════════════════
class AppTextStyles {
  AppTextStyles._();

  static TextStyle displayMedium = GoogleFonts.plusJakartaSans(
    fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.gray900,
  );

  static TextStyle displaySmall = GoogleFonts.plusJakartaSans(
    fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.gray900,
  );

  static TextStyle bodyLarge = GoogleFonts.plusJakartaSans(
    fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.gray900,
  );

  static TextStyle bodyMedium = GoogleFonts.plusJakartaSans(
    fontSize: 14, fontWeight: FontWeight.w400, color: AppColors.gray700,
  );

  static TextStyle bodySmall = GoogleFonts.plusJakartaSans(
    fontSize: 12, fontWeight: FontWeight.w400, color: AppColors.gray600,
  );
}

// ═══════════════════════════════════════════════════════
// THEME
// ═══════════════════════════════════════════════════════
class AppTheme {
  AppTheme._();
  static ThemeData get light => ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.green,
      primary: AppColors.green,
      background: AppColors.bg,
      surface: AppColors.white,
    ),
    textTheme: GoogleFonts.plusJakartaSansTextTheme(),
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.white,
      foregroundColor: AppColors.gray900,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: GoogleFonts.plusJakartaSans(
        fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.gray900,
      ),
    ),
  );
}