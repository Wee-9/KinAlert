import 'package:flutter/material.dart';

abstract final class KinColors {
  static const red = Color(0xffef1525),
      action = Color(0xffd91d2f),
      ink = Color(0xff192536),
      muted = Color(0xff65748b),
      blush = Color(0xffffedf0),
      line = Color(0xffe8ecf3),
      green = Color(0xff12804b),
      amber = Color(0xff9b640d),
      blue = Color(0xff175cd3);
}

ThemeData kinTheme() => ThemeData(
  useMaterial3: true,
  fontFamily: 'Sarabun',
  colorScheme: ColorScheme.fromSeed(
    seedColor: KinColors.red,
    primary: KinColors.action,
    surface: Colors.white,
    onSurface: KinColors.ink,
    outline: const Color(0xffcbd3e0),
    outlineVariant: KinColors.line,
  ),
  scaffoldBackgroundColor: const Color(0xfff5f7fb),
  visualDensity: VisualDensity.standard,
  textTheme: const TextTheme(
    headlineLarge: TextStyle(
      fontSize: 31,
      height: 1.35,
      letterSpacing: -.4,
      fontWeight: FontWeight.w800,
      color: KinColors.ink,
    ),
    headlineMedium: TextStyle(
      fontSize: 26,
      height: 1.4,
      letterSpacing: -.3,
      fontWeight: FontWeight.w800,
    ),
    titleLarge: TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
    titleMedium: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
    bodyLarge: TextStyle(fontSize: 16, height: 1.6),
    bodyMedium: TextStyle(fontSize: 15, height: 1.5),
    bodySmall: TextStyle(fontSize: 13, height: 1.5, color: KinColors.muted),
    labelLarge: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    centerTitle: false,
    toolbarHeight: 70,
    titleSpacing: 20,
    elevation: 0,
    scrolledUnderElevation: 0,
    shape: Border(bottom: BorderSide(color: KinColors.line)),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size(44, 54),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(
        fontFamily: 'Sarabun',
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(44, 52),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      side: const BorderSide(color: Color(0xfff1bdc4)),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(
        fontFamily: 'Sarabun',
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      minimumSize: const Size(44, 44),
      textStyle: const TextStyle(
        fontFamily: 'Sarabun',
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: const Color(0xfff8f9fc),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(15),
      borderSide: const BorderSide(color: KinColors.line),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(15),
      borderSide: const BorderSide(color: KinColors.line),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(15),
      borderSide: const BorderSide(color: KinColors.red, width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(15),
      borderSide: const BorderSide(color: KinColors.red),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(15),
      borderSide: const BorderSide(color: KinColors.red, width: 1.5),
    ),
    labelStyle: const TextStyle(color: KinColors.muted, fontSize: 14),
    floatingLabelStyle: const TextStyle(
      color: KinColors.red,
      fontSize: 13,
      fontWeight: FontWeight.w600,
    ),
    counterStyle: const TextStyle(color: KinColors.muted, fontSize: 11),
  ),
  navigationBarTheme: NavigationBarThemeData(
    height: 78,
    backgroundColor: Colors.white,
    indicatorColor: KinColors.blush,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    iconTheme: WidgetStateProperty.resolveWith(
      (states) => IconThemeData(
        size: 23,
        color: states.contains(WidgetState.selected)
            ? KinColors.red
            : KinColors.muted,
      ),
    ),
    labelTextStyle: WidgetStateProperty.resolveWith(
      (states) => TextStyle(
        fontFamily: 'Sarabun',
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: states.contains(WidgetState.selected)
            ? KinColors.red
            : KinColors.muted,
      ),
    ),
  ),
  iconButtonTheme: IconButtonThemeData(
    style: IconButton.styleFrom(
      minimumSize: const Size(44, 44),
      backgroundColor: const Color(0xfff2f5fa),
      foregroundColor: KinColors.muted,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  ),
  chipTheme: ChipThemeData(
    backgroundColor: Colors.white,
    selectedColor: KinColors.blush,
    showCheckmark: false,
    labelStyle: const TextStyle(
      fontFamily: 'Sarabun',
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: KinColors.ink,
    ),
    secondaryLabelStyle: const TextStyle(
      fontFamily: 'Sarabun',
      fontSize: 13,
      fontWeight: FontWeight.w700,
      color: KinColors.red,
    ),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    side: const BorderSide(color: KinColors.line),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
  ),
  listTileTheme: const ListTileThemeData(
    iconColor: KinColors.muted,
    titleTextStyle: TextStyle(
      fontFamily: 'Sarabun',
      fontSize: 16,
      fontWeight: FontWeight.w600,
      color: KinColors.ink,
    ),
    subtitleTextStyle: TextStyle(
      fontFamily: 'Sarabun',
      fontSize: 13,
      height: 1.5,
      color: KinColors.muted,
    ),
  ),
  dialogTheme: DialogThemeData(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
  ),
  textSelectionTheme: TextSelectionThemeData(
    cursorColor: KinColors.red,
    selectionColor: KinColors.red.withValues(alpha: .15),
    selectionHandleColor: KinColors.red,
  ),
  dividerTheme: const DividerThemeData(color: KinColors.line, space: 28),
);
