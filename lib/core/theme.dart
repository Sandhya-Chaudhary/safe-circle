import 'package:flutter/material.dart';

// Colors: dusk indigo for trust, lantern amber for "someone is watching over you",
// green for arrived safely, coral only for danger.
class C {
  static const ink = Color(0xFF1E1B4B);
  static const ink2 = Color(0xFF3730A3);
  static const mist = Color(0xFFF5F3FF);
  static const amber = Color(0xFFFBBF24);
  static const safe = Color(0xFF10B981);
  static const sos = Color(0xFFF43F5E);
  static const sub = Color(0xFF6B7280);
  static const line = Color(0xFFE5E7EB);
}

OutlineInputBorder _border(Color color, [double width = 1]) =>
    OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color, width: width),
    );

ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: C.mist,
    colorScheme: ColorScheme.fromSeed(
      seedColor: C.ink2,
      primary: C.ink2,
      secondary: C.amber,
      error: C.sos,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: _border(C.line),
      enabledBorder: _border(C.line),
      focusedBorder: _border(C.ink2, 1.6),
      errorBorder: _border(C.sos),
      focusedErrorBorder: _border(C.sos, 1.6),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: C.ink2.withValues(alpha: 0.12),
    ),
  );
}
