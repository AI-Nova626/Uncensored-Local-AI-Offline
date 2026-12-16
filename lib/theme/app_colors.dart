import 'package:flutter/material.dart';

extension ThemeExt on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  Color get bg => Theme.of(this).scaffoldBackgroundColor;
  Color get bgSidebar => isDark ? AppColors.darkBgSidebar : AppColors.lightBgSidebar;
  Color get bgPanel => Theme.of(this).colorScheme.surface;
  Color get bgInput => isDark ? AppColors.darkBgInput : AppColors.lightBgInput;
  Color get bgMsgAi => isDark ? AppColors.darkBgMsgAi : AppColors.lightBgMsgAi;
  Color get bgMsgUser => isDark ? AppColors.darkBgMsgUser : AppColors.lightBgMsgUser;
  Color get bgHover => isDark ? AppColors.darkBgHover : AppColors.lightBgHover;
  Color get border => Theme.of(this).dividerColor;
  Color get borderFaint => isDark ? AppColors.darkBorderFaint : AppColors.lightBorderFaint;

  Color get text => isDark ? AppColors.darkText : AppColors.lightText;
  Color get textM => isDark ? AppColors.darkTextM : AppColors.lightTextM;
  Color get textD => isDark ? AppColors.darkTextD : AppColors.lightTextD;

  // Liquid Glass surface tokens
  Color get glassFillTop =>
      isDark ? AppColors.darkGlassFillTop : AppColors.lightGlassFillTop;
  Color get glassFillBottom =>
      isDark ? AppColors.darkGlassFillBottom : AppColors.lightGlassFillBottom;
  Color get glassRim =>
      isDark ? AppColors.darkGlassRim : AppColors.lightGlassRim;
  Color get glassShadow =>
      isDark ? AppColors.darkGlassShadow : AppColors.lightGlassShadow;
}

/// Design tokens for Solid Studio and Apple-inspired Liquid Glass themes.
class AppColors {
  AppColors._();

  // ── Brand & Accent Colors ──────────────────────────────────────
  static const accent    = Color(0xFF0D9488);
  static const accentDim = Color(0xFF0F766E);
  static const accentHi  = Color(0xFF2DD4BF);
  static const accentAlt = Color(0xFF06B6D4);
  static const green     = Color(0xFF10B981);
  static const red       = Color(0xFFF43F5E);
  static const orange    = Color(0xFFF59E0B);

  // ── Dark Theme Colors (Obsidian Slate) ─────────────────────────
  static const darkBg          = Color(0xFF090B10);
  static const darkBgSidebar   = Color(0xFF0E1219);
  static const darkBgPanel     = Color(0xFF141923);
  static const darkBgInput     = Color(0xFF1A202C);
  static const darkBgMsgAi     = Color(0xFF121721);
  static const darkBgMsgUser   = Color(0xFF112A2B);
  static const darkBgHover     = Color(0xFF1F2735);
  static const darkBorder      = Color(0xFF273142);
  static const darkBorderFaint = Color(0xFF1B2230);
  static const darkText        = Color(0xFFF1F5F9);
  static const darkTextM       = Color(0xFF94A3B8);
  static const darkTextD       = Color(0xFF64748B);

  // ── Light Theme Colors (Cool Alabaster) ────────────────────────
  static const lightBg          = Color(0xFFF4F6F9);
  static const lightBgSidebar   = Color(0xFFEAEFF5);
  static const lightBgPanel     = Color(0xFFFFFFFF);
  static const lightBgInput     = Color(0xFFFFFFFF);
  static const lightBgMsgAi     = Color(0xFFFFFFFF);
  static const lightBgMsgUser   = Color(0xFFE6F7F5);
  static const lightBgHover     = Color(0xFFE2E8F0);
  static const lightBorder      = Color(0xFFDCE3ED);
  static const lightBorderFaint = Color(0xFFEDF2F7);
  static const lightText        = Color(0xFF0F172A);
  static const lightTextM       = Color(0xFF475569);
  static const lightTextD       = Color(0xFF94A3B8);

  // ── Liquid Glass Tokens ────────────────────────────────────────
  static const darkGlassFillTop     = Color(0x28273549);
  static const darkGlassFillBottom  = Color(0x18131A26);
  static const darkGlassRim         = Color(0x30FFFFFF);
  static const darkGlassShadow      = Color(0x55000000);

  static const lightGlassFillTop    = Color(0xCCFFFFFF);
  static const lightGlassFillBottom = Color(0x99F1F5F9);
  static const lightGlassRim        = Color(0xD9FFFFFF);
  static const lightGlassShadow     = Color(0x180F172A);

  // ── Label Colors ───────────────────────────────────────────────
  static const uncensored = Color(0xFFF43F5E);
  static const standard   = Color(0xFF0EA5E9);
  static const custom     = Color(0xFF10B981);

  // ── Gradients ──────────────────────────────────────────────────
  static const accentGradient = LinearGradient(
    colors: [accent, accentAlt],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
