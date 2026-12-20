import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/theme_preferences.dart';

/// Tema escolhido para o app, um por aparelho (spec 011).
class AppearanceController extends ChangeNotifier {
  AppearanceController({
    required this._preferences,
    required this._system,
  });

  final ThemePreferences _preferences;
  final SystemThemeNotifier _system;

  ThemeMode _mode = ThemeMode.system;
  ThemeMode _saved = ThemeMode.system;
  bool _saveFailed = false;

  /// Gravações em fila: a última escolha é sempre a última gravada.
  Future<void> _saving = Future<void>.value();

  ThemeMode get mode => _mode;

  /// Se a última escolha não pôde ser gravada e foi desfeita.
  bool get saveFailed => _saveFailed;

  /// Lê a escolha gravada. Uma falha equivale a "Sistema" e nunca impede a
  /// abertura.
  Future<void> load() async {
    try {
      _saved = await _preferences.read();
    } on Exception catch (error) {
      debugPrint('Falha ao ler o tema: $error');
    }
    _mode = _saved;
    notifyListeners();
    unawaited(_notifySystem());
  }

  /// Aplica [mode] na hora e grava em seguida.
  Future<void> choose(ThemeMode mode) {
    if (mode == _mode) return _saving;
    _mode = mode;
    _saveFailed = false;
    notifyListeners();
    return _saving = _saving.then((_) => _save(mode));
  }

  Future<void> _save(ThemeMode mode) async {
    try {
      await _preferences.save(mode);
      _saved = mode;
    } on Exception catch (error) {
      debugPrint('Falha ao gravar o tema: $error');
      // Uma escolha mais nova já substituiu esta.
      if (mode != _mode) return;
      _mode = _saved;
      _saveFailed = true;
      notifyListeners();
    }
    await _notifySystem();
  }

  /// O sistema só usa a escolha na tela de abertura: sem ele, o app segue.
  Future<void> _notifySystem() async {
    try {
      await _system.apply(_saved);
    } on Exception catch (error) {
      debugPrint('O sistema não recebeu o tema: $error');
    }
  }
}
