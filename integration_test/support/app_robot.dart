import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:vet_plus/main.dart' as app;

/// Abre o app pelo `main()` real, sem nenhum dado gravado.
///
/// Apaga os dados locais, por isso recusa qualquer pacote que não seja o de
/// desenvolvimento: o de produção guarda o rebanho real.
Future<void> startCleanApp(WidgetTester tester) async {
  final package = (await PackageInfo.fromPlatform()).packageName;
  if (!package.endsWith('.dev')) {
    fail('Os testes apagam os dados do app e não rodam em "$package".');
  }
  await Firebase.initializeApp();
  await FirebaseFirestore.instance.clearPersistence();
  await app.main();
  await tester.pump();
}

extension AppRobot on WidgetTester {
  /// Espera [finder] aparecer e a tela parar de se mover.
  ///
  /// As gravações locais não agendam quadros, então `pumpAndSettle` sozinho
  /// pode voltar antes de a próxima tela abrir.
  Future<void> waitFor(
    Finder finder, {
    Duration timeout = const Duration(seconds: 20),
  }) async {
    final watch = Stopwatch()..start();
    while (finder.evaluate().isEmpty) {
      if (watch.elapsed > timeout) {
        fail(
          'Não apareceu em ${timeout.inSeconds} s: $finder\n'
          'Textos na tela: $_visibleTexts',
        );
      }
      await pump(const Duration(milliseconds: 50));
    }
    await pumpAndSettle();
  }

  List<String?> get _visibleTexts => [
    for (final text in widgetList<Text>(find.byType(Text))) text.data,
  ];

  Future<void> tapOn(Finder finder) async {
    // A tela pode crescer enquanto carrega e empurrar o item para fora.
    await pumpAndSettle();
    var scrolled = false;
    if (finder.evaluate().isEmpty) {
      // Listas longas só constroem o que está perto da tela: rola até achar.
      final scrollable = find.byType(Scrollable).hitTestable();
      if (scrollable.evaluate().isNotEmpty) {
        try {
          await scrollUntilVisible(
            finder,
            300,
            scrollable: scrollable.first,
            maxScrolls: 30,
          );
          scrolled = true;
        } on StateError {
          // Segue para o `waitFor`, que explica o que apareceu na tela.
        }
      }
    }
    if (scrolled) {
      // Assentar aqui deixaria a rolagem seguir e tirar o item da tela.
      await pump();
    } else {
      await waitFor(finder);
      await ensureVisible(finder);
      await pumpAndSettle();
    }
    await tap(finder);
    await pump();
  }

  Future<void> tapKey(String key) => tapOn(find.byKey(Key(key)));

  Future<void> typeIn(String key, String text) async {
    final field = find.byKey(Key(key));
    // Sem o toque, `enterText` não devolve o foco a um campo que foi
    // desabilitado (senha, depois de um erro) e o texto se perde.
    await tapOn(field);
    await enterText(field, text);
    await pump();
  }
}
