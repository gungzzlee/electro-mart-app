import 'package:flutter/material.dart';

/// Palet warna resmi GUNG MART Admin dengan gaya glass ringan & aksen cobalt.
abstract final class AppColors {
  static const Color background = Color(0xFFF5F5F5);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFFAFAFA);
  static const Color cardSurface = Color(0xD6FFFFFF); // ~84% white (70-90%)
  static const Color navSurface = Color(0xCCFFFFFF); // ~80% white untuk blur nav
  static const Color capsuleTrack = Color(0xFFEAECEF);

  static const Color textPrimary = Color(0xFF111111);
  static const Color textSecondary = Color(0xFF6B6B6B);
  static const Color textMuted = Color(0xFF8A8A8A);
  static const Color activeBlack = Color(0xFF111111);

  static const Color border = Color(0xFFE5E5E5);
  static const Color cardBorder = Color(0xFFFFFFFF);
  static const Color cardShadow = Color(0x0D111111);

  static const Color cobalt = Color(0xFF2453FF);
  static const Color cobaltDark = Color(0xFF1A43DF);
  static const Color cobaltSoft = Color(0xFFEAEFFF);
  static const Color cobaltBorder = Color(0xFFC7D2FE);
  static const Color cobaltGlow = Color(0x1C2453FF);
  static const Color cobaltShadow = Color(0x332453FF);

  // Warna status (selalu dipasangkan dengan label teks).
  static const Color statusPending = Color(0xFFB45309);
  static const Color statusPendingBg = Color(0xFFFEF3C7);
  static const Color statusPendingBorder = Color(0xFFFDE68A);

  static const Color statusActive = Color(0xFF2453FF);
  static const Color statusActiveBg = Color(0xFFEAEFFF);
  static const Color statusActiveBorder = Color(0xFFC7D2FE);

  static const Color statusSuccess = Color(0xFF15803D);
  static const Color statusSuccessBg = Color(0xFFDCFCE7);
  static const Color statusSuccessBorder = Color(0xFFBBF7D0);

  static const Color statusDanger = Color(0xFFDC2626);
  static const Color statusDangerBg = Color(0xFFFEE2E2);
  static const Color statusDangerBorder = Color(0xFFFECACA);
}
