import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';
import 'package:vet_plus/components/local_data_notice.dart';

void main() {
  testWidgets(
    'full notice explains device-only storage and how to keep a copy',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: VetPlusTheme.light,
          home: const Scaffold(body: LocalDataNotice()),
        ),
      );

      expect(find.textContaining('somente neste dispositivo'), findsOneWidget);
      expect(find.textContaining('Não há cópia automática'), findsOneWidget);
      expect(
        find.textContaining('Exporte o rebanho no perfil'),
        findsOneWidget,
      );
      expect(find.textContaining('desinstalado'), findsOneWidget);
      expect(
        find.textContaining(
          'só usa a internet para procurar atualizações do app e da lista de raças',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'compact notice mentions device-only storage and no automatic copy',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: VetPlusTheme.light,
          home: const Scaffold(body: LocalDataNotice(compact: true)),
        ),
      );

      expect(find.textContaining('somente neste dispositivo'), findsOneWidget);
      expect(find.textContaining('sem cópia automática'), findsOneWidget);
    },
  );
}
