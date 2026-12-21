import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/vet_date_field.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';

final _firstDate = DateTime(2026, 1, 1);
final _lastDate = DateTime(2026, 12, 31);

Widget _host(Widget child, {GlobalKey<FormState>? formKey}) => MaterialApp(
  theme: VetPlusTheme.light,
  locale: const Locale('pt', 'BR'),
  supportedLocales: const [Locale('pt', 'BR')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  home: Scaffold(
    body: Center(
      child: formKey == null ? child : Form(key: formKey, child: child),
    ),
  ),
);

VetDateField _field({
  ValueChanged<DateTime?>? onDateSelected,
  String? Function(DateTime?)? validator,
  DateTime? initialDate,
  bool enabled = true,
}) => VetDateField(
  label: 'DATA DE NASCIMENTO',
  firstDate: _firstDate,
  lastDate: _lastDate,
  initialDate: initialDate,
  onDateSelected: onDateSelected,
  validator: validator,
  enabled: enabled,
);

InputDecoration _decoration(WidgetTester tester) => tester
    .widget<TextField>(
      find.descendant(
        of: find.byType(VetDateField),
        matching: find.byType(TextField),
      ),
    )
    .decoration!;

/// Texto efetivamente exibido no campo (o controle interno).
String _displayed(WidgetTester tester) => tester
    .widget<TextField>(
      find.descendant(
        of: find.byType(VetDateField),
        matching: find.byType(TextField),
      ),
    )
    .controller!
    .text;

Future<void> _openPicker(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('vet-date-field-calendar')));
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String text) async {
  await tester.tap(find.byKey(const Key('vet-date-field')));
  await tester.enterText(find.byKey(const Key('vet-date-field')), text);
  await tester.pump();
}

void main() {
  testWidgets('(a) sem valor: hint dd/mm/aaaa e campo sem data válida', (
    tester,
  ) async {
    await tester.pumpWidget(_host(_field()));

    expect(_decoration(tester).hintText, 'dd/mm/aaaa');
    expect(find.text('dd/mm/aaaa'), findsOneWidget);
    // Nada formatado: o campo vazio não exibe data.
    expect(_displayed(tester), isEmpty);
    expect(find.text('01/01/2026'), findsNothing);
  });

  testWidgets('(b) tap no ícone do calendário abre o seletor pt-BR', (
    tester,
  ) async {
    await tester.pumpWidget(_host(_field()));

    expect(find.text('Selecione a data'), findsNothing);

    await _openPicker(tester);

    expect(find.text('Selecione a data'), findsOneWidget);
    expect(find.text('OK'), findsOneWidget);
    expect(find.text('Cancelar'), findsOneWidget);
  });

  testWidgets('(c) selecionar dia e confirmar formata dd/MM/yyyy', (
    tester,
  ) async {
    DateTime? selected;
    await tester.pumpWidget(
      _host(
        _field(
          initialDate: _firstDate,
          onDateSelected: (date) => selected = date,
        ),
      ),
    );

    await _openPicker(tester);
    await tester.tap(find.text('15'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.byType(DatePickerDialog), findsNothing);
    expect(_displayed(tester), '15/01/2026');
    expect(find.text('15/01/2026'), findsOneWidget);
    expect(selected, DateTime(2026, 1, 15));
  });

  testWidgets('(d) cancelar mantém o hint', (tester) async {
    await tester.pumpWidget(_host(_field()));

    await _openPicker(tester);
    await tester.tap(find.text('15'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(find.byType(DatePickerDialog), findsNothing);
    expect(_displayed(tester), isEmpty);
    expect(find.text('dd/mm/aaaa'), findsOneWidget);
    expect(find.text('15/01/2026'), findsNothing);
  });

  testWidgets('(e) sufixo de calendário presente', (tester) async {
    await tester.pumpWidget(_host(_field()));

    expect(find.byKey(const Key('vet-date-field-calendar')), findsOneWidget);
    expect(find.byIcon(Icons.calendar_today_outlined), findsOneWidget);
  });

  testWidgets('Key padrão vet-date-field e inicial formatada', (tester) async {
    await tester.pumpWidget(_host(_field(initialDate: DateTime(2026, 3, 7))));

    expect(find.byKey(const Key('vet-date-field')), findsOneWidget);
    expect(_displayed(tester), '07/03/2026');
  });

  testWidgets('validator recebe a data selecionada', (tester) async {
    final formKey = GlobalKey<FormState>();
    await tester.pumpWidget(
      _host(
        _field(validator: (date) => date == null ? 'Informe a data' : null),
        formKey: formKey,
      ),
    );

    expect(find.text('Informe a data'), findsNothing);
    formKey.currentState!.validate();
    await tester.pump();
    expect(find.text('Informe a data'), findsOneWidget);

    await _openPicker(tester);
    await tester.tap(find.text('15'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    formKey.currentState!.validate();
    await tester.pump();
    expect(find.text('Informe a data'), findsNothing);
  });

  group('digitação', () {
    testWidgets('as barras entram sozinhas enquanto digita', (tester) async {
      await tester.pumpWidget(_host(_field()));

      await _type(tester, '1');
      expect(_displayed(tester), '1');
      await _type(tester, '15');
      expect(_displayed(tester), '15/');
      await _type(tester, '15/0');
      expect(_displayed(tester), '15/0');
      await _type(tester, '1503');
      expect(_displayed(tester), '15/03/');
      await _type(tester, '15/03/2026');
      expect(_displayed(tester), '15/03/2026');
    });

    testWidgets('digitar só números também formata e limita a 8 dígitos', (
      tester,
    ) async {
      await tester.pumpWidget(_host(_field()));

      await _type(tester, '150320261234');
      expect(_displayed(tester), '15/03/2026');
    });

    testWidgets('data completa e válida chega ao onDateSelected', (
      tester,
    ) async {
      DateTime? selected;
      await tester.pumpWidget(
        _host(_field(onDateSelected: (date) => selected = date)),
      );

      await _type(tester, '15032026');
      expect(selected, DateTime(2026, 3, 15));

      await _type(tester, '1503202');
      expect(selected, isNull);
    });

    testWidgets('data inexistente, incompleta ou fora do período dá erro', (
      tester,
    ) async {
      final formKey = GlobalKey<FormState>();
      await tester.pumpWidget(_host(_field(), formKey: formKey));

      await _type(tester, '31022026');
      formKey.currentState!.validate();
      await tester.pump();
      expect(find.text('Data inválida'), findsOneWidget);

      await _type(tester, '1502');
      formKey.currentState!.validate();
      await tester.pump();
      expect(find.text('Data incompleta'), findsOneWidget);

      await _type(tester, '15032027');
      formKey.currentState!.validate();
      await tester.pump();
      expect(
        find.text('Informe uma data entre 01/01/2026 e 31/12/2026'),
        findsOneWidget,
      );
    });

    testWidgets('campo vazio cai no validador de quem usa o campo', (
      tester,
    ) async {
      final formKey = GlobalKey<FormState>();
      await tester.pumpWidget(
        _host(
          _field(validator: (date) => date == null ? 'Informe a data' : null),
          formKey: formKey,
        ),
      );

      await _type(tester, '15032026');
      await _type(tester, '');
      formKey.currentState!.validate();
      await tester.pump();
      expect(find.text('Informe a data'), findsOneWidget);
    });
  });

  group('desde 01/01/0001', () {
    Widget field(ValueChanged<DateTime?> onSelected, {Key? formKey}) => _host(
      VetDateField(
        label: 'DATA',
        firstDate: DateTime(1),
        lastDate: _lastDate,
        onDateSelected: onSelected,
      ),
      formKey: formKey as GlobalKey<FormState>?,
    );

    testWidgets('aceita 01/01/0001 digitado e mostra o ano com 4 dígitos', (
      tester,
    ) async {
      DateTime? selected;
      await tester.pumpWidget(field((date) => selected = date));
      await _type(tester, '01010001');
      expect(selected, DateTime(1));
      expect(_displayed(tester), '01/01/0001');
    });

    testWidgets('o ano 0000 dá o erro de período', (tester) async {
      final formKey = GlobalKey<FormState>();
      DateTime? selected;
      await tester.pumpWidget(
        field((date) => selected = date, formKey: formKey),
      );
      await _type(tester, '01010000');
      formKey.currentState!.validate();
      await tester.pump();
      expect(selected, isNull);
      expect(
        find.text('Informe uma data entre 01/01/0001 e 31/12/2026'),
        findsOneWidget,
      );
    });

    testWidgets('o calendário abre e a lista de anos chega ao ano 1', (
      tester,
    ) async {
      await tester.pumpWidget(field((_) {}));
      await tester.tap(find.byKey(const Key('vet-date-field-calendar')));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_drop_down).first);
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
        find.text('1'),
        find.byType(YearPicker),
        const Offset(0, 3000),
      );
      expect(find.text('1'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });
}
