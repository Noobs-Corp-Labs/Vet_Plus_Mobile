import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';

/// Monta [home] com o tema e a localização do app, em uma tela alta.
Future<void> pumpApp(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(800, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: VetPlusTheme.light,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('pt', 'BR')],
      locale: const Locale('pt', 'BR'),
      home: home,
    ),
  );
  await tester.pumpAndSettle();
}

extension AppTester on WidgetTester {
  Future<void> tapKey(String key) async {
    await ensureVisible(find.byKey(Key(key)));
    await pump();
    await tap(find.byKey(Key(key)));
    await pumpAndSettle();
  }

  Future<void> typeIn(String key, String text) async {
    await enterText(find.byKey(Key(key)), text);
    await pump();
  }
}

/// Texto dentro do widget de chave [key].
Finder textIn(String key, String text) => find.descendant(
  of: find.byKey(Key(key)),
  matching: find.textContaining(text),
);
