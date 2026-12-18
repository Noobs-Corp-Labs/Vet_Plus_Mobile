import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/local_data_notice.dart';

void main() {
  testWidgets('full notice explains device-only storage and permanent loss', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: LocalDataNotice())),
    );

    expect(find.textContaining('somente neste dispositivo'), findsOneWidget);
    expect(find.textContaining('sincronização nem backup'), findsOneWidget);
    expect(find.textContaining('limpar os dados'), findsOneWidget);
    expect(find.textContaining('desinstalá-lo'), findsOneWidget);
    expect(find.textContaining('perdidos permanentemente'), findsOneWidget);
  });

  testWidgets('compact notice mentions device-only storage and no sync', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: LocalDataNotice(compact: true))),
    );

    expect(find.textContaining('somente neste dispositivo'), findsOneWidget);
    expect(find.textContaining('sem sincronização'), findsOneWidget);
    expect(find.textContaining('backup'), findsNothing);
  });
}
