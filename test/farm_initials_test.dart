import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/utils/farm_initials.dart';

void main() {
  group('farmInitials', () {
    test('usa as iniciais das duas primeiras palavras', () {
      expect(farmInitials('Fazenda Boa Vista'), 'FB');
    });

    test('uma única palavra devolve apenas a primeira letra', () {
      expect(farmInitials('Sítio'), 'S');
    });

    test('ignora espaços extras', () {
      expect(farmInitials('   Fazenda   Boa   '), 'FB');
    });

    test('normaliza caixa mista', () {
      expect(farmInitials('fazenda boa vista'), 'FB');
      expect(farmInitials('FAZENDA BOA'), 'FB');
      expect(farmInitials('fAzEnDa bOa'), 'FB');
    });

    test('string vazia ou só espaços devolve string vazia', () {
      expect(farmInitials(''), '');
      expect(farmInitials('   '), '');
    });
  });
}
