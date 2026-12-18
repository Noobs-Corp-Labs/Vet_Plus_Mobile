import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../theme/vet_plus_theme.dart';

/// Campo de data padrão: somente leitura, abre o seletor em pt-BR.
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
      _controller.text = _displayText;
    });
    widget.onDateSelected?.call(_selected);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = theme.extension<VetPlusTokens>()!;
    final radius = BorderRadius.circular(tokens.radiusField);

    return TextFormField(
      // O `key` público identifica o campo tocável: é o alvo de `tap` e de
      // `enterText` nos testes. Não é duplicado no widget externo para evitar
      // "multiple matching widgets" ao buscar pela mesma Key.
      key: widget.fieldKey,
      controller: _controller,
      readOnly: true,
      enabled: widget.enabled,
      onTap: widget.enabled ? _openPicker : null,
      validator: (_) => widget.validator?.call(_selected),
      decoration: InputDecoration(
        labelText: widget.label,
        labelStyle: TextStyle(color: tokens.labelText),
        floatingLabelStyle: TextStyle(color: tokens.secondaryAction),
        hintText: 'dd/mm/aaaa',
        hintStyle: TextStyle(color: tokens.hintColor),
        errorStyle: TextStyle(color: theme.colorScheme.error),
        suffixIcon: IconButton(
          key: const Key('vet-date-field-calendar'),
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
