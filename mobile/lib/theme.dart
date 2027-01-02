import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Exact palette from src/style.css.
class PadColors {
  static const bg = Color(0xFFF5F7FB);
  static const white = Color(0xFFFFFFFF);
  static const navyText = Color(0xFF10294B);
  static const navy = Color(0xFF102D56);
  static const navyDark = Color(0xFF102E57);
  static const navyBorder = Color(0xFF142B48);
  static const navySoft = Color(0xFF183E71);
  static const navyLink = Color(0xFF133F77);
  static const slate = Color(0xFF576983);
  static const slateLight = Color(0xFF637793);
  static const slateMuted = Color(0xFF62728A);
  static const border = Color(0xFFE0E6EF);
  static const headerBorder = Color(0xFFDFE6EF);
  static const inputBorder = Color(0xFFCCD7E6);
  static const rowDivider = Color(0xFFE7ECF2);
  static const cardBorder = Color(0xFFDCE5F1);
  static const slotBorder = Color(0xFFDFE6ED);
  static const softBg = Color(0xFFEFF3F9);
  static const softIconBg = Color(0xFFE7EFFB);
  static const tableHeadBg = Color(0xFFEFF4FA);
  static const profileBg = Color(0xFFEAF0F8);
  static const slotNeutralBg = Color(0xFFEEF1F6);
  static const heroBg = Color(0xFFEAF4FF);
  static const heroSubtext = Color(0xFF445D78);
  static const tabText = Color(0xFF405878);
  static const actionSubtext = Color(0xFFD7E4F5);

  static const yellow = Color(0xFFFFBF26);
  static const yellowDot = Color(0xFFF5AE00);
  static const yellowBar = Color(0xFFF6B213);
  static const yellowCard = Color(0xFFFFC330);
  static const sunOrange = Color(0xFFDC8C00);

  // Badge / status colors
  static const greenBg = Color(0xFFE9FAF2);
  static const greenText = Color(0xFF097650);
  static const greenBorder = Color(0xFFA0DFC1);
  static const progressGreen = Color(0xFF13946B);
  static const emerald700 = Color(0xFF047857);

  static const redBg = Color(0xFFFFF0F0);
  static const redText = Color(0xFFB22939);
  static const redBorder = Color(0xFFFECACA);
  static const toastRed = Color(0xFF92243A);

  static const pendingBg = Color(0xFFFFF6D6);
  static const pendingText = Color(0xFF875900);
  static const pendingBorder = Color(0xFFFFDC76);

  static const selectedBlue = Color(0xFF235FCE);
}

class StatusStyle {
  final Color bg;
  final Color fg;
  final Color border;
  const StatusStyle(this.bg, this.fg, this.border);
}

StatusStyle statusStyleOf(String status) {
  switch (status) {
    case 'Available':
    case 'Approved':
    case 'Present':
    case 'Completed':
      return const StatusStyle(
        PadColors.greenBg,
        PadColors.greenText,
        PadColors.greenBorder,
      );
    case 'Booked':
    case 'Absent':
    case 'Rejected':
    case 'Cancelled':
      return const StatusStyle(
        PadColors.redBg,
        PadColors.redText,
        PadColors.redBorder,
      );
    case 'Pending':
      return const StatusStyle(
        PadColors.pendingBg,
        PadColors.pendingText,
        PadColors.pendingBorder,
      );
    case 'Selected':
      return const StatusStyle(
        PadColors.selectedBlue,
        PadColors.white,
        PadColors.selectedBlue,
      );
    default:
      return const StatusStyle(
        PadColors.slotNeutralBg,
        PadColors.slateMuted,
        PadColors.slotBorder,
      );
  }
}

ThemeData buildPadmalayaTheme() {
  final baseText = GoogleFonts.interTextTheme().apply(
    bodyColor: PadColors.navyText,
    displayColor: PadColors.navyText,
  );
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: PadColors.bg,
    colorScheme: const ColorScheme.light(
      primary: PadColors.navy,
      secondary: PadColors.yellow,
      surface: PadColors.white,
      error: PadColors.redText,
      onPrimary: PadColors.white,
      onSurface: PadColors.navyText,
    ),
    textTheme: baseText.copyWith(
      bodyMedium: baseText.bodyMedium?.copyWith(fontSize: 14, height: 1.5),
      bodySmall: baseText.bodySmall?.copyWith(
        fontSize: 12,
        color: PadColors.slate,
      ),
      titleLarge: baseText.titleLarge?.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
        color: PadColors.navyText,
      ),
      titleMedium: baseText.titleMedium?.copyWith(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: PadColors.navyText,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: PadColors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: PadColors.inputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: PadColors.inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: PadColors.navy, width: 1.5),
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: PadColors.progressGreen,
      linearTrackColor: Color(0xFF9E9E9E),
    ),
  );
}

BoxDecoration padCardDecoration({Color color = PadColors.white, double radius = 20}) {
  return BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: PadColors.border),
    boxShadow: const [
      BoxShadow(
        color: Color(0x0A15345A),
        blurRadius: 14,
        offset: Offset(0, 4),
      ),
    ],
  );
}
