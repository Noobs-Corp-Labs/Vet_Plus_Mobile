import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/vet_primary_button.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';

void main() {
  testWidgets('expõe Key estável, rótulo e cores do tema', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: VetPlusTheme.light,
        home: Scaffold(
          body: Center(
            child: VetPrimaryButton(label: 'TESTE', onPressed: () {}),
          ),
        ),
      ),
    );

    // (a) Key estável.
    final buttonFinder = find.byKey(const Key('vet-primary-button'));
    expect(buttonFinder, findsOneWidget);

    // (b) Rótulo visível.
    expect(find.text('TESTE'), findsOneWidget);

    // (c) Fundo pintado == colorScheme.primary (#4FBF8B).
    final material = tester.widget<Material>(
      find.descendant(of: buttonFinder, matching: find.byType(Material)),
    );
    expect(material.color, const Color(0xFF4FBF8B));

    // (d) Cor do texto == onHighlight (#0F3022).
    final text = tester.widget<Text>(find.text('TESTE'));
    final effectiveStyle = DefaultTextStyle.of(
      tester.element(find.text('TESTE')),
    ).style;
    final resolvedColor = text.style?.color ?? effectiveStyle.color;
    expect(resolvedColor, const Color(0xFF0F3022));

    // (e) Alvo de toque >= 48 px lógicos.
    expect(tester.getRect(buttonFinder).height, greaterThanOrEqualTo(48));

    // (f) Sem onPressed -> desabilitado.
    await tester.pumpWidget(
      MaterialApp(
        theme: VetPlusTheme.light,
        home: const Scaffold(
          body: Center(
            child: VetPrimaryButton(label: 'TESTE', onPressed: null),
          ),
        ),
      ),
    );

    expect(
      tester
          .widget<VetPrimaryButton>(find.byKey(const Key('vet-primary-button')))
          .onPressed,
      isNull,
    );
    await tester.tap(find.byKey(const Key('vet-primary-button')));
    await tester.pump();
  });

  testWidgets('renderiza ícone quando informado', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: VetPlusTheme.light,
        home: Scaffold(
          body: Center(
            child: VetPrimaryButton(
              label: 'CADASTRAR',
              onPressed: () {},
              icon: Icons.add,
            ),
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.add), findsOneWidget);
    expect(find.text('CADASTRAR'), findsOneWidget);
  });
}
