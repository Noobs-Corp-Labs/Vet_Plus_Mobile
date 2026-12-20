import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/providers/appearance_controller.dart';
import 'package:vet_plus/services/local_store_exception.dart';
import 'package:vet_plus/services/theme_preferences.dart';

class FakeThemePreferences implements ThemePreferences {
  ThemeMode saved = ThemeMode.system;
  bool fails = false;

  @override
  Future<ThemeMode> read() async {
    if (fails) throw const LocalStoreException('falha');
    return saved;
  }

  @override
  Future<void> save(ThemeMode mode) async {
    if (fails) throw const LocalStoreException('falha');
    saved = mode;
  }
}

class FakeSystemTheme implements SystemThemeNotifier {
  final applied = <ThemeMode>[];
  bool fails = false;

  @override
  Future<void> apply(ThemeMode mode) async {
    if (fails) throw Exception('falha');
    applied.add(mode);
  }
}

AppearanceController fakeAppearance([FakeThemePreferences? preferences]) =>
    AppearanceController(
      preferences: preferences ?? FakeThemePreferences(),
      system: FakeSystemTheme(),
    );
