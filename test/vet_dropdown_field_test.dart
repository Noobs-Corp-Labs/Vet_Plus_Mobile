import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/vet_dropdown_field.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';

const _hint = Color(0xFF6B6B6B);
const _fieldBorder = Color(0xFF91A79A);
const _focusBorder = Color(0xFF1F6B49);

const List<DropdownMenuItem<String>> _items = <DropdownMenuItem<String>>[
  DropdownMenuItem<String>(value: 'bovino', child: Text('Bovino')),
  DropdownMenuItem<String>(value: 'suino', child: Text('Suíno')),
];

Widget _host(Widget child, {GlobalKey<FormState>? formKey}) => MaterialApp(
  theme: VetPlusTheme.light,
  home: Scaffold(
    body: Center(
      child: formKey == null ? child : Form(key: formKey, child: child),
    ),
  ),
);

DropdownButtonFormField<String> _dropdown(WidgetTester tester) =>
    tester.widget<DropdownButtonFormField<String>>(
      find.byType(DropdownButtonFormField<String>),
    );

void main() {
  testWidgets('(a) rótulo visível', (tester) async {
    await tester.pumpWidget(
      _host(
        VetDropdownField<String>(
          label: 'ESPÉCIE',
          items: _items,
          onChanged: (_) {},
        ),
      ),
    );

    expect(find.text('ESPÉCIE'), findsOneWidget);
    expect(_dropdown(tester).decoration.labelText, 'ESPÉCIE');
  });

  testWidgets('(b) sufixo keyboard_arrow_down presente', (tester) async {
    await tester.pumpWidget(
      _host(
        VetDropdownField<String>(
          label: 'ESPÉCIE',
          items: _items,
          onChanged: (_) {},
        ),
      ),
    );

    expect(find.byIcon(Icons.keyboard_arrow_down), findsOneWidget);
  });

  testWidgets('(c) selecionar item chama onChanged com o valor', (
    tester,
  ) async {
    String? selected;
    await tester.pumpWidget(
      _host(
        VetDropdownField<String>(
          label: 'ESPÉCIE',
          items: _items,
          onChanged: (value) => selected = value,
        ),
      ),
    );

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();

    // O item do menu (última ocorrência de 'Bovino' após abrir).
    await tester.tap(find.text('Bovino').last);
    await tester.pumpAndSettle();

    expect(selected, 'bovino');
  });

  testWidgets('(d) validator dispara mensagem após submit', (tester) async {
    final formKey = GlobalKey<FormState>();
    await tester.pumpWidget(
      _host(
        VetDropdownField<String>(
          label: 'ESPÉCIE',
          items: _items,
          onChanged: (_) {},
          validator: (value) =>
              value == null ? 'Selecione a espécie' : null,
        ),
        formKey: formKey,
      ),
    );

    expect(find.text('Selecione a espécie'), findsNothing);

    formKey.currentState!.validate();
    await tester.pump();

    expect(find.text('Selecione a espécie'), findsOneWidget);
  });

  testWidgets('(e) valor selecionado visível', (tester) async {
    await tester.pumpWidget(
      _host(
        VetDropdownField<String>(
          label: 'ESPÉCIE',
          items: _items,
          value: 'suino',
          onChanged: (_) {},
        ),
      ),
    );

    expect(find.text('Suíno'), findsOneWidget);
  });

  testWidgets('(f) decoração com bordas e hint dos tokens', (tester) async {
    await tester.pumpWidget(
      _host(
        VetDropdownField<String>(
          label: 'ESPÉCIE',
          hintText: 'ex.: Bovino',
          items: _items,
          onChanged: (_) {},
        ),
      ),
    );

    final decoration = _dropdown(tester).decoration;
    final enabled = decoration.enabledBorder! as OutlineInputBorder;
    final focused = decoration.focusedBorder! as OutlineInputBorder;

    expect(decoration.hintStyle?.color, _hint);
    expect(enabled.borderSide.color, _fieldBorder);
    expect(focused.borderSide.color, _focusBorder);
    expect(enabled.borderRadius, BorderRadius.circular(12));
    expect(focused.borderRadius, BorderRadius.circular(12));
    expect(tester.getSize(find.byType(DropdownButtonFormField<String>)).height,
        greaterThanOrEqualTo(48));
  });
}
