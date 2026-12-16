import 'package:flutter/material.dart';

/// All colors used in the app.
/// Each color has a light and a dark version. [isDark] is set by SettingsStore
/// (Account -> Theme), and the whole app is rebuilt when it changes.
class AppColors {
  AppColors._();

  static bool isDark = false;

  static Color _pick(int light, int dark) => Color(isDark ? dark : light);

  static Color get primary => _pick(0xFF0A3F2C, 0xFF2E7D5B); // dark green
  static Color get primarySoft => _pick(0xFFE3F9B8, 0xFF2C4420); // selected chips
  static Color get accent => _pick(0xFF00E676, 0xFF00E676); // main buttons
  static Color get accentSoft => _pick(0xFFD2F76B, 0xFF3D5115); // banners, tiles
  static Color get background => _pick(0xFFFFFFFF, 0xFF0E1813);
  static Color get surface => _pick(0xFFFFFFFF, 0xFF16231C);
  static Color get text => _pick(0xFF0B2A1C, 0xFFE6EFE9);
  static Color get textMuted => _pick(0xFF5C6B63, 0xFF9BADA3);
  static Color get border => _pick(0xFFC5CEC9, 0xFF33443A);
  static Color get error => _pick(0xFFD93025, 0xFFFF6B5E);
  static Color get shadow => _pick(0x1A0B2A1C, 0x66000000);

  // These stay the same in light and dark mode
  static const Color success = Color(0xFF0FA958);
  static const Color white = Color(0xFFFFFFFF);
  static const Color onAccent = Color(0xFF0B2A1C); // text on bright green
  static const Color brandDark = Color(0xFF0A3F2C); // Welcome background
  static const Color logoLime = Color(0xFFBDFF66);
  static const Color logoDark = Color(0xFF172305);
}
