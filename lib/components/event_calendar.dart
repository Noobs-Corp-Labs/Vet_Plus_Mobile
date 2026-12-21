import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/models/event.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';
import 'package:vet_plus/utils/event_types.dart';

/// Calendário mensal controlado do detalhe do animal (mock 09).
///
/// Grade de 7 colunas com a semana começando no domingo. Dias de outros meses
/// aparecem esmaecidos e não respondem ao toque. Cada dia do mês exibido recebe
/// um ponto por tipo de evento do dia, na ordem de [eventTypes] e na cor do tipo.
///
/// Widget controlado: o mês exibido é sempre recebido via [displayedMonth]; a
/// navegação entre meses é responsabilidade do chamador via [onPreviousMonth] e
/// [onNextMonth]. Sem estado interno, sem pacote externo de calendário.
class EventCalendar extends StatelessWidget {
  const EventCalendar({
    super.key,
    required this.events,
    required this.displayedMonth,
    this.onDayTap,
    this.onPreviousMonth,
    this.onNextMonth,
  });

  final List<Event> events;
  final DateTime displayedMonth;
  final ValueChanged<DateTime>? onDayTap;
  final VoidCallback? onPreviousMonth;
  final VoidCallback? onNextMonth;

  /// Altura da célula, toda tocável (alvo de toque >= 48dp).
  static const double _cellHeight = 48;

  static const _weekdayLabels = ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'];

  /// Data normalizada (ano, mês, dia) — ignora hora para agrupar por dia.
  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  /// Tipos de evento de cada dia do mês exibido, sem repetição. Um tipo
  /// desconhecido conta como `Geral`, que é como ele aparece na lista.
  Map<int, Set<String>> _typesByDay() {
    final known = {for (final type in eventTypes) type.value};
    final byDay = <int, Set<String>>{};
    for (final event in events) {
      if (event.eventDate.year != displayedMonth.year ||
          event.eventDate.month != displayedMonth.month) {
        continue;
      }
      byDay
          .putIfAbsent(event.eventDate.day, () => {})
          .add(known.contains(event.type) ? event.type : generalEventType);
    }
    return byDay;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = VetPlusTokens.of(context);
    final typesByDay = _typesByDay();
    final today = _dateOnly(DateTime.now());
    final firstOfMonth = DateTime(displayedMonth.year, displayedMonth.month, 1);
    final daysInMonth = DateTime(
      displayedMonth.year,
      displayedMonth.month + 1,
      0,
    ).day;
    // Domingo = 0 na convenção do Dart; desloca para a primeira semana.
    final leading = firstOfMonth.weekday % 7;
    final totalCells = leading + daysInMonth;
    final rowCount = (totalCells / 7).ceil();

    return Column(
      key: const Key('event-calendar'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(context, tokens),
        const SizedBox(height: 8),
        _weekdayRow(tokens),
        const SizedBox(height: 4),
        for (var row = 0; row < rowCount; row++)
          Row(
            children: [
              for (var column = 0; column < 7; column++)
                Expanded(
                  child: _cell(
                    tokens,
                    leading,
                    daysInMonth,
                    today,
                    typesByDay,
                    row,
                    column,
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _header(BuildContext context, VetPlusTokens tokens) {
    final monthLabel = _monthLabel();
    return Row(
      children: [
        IconButton(
          key: const Key('calendar-prev-month'),
          onPressed: onPreviousMonth,
          icon: const Icon(Icons.chevron_left),
          color: tokens.strongText,
          tooltip: 'Mês anterior',
        ),
        Expanded(
          child: Text(
            monthLabel,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: tokens.strongText,
              letterSpacing: 0.4,
            ),
          ),
        ),
        IconButton(
          key: const Key('calendar-next-month'),
          onPressed: onNextMonth,
          icon: const Icon(Icons.chevron_right),
          color: tokens.strongText,
          tooltip: 'Próximo mês',
        ),
      ],
    );
  }

  Widget _weekdayRow(VetPlusTokens tokens) {
    return Row(
      children: [
        for (final label in _weekdayLabels)
          Expanded(
            child: SizedBox(
              height: 24,
              child: Center(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: tokens.sectionLabel,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _cell(
    VetPlusTokens tokens,
    int leading,
    int daysInMonth,
    DateTime today,
    Map<int, Set<String>> typesByDay,
    int row,
    int column,
  ) {
    final index = row * 7 + column;
    final dayNumber = index - leading + 1;
    final inMonth = dayNumber >= 1 && dayNumber <= daysInMonth;

    if (!inMonth) {
      // Células de preenchimento: esmaecidas e sem toque.
      final previewDay = dayNumber < 1
          ? DateTime(displayedMonth.year, displayedMonth.month, 0).day +
                dayNumber
          : dayNumber - daysInMonth;
      return SizedBox(
        height: _cellHeight,
        child: Padding(
          // Reserva a faixa do ponto para alinhar com os dias do mês.
          padding: const EdgeInsets.only(bottom: 8),
          child: Center(
            child: Text(
              '$previewDay',
              style: TextStyle(
                fontSize: 13,
                color: tokens.sectionLabel.withValues(alpha: 0.4),
              ),
            ),
          ),
        ),
      );
    }

    final day = DateTime(displayedMonth.year, displayedMonth.month, dayNumber);
    final isToday =
        day.year == today.year &&
        day.month == today.month &&
        day.day == today.day;
    final dayTypes = typesByDay[dayNumber] ?? const {};
    final types = [
      for (final type in eventTypes)
        if (dayTypes.contains(type.value)) type,
    ];
    final hasEvent = types.isNotEmpty;
    final tappable = hasEvent && onDayTap != null;

    final content = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          height: 32,
          width: 32,
          alignment: Alignment.center,
          decoration: isToday
              ? BoxDecoration(shape: BoxShape.circle, color: tokens.brandGreen)
              : null,
          child: Text(
            '$dayNumber',
            style: TextStyle(
              fontSize: 13,
              fontWeight: hasEvent || isToday
                  ? FontWeight.w700
                  : FontWeight.w500,
              color: isToday ? tokens.onHighlight : tokens.strongText,
            ),
          ),
        ),
        SizedBox(height: 8, child: hasEvent ? _dots(tokens, day, types) : null),
      ],
    );
    final cell = SizedBox(
      height: _cellHeight,
      child: tappable
          ? InkWell(
              onTap: () => onDayTap!(day),
              borderRadius: BorderRadius.circular(8),
              child: content,
            )
          : content,
    );
    if (!hasEvent) return cell;

    // Para quem ouve a tela, os pontos viram os nomes dos tipos.
    return Semantics(
      label: ['$dayNumber', for (final type in types) type.value].join(', '),
      button: tappable,
      onTap: tappable ? () => onDayTap!(day) : null,
      excludeSemantics: true,
      child: cell,
    );
  }

  Widget _dots(
    VetPlusTokens tokens,
    DateTime day,
    List<({String value, String slug})> types,
  ) {
    final key =
        'calendar-dot-'
        '${day.year.toString().padLeft(4, '0')}-'
        '${day.month.toString().padLeft(2, '0')}-'
        '${day.day.toString().padLeft(2, '0')}';
    // Com todos os tipos em tela estreita, os pontos encolhem para caber.
    return FittedBox(
      key: Key(key),
      fit: BoxFit.scaleDown,
      child: Row(
        spacing: 2,
        children: [
          for (final type in types)
            Container(
              key: Key('$key-${type.slug}'),
              height: 6,
              width: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: tokens.eventVisual(type.value).foreground,
              ),
            ),
        ],
      ),
    );
  }

  String _monthLabel() {
    const monthNames = [
      'JANEIRO',
      'FEVEREIRO',
      'MARÇO',
      'ABRIL',
      'MAIO',
      'JUNHO',
      'JULHO',
      'AGOSTO',
      'SETEMBRO',
      'OUTUBRO',
      'NOVEMBRO',
      'DEZEMBRO',
    ];
    return '${monthNames[displayedMonth.month - 1]} ${displayedMonth.year}';
  }
}
