import 'package:flutter/material.dart';

class AppTheme {
  static const Color primary = Color(0xFF8B0000);      // HAU Maroon
  static const Color primaryDark = Color(0xFF5C0000);
  static const Color accent = Color(0xFFFFD700);        // HAU Gold
  static const Color surface = Color(0xFF1A1A2E);
  static const Color background = Color(0xFF0F0F1A);
  static const Color cardBg = Color(0xFF16213E);
  static const Color textPrimary = Color(0xFFF5F5F5);
  static const Color textSecondary = Color(0xFFB0B0C0);
  static const Color success = Color(0xFF4CAF50);
  static const Color warning = Color(0xFFFF9800);
  static const Color danger = Color(0xFFF44336);
  static const Color info = Color(0xFF2196F3);

  static ThemeData get darkTheme => ThemeData(
    brightness: Brightness.dark,
    primaryColor: primary,
    scaffoldBackgroundColor: background,
    colorScheme: const ColorScheme.dark(
      primary: primary,
      secondary: accent,
      surface: surface,
      background: background,
      error: danger,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: primaryDark,
      foregroundColor: textPrimary,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontFamily: 'Rajdhani',
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: accent,
        letterSpacing: 1.2,
      ),
    ),
    cardTheme: CardThemeData(
      color: cardBg,
      elevation: 8,
      shadowColor: primary.withOpacity(0.3),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: primary.withOpacity(0.3), width: 1),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: textPrimary,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        textStyle: const TextStyle(
          fontFamily: 'Rajdhani',
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: primary.withOpacity(0.4)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: primary.withOpacity(0.4)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: accent, width: 2),
      ),
      labelStyle: const TextStyle(color: textSecondary),
      hintStyle: TextStyle(color: textSecondary.withOpacity(0.6)),
    ),
    textTheme: const TextTheme(
      displayLarge: TextStyle(fontFamily: 'Rajdhani', color: textPrimary, fontWeight: FontWeight.w700),
      displayMedium: TextStyle(fontFamily: 'Rajdhani', color: textPrimary, fontWeight: FontWeight.w600),
      headlineLarge: TextStyle(fontFamily: 'Rajdhani', color: textPrimary, fontWeight: FontWeight.w700),
      headlineMedium: TextStyle(fontFamily: 'Rajdhani', color: textPrimary, fontWeight: FontWeight.w600),
      bodyLarge: TextStyle(color: textPrimary),
      bodyMedium: TextStyle(color: textSecondary),
      labelLarge: TextStyle(fontFamily: 'Rajdhani', color: textPrimary, fontWeight: FontWeight.w600),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: primaryDark,
      selectedItemColor: accent,
      unselectedItemColor: textSecondary,
      type: BottomNavigationBarType.fixed,
      elevation: 16,
    ),
  );
}

class AppConstants {
  static const String baseUrl = 'http://100.82.128.24/api'; // Web server (Paris EC2) via Tailscale VPN
  static const String wsUrl = 'ws://100.82.128.24/ws';

  // AWS Regions
  static const String webServerRegion = 'eu-west-3'; // Paris
  static const String dbServerRegion = 'us-east-1';  // North Virginia

  // EC2 Instance IDs (replace with yours)
  static const String webServerInstanceId = 'i-0830749eefd14fecb';
  static const String dbServerInstanceId  = 'i-0318f418b676a892d';

  // Tailscale VPN expected subnet
  static const String vpnSubnet = '100.'; // Tailscale IPs start with 100.x.x.x

  // Catch mechanics
  static const double catchRadiusBuffer = 5.0; // Extra meters tolerance
}