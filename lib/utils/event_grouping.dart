import 'package:intl/intl.dart';

import '../models/event.dart';

/// Agrupa eventos por mês para apresentação na lista de eventos do animal.
///
/// Regras (data-model.md § Agrupamento por mês):
/// - chave = rótulo pt-BR em MAIÚSCULO: `DateFormat('MMMM yyyy', 'pt_BR')`
///   + `toUpperCase()` → "DEZEMBRO 2026";
/// - meses em ordem DESC (mais recente primeiro);
/// - dentro do mês, eventos por `eventDate` DESC;
/// - lista vazia → mapa vazio;
/// - a ordem de inserção é preservada (mapa literal é `LinkedHashMap`), logo a
///   iteração entrega os meses DESC.
///
/// Exige `initializeDateFormatting('pt_BR')` antes do primeiro uso; quem chama
/// é responsável por isso (o app inicializa nos delegates do `MaterialApp`).
Map<String, List<Event>> groupEventsByMonth(List<Event> events) {
  if (events.isEmpty) return {};

  final groups = <String, List<Event>>{};
  for (final event in events) {
    final key = DateFormat(
      'MMMM yyyy',
      'pt_BR',
    ).format(event.eventDate).toUpperCase();
    groups.putIfAbsent(key, () => <Event>[]).add(event);
  }

  // Ordena pelo início do mês do primeiro evento do grupo (a data real é mais
  // robusta que ordenar o texto da chave).
  final months = groups.keys.toList()
    ..sort(
      (a, b) =>
          _monthStart(groups[b]!.first.eventDate)
              .compareTo(_monthStart(groups[a]!.first.eventDate)),
    );

  final result = <String, List<Event>>{};
  for (final month in months) {
    final monthEvents = groups[month]!
      ..sort((a, b) => b.eventDate.compareTo(a.eventDate));
    result[month] = List<Event>.unmodifiable(monthEvents);
  }
  return result;
}

DateTime _monthStart(DateTime date) => DateTime(date.year, date.month);
