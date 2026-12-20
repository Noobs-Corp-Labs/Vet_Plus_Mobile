import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'theme_preferences.dart';

/// Aviso ao Android (`AppearanceChannel.kt`).
class AndroidSystemTheme implements SystemThemeNotifier {
  static const _channel = MethodChannel('rau.otavio.vet_plus/appearance');

  @override
  Future<void> apply(ThemeMode mode) =>
      _channel.invokeMethod<void>('setNightMode', mode.name);
}
