import 'package:material_ui/material_ui.dart';

ThemeData cuidarBemTheme() => ThemeData(
  colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff005047)),
  textTheme: const TextTheme(
    bodyMedium: TextStyle(fontSize: 20),
    bodyLarge: TextStyle(fontSize: 20),
    bodySmall: TextStyle(fontSize: 20),
    titleMedium: TextStyle(fontSize: 20),
  ),
  inputDecorationTheme: const InputDecorationTheme(
    labelStyle: TextStyle(fontSize: 20),
    border: OutlineInputBorder(),
    floatingLabelBehavior: FloatingLabelBehavior.always,
    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 20),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      minimumSize: const Size(56, 56),
      textStyle: const TextStyle(fontSize: 20),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size(56, 56),
      textStyle: const TextStyle(fontSize: 20),
    ),
  ),
);
