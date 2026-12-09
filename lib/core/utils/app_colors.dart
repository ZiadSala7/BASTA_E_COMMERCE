import 'package:flutter/material.dart';

abstract class AppColors {
  static Color primaryFor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkPrimary : primary;

  /// Brand blue for TEXT, ICONS and LINES. The blue is unreadable on the dark
  /// background, so in dark mode they are white.
  static Color onDarkAccent(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? Colors.white : primary;

  /// [color] for text/icons, or white in dark mode when [color] is too dark
  /// to read on the dark background (e.g. the brand blue in an accent list).
  static Color readable(BuildContext context, Color color) =>
      Theme.of(context).brightness == Brightness.dark &&
          color.computeLuminance() < 0.15
      ? Colors.white
      : color;

  static const primary = Color(0xFF1800AD);
  static const primaryDark = Color(0xFF1800AD);
  static const darkPrimary = Color(0xFFA69BFF);
  static const primaryLight = Color(0xFFF9F9F9);
  static const accent = Color(0xFFFF6B35);
  static const accentGreen = Color(0xFF00C853);
  static const accentYellow = Color(0xFFFFB800);
  static const accentOrange = Color(0xFFFF6B35);
  static const background = Color(0xFFF9F9F9);
  static const surface = Color(0xFFFFFFFF);
  static const darkBackground = Color(0xFF101116);
  static const darkSurface = Color(0xFF17181F);
  static const darkCard = Color(0xFF1D1E26);
  static const darkElevatedSurface = Color(0xFF252630);
  static const darkOutline = Color(0xFF343540);
  static const darkTextPrimary = Color(0xFFFFFFFF);
  static const darkTextSecondary = Color(0xFFB8BAC4);
  static const darkTextHint = Color(0xFF8B8D99);
  static const textPrimary = Color(0xFF1A1A2E);
  static const textSecondary = Color(0xFF6B7280);
  static const textHint = Color(0xFFADB5BD);
  static const divider = Color(0xFFE9ECEF);
  static const starColor = Color(0xFFFFC107);
  static const badgeRed = Color(0xFFEF4444);
  static const badgeGreen = Color(0xFF22C55E);
  static const promoYellow = Color(0xFFFFD43B);
  static const promoOrange = Color(0xFFFF8C00);
  static const promoBlue = Color(0xFF4361EE);
  static const promoPurple = Color(0xFF7B2FBE);
  // Blob gradient colors (top-right — pink/rose)
  static const blobTopStart = Color(0xFFF4B8C8);
  static const blobTopMid = Color(0xFFE8A0BC);
  static const blobTopEnd = Color(0xFFD4B8E8);

  // Blob gradient colors (bottom-left — purple/lavender)
  static const blobBottomStart = Color(0xFFC8B0F0);
  static const blobBottomMid = Color(0xFFB8A0E8);
  static const blobBottomEnd = Color(0xFFA8C8F0);

  // Logo gradient
  static const logoStart = Color(0xFF7C3AED);
  static const logoMid = Color(0xFF9D4EDD);
  static const logoEnd = Color(0xFFC77DFF);
  static const logoAccent = Color(0xFF6D28D9);

  static const black = Color(0xFF000000);
}
