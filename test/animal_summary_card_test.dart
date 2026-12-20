import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/animal_summary_card.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/models/breed.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';

Breed _breed({String name = 'Holandesa'}) => Breed(
  id: 'breed-1',
  name: name,
  type: 'Leite',
  predominantColors: const <String>['Preto', 'Branco'],
  temperament: 'Dócil',
  morphology: const <String, Object?>{},
  production: const <String, Object?>{},
  reproduction: const <String, Object?>{},
  adaptation: const <String, Object?>{},
  health: const <String, Object?>{},
  efficiency: const <String, Object?>{},
);

Animal _animal({
  String name = 'Estrela',
  String? earTag = '001',
  String status = 'Disponivel',
}) => Animal(
  id: 'animal-1',
  earTag: earTag,
  breed: _breed(),
  name: name,
  description: '',
  birthDate: DateTime(2021, 3, 14),
  status: status,
);

Future<void> _pump(WidgetTester tester, Animal animal) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: VetPlusTheme.light,
      home: Scaffold(body: AnimalSummaryCard(animal: animal)),
    ),
  );
  await tester.pumpAndSettle();
}

Color? _backgroundColorOf(WidgetTester tester, Finder finder) {
  final container = tester.widget<Container>(finder);
  final decoration = container.decoration;
  return decoration is BoxDecoration ? decoration.color : null;
}

void main() {
  testWidgets('expõe a Key estável do contrato', (tester) async {
    await _pump(tester, _animal());

    expect(find.byKey(const Key('animal-summary-card')), findsOneWidget);
  });

  testWidgets('exibe o nome do animal', (tester) async {
    await _pump(tester, _animal());

    expect(find.text('Estrela'), findsOneWidget);
  });

  testWidgets('exibe o StatusChip com o rótulo acentuado', (tester) async {
    await _pump(tester, _animal());

    expect(find.byKey(const Key('status-chip')), findsOneWidget);
    expect(find.text('Disponível'), findsOneWidget);
  });

  testWidgets('exibe raça e número do brinco no selo', (tester) async {
    await _pump(tester, _animal());

    expect(find.text('Holandesa'), findsOneWidget);
    expect(find.text('Nº 001'), findsOneWidget);
    expect(find.text('14/03/2021'), findsOneWidget);
  });

  testWidgets('mostra travessão quando o brinco é nulo', (tester) async {
    await _pump(tester, _animal(earTag: null));

    expect(find.text('Nº —'), findsOneWidget);
  });

  testWidgets('pinta o painel do selo com sealBackground', (tester) async {
    await _pump(tester, _animal());

    final sealText = find.text('Holandesa');
    final panel = find.ancestor(
      of: sealText,
      matching: find.byType(Container),
    );
    final panelColors = tester
        .widgetList<Container>(panel)
        .map((container) {
          final decoration = container.decoration;
          return decoration is BoxDecoration ? decoration.color : null;
        })
        .toList();

    expect(panelColors, contains(const Color(0xFFE5CDA6)));
  });

  testWidgets('avatar mostra a inicial com avatarBackground', (tester) async {
    await _pump(tester, _animal());

    expect(find.text('E'), findsOneWidget);

    final avatar = find.ancestor(of: find.text('E'), matching: find.byType(Container));
    final avatarContainer = tester.widget<Container>(avatar.first);

    expect(_backgroundColorOf(tester, avatar.first), const Color(0xFFE3F3EA));
    expect(avatarContainer.constraints?.maxWidth ?? 56, 56);
  });

  testWidgets('usa tema do app quando o host não fornece tokens', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: VetPlusTheme.light,
        home: Scaffold(body: AnimalSummaryCard(animal: _animal())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Estrela'), findsOneWidget);
    expect(find.byKey(const Key('status-chip')), findsOneWidget);
  });
}
