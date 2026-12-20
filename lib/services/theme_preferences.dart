import 'package:material_ui/material_ui.dart';

/// Guarda a escolha do tema no aparelho.
abstract interface class ThemePreferences {
  /// [ThemeMode.system] se nada válido estiver gravado.
  Future<ThemeMode> read();

  Future<void> save(ThemeMode mode);
}

/// Avisa o sistema da escolha, para a próxima tela de abertura.
abstract interface class SystemThemeNotifier {
  Future<void> apply(ThemeMode mode);
}
