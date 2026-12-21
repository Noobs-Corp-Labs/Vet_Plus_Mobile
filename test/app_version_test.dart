import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/models/app_version.dart';

import 'support/update_fakes.dart';

void main() {
  group('AppVersion', () {
    test('compara número a número e ignora o build', () {
      const v = AppVersion.tryParse;
      expect(v('1.10.0')! > v('1.9.9')!, isTrue);
      expect(v('2.0.0')! > v('1.99.99')!, isTrue);
      expect(v('1.2.1')! > v('1.2.0')!, isTrue);
      expect(v('1.2.0')! > v('1.2.0')!, isFalse);
      expect(v('1.2.0+7'), v('1.2.0'));
      expect('${v('1.2.0+7')}', '1.2.0');
    });

    test('recusa o que não é x.y.z', () {
      for (final text in [
        '',
        '1.2',
        'v1.2.0',
        '1.2.0-beta',
        '1.2.0.1',
        '-1.0.0',
      ]) {
        expect(AppVersion.tryParse(text), isNull, reason: text);
      }
    });
  });

  group('PublishedVersion', () {
    test('lê o contrato e ignora campos desconhecidos', () {
      final version = PublishedVersion.tryParse(
        jsonEncode({...versionJson(), 'novo': true}),
      )!;
      expect(version.version, const AppVersion(1, 2, 0));
      expect(version.notes, ['Avisa quando existe uma versão nova.']);
      expect(version.minAndroidSdk, 24);
      expect(version.size, 57671680);
      expect(version.sha256, 'a' * 64);
    });

    test('recusa o que foge do contrato', () {
      final apk = versionJson()['apk']! as Map<String, Object?>;
      final invalid = <String, Map<String, Object?>>{
        'outro schema': {...versionJson(), 'schema': 2},
        'sem versão': versionJson()..remove('version'),
        'versão inválida': {...versionJson(), 'version': '1.2'},
        'sem arquivo': versionJson()..remove('apk'),
        'tamanho zero': {
          ...versionJson(),
          'apk': {...apk, 'size': 0},
        },
        'grande demais': {
          ...versionJson(),
          'apk': {...apk, 'size': 200 * 1024 * 1024 + 1},
        },
        'sha curto': {
          ...versionJson(),
          'apk': {...apk, 'sha256': 'abc'},
        },
        for (final url in [
          'http://github.com/Noobs-Corp-Labs/Vet_Plus_Mobile/releases/download/1.2.0/a.apk',
          'https://github.com.exemplo.com/Noobs-Corp-Labs/Vet_Plus_Mobile/releases/download/a.apk',
          'https://github.com/outro/Vet_Plus_Mobile/releases/download/1.2.0/a.apk',
          'https://github.com/Noobs-Corp-Labs/Vet_Plus_Mobile/releases/download/../../../../outro/a.apk',
          'https://a@github.com/Noobs-Corp-Labs/Vet_Plus_Mobile/releases/download/a.apk',
        ])
          url: {
            ...versionJson(),
            'apk': {...apk, 'url': url},
          },
      };
      for (final MapEntry(:key, :value) in invalid.entries) {
        expect(
          PublishedVersion.tryParse(jsonEncode(value)),
          isNull,
          reason: key,
        );
      }
      expect(PublishedVersion.tryParse('<html>'), isNull);
      expect(PublishedVersion.tryParse('[]'), isNull);
    });
  });
}
