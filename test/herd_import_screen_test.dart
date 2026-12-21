import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/discard_guard.dart';
import 'package:vet_plus/models/herd.dart';
import 'package:vet_plus/screens/animal_list_screen.dart';
import 'package:vet_plus/screens/herd_import_screen.dart';

import 'support/app_pump.dart';
import 'support/breed_fakes.dart';
import 'support/herd_fakes.dart';
import 'support/herd_samples.dart';

void main() {
  late HerdTestHarness harness;
  late FakeDevice a;
  late FakeDevice b;

  DateTime day(int value) => DateTime(2026, 12, value, 8);

  setUp(() {
    harness = HerdTestHarness();
    a = FakeDevice('ra', ana)..create('estrela', day(1));
    b = FakeDevice('rb', bia)
      ..animals = Map.of(a.animals)
      ..known = a.known;
  });

  Widget screen([String? receivedPath]) => HerdImportScreen(
    dependencies: harness.dependencies,
    services: harness.services,
    receivedPath: receivedPath,
  );

  Future<void> openFile(WidgetTester tester) async {
    await pumpApp(tester, screen());
    await tester.tapKey('import-pick');
    await tester.typeIn('import-password', FakeHerdCodec.password);
    await tester.tapKey('import-open');
  }

  testWidgets('recupera em um aparelho sem fazenda', (tester) async {
    await harness.dependencies.auth.loadInitial();
    harness.codec.herd = a.snapshot;
    harness.repository.onChange = () =>
        harness.auth.fakeFarms.farms.add(boaVista);
    await openFile(tester);
    expect(find.text('Fazenda Boa Vista'), findsOneWidget);
    expect(textIn('import-farm-target', 'será acrescentada'), findsOneWidget);
    expect(textIn('import-count-new', '1'), findsOneWidget);
    expect(harness.repository.imported, isNull);

    await tester.tapKey('import-confirm');
    expect(harness.repository.imported, isNotNull);
    expect(harness.auth.fakeSession.active, isTrue);
    expect(find.byType(AnimalListScreen), findsOneWidget);
    expect(find.text('Fazenda Boa Vista'), findsOneWidget);
  });

  testWidgets('senha errada mostra a mensagem e deixa tentar de novo', (
    tester,
  ) async {
    harness.codec.herd = a.snapshot;
    await pumpApp(tester, screen('recebido.vtp'));
    await tester.typeIn('import-password', 'errada');
    await tester.tapKey('import-open');
    expect(find.text('Senha incorreta ou arquivo alterado.'), findsOneWidget);
    await tester.typeIn('import-password', FakeHerdCodec.password);
    await tester.tapKey('import-open');
    expect(find.byKey(const Key('import-summary')), findsOneWidget);
  });

  testWidgets('outro arquivo limpa a senha; desistir da escolha mantém', (
    tester,
  ) async {
    await pumpApp(tester, screen('recebido.vtp'));
    await tester.typeIn('import-password', 'do-arquivo-1');
    harness.files.pickedPath = null;
    await tester.tapKey('import-pick');
    expect(find.text('do-arquivo-1'), findsOneWidget);
    harness.files.pickedPath = 'outro.vtp';
    await tester.tapKey('import-pick');
    expect(find.text('do-arquivo-1'), findsNothing);
  });

  testWidgets('conflito: mostra os dois lados e grava a troca', (tester) async {
    a.edit('estrela', AnimalField.status, 'Gravida', day(5));
    b
      ..edit('estrela', AnimalField.status, 'Lactante', day(4))
      ..edit('estrela', AnimalField.name, 'Estrelinha', day(4));
    harness.repository.snapshot = a.snapshot;
    harness.codec.herd = b.snapshot;
    await openFile(tester);
    expect(textIn('import-farm-target', 'será atualizada'), findsOneWidget);
    expect(textIn('import-count-conflicts', '1'), findsOneWidget);
    expect(find.text('1 conflito · 1 campo atualizado'), findsOneWidget);

    await tester.tapKey('import-animal-estrela');
    expect(textIn('conflict-status-local', 'Grávida'), findsOneWidget);
    expect(
      textIn(
        'conflict-status-local',
        'Seu valor · Ana · 05/12/2026 às 08:00 · Mais recente',
      ),
      findsOneWidget,
    );
    expect(
      textIn(
        'conflict-status-file',
        'Valor do arquivo · Bia · 04/12/2026 às 08:00',
      ),
      findsOneWidget,
    );
    expect(find.text('estrela → Estrelinha'), findsOneWidget);

    await tester.tapKey('conflict-status-file');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tapKey('import-confirm');
    expect(harness.repository.choices, {('estrela', AnimalField.status): true});
  });

  testWidgets('sem novidades', (tester) async {
    harness.repository.snapshot = a.snapshot;
    harness.codec.herd = b.snapshot;
    await openFile(tester);
    expect(find.text('Este arquivo não tem novidades.'), findsOneWidget);
    expect(find.byKey(const Key('import-confirm')), findsNothing);
    expect(find.byKey(const Key('import-finish')), findsOneWidget);
  });

  testWidgets('avisos: parcial, data e brinco', (tester) async {
    b
      ..create('lua', day(2), earTag: 'BR-1')
      ..create('sol', day(30), earTag: 'br-1');
    harness.codec.herd = HerdSnapshot(
      farm: farm,
      known: b.known,
      animals: b.animals.values.toList(),
      events: const [],
      scope: ExportScope(from: day(1), to: day(7)),
      exportedAt: day(7),
    );
    await openFile(tester);
    expect(
      textIn('import-partial', 'de 01/12/2026 a 07/12/2026'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('import-warning-future')), findsOneWidget);
    expect(find.byKey(const Key('import-warning-ear-tag')), findsOneWidget);
  });

  testWidgets('pergunta antes de descartar um formulário por baixo', (
    tester,
  ) async {
    harness.codec.herd = a.snapshot;
    await pumpApp(
      tester,
      DiscardGuard(
        isDirty: () => true,
        child: Builder(
          builder: (context) => TextButton(
            key: const Key('abrir'),
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => screen('r.vtp'))),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tapKey('abrir');
    await tester.typeIn('import-password', FakeHerdCodec.password);
    await tester.tapKey('import-open');
    await tester.tapKey('import-confirm');
    await tester.tapKey('discard-cancel');
    expect(harness.repository.imported, isNull);

    await tester.tapKey('import-cancel');
    expect(find.byKey(const Key('abrir')), findsOneWidget);
    expect(harness.files.discarded, ['r.vtp']);
  });

  group('raças no resumo', () {
    Future<void> openWith(WidgetTester tester, List<String> names) async {
      a.breeds = [
        for (final name in names)
          testBreed(name.toLowerCase(), name: name, version: 2),
      ];
      harness.codec.herd = a.snapshot;
      await openFile(tester);
    }

    testWidgets('lista as raças acrescentadas e as atualizadas', (
      tester,
    ) async {
      await openWith(tester, ['Sindi', 'Holandesa', 'Girolando']);
      expect(
        textIn('import-breeds-added', 'Raças acrescentadas: Girolando, Sindi'),
        findsOneWidget,
      );
      expect(
        textIn('import-breeds-updated', 'Raças atualizadas: Holandesa'),
        findsOneWidget,
      );
    });

    testWidgets('mais de cinco nomes resumem o resto', (tester) async {
      await openWith(tester, ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H']);
      expect(
        textIn('import-breeds-added', 'A, B, C, D, E e mais 3'),
        findsOneWidget,
      );
    });

    testWidgets('sem raças a acrescentar a seção não aparece', (tester) async {
      harness.codec.herd = a.snapshot;
      await openFile(tester);
      expect(find.byKey(const Key('import-breeds-added')), findsNothing);
      expect(find.byKey(const Key('import-breeds-updated')), findsNothing);
    });
  });
}
