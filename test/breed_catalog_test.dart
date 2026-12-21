import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/models/breed_catalog.dart';

Map<String, dynamic> _breed(String id, String name) => {
  '_id': id,
  'name': name,
  'type': 'Taurina',
  'version': 1,
  'predominant_colors': ['Preta'],
  'temperament': 'Calmo',
  'morphology': {},
  'production': {},
  'reproduction': {},
  'adaptation': {},
  'health': {},
  'efficiency': {},
};

String _catalog({
  Object? schema = 1,
  Object? version = 1,
  Object? updatedAt = '2026-12-21',
  Object? breeds,
}) => jsonEncode({
  'schema': schema,
  'version': version,
  'updated_at': updatedAt,
  'breeds': breeds ?? [_breed('holandesa', 'Holandesa')],
});

void main() {
  test('reads a valid catalog', () {
    final catalog = BreedCatalog.parse(_catalog());
    expect(catalog.version, 1);
    expect(catalog.updatedAt, '2026-12-21');
    expect(catalog.breeds.single.id, 'holandesa');
    expect(catalog.breeds.single.version, 1);
  });

  test('base list holds the 12 common dairy breeds', () {
    final catalog = BreedCatalog.parse(
      File('assets/data/breeds.json').readAsStringSync(),
    );
    expect(catalog.breeds.map((breed) => breed.name), [
      'Holandesa',
      'Jersey',
      'Girolando',
      'Gir Leiteiro',
      'Pardo-Suíço',
      'Guzerá',
      'Sindi',
      'Ayrshire',
      'Normando',
      'Simental',
      'Montbéliarde',
      'Mestiça',
    ]);
  });

  group('rejects the whole list when', () {
    void rejects(String name, String source) => test(name, () {
      expect(() => BreedCatalog.parse(source), throwsFormatException);
    });

    rejects('it is not an object', '[]');
    rejects('the schema is another', _catalog(schema: 2));
    rejects('the version is zero', _catalog(version: 0));
    rejects('the version is not an integer', _catalog(version: '1'));
    rejects('the date is malformed', _catalog(updatedAt: '21/12/2026'));
    rejects('the date does not exist', _catalog(updatedAt: '2026-13-40'));
    rejects('there are no breeds', _catalog(breeds: []));
    rejects(
      'an ID is out of the pattern',
      _catalog(breeds: [_breed('Gir_Leiteiro', 'Gir')]),
    );
    rejects(
      'an ID repeats',
      _catalog(breeds: [_breed('a', 'A'), _breed('a', 'B')]),
    );
    rejects(
      'a name repeats without accents or case',
      _catalog(breeds: [_breed('a', 'Guzerá'), _breed('b', 'GUZERA')]),
    );
    rejects(
      'a breed has an unknown key',
      _catalog(breeds: [_breed('a', 'A')..['nome'] = 'x']),
    );
    rejects(
      'a breed has no name',
      _catalog(breeds: [_breed('a', 'A')..['name'] = '']),
    );
    rejects(
      'a breed version is zero',
      _catalog(breeds: [_breed('a', 'A')..['version'] = 0]),
    );
    rejects(
      'a breed has no version',
      _catalog(breeds: [_breed('a', 'A')..remove('version')]),
    );
    rejects(
      'a characteristics block is not an object',
      _catalog(breeds: [_breed('a', 'A')..['health'] = []]),
    );
    rejects(
      'colors are not strings',
      _catalog(
        breeds: [
          _breed('a', 'A')..['predominant_colors'] = [1],
        ],
      ),
    );
  });
}
