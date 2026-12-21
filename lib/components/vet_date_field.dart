import 'dart:async';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../theme/vet_plus_theme.dart';

/// Campo de data padrão: aceita digitar (as barras entram sozinhas) e abre o
/// seletor em pt-BR pelo ícone do calendário.
///
/// Contrato: `specs/004-mobile-visual-foundation/contracts/ui-components.md` §4.
/// Sem valor, exibe o hint `dd/mm/aaaa` (nunca parece data válida).
// A Key pública é `fieldKey`, aplicada ao TextFormField interno (único alvo
// tocável). Expor também `key` no widget externo duplicaria a Key e quebraria
// `find.byKey` — por isso o construtor não recebe `key`.
class VetDateField extends StatefulWidget {
  // ignore: use_key_in_widget_constructors
  const VetDateField({
    required this.label,
    required this.firstDate,
    required this.lastDate,
    this.initialDate,
    this.onDateSelected,
    this.validator,
    this.enabled = true,
    this.fieldKey = const Key('vet-date-field'),
  });

  final String label;
  final DateTime? initialDate;
  final DateTime firstDate;
  final DateTime lastDate;
  final ValueChanged<DateTime?>? onDateSelected;
  final String? Function(DateTime?)? validator;
  final bool enabled;

  /// Key do `TextFormField` interno — o alvo tocável (`tap`/`enterText`) e
  /// único portador da Key pública. O widget externo não recebe `key`, senão
  /// `find.byKey(...)` encontraria dois elementos.
  final Key fieldKey;

  @override
  State<VetDateField> createState() => _VetDateFieldState();
}

class _VetDateFieldState extends State<VetDateField> {
  /// `DateFormat` com locale exige `initializeDateFormatting`. Em produção o
  /// `MaterialApp` carrega os delegates de localização antes do primeiro frame,
  /// mas em teste a tela pode ser montada isoladamente. Inicializamos sob
  /// demanda (idempotente) para o widget ser auto-suficiente e nunca quebrar
  /// por `LocaleDataException`.
  static Future<void>? _localeReady;
  static Future<void> _ensureLocale() =>
      _localeReady ??= initializeDateFormatting('pt_BR');

  /// `dd/MM/yyyy` é um padrão numérico: não depende de dados de locale para
  /// renderizar, e a saída é idêntica à do padrão pt_BR. Evita construções
  /// síncronas de `DateFormat` com locale antes de `initializeDateFormatting`
  /// (que lançam `LocaleDataException`).
  static final DateFormat _formatter = DateFormat('dd/MM/yyyy');

  late final TextEditingController _controller;
  DateTime? _selected;

  /// Texto digitado que não vale como data (incompleto, inexistente ou fora
  /// do período). Vazio quando o campo está vazio ou com data válida.
  String? _typedError;

  @override
  void initState() {
    super.initState();
    unawaited(_ensureLocale());
    _selected = _clamp(widget.initialDate);
    _controller = TextEditingController(text: _displayText);
  }

  @override
  void didUpdateWidget(covariant VetDateField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Mantém o controlador coerente se o pai trocar a data inicial.
    if (widget.initialDate != oldWidget.initialDate) {
      _selected = _clamp(widget.initialDate);
      _controller.text = _displayText;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _displayText =>
      _selected == null ? '' : _formatter.format(_selected!);

  /// Restringe [value] ao intervalo permitido — o picker lança se o
  /// `initialDate` estiver fora de `[firstDate, lastDate]`.
  DateTime? _clamp(DateTime? value) {
    if (value == null) {
      return null;
    }
    final date = DateUtils.dateOnly(value);
    if (date.isBefore(widget.firstDate)) {
      return DateUtils.dateOnly(widget.firstDate);
    }
    if (date.isAfter(widget.lastDate)) {
      return DateUtils.dateOnly(widget.lastDate);
    }
    return date;
  }

  Future<void> _openPicker() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selected ?? _clamp(DateTime.now()) ?? widget.firstDate,
      firstDate: widget.firstDate,
      lastDate: widget.lastDate,
      locale: const Locale('pt', 'BR'),
    );
    if (!mounted || picked == null) {
      return;
    }
    setState(() {
      _selected = DateUtils.dateOnly(picked);
      _typedError = null;
      _controller.text = _displayText;
    });
    widget.onDateSelected?.call(_selected);
  }

  /// Interpreta o texto digitado. Só uma data completa, existente e dentro do
  /// período vira seleção; qualquer outra coisa limpa a seleção.
  void _typed(String text) {
    DateTime? date;
    String? error;
    if (text.isNotEmpty) {
      date = _parse(text);
      if (date == null) {
        error = text.length < 10 ? 'Data incompleta' : 'Data inválida';
      } else if (date.isBefore(DateUtils.dateOnly(widget.firstDate)) ||
          date.isAfter(DateUtils.dateOnly(widget.lastDate))) {
        error =
            'Informe uma data entre ${_formatter.format(widget.firstDate)} e '
            '${_formatter.format(widget.lastDate)}';
        date = null;
      }
    }
    final changed = date != _selected;
    setState(() {
      _selected = date;
      _typedError = error;
    });
    if (changed) widget.onDateSelected?.call(date);
  }

  static DateTime? _parse(String text) {
    final match = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$').firstMatch(text);
    if (match == null) return null;
    final day = int.parse(match[1]!);
    final month = int.parse(match[2]!);
    final year = int.parse(match[3]!);
    final date = DateTime(year, month, day);
    // `DateTime` rola 31/02 para março: só vale se o dia continuou o mesmo.
    if (date.year != year || date.month != month || date.day != day) {
      return null;
    }
    return date;
  }

  /// Prefixo das Keys internas, derivado da Key pública do campo.
  String get _baseKey => switch (widget.fieldKey) {
    ValueKey<String>(:final value) => value,
    _ => 'vet-date-field',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = VetPlusTokens.of(context);
    final radius = BorderRadius.circular(tokens.radiusField);

    return TextFormField(
      // O `key` público identifica o campo tocável: é o alvo de `tap` e de
      // `enterText` nos testes. Não é duplicado no widget externo para evitar
      // "multiple matching widgets" ao buscar pela mesma Key.
      key: widget.fieldKey,
      controller: _controller,
      enabled: widget.enabled,
      keyboardType: TextInputType.number,
      inputFormatters: const [_DateMaskFormatter()],
      onChanged: _typed,
      validator: (_) => _typedError ?? widget.validator?.call(_selected),
      decoration: InputDecoration(
        labelText: widget.label,
        labelStyle: TextStyle(color: tokens.labelText),
        floatingLabelStyle: TextStyle(color: tokens.secondaryAction),
        hintText: 'dd/mm/aaaa',
        hintStyle: TextStyle(color: tokens.hintColor),
        errorStyle: TextStyle(color: theme.colorScheme.error),
        suffixIcon: IconButton(
          key: Key('$_baseKey-calendar'),
          icon: Icon(
            Icons.calendar_today_outlined,
            color: widget.enabled ? tokens.secondaryAction : tokens.hintColor,
          ),
          tooltip: 'Selecionar data',
          onPressed: widget.enabled ? _openPicker : null,
        ),
        contentPadding: EdgeInsets.symmetric(
          horizontal: tokens.spacingMd,
          vertical: tokens.spacingMd,
        ),
        constraints: const BoxConstraints(minHeight: 48),
        border: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: tokens.fieldBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: tokens.fieldBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: tokens.secondaryAction),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: theme.colorScheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: theme.colorScheme.error),
        ),
      ),
    );
  }
}

/// Deixa só dígitos e põe as barras de `dd/mm/aaaa` conforme a pessoa digita.
class _DateMaskFormatter extends TextInputFormatter {
  const _DateMaskFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final limited = digits.length > 8 ? digits.substring(0, 8) : digits;
    final deleting = newValue.text.length < oldValue.text.length;
    final buffer = StringBuffer();
    for (var i = 0; i < limited.length; i++) {
      if (i == 2 || i == 4) buffer.write('/');
      buffer.write(limited[i]);
    }
    // Ao digitar o 2º e o 4º dígito a barra já aparece; ao apagar, não volta.
    if (!deleting && (limited.length == 2 || limited.length == 4)) {
      buffer.write('/');
    }
    final text = buffer.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
