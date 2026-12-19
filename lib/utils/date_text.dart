/// `dd/mm/aaaa`.
String dayText(DateTime value) {
  final local = value.toLocal();
  return '${_two(local.day)}/${_two(local.month)}/${local.year}';
}

/// `dd/mm/aaaa às hh:mm`.
String dayTimeText(DateTime value) {
  final local = value.toLocal();
  return '${dayText(local)} às ${_two(local.hour)}:${_two(local.minute)}';
}

String _two(int value) => value.toString().padLeft(2, '0');
