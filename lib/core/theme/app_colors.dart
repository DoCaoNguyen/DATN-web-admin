import 'package:flutter/material.dart';

class AppColors {
  // Brand & Action
  static const Color primary = Color(0xFF0052CC);
  static const Color primaryBlue = Color(0xFF1D4ED8);
  static const Color primaryHover = Color(0xFF0040A2);
  static const Color primaryContainer = Color(0xFFE5EEFF);
  static const Color secondary = Color(0xFF0747A6); // Sidebar background
  static const Color tertiary = Color(0xFF1890FF);

  // Surfaces & Backgrounds
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF8FAFC);
  static const Color surfaceHover = Color(0xFFF1F5F9);

  // Neutral Palette (Slate)
  static const Color slate50 = Color(0xFFF8FAFC);
  static const Color slate100 = Color(0xFFF1F5F9);
  static const Color slate200 = Color(0xFFE2E8F0);
  static const Color slate300 = Color(0xFFCBD5E1);
  static const Color slate400 = Color(0xFF94A3B8);
  static const Color slate500 = Color(0xFF64748B);
  static const Color slate600 = Color(0xFF475569);
  static const Color slate700 = Color(0xFF334155);
  static const Color slate800 = Color(0xFF1E293B);
  static const Color slate900 = Color(0xFF0F172A);

  // Borders & Dividers
  static const Color border = Color(0xFFE2E8F0);
  static const Color borderStrong = Color(0xFFCBD5E1);

  // Text
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // Semantic Status: Success / Active
  static const Color success = Color(0xFF10B981);
  static const Color successBg = Color(0xFFECFDF5);
  static const Color successBorder = Color(0xFFA7F3D0);
  static const Color successText = Color(0xFF065F46);

  // Semantic Status: Warning / Pending
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningBg = Color(0xFFFFFBEB);
  static const Color warningBorder = Color(0xFFFDE68A);
  static const Color warningText = Color(0xFF92400E);

  // Semantic Status: Danger / Error / Suspended
  static const Color danger = Color(0xFFEF4444);
  static const Color dangerBg = Color(0xFFFEF2F2);
  static const Color dangerBorder = Color(0xFFFECACA);
  static const Color dangerText = Color(0xFF991B1B);
  static const Color dangerHover = Color(0xFFDC2626);

  // Dark Mode Palette
  static const Color darkBackground = Color(0xFF0F172A);
  static const Color darkSurface = Color(0xFF1E293B);
  static const Color darkSurfaceMuted = Color(0xFF1E293B);
  static const Color darkSurfaceHover = Color(0xFF334155);
  static const Color darkBorder = Color(0xFF334155);
  static const Color darkBorderStrong = Color(0xFF475569);
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFF94A3B8);
  static const Color darkTextMuted = Color(0xFF64748B);
  static const Color darkSidebarBg = Color(0xFF0F172A);

  // Dynamic Theme Helpers
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color getBackground(BuildContext context) =>
      isDark(context) ? darkBackground : background;

  static Color getSurface(BuildContext context) =>
      isDark(context) ? darkSurface : surface;

  static Color getSurfaceMuted(BuildContext context) =>
      isDark(context) ? darkSurfaceMuted : surfaceMuted;

  static Color getSurfaceHover(BuildContext context) =>
      isDark(context) ? darkSurfaceHover : surfaceHover;

  static Color getBorder(BuildContext context) =>
      isDark(context) ? darkBorder : border;

  static Color getBorderStrong(BuildContext context) =>
      isDark(context) ? darkBorderStrong : borderStrong;

  static Color getTextPrimary(BuildContext context) =>
      isDark(context) ? darkTextPrimary : textPrimary;

  static Color getTextSecondary(BuildContext context) =>
      isDark(context) ? darkTextSecondary : textSecondary;

  static Color getTextMuted(BuildContext context) =>
      isDark(context) ? darkTextMuted : textMuted;

  static Color getPrimaryContainer(BuildContext context) =>
      isDark(context) ? primary.withValues(alpha: 0.22) : primaryContainer;

  static Color getPrimaryText(BuildContext context) =>
      isDark(context) ? const Color(0xFF93C5FD) : secondary;

  static Color getInfoSurface(BuildContext context) =>
      isDark(context) ? const Color(0xFF1E3A8A).withValues(alpha: 0.22) : const Color(0xFFF1F5FF);

  static Color getInfoBorder(BuildContext context) =>
      isDark(context) ? const Color(0xFF1E40AF) : const Color(0xFFBFDBFE);

  static Color getSegmentTrackBg(BuildContext context) =>
      isDark(context) ? darkSurface : const Color(0xFFEDF2FA);

  static Color getSegmentTrackBorder(BuildContext context) =>
      isDark(context) ? darkBorder : const Color(0xFFDCE6F4);

  static Color getActiveSegmentBg(BuildContext context) =>
      isDark(context) ? primary : secondary;

  static Color getSuccessBg(BuildContext context) =>
      isDark(context) ? success.withValues(alpha: 0.16) : successBg;

  static Color getSuccessBorder(BuildContext context) =>
      isDark(context) ? success.withValues(alpha: 0.35) : successBorder;

  static Color getSuccessText(BuildContext context) =>
      isDark(context) ? const Color(0xFF34D399) : successText;

  static Color getWarningBg(BuildContext context) =>
      isDark(context) ? warning.withValues(alpha: 0.16) : warningBg;

  static Color getWarningBorder(BuildContext context) =>
      isDark(context) ? warning.withValues(alpha: 0.35) : warningBorder;

  static Color getWarningText(BuildContext context) =>
      isDark(context) ? const Color(0xFFFBBF24) : warningText;

  static Color getDangerBg(BuildContext context) =>
      isDark(context) ? danger.withValues(alpha: 0.16) : dangerBg;

  static Color getDangerBorder(BuildContext context) =>
      isDark(context) ? danger.withValues(alpha: 0.35) : dangerBorder;

  static Color getDangerText(BuildContext context) =>
      isDark(context) ? const Color(0xFFF87171) : dangerText;
}
