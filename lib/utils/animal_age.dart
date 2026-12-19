/// Idade do animal em texto pt-BR, calculada a partir da data de nascimento.
///
/// Regras (data-model.md):
/// - menos de 1 mês completo → "menos de 1 mês";
/// - 1 a 11 meses completos → "X mês" / "X meses";
/// - 1 ano ou mais → "X ano e Y mês" / "X anos e Y meses",
///   omitindo a parte de meses quando Y = 0.
///
/// A idade avança NA data do aniversário (não no dia seguinte), por isso
/// anos e meses completos são contados por calendário — nunca por
/// `Duration` total, que ignora meses de tamanhos diferentes.
String animalAge(DateTime birth, DateTime today) {
  final birthDay = DateTime(birth.year, birth.month, birth.day);
  final currentDay = DateTime(today.year, today.month, today.day);

  if (currentDay.isBefore(birthDay)) {
    return 'menos de 1 mês';
  }

  var totalMonths =
      (currentDay.year - birthDay.year) * 12 +
      (currentDay.month - birthDay.month);
  if (currentDay.day < birthDay.day) {
    totalMonths -= 1;
  }

  if (totalMonths < 1) {
    return 'menos de 1 mês';
  }

  if (totalMonths < 12) {
    return totalMonths == 1 ? '1 mês' : '$totalMonths meses';
  }

  final years = totalMonths ~/ 12;
  final months = totalMonths % 12;

  final yearPart = years == 1 ? '1 ano' : '$years anos';
  if (months == 0) {
    return yearPart;
  }

  final monthPart = months == 1 ? '1 mês' : '$months meses';
  return '$yearPart e $monthPart';
}
