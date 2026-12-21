import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/models/herd.dart';
import 'package:vet_plus/providers/herd_export_provider.dart';

import 'support/herd_fakes.dart';
import 'support/herd_samples.dart';

void main() {
  final now = DateTime(2026, 12, 19, 15);
  late HerdTestHarness harness;
  late HerdExportProvider provider;

  setUp(() async {
    final device = FakeDevice('ra', ana)
      ..create('estrela', DateTime(2026, 11, 1))
      ..create('lua', DateTime(2026, 11, 1))
      ..edit('lua', AnimalField.status, 'Gravida', DateTime(2026, 12, 13, 8))
      ..addEvent('e1', 'estrela', DateTime(2026, 12, 2));
    harness = HerdTestHarness()..repository.snapshot = device.snapshot;
    provider = HerdExportProvider(
      harness.services,
      farm.id,
      () => now,
    );
    await provider.load();
  });

  Future<bool> export([
    ExportDestination destination = ExportDestination.device,
  ]) => provider.export(destination, 'senha-do-arquivo');

  test('completo: já vem selecionado e registra a data', () async {
    expect(provider.partial, isFalse);
    expect(await export(), isTrue);
    expect(harness.codec.encoded!.isPartial, isFalse);
    expect(harness.files.savedNames, ['vet-plus-2026-12-19.vtp']);
    expect(harness.repository.exportedAt, now);
  });

  test('cancelar não muda a data nem mostra erro', () async {
    harness.files.delivers = false;
    expect(await export(ExportDestination.otherApp), isFalse);
    expect(harness.files.sharedNames, hasLength(1));
    expect(harness.repository.exportedAt, isNull);
    expect(provider.error, isNull);
  });

  test('parcial não muda a data da última exportação', () async {
    provider
      ..setPartial(true)
      ..setPeriod(ExportPeriod.week);
    expect(provider.selection!.animals.map((a) => a.id), ['lua']);
    expect(await export(), isTrue);
    expect(harness.codec.encoded!.isPartial, isTrue);
    expect(harness.files.savedNames, ['vet-plus-parcial-2026-12-19.vtp']);
    expect(harness.repository.exportedAt, isNull);
  });

  test('recorte vazio ou incompleto não gera arquivo', () async {
    provider.setPartial(true);
    expect(provider.scopeProblem, 'Escolha um período ou alguns animais.');
    expect(await export(), isFalse);

    provider
      ..setPeriod(ExportPeriod.week)
      ..setAnimals({'estrela'});
    expect(provider.scopeProblem, contains('Não há mudanças nem eventos'));
    expect(await export(), isFalse);

    provider.setPeriod(ExportPeriod.custom);
    expect(provider.scopeProblem, 'Escolha as duas datas do período.');
    provider
      ..setCustomFrom(DateTime(2026, 12, 5))
      ..setCustomTo(DateTime(2026, 12, 1));
    expect(provider.scopeProblem, contains('não pode ser anterior'));
    expect(harness.codec.encoded, isNull);
  });

  test('este mês e animais escolhidos se combinam', () {
    provider
      ..setPartial(true)
      ..setPeriod(ExportPeriod.month)
      ..setAnimals({'estrela'});
    expect(provider.scopeProblem, isNull);
    expect(provider.selection!.animals.single.id, 'estrela');
    expect(provider.selection!.events.single.id, 'e1');
    expect(provider.selection!.scope!.from, DateTime(2026, 12));
  });
}
