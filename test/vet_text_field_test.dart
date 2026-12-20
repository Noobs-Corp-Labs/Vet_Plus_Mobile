import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/vet_text_field.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';

const _hint = Color(0xFF6B6B6B);
const _fieldBorder = Color(0xFF7A9184);
const _focusBorder = Color(0xFF1F6B49);
const _error = Color(0xFF8A1F18);

Widget _host(Widget child, {GlobalKey<FormState>? formKey}) => MaterialApp(
  theme: VetPlusTheme.light,
  home: Scaffold(
    body: Center(
      child: formKey == null
          ? child
          : Form(key: formKey, child: child),
    ),
  ),
);

InputDecoration _decoration(WidgetTester tester) => tester
    .widget<TextField>(find.byType(TextField))
    .decoration!;

void main() {
  testWidgets('(a)(c) rótulo acima e helperText visíveis', (tester) async {
    await tester.pumpWidget(
      _host(
        const VetTextField(label: 'NOME', helperText: 'ajuda adicional'),
      ),
    );

    expect(find.text('NOME'), findsOneWidget);
    expect(find.text('ajuda adicional'), findsOneWidget);
    // Label vem do InputDecoration (acima do campo), não do hint.
    expect(_decoration(tester).labelText, 'NOME');
    expect(tester.getSize(find.byType(TextField)).height, greaterThanOrEqualTo(48));
  });

  testWidgets('(b) hintText com cor #6B6B6B', (tester) async {
    await tester.pumpWidget(
      _host(const VetTextField(label: 'NOME', hintText: 'ex.: Mimosa')),
    );

    expect(find.text('ex.: Mimosa'), findsOneWidget);
    expect(_decoration(tester).hintStyle?.color, _hint);
  });

  testWidgets('(d) errorText em colorScheme.error sem ocultar o rótulo', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const VetTextField(
          label: 'NOME',
          hintText: 'ex.: Mimosa',
          errorText: 'Informe o nome',
        ),
      ),
    );

    final decoration = _decoration(tester);
    expect(decoration.errorText, 'Informe o nome');
    expect(decoration.errorStyle?.color, _error);
    // Rótulo continua presente com erro.
    expect(decoration.labelText, 'NOME');
    expect(find.text('NOME'), findsOneWidget);
    expect(find.text('Informe o nome'), findsOneWidget);
  });

  testWidgets('(e) borda habilitada #7A9184 e focused #1F6B49', (tester) async {
    await tester.pumpWidget(_host(const VetTextField(label: 'NOME')));

    final decoration = _decoration(tester);
    final enabled = decoration.enabledBorder! as OutlineInputBorder;
    final focused = decoration.focusedBorder! as OutlineInputBorder;

    expect(enabled.borderSide.color, _fieldBorder);
    expect(focused.borderSide.color, _focusBorder);
    expect(enabled.borderRadius, BorderRadius.circular(12));
    expect(focused.borderRadius, BorderRadius.circular(12));
  });

  testWidgets('(f) obscureText oculta o texto', (tester) async {
    await tester.pumpWidget(
      _host(
        const VetTextField(
          label: 'SENHA',
          obscureText: true,
          controller: null,
        ),
      ),
    );

    expect(tester.widget<TextField>(find.byType(TextField)).obscureText, isTrue);
  });

  testWidgets('(g) validator dispara mensagem após submit', (tester) async {
    final formKey = GlobalKey<FormState>();
    await tester.pumpWidget(
      _host(
        VetTextField(
          label: 'NOME',
          validator: (value) =>
              (value == null || value.isEmpty) ? 'Campo obrigatório' : null,
        ),
        formKey: formKey,
      ),
    );

    expect(find.text('Campo obrigatório'), findsNothing);

    formKey.currentState!.validate();
    await tester.pump();

    expect(find.text('Campo obrigatório'), findsOneWidget);
  });
}
