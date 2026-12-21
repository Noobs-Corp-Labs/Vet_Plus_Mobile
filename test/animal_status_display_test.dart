import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/utils/animal_status_display.dart';

void main() {
  group('animalStatusLabels', () {
    test('mapeia os 5 valores gravados para os rótulos de tela', () {
      expect(animalStatusLabels.length, 5);
      expect(animalStatusLabels['Disponivel'], 'Disponível');
      expect(animalStatusLabels['Lactante'], 'Lactante');
      expect(animalStatusLabels['Gravida'], 'Grávida');
      expect(animalStatusLabels['Inseminada'], 'Inseminada');
      expect(animalStatusLabels['Fim da Vida'], 'Fim da vida');
    });
  });

  group('displayAnimalStatus', () {
    test('devolve o rótulo acentuado para cada valor gravado', () {
      expect(displayAnimalStatus('Disponivel'), 'Disponível');
      expect(displayAnimalStatus('Lactante'), 'Lactante');
      expect(displayAnimalStatus('Gravida'), 'Grávida');
      expect(displayAnimalStatus('Inseminada'), 'Inseminada');
      expect(displayAnimalStatus('Fim da Vida'), 'Fim da vida');
    });

    test(
      'fallback devolve o valor original quando o status é desconhecido',
      () {
        expect(displayAnimalStatus('StatusInexistente'), 'StatusInexistente');
      },
    );
  });
}
