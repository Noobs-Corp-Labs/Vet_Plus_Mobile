import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/models/event.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';

/// Calendário mensal controlado do detalhe do animal (mock 09).
///
/// Grade de 7 colunas com a semana começando no domingo. Dias de outros meses
/// aparecem esmaecidos e não respondem ao toque. Cada dia do mês exibido que
/// possua evento recebe um ponto na cor do tipo do primeiro evento do dia.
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

  /// Índice do primeiro evento por dia do mês exibido, preservando a ordem da
  /// lista recebida (múltiplos eventos → o primeiro define a cor do ponto).
  Map<int, Event> _eventsByDay() {
    final byDay = <int, Event>{};
    for (final event in events) {
      if (event.eventDate.year != displayedMonth.year ||
          event.eventDate.month != displayedMonth.month) {
        continue;
      }
      byDay.putIfAbsent(event.eventDate.day, () => event);
    }
    return byDay;
  }

  @override
  Widget build(BuildContext context) {
    final tokens =
        Theme.of(context).extension<VetPlusTokens>() ??
        VetPlusTheme.light.extension<VetPlusTokens>()!;
    final eventsByDay = _eventsByDay();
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
                Expanded(child: _cell(tokens, leading, daysInMonth, today, eventsByDay, row, column)),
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
          color: tokens.brandDark,
          tooltip: 'Mês anterior',
        ),
        Expanded(
          child: Text(
            monthLabel,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: tokens.brandDark,
              letterSpacing: 0.4,
            ),
          ),
        ),
        IconButton(
          key: const Key('calendar-next-month'),
          onPressed: onNextMonth,
          icon: const Icon(Icons.chevron_right),
          color: tokens.brandDark,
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
    Map<int, Event> eventsByDay,
    int row,
    int column,
  ) {
    final index = row * 7 + column;
    final dayNumber = index - leading + 1;
    final inMonth = dayNumber >= 1 && dayNumber <= daysInMonth;

    if (!inMonth) {
      // Células de preenchimento: esmaecidas e sem toque.
      final previewDay = dayNumber < 1
          ? DateTime(
              displayedMonth.year,
              displayedMonth.month,
              0,
            ).day + dayNumber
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
    final event = eventsByDay[dayNumber];
    final hasEvent = event != null;
    final dotColor = hasEvent
        ? (tokens.eventTypeVisuals[event.type]?.foreground ??
              tokens.eventTypeVisuals['Geral']!.foreground)
        : null;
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
              fontWeight: hasEvent || isToday ? FontWeight.w700 : FontWeight.w500,
              color: isToday ? tokens.onHighlight : tokens.brandDark,
            ),
          ),
        ),
        SizedBox(
          height: 8,
          child: dotColor == null
              ? null
              : Container(
                  key: Key(
                    'calendar-dot-'
                    '${displayedMonth.year.toString().padLeft(4, '0')}-'
                    '${displayedMonth.month.toString().padLeft(2, '0')}-'
                    '${dayNumber.toString().padLeft(2, '0')}',
                  ),
                  height: 6,
                  width: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: dotColor,
                  ),
                ),
        ),
      ],
    );

    if (!tappable) {
      return SizedBox(height: _cellHeight, child: content);
    }

    return SizedBox(
      height: _cellHeight,
      child: InkWell(
        onTap: () => onDayTap!(day),
        borderRadius: BorderRadius.circular(8),
        child: content,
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
