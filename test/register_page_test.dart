import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/pages/register_page.dart';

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

void _setTallViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _pumpRegisterPage(WidgetTester tester) async {
  await tester.pumpWidget(
    DefaultAssetBundle(
      bundle: _CharacterizationAssetBundle(),
      child: const MaterialApp(home: RegisterPage()),
    ),
  );
  await tester.pumpAndSettle();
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
  testWidgets('register page shows its current fields and controls', (
    WidgetTester tester,
  ) async {
    _setTallViewport(tester);
    await _pumpRegisterPage(tester);
    _expectOnlyCurrentCheckboxTileDiagnostic(tester);

    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Senha'), findsOneWidget);
    expect(find.text('Senha Novamente'), findsOneWidget);
    expect(find.text('Permanecer conectado'), findsOneWidget);
    expect(find.text('REGISTRAR'), findsOneWidget);
    expect(find.text('CANCELAR'), findsOneWidget);
    expect(find.text('Insira sua Senha'), findsOneWidget);
    expect(find.text('Insira sua Senha novamente'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(3));
    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(find.byType(Checkbox), findsOneWidget);
    expect(find.byType(ElevatedButton), findsNWidgets(2));
  });

  testWidgets('register page shows current password validation only', (
    WidgetTester tester,
  ) async {
    _setTallViewport(tester);
    await _pumpRegisterPage(tester);
    _expectOnlyCurrentCheckboxTileDiagnostic(tester);

    final passwordFields = find.byType(TextFormField);
    await tester.enterText(passwordFields.first, 'x');
    await tester.pump();

    expect(
      find.text(
        'Senha precisa ter pelo menos:\n8 caracteres, um número, um símbolo',
      ),
      findsOneWidget,
    );

    await tester.enterText(passwordFields.first, 'GoodPass1!');
    await tester.enterText(passwordFields.last, 'Different1!');
    await tester.pump();

    expect(find.text('As senhas não coincidem'), findsNothing);
    expect(find.text('Por favor, confirme sua senha'), findsNothing);
  });
}
