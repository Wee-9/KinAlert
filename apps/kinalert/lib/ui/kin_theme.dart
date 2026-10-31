import 'package:flutter/material.dart';

abstract final class KinColors {
  static const red = Color(0xffef1525),
      ink = Color(0xff171b24),
      muted = Color(0xff667085),
      blush = Color(0xffffeef0),
      line = Color(0xffeaecf0),
      green = Color(0xff12804b),
      amber = Color(0xff9b640d),
      blue = Color(0xff175cd3);
}

ThemeData kinTheme() => ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
    seedColor: KinColors.red,
    primary: KinColors.red,
    surface: Colors.white,
  ),
  scaffoldBackgroundColor: const Color(0xfffcfcfd),
  visualDensity: VisualDensity.standard,
  textTheme: const TextTheme(
    headlineLarge: TextStyle(
      fontSize: 32,
      height: 1.3,
      fontWeight: FontWeight.w800,
      color: KinColors.ink,
    ),
    headlineMedium: TextStyle(
      fontSize: 26,
      height: 1.3,
      fontWeight: FontWeight.w800,
    ),
    titleLarge: TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
    titleMedium: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
    bodyLarge: TextStyle(fontSize: 16, height: 1.55),
    bodyMedium: TextStyle(fontSize: 15, height: 1.5),
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    centerTitle: false,
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size(44, 52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      textStyle: const TextStyle(
        fontFamily: 'Roboto',
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(44, 52),
      side: const BorderSide(color: KinColors.red),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      textStyle: const TextStyle(
        fontFamily: 'Roboto',
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: const Color(0xfffafafa),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: KinColors.line),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: KinColors.line),
    ),
  ),
  navigationBarTheme: NavigationBarThemeData(
    height: 76,
    backgroundColor: Colors.white,
    indicatorColor: KinColors.blush,
    labelTextStyle: WidgetStateProperty.resolveWith(
      (states) => TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: states.contains(WidgetState.selected)
            ? KinColors.red
            : KinColors.muted,
      ),
    ),
  ),
  dividerTheme: const DividerThemeData(color: KinColors.line, space: 28),
);
