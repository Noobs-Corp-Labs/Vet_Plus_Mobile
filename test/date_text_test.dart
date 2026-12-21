import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/utils/date_text.dart';

void main() {
  test('dayText completa o ano com quatro dígitos', () {
    expect(dayText(DateTime(1)), '01/01/0001');
    expect(dayText(DateTime(999, 12, 31)), '31/12/0999');
    expect(dayText(DateTime(2026, 12, 21)), '21/12/2026');
  });

  test('noonOf mantém o dia e vai para meio-dia local', () {
    expect(noonOf(DateTime(1)), DateTime(1, 1, 1, 12));
    expect(noonOf(DateTime(2026, 3, 15, 23, 59)), DateTime(2026, 3, 15, 12));
  });

  test('o primeiro dia do calendário é 01/01/0001', () {
    expect(firstCalendarDate, DateTime(1));
    expect(dayText(firstCalendarDate), '01/01/0001');
  });
}
