import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/status_chip.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';

/// Localiza o `Container` de fundo do chip (o que tem `BoxDecoration` com
/// `color` preenchida e `shape` de stadium). O chip é composto por dois
/// `Container`s: o externo (fundo) e o ponto de 8 px (dot).
Finder _chipBackground() => find.byWidgetPredicate(
      (Widget w) =>
          w is Container &&
          w.decoration is BoxDecoration &&
          (w.decoration! as BoxDecoration).shape == BoxShape.rectangle &&
          (w.decoration! as BoxDecoration).color != null &&
          w.constraints == null,
    );

/// Localiza o `Container` do ponto: 8×8, circular.
Finder _dot() => find.byWidgetPredicate(
      (Widget w) =>
          w is Container &&
          w.decoration is BoxDecoration &&
          (w.decoration! as BoxDecoration).shape == BoxShape.circle,
    );

Color _backgroundOf(WidgetTester tester, Finder finder) =>
    (tester.widget<Container>(finder).decoration! as BoxDecoration).color!;

Color _dotOf(WidgetTester tester, Finder finder) =>
    (tester.widget<Container>(finder).decoration! as BoxDecoration).color!;

Widget _host(Widget child) => MaterialApp(
      theme: VetPlusTheme.light,
      home: Scaffold(
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[child]),
        ),
      ),
    );

void main() {
  testWidgets('status conhecido: rótulo acentuado, fundo e dot do tema',
      (WidgetTester tester) async {
    await tester.pumpWidget(_host(const StatusChip(statusId: 'Disponivel')));

    // (a) rótulo de exibição acentuado.
    expect(find.text('Disponível'), findsOneWidget);

    // (b) fundo #E0F2E8 e dot #124B2E (`VetPlusTokens.statusVisuals`).
    expect(_backgroundOf(tester, _chipBackground()), const Color(0xFFE0F2E8));
    expect(_dotOf(tester, _dot()), const Color(0xFF124B2E));

    // (c) texto na cor do visual (#1B2A22), 14 px, peso 600.
    final text = tester.widget<Text>(find.text('Disponível'));
    expect(text.style?.color, const Color(0xFF1B2A22));
    expect(text.style?.fontSize, 14);
    expect(text.style?.fontWeight, FontWeight.w600);
  });

  testWidgets('status com espaço no id exibe rótulo amigável',
      (WidgetTester tester) async {
    await tester.pumpWidget(_host(const StatusChip(statusId: 'Fim da Vida')));

    expect(find.text('Fim da vida'), findsOneWidget);
    expect(find.text('Fim da Vida'), findsNothing);
    expect(_backgroundOf(tester, _chipBackground()), const Color(0xFFE6E6E4));
    expect(_dotOf(tester, _dot()), const Color(0xFF7A7A76));
  });

  testWidgets('id desconhecido cai no visual neutro e exibe o id bruto',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      _host(const StatusChip(statusId: 'StatusInexistente')),
    );

    // Nunca lança: exibe o id gravado como texto.
    expect(find.text('StatusInexistente'), findsOneWidget);

    // Fallback neutro = visual de 'Fim da Vida' lido dos tokens.
    expect(_backgroundOf(tester, _chipBackground()), const Color(0xFFE6E6E4));
    expect(_dotOf(tester, _dot()), const Color(0xFF7A7A76));
  });

  testWidgets('expõe Key estável status-chip', (WidgetTester tester) async {
    await tester.pumpWidget(_host(const StatusChip(statusId: 'Disponivel')));

    expect(find.byKey(const Key('status-chip')), findsOneWidget);
  });

  testWidgets('label explícito sobrepõe o rótulo derivado do id',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      _host(const StatusChip(statusId: 'Disponivel', label: 'Ativo')),
    );

    expect(find.text('Ativo'), findsOneWidget);
    expect(find.text('Disponível'), findsNothing);
    // O visual continua vindo do statusId, não do label.
    expect(_backgroundOf(tester, _chipBackground()), const Color(0xFFE0F2E8));
  });
}
