import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/event_type_chip.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';
import 'package:vet_plus/utils/event_types.dart';

void main() {
  Future<void> pump(WidgetTester tester, ThemeData theme, String selected) =>
      tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: Wrap(
              children: [
                for (final type in eventTypes)
                  EventTypeChip(
                    key: Key(type.slug),
                    type: type.value,
                    selected: type.value == selected,
                    onSelected: () {},
                  ),
              ],
            ),
          ),
        ),
      );

  testWidgets('cada tipo tem o ícone e a cor da lista de eventos', (
    tester,
  ) async {
    for (final theme in [VetPlusTheme.light, VetPlusTheme.dark]) {
      await pump(tester, theme, 'Saúde');
      await tester.pumpAndSettle();
      final tokens = theme.extension<VetPlusTokens>()!;
      for (final type in eventTypes) {
        final icon = tester.widget<Icon>(
          find.descendant(
            of: find.byKey(Key(type.slug)),
            matching: find.byType(Icon),
          ),
        );
        final visual = tokens.eventTypeVisuals[type.value]!;
        expect(icon.icon, visual.icon);
        expect(icon.color, visual.foreground);
        expect(find.text(type.value), findsOneWidget);
      }
    }
  });

  testWidgets('escolher não muda o tamanho do botão', (tester) async {
    final chip = find.byKey(const Key('saude'));
    await pump(tester, VetPlusTheme.light, 'Geral');
    final before = tester.getSize(chip);
    await pump(tester, VetPlusTheme.light, 'Saúde');
    await tester.pumpAndSettle();
    expect(tester.getSize(chip), before);
  });

  testWidgets('a escolha mantém o ícone e engrossa a borda', (tester) async {
    await pump(tester, VetPlusTheme.light, 'Saúde');
    ChoiceChip chip(String slug) => tester.widget(
      find.descendant(
        of: find.byKey(Key(slug)),
        matching: find.byType(ChoiceChip),
      ),
    );
    expect(chip('saude').side!.width, greaterThan(chip('geral').side!.width));
    expect(
      tester.getSemantics(find.byKey(const Key('saude'))),
      isSemantics(isSelected: true, label: 'Saúde'),
    );
    expect(
      tester.getSize(find.byKey(const Key('saude'))).height,
      greaterThanOrEqualTo(48),
    );
  });
}
