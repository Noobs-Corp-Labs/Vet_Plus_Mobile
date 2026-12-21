import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/utils/animal_age.dart';

void main() {
  // Data fixa: a idade nunca depende do relógio da máquina.
  final today = DateTime(2026, 12, 19);

  group('animalAge', () {
    test('menos de um mês completo devolve "menos de 1 mês"', () {
      expect(animalAge(DateTime(2026, 11, 20), today), 'menos de 1 mês');
      expect(animalAge(DateTime(2026, 12, 18), today), 'menos de 1 mês');
    });

    test('recém-nascido no mesmo dia devolve "menos de 1 mês"', () {
      expect(animalAge(today, today), 'menos de 1 mês');
    });

    test('onze meses e vinte e nove dias devolve "11 meses"', () {
      // 11º mês completo em 19/12/2026; 20/12/2025 era 29 dias antes dele.
      final birth = DateTime(2025, 12, 20);
      expect(animalAge(birth, today), '11 meses');
    });

    test('um mês completo no singular devolve "1 mês"', () {
      expect(animalAge(DateTime(2026, 11, 19), today), '1 mês');
    });

    test('um ano exato no aniversário devolve "1 ano"', () {
      expect(animalAge(DateTime(2025, 12, 19), today), '1 ano');
    });

    test('um dia antes do primeiro aniversário ainda é meses', () {
      expect(animalAge(DateTime(2025, 12, 20), today), '11 meses');
    });

    test('um ano e um mês no singular devolve "1 ano e 1 mês"', () {
      expect(animalAge(DateTime(2025, 11, 19), today), '1 ano e 1 mês');
    });

    test('dois anos e três meses no plural devolve "2 anos e 3 meses"', () {
      expect(animalAge(DateTime(2024, 9, 19), today), '2 anos e 3 meses');
    });

    test('aniversário é hoje: a idade já avança', () {
      // completa 2 anos em 19/12/2026 e nenhum mês a mais.
      expect(animalAge(DateTime(2024, 12, 19), today), '2 anos');
    });

    test('um dia antes do aniversário não avança a idade', () {
      expect(animalAge(DateTime(2024, 12, 20), today), '1 ano e 11 meses');
    });

    test('plural de meses devolve "X meses"', () {
      expect(animalAge(DateTime(2026, 9, 19), today), '3 meses');
    });

    test('singular e plural convivem na parte de meses', () {
      expect(animalAge(DateTime(2023, 11, 19), today), '3 anos e 1 mês');
    });

    test('ignora a hora do dia: compara somente a data', () {
      final birthWithTime = DateTime(2025, 12, 19, 23, 59);
      final todayMorning = DateTime(2026, 12, 19, 0, 1);
      expect(animalAge(birthWithTime, todayMorning), '1 ano');
    });

    test('nascimento em 01/01/0001 não quebra o cálculo', () {
      expect(animalAge(DateTime(1, 1, 1, 12), today), '2025 anos e 11 meses');
    });
  });
}
