import '../models/farm.dart';
import 'count_text.dart';
import 'plain_text.dart';

/// Em ordem alfabética; com o mesmo nome, sempre na mesma ordem.
List<Farm> sortedFarms(Iterable<Farm> farms) {
  final names = {for (final farm in farms) farm: plainText(farm.name)};
  return farms.toList()..sort((a, b) {
    final byName = names[a]!.compareTo(names[b]!);
    return byName != 0 ? byName : a.id.compareTo(b.id);
  });
}

/// Nome de cada fazenda para escolher ou separar, por id.
///
/// As que têm o mesmo nome ganham quem as criou e, se ainda assim forem iguais,
/// um número.
Map<String, String> farmNames(List<Farm> farms) {
  final names = {for (final farm in farms) farm.id: farm.name};
  void addWhereRepeated(String? Function(Farm farm, int position) detail) {
    final seen = <String, List<Farm>>{};
    for (final farm in farms) {
      seen.putIfAbsent(plainText(names[farm.id]!), () => []).add(farm);
    }
    for (final same in seen.values.where((group) => group.length > 1)) {
      for (final (index, farm) in same.indexed) {
        if (detail(farm, index + 1) case final text?) {
          names[farm.id] = '${names[farm.id]} ($text)';
        }
      }
    }
  }

  addWhereRepeated((farm, _) {
    final creator = farm.createdBy;
    return creator == null ? null : 'de ${creator.name}';
  });
  addWhereRepeated((_, position) => '$position');
  return names;
}

/// O nome da única fazenda, ou quantas são.
String farmsText(List<Farm> farms) => switch (farms) {
  [] => '',
  [final farm] => farm.name,
  _ => countText(farms.length, 'fazenda', 'fazendas'),
};
