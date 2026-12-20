import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:vet_plus/models/app_version.dart';
import 'package:vet_plus/providers/animal_provider.dart';
import 'package:vet_plus/providers/app_update_controller.dart';
import 'package:vet_plus/screens/animal_list_screen.dart';
import 'package:vet_plus/screens/herd_export_screen.dart';
import 'package:vet_plus/screens/herd_import_screen.dart';
import 'package:vet_plus/screens/profile_screen.dart';
import 'package:vet_plus/services/app_dependencies.dart';
import 'package:vet_plus/services/app_update/app_update.dart';

import 'support/app_pump.dart';
import 'support/herd_fakes.dart';
import 'support/update_fakes.dart';

void main() {
  late HerdTestHarness harness;
  late UpdateTestHarness update;
  late AppDependencies dependencies;

  setUp(() async {
    harness = HerdTestHarness();
    await harness.auth.loadInitial();
    update = UpdateTestHarness();
    dependencies = update.addTo(harness.dependencies);
    PackageInfo.setMockInitialValues(
      appName: 'Vet Plus',
      packageName: 'rau.otavio.vet_plus',
      version: '1.1.1',
      buildNumber: '6',
      buildSignature: '',
    );
  });

  Finder key(String name) => find.byKey(Key(name));

  Future<void> pumpList(WidgetTester tester) => pumpApp(
    tester,
    AnimalListScreen(
      provider: AnimalProvider(
        animals: dependencies.animals,
        breeds: dependencies.breeds,
      ),
      dependencies: dependencies,
    ),
  );

  Future<void> check(WidgetTester tester) async {
    unawaited(update.controller.check());
    await tester.pumpAndSettle();
  }

  /// Conclui o download, sem esperar o aviso de 3 segundos.
  Future<void> finishDownload(WidgetTester tester) async {
    update.downloader.finish();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  group('oferta', () {
    testWidgets('mostra versão, mudanças e tamanho, e nada baixa antes', (
      tester,
    ) async {
      await pumpList(tester);
      await check(tester);

      expect(textIn('update-offer', 'Versão 1.2.0 disponível'), findsOneWidget);
      expect(textIn('update-notes', 'versão nova'), findsOneWidget);
      expect(find.text('Download de 55 MB.'), findsOneWidget);
      expect(update.downloader.downloads, 0);
    });

    testWidgets('não aparece sem internet nem sem versão nova', (tester) async {
      await pumpList(tester);
      update.source.published = null;
      await check(tester);
      expect(key('update-offer'), findsNothing);

      update.source.published = publishedVersion('1.1.1');
      await check(tester);
      expect(key('update-offer'), findsNothing);
    });

    testWidgets('agora não vale até o dia seguinte', (tester) async {
      await pumpList(tester);
      await check(tester);
      await tester.tapKey('update-later');
      expect(update.preferences.declined?.version, const AppVersion(1, 2, 0));

      await check(tester);
      expect(key('update-offer'), findsNothing);
    });

    testWidgets('com outra tela aberta, espera a volta à lista', (
      tester,
    ) async {
      await pumpList(tester);
      await tester.tapKey('profile-open');
      await check(tester);
      expect(key('update-offer'), findsNothing);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(key('update-offer'), findsOneWidget);
    });

    testWidgets('um arquivo recebido vem antes', (tester) async {
      await update.controller.check();
      harness.files.initial = 'r.vtp';
      await harness.services.incoming.start();
      await pumpList(tester);

      expect(find.byType(HerdImportScreen), findsOneWidget);
      expect(key('update-offer'), findsNothing);
    });

    testWidgets('sugere exportar só a quem nunca exportou', (tester) async {
      await pumpList(tester);
      await check(tester);
      expect(key('update-export-hint'), findsOneWidget);
      await tester.tapKey('update-export');
      expect(find.byType(HerdExportScreen), findsOneWidget);

      await harness.repository.markExported(DateTime(2026, 12, 20));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(key('update-offer'), findsOneWidget);
      expect(key('update-export-hint'), findsNothing);
    });
  });

  group('atualização', () {
    testWidgets('baixa, avisa que vai fechar e instala', (tester) async {
      await pumpList(tester);
      await check(tester);
      await tester.tapKey('update-accept');
      update.downloader.onProgress(0.42);
      await tester.pump();
      expect(find.text('Baixando a versão 1.2.0: 42%'), findsOneWidget);

      await finishDownload(tester);
      expect(textIn('update-closing', 'vai fechar para atualizar'), findsOneWidget);
      expect(update.installer.installed, isEmpty);

      await tester.pump(const Duration(seconds: 3));
      expect(update.installer.installed, ['/cache/vet-plus.apk']);
    });

    testWidgets('cancelar o download não oferece de novo', (tester) async {
      await pumpList(tester);
      await check(tester);
      await tester.tapKey('update-accept');
      await tester.tapKey('update-cancel');

      expect(key('update-progress'), findsNothing);
      expect(key('update-offer'), findsNothing);
      expect(key('update-error'), findsNothing);
    });

    testWidgets('com outra tela aberta, a instalação espera a lista', (
      tester,
    ) async {
      await pumpList(tester);
      await check(tester);
      await tester.tapKey('update-accept');
      await tester.tapKey('profile-open');
      update.downloader.finish();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      expect(key('update-ready'), findsOneWidget);
      expect(update.installer.installed, isEmpty);

      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 4));
      expect(update.installer.installed, hasLength(1));
    });

    testWidgets('arquivo recebido durante o aviso adia a instalação', (
      tester,
    ) async {
      await harness.services.incoming.start();
      await pumpList(tester);
      await check(tester);
      await tester.tapKey('update-accept');
      await finishDownload(tester);

      harness.files.incomingController.add('r.vtp');
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 4));
      expect(find.byType(HerdImportScreen), findsOneWidget);
      expect(update.installer.installed, isEmpty);
      expect(update.controller.stage, UpdateStage.ready);
    });

    testWidgets('pede a autorização antes de baixar', (tester) async {
      update.installer
        ..allowed = false
        ..allows = false;
      await pumpList(tester);
      await check(tester);
      await tester.tapKey('update-accept');
      expect(textIn('update-permission', 'Permitir desta fonte'), findsOneWidget);

      await tester.tapKey('update-permission-open');
      expect(update.installer.permissionRequests, 1);
      expect(key('update-permission'), findsOneWidget);
      expect(update.downloader.downloads, 0);

      update.installer.allows = true;
      await tester.tapKey('update-permission-open');
      expect(key('update-permission'), findsNothing);
      expect(update.downloader.downloads, 1);
    });

    testWidgets('recusa no Android explica e permite tentar de novo', (
      tester,
    ) async {
      update.installer.error = UpdateError.refused;
      await pumpList(tester);
      await check(tester);
      await tester.tapKey('update-accept');
      await finishDownload(tester);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      expect(key('update-closing'), findsNothing);
      expect(textIn('update-error', 'continua na versão 1.1.1'), findsOneWidget);

      await tester.tap(key('update-retry'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(key('update-closing'), findsOneWidget);
      expect(update.downloader.downloads, 1);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      await tester.tapKey('update-dismiss');
      expect(key('update-error'), findsNothing);
      expect(key('update-offer'), findsNothing);
    });
  });

  group('perfil', () {
    Future<void> pumpProfile(WidgetTester tester) =>
        pumpApp(tester, ProfileScreen(dependencies: dependencies));

    testWidgets('informa que está em dia ou sem resposta', (tester) async {
      update.source.published = null;
      await update.controller.check();
      await pumpProfile(tester);
      expect(key('profile-update-status'), findsNothing);

      await tester.tapKey('profile-check-update');
      expect(find.textContaining('Não foi possível procurar'), findsOneWidget);

      update.source.published = publishedVersion('1.1.1');
      await tester.tapKey('profile-check-update');
      expect(find.text('Você já tem a versão mais nova.'), findsOneWidget);
    });

    testWidgets('oferece na hora uma versão recusada', (tester) async {
      await update.controller.check();
      await update.controller.decline();
      await pumpProfile(tester);
      await tester.tapKey('profile-check-update');
      await tester.tapKey('update-accept');
      expect(key('update-progress'), findsOneWidget);
      expect(key('profile-check-update'), findsNothing);
    });

    testWidgets('sem verificação no build, não mostra o botão', (tester) async {
      dependencies = harness.dependencies;
      await pumpProfile(tester);
      expect(key('profile-check-update'), findsNothing);
    });
  });
}
