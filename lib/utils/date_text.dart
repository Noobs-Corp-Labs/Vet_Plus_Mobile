/// `dd/mm/aaaa`.
String dayText(DateTime value) {
  final local = value.toLocal();
  return '${_two(local.day)}/${_two(local.month)}/'
      '${local.year.toString().padLeft(4, '0')}';
}

/// `dd/mm/aaaa às hh:mm`.
String dayTimeText(DateTime value) {
  final local = value.toLocal();
  return '${dayText(local)} às ${_two(local.hour)}:${_two(local.minute)}';
}

String _two(int value) => value.toString().padLeft(2, '0');

/// O primeiro dia que um calendário digital oferece: 01/01/0001 (spec 013).
final DateTime firstCalendarDate = DateTime(1);

/// Meio-dia local do dia de [date]. Gravada assim, a data cabe no `Timestamp`
/// do Firestore em qualquer fuso, inclusive a de 01/01/0001, que à meia-noite
/// de um fuso a leste de UTC cairia antes do início do `Timestamp`.
DateTime noonOf(DateTime date) => DateTime(date.year, date.month, date.day, 12);
