import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/pages/login_page.dart';

class _CharacterizationAssetBundle extends CachingAssetBundle {
  static final Uint8List _pixelPng = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAAC0lEQVR4nGNgAAIAAAUAAXpeqz8AAAAASUVORK5CYII=',
  );

  @override
  Future<ByteData> load(String key) {
    if (key == 'assets/vetplustexticon.png') {
      return Future.value(ByteData.sublistView(_pixelPng));
    }

    return rootBundle.load(key);
  }
}

void _expectOnlyCurrentCheckboxTileDiagnostic(WidgetTester tester) {
  final error = tester.takeException();
  if (error != null) {
    expect(error, isA<FlutterError>());
    expect(
      error.toString(),
      contains('ListTile background color or ink splashes may be invisible.'),
    );
  }
}

void main() {
  testWidgets('login page shows its current fields and controls', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      DefaultAssetBundle(
        bundle: _CharacterizationAssetBundle(),
        child: const MaterialApp(home: LoginPage()),
      ),
    );
    await tester.pumpAndSettle();
    _expectOnlyCurrentCheckboxTileDiagnostic(tester);

    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Senha'), findsOneWidget);
    expect(find.text('Permanecer conectado'), findsOneWidget);
    expect(find.text('ENTRAR'), findsOneWidget);
    expect(find.text('CANCELAR'), findsOneWidget);
    expect(find.text('Insira seu melhor email'), findsOneWidget);
    expect(find.text('Insira sua Senha novamente'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.byType(TextFormField), findsOneWidget);
    expect(find.byType(Checkbox), findsOneWidget);
    expect(find.byType(ElevatedButton), findsNWidgets(2));

    final checkbox = find.byType(Checkbox);
    expect(tester.widget<Checkbox>(checkbox).value, isFalse);
    await tester.tap(checkbox);
    await tester.pump();
    _expectOnlyCurrentCheckboxTileDiagnostic(tester);
    expect(tester.widget<Checkbox>(checkbox).value, isTrue);
  });
}
