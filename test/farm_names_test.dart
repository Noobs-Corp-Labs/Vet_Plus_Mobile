import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/models/farm.dart';
import 'package:vet_plus/models/herd.dart';
import 'package:vet_plus/utils/farm_names.dart';
import 'package:vet_plus/utils/person_label.dart';
import 'package:vet_plus/utils/plain_text.dart';

import 'support/herd_samples.dart';

Farm _farm(String id, String name, [Author? by]) =>
    Farm(id: id, name: name, ownerProfileId: 'p1', createdBy: by);

void main() {
  test('ordem alfabética sem acentos; com o mesmo nome, sempre a mesma', () {
    final farms = [
      _farm('2', 'Vale'),
      _farm('4', 'Aurora'),
      _farm('1', 'água Limpa'),
      _farm('3', 'Aurora'),
    ];
    for (final order in [farms, farms.reversed]) {
      expect(sortedFarms(order).map((farm) => farm.id), ['1', '3', '4', '2']);
    }
  });

  test('só as fazendas de nome repetido ganham um detalhe', () {
    expect(
      farmNames([
        _farm('1', 'Aurora', ana),
        _farm('2', 'aurora ', bia),
        _farm('3', 'Vale', ana),
      ]),
      {'1': 'Aurora (de Ana)', '2': 'aurora  (de Bia)', '3': 'Vale'},
    );
    expect(
      farmNames([_farm('1', 'Aurora', ana), _farm('2', 'Aurora', ana)]),
      {'1': 'Aurora (de Ana) (1)', '2': 'Aurora (de Ana) (2)'},
    );
    expect(
      farmNames([_farm('1', 'Aurora'), _farm('2', 'Aurora')]),
      {'1': 'Aurora (1)', '2': 'Aurora (2)'},
    );
  });

  test('textos', () {
    expect(farmsText([]), '');
    expect(farmsText([_farm('1', 'Vale')]), 'Vale');
    expect(farmsText([_farm('1', 'Vale'), _farm('2', 'Sol')]), '2 fazendas');
    expect(plainText(' São José '), 'sao jose');
    expect(personLabel(ana, ana), 'Ana (você)');
    expect(personLabel(ana, null), 'Ana');
  });
}
