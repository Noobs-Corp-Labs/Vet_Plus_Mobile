import 'package:material_ui/material_ui.dart';

abstract final class VetPlusTheme {
  static const Color seedColor = Color.fromARGB(255, 79, 191, 139);

  static ThemeData get light => ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: seedColor),
    primaryColor: seedColor,
    useMaterial3: true,
    scaffoldBackgroundColor: seedColor,
    fontFamily: 'Kadawa',
    textTheme: const TextTheme(
      titleLarge: TextStyle(color: Colors.black),
      bodyLarge: TextStyle(color: Colors.white),
      bodyMedium: TextStyle(color: Colors.white),
      headlineLarge: TextStyle(color: Colors.white, fontSize: 36.5),
    ),
  );
}
