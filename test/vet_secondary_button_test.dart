import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/vet_secondary_button.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: VetPlusTheme.light,
  home: Scaffold(body: Center(child: child)),
);

ButtonStyle _styleOf(WidgetTester tester, Finder finder) =>
    tester.widget<OutlinedButton>(finder).style!;

void main() {
  group('VetSecondaryButton', () {
    testWidgets('expõe a Key estável vet-secondary-button', (tester) async {
      await tester.pumpWidget(
        _wrap(VetSecondaryButton(label: 'CANCELAR', onPressed: () {})),
      );

      expect(find.byKey(const Key('vet-secondary-button')), findsOneWidget);
    });

    testWidgets('mostra o rótulo recebido', (tester) async {
      await tester.pumpWidget(
        _wrap(VetSecondaryButton(label: 'CANCELAR', onPressed: () {})),
      );

      expect(find.text('CANCELAR'), findsOneWidget);
    });

    testWidgets('borda verde secundária com 1 px no estado habilitado', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(VetSecondaryButton(label: 'CANCELAR', onPressed: () {})),
      );

      final button = find.byType(OutlinedButton);
      final style = _styleOf(tester, button);
      final side = style.side!.resolve(<WidgetState>{});

      expect(side, isNotNull);
      expect(side!.color, const Color(0xFF1F6B49));
      expect(side.width, 1);
    });

    testWidgets('texto e ícone usam a cor de ação secundária', (tester) async {
      await tester.pumpWidget(
        _wrap(
          VetSecondaryButton(
            label: 'CANCELAR',
            onPressed: () {},
            icon: Icons.close,
          ),
        ),
      );

      final style = _styleOf(tester, find.byType(OutlinedButton));
      final foreground = style.foregroundColor!.resolve(<WidgetState>{});

      expect(foreground, const Color(0xFF1F6B49));
      expect(find.byIcon(Icons.close), findsOneWidget);
    });

    testWidgets('fundo transparente', (tester) async {
      await tester.pumpWidget(
        _wrap(VetSecondaryButton(label: 'CANCELAR', onPressed: () {})),
      );

      final style = _styleOf(tester, find.byType(OutlinedButton));
      final background = style.backgroundColor!.resolve(<WidgetState>{});

      expect(background, Colors.transparent);
    });

    testWidgets('altura mínima de 48 px e raio de botão do tema', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(VetSecondaryButton(label: 'CANCELAR', onPressed: () {})),
      );

      final style = _styleOf(tester, find.byType(OutlinedButton));
      final minimumSize = style.minimumSize!.resolve(<WidgetState>{});
      final shape =
          style.shape!.resolve(<WidgetState>{})! as RoundedRectangleBorder;

      expect(minimumSize, isNotNull);
      expect(minimumSize!.height, 48);
      expect(minimumSize.width, 0);
      expect(shape.borderRadius, BorderRadius.circular(12));
      expect(
        tester.getSize(find.byType(OutlinedButton)).height,
        greaterThanOrEqualTo(48),
      );
    });

    testWidgets('onPressed null desabilita o botão', (tester) async {
      await tester.pumpWidget(
        _wrap(const VetSecondaryButton(label: 'CANCELAR', onPressed: null)),
      );

      final button = tester.widget<OutlinedButton>(find.byType(OutlinedButton));
      expect(button.onPressed, isNull);
      expect(button.enabled, isFalse);
    });
  });
}
