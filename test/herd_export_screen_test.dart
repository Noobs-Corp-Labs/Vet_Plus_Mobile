import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/vet_primary_button.dart';
import 'package:vet_plus/models/herd.dart';
import 'package:vet_plus/screens/herd_export_screen.dart';

import 'support/app_pump.dart';
import 'support/herd_fakes.dart';
import 'support/herd_samples.dart';

void main() {
  late HerdTestHarness harness;

  setUp(() {
    final device = FakeDevice('ra', ana)
      ..create('estrela', DateTime(2026, 1, 1), earTag: 'BR-1')
      ..create('lua', DateTime(2026, 1, 1))
      ..edit('lua', AnimalField.status, 'Gravida', DateTime.now())
      ..addEvent('e1', 'lua', DateTime.now());
    harness = HerdTestHarness()..repository.snapshot = device.snapshot;
  });

  Future<void> pump(WidgetTester tester) =>
      pumpApp(
        tester,
        HerdExportScreen(services: harness.services, farm: boaVista),
      );

  Future<void> fillPassword(WidgetTester tester, [String? confirmation]) async {
    await tester.typeIn('export-password', 'senha-longa');
    await tester.typeIn('export-password-confirm', confirmation ?? 'senha-longa');
  }

  testWidgets('avisa sobre a senha e exporta o rebanho completo', (
    tester,
  ) async {
    await pump(tester);
    expect(
      find.text(
        'Guarde esta senha. Sem ela, ninguém consegue abrir o arquivo, nem '
        'você.',
      ),
      findsOneWidget,
    );
    await fillPassword(tester);
    await tester.tapKey('export-save');
    expect(harness.files.savedNames, hasLength(1));
    expect(harness.codec.encoded!.animals, hasLength(2));
    expect(harness.repository.exportedAt, isNotNull);
  });

  testWidgets('senhas curtas ou diferentes não geram arquivo', (tester) async {
    await pump(tester);
    await tester.typeIn('export-password', 'curta');
    await tester.tapKey('export-save');
    expect(
      find.text('A senha deve ter pelo menos 8 caracteres.'),
      findsOneWidget,
    );
    await fillPassword(tester, 'outra-senha');
    await tester.tapKey('export-share');
    expect(find.text('As senhas não coincidem.'), findsOneWidget);
    expect(harness.codec.encoded, isNull);
  });

  testWidgets('parcial: quantidades, aviso e animais escolhidos', (
    tester,
  ) async {
    await pump(tester);
    expect(find.byKey(const Key('export-period-week')), findsNothing);
    await tester.tapKey('export-scope-partial');
    expect(
      find.text('Escolha um período ou alguns animais.'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<VetPrimaryButton>(find.byKey(const Key('export-save')))
          .onPressed,
      isNull,
    );

    await tester.tapKey('export-period-week');
    expect(
      find.text('O arquivo leva 1 animal e 1 evento.'),
      findsOneWidget,
    );
    expect(find.textContaining('não substitui a cópia completa'), findsOneWidget);

    await tester.tapKey('export-period-all');
    await tester.tapKey('export-animals');
    await tester.typeIn('export-animals-search', 'br-1');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('export-animal-lua')), findsNothing);
    await tester.tapKey('export-animal-estrela');
    await tester.tapKey('export-animals-done');
    expect(find.text('1 animal escolhido'), findsOneWidget);
    expect(
      find.text('O arquivo leva 1 animal e 0 eventos.'),
      findsOneWidget,
    );

    await fillPassword(tester);
    await tester.tapKey('export-share');
    expect(harness.files.sharedNames.single, startsWith('vet-plus-parcial-'));
    expect(harness.codec.encoded!.scope!.animalIds, {'estrela'});
    expect(harness.repository.exportedAt, isNull);
  });

  testWidgets('cancelar o destino continua na tela, sem erro', (tester) async {
    harness.files.delivers = false;
    await pump(tester);
    await fillPassword(tester);
    await tester.tapKey('export-save');
    expect(find.byType(HerdExportScreen), findsOneWidget);
    expect(find.byKey(const Key('export-error')), findsNothing);
  });
}
