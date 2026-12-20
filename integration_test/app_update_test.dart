import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/app_robot.dart';

const _url = String.fromEnvironment('VET_PLUS_UPDATE_URL');

/// Oferta de versão nova no app real, com um servidor dentro do teste. Nada é
/// instalado: a instalação encerraria o teste.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'oferece a versão nova, aceita "agora não" e oferece pelo perfil',
    (tester) async {
      final server = await HttpServer.bind(
        InternetAddress.loopbackIPv4,
        Uri.parse(_url).port,
      );
      addTearDown(() => server.close(force: true));
      server.listen((request) async {
        request.response.write(
          jsonEncode({
            'schema': 1,
            'version': '999.0.0',
            'published_at': '2026-12-20T14:00:00Z',
            'notes': ['Novidade do teste.'],
            'min_android_sdk': 24,
            'apk': {
              'url': '$_url.apk',
              'size': 1024,
              'sha256': 'a' * 64,
            },
          }),
        );
        await request.response.close();
      });

      await startCleanApp(tester);
      await tester.tapKey('home-cadastrar');
      await tester.typeIn('registration-name', 'Ana Teste');
      await tester.typeIn('registration-email', 'ana@example.com');
      await tester.typeIn('registration-password', 'Senha123');
      await tester.typeIn('registration-confirm-password', 'Senha123');
      await tester.typeIn('registration-recovery-word', 'girassol');
      await tester.tapOn(find.text('CONTINUAR'));
      await tester.typeIn('farm-name', 'Fazenda Teste');
      await tester.tapKey('farm-submit');

      await tester.waitFor(find.text('Versão 999.0.0 disponível'));
      expect(find.text('• Novidade do teste.'), findsOneWidget);
      expect(find.byKey(const Key('update-export-hint')), findsOneWidget);
      await tester.tapKey('update-later');

      await tester.tapKey('profile-open');
      await tester.tapKey('profile-check-update');
      await tester.tapKey('update-accept');
      // App recém-instalado: o Android ainda não autorizou.
      await tester.waitFor(find.byKey(const Key('update-permission')));
      await tester.tapKey('update-permission-later');
      await tester.waitFor(find.byKey(const Key('profile-check-update')));
    },
    skip: _url.isEmpty,
  );
}
