import 'package:material_ui/material_ui.dart';

ThemeData cuidarBemTheme() => ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff005047)),
  textTheme: const TextTheme(
    bodyMedium: TextStyle(fontSize: 20),
    bodyLarge: TextStyle(fontSize: 20),
    bodySmall: TextStyle(fontSize: 20),
    titleMedium: TextStyle(fontSize: 20),
    titleSmall: TextStyle(fontSize: 20),
    labelLarge: TextStyle(fontSize: 20),
    labelMedium: TextStyle(fontSize: 20),
    labelSmall: TextStyle(fontSize: 20),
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
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(56, 56),
      textStyle: const TextStyle(fontSize: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  ),
  navigationBarTheme: const NavigationBarThemeData(
    height: 88,
    labelTextStyle: WidgetStatePropertyAll(TextStyle(fontSize: 20)),
  ),
  iconButtonTheme: IconButtonThemeData(
    style: IconButton.styleFrom(minimumSize: const Size(56, 56)),
  ),
  chipTheme: const ChipThemeData(
    labelStyle: TextStyle(fontSize: 20),
    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 16),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      minimumSize: const Size(56, 56),
      textStyle: const TextStyle(fontSize: 20),
    ),
  ),
);
