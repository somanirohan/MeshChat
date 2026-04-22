import 'package:flutter/material.dart';

// ── Palette ────────────────────────────────────────────────────────────────
const kPrimary      = Color(0xFF00FF41); // neon green
const kSecondary    = Color(0xFF32CD32); // lime green
const kTertiary     = Color(0xFFFFB100); // amber
const kNeutralBg    = Color(0xFF0D1117); // near-black background
const kSurfaceDark  = Color(0xFF161B22); // card / app-bar bg
const kSurfaceMid   = Color(0xFF1C2128); // slightly lighter card
const kOnSurface    = Color(0xFFCDD9E5); // primary text
const kOnSurfaceDim = Color(0xFF768390); // muted text
const kErrorRed     = Color(0xFFFF6B6B); // destructive

// ── Theme ──────────────────────────────────────────────────────────────────
final meshChatTheme = ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,
  scaffoldBackgroundColor: kNeutralBg,

  colorScheme: const ColorScheme.dark(
    primary:          kPrimary,
    onPrimary:        kNeutralBg,
    secondary:        kSecondary,
    onSecondary:      kNeutralBg,
    tertiary:         kTertiary,
    onTertiary:       kNeutralBg,
    surface:          kSurfaceDark,
    onSurface:        kOnSurface,
    surfaceContainer: kSurfaceMid,
    error:            kErrorRed,
    outline:          Color(0xFF30363D),
  ),

  appBarTheme: const AppBarTheme(
    backgroundColor: kSurfaceDark,
    foregroundColor: kOnSurface,
    elevation: 0,
    titleTextStyle: TextStyle(
      color: kOnSurface,
      fontSize: 17,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.3,
    ),
  ),

  navigationBarTheme: NavigationBarThemeData(
    backgroundColor: kSurfaceDark,
    indicatorColor: kPrimary.withOpacity(0.15),
    iconTheme: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) {
        return const IconThemeData(color: kPrimary);
      }
      return const IconThemeData(color: kOnSurfaceDim);
    }),
    labelTextStyle: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) {
        return const TextStyle(color: kPrimary, fontSize: 12, fontWeight: FontWeight.w600);
      }
      return const TextStyle(color: kOnSurfaceDim, fontSize: 12);
    }),
  ),

  cardTheme: CardThemeData(
    color: kSurfaceMid,
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    margin: EdgeInsets.zero,
  ),

  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: kSurfaceMid,
    hintStyle: const TextStyle(color: kOnSurfaceDim),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(24),
      borderSide: const BorderSide(color: Color(0xFF30363D)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(24),
      borderSide: const BorderSide(color: Color(0xFF30363D)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(24),
      borderSide: const BorderSide(color: kPrimary, width: 1.5),
    ),
  ),

  dividerTheme: const DividerThemeData(
    color: Color(0xFF30363D),
    thickness: 1,
  ),

  textTheme: const TextTheme(
    displayMedium: TextStyle(color: kOnSurface, fontWeight: FontWeight.bold, fontSize: 28),
    headlineMedium: TextStyle(color: kOnSurface, fontWeight: FontWeight.w600, fontSize: 20),
    titleMedium: TextStyle(color: kOnSurface, fontWeight: FontWeight.w500, fontSize: 15),
    titleSmall: TextStyle(color: kOnSurface, fontWeight: FontWeight.w500, fontSize: 13),
    bodyMedium: TextStyle(color: kOnSurface, fontSize: 14),
    bodySmall: TextStyle(color: kOnSurfaceDim, fontSize: 12),
    labelSmall: TextStyle(color: kOnSurfaceDim, fontSize: 11),
  ),
);
