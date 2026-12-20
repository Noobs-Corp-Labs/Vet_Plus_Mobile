import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/providers/appearance_controller.dart';
import 'package:vet_plus/services/firestore_theme_preferences.dart';

import 'support/appearance_fakes.dart';

void main() {
  late FakeThemePreferences preferences;
  late FakeSystemTheme system;
  late AppearanceController controller;

  setUp(() {
    preferences = FakeThemePreferences();
    system = FakeSystemTheme();
    controller = AppearanceController(preferences: preferences, system: system);
  });

  test('abre com a escolha gravada e avisa o sistema', () async {
    preferences.saved = ThemeMode.dark;
    await controller.load();
    expect(controller.mode, ThemeMode.dark);
    expect(system.applied, [ThemeMode.dark]);
  });

  test('falha ao ler equivale a Sistema', () async {
    preferences.fails = true;
    await controller.load();
    expect(controller.mode, ThemeMode.system);
    expect(controller.saveFailed, isFalse);
  });

  test('escolher aplica antes de gravar', () async {
    final saving = controller.choose(ThemeMode.dark);
    expect(controller.mode, ThemeMode.dark);
    expect(preferences.saved, ThemeMode.system);
    await saving;
    expect(preferences.saved, ThemeMode.dark);
    expect(system.applied, [ThemeMode.dark]);
  });

  test('falha ao gravar volta à escolha anterior, até a próxima', () async {
    await controller.choose(ThemeMode.light);
    preferences.fails = true;
    await controller.choose(ThemeMode.dark);
    expect(controller.mode, ThemeMode.light);
    expect(controller.saveFailed, isTrue);

    preferences.fails = false;
    await controller.choose(ThemeMode.dark);
    expect(controller.mode, ThemeMode.dark);
    expect(controller.saveFailed, isFalse);
  });

  test('em toques seguidos vale o último', () async {
    final first = controller.choose(ThemeMode.dark);
    final second = controller.choose(ThemeMode.light);
    await Future.wait([first, second]);
    expect(controller.mode, ThemeMode.light);
    expect(preferences.saved, ThemeMode.light);
    expect(system.applied.last, ThemeMode.light);
  });

  test('falha ao avisar o sistema não desfaz a escolha', () async {
    system.fails = true;
    await controller.choose(ThemeMode.dark);
    expect(controller.mode, ThemeMode.dark);
    expect(controller.saveFailed, isFalse);
  });

  test('documento desconhecido equivale a Sistema', () {
    ThemeMode read(Map<String, Object?> data) =>
        FirestoreThemePreferences.modeFromDocument(data);
    expect(read({'theme_mode': 'dark'}), ThemeMode.dark);
    expect(read({'theme_mode': 'light'}), ThemeMode.light);
    expect(read({'theme_mode': 'system'}), ThemeMode.system);
    expect(read({}), ThemeMode.system);
    expect(read({'theme_mode': 3}), ThemeMode.system);
    expect(read({'theme_mode': 'azul'}), ThemeMode.system);
  });
}
