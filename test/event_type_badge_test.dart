import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:vet_plus/components/event_type_badge.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';

Widget _host(Widget child) => MaterialApp(
  theme: VetPlusTheme.light,
  home: Scaffold(body: child),
);

/// Cor do círculo (primeiro `Container` com `BoxDecoration.shape == circle`).
Color? _circleColor(WidgetTester tester) {
  final containers = tester.widgetList<Container>(find.byType(Container));
  for (final c in containers) {
    final d = c.decoration;
    if (d is BoxDecoration && d.shape == BoxShape.circle) return d.color;
  }
  return null;
}

void main() {
  testWidgets('Nutricional: ícone eco e fundo #E0F2E8', (tester) async {
    await tester.pumpWidget(_host(const EventTypeBadge(typeId: 'Nutricional')));

    expect(find.byIcon(Icons.eco), findsOneWidget);
    expect(_circleColor(tester), const Color(0xFFE0F2E8));
  });

  testWidgets('Reprodutivo: ícone favorite_border', (tester) async {
    await tester.pumpWidget(_host(const EventTypeBadge(typeId: 'Reprodutivo')));

    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    expect(_circleColor(tester), const Color(0xFFEDE3F7));
  });

  testWidgets('Saúde: ícone add e fundo #FBE4E1', (tester) async {
    await tester.pumpWidget(_host(const EventTypeBadge(typeId: 'Saúde')));

    expect(find.byIcon(Icons.add), findsOneWidget);
    expect(_circleColor(tester), const Color(0xFFFBE4E1));
  });

  testWidgets('showLabel: true exibe o rótulo', (tester) async {
    await tester.pumpWidget(
      _host(const EventTypeBadge(typeId: 'Performance', showLabel: true)),
    );

    expect(find.text('Performance'), findsOneWidget);
    expect(find.byIcon(Icons.bar_chart), findsOneWidget);
  });

  testWidgets('showLabel: false (default) oculta o rótulo', (tester) async {
    await tester.pumpWidget(_host(const EventTypeBadge(typeId: 'Performance')));

    expect(find.text('Performance'), findsNothing);
  });

  testWidgets('tipo desconhecido: fallback Icons.list', (tester) async {
    await tester.pumpWidget(_host(const EventTypeBadge(typeId: 'Inexistente')));

    expect(find.byIcon(Icons.list), findsOneWidget);
    expect(_circleColor(tester), const Color(0xFFE6E6E4));
  });

  testWidgets('Key padrão event-type-badge', (tester) async {
    await tester.pumpWidget(_host(const EventTypeBadge(typeId: 'Geral')));

    expect(find.byKey(const Key('event-type-badge')), findsOneWidget);
  });
}
