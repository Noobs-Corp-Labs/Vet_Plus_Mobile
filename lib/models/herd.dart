import 'dart:math';

import 'breed.dart';

/// Quem registrou ou editou. Nunca inclui o e-mail (FR-003 da spec 009).
class Author {
  const Author({required this.id, required this.name});

  final String id;
  final String name;

  @override
  bool operator ==(Object other) =>
      other is Author && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);
}

/// Participação de [author] em um registro; [at] é a mais recente conhecida.
class Authorship {
  const Authorship(this.author, [this.at]);

  final Author author;
  final DateTime? at;

  /// Uma por pessoa, com o nome do registro mais recente.
  static Map<String, Authorship> newestByPerson(Iterable<Authorship> items) {
    final newest = <String, Authorship>{};
    for (final item in items) {
      final current = newest[item.author.id];
      if (current == null ||
          (item.at != null &&
              (current.at == null || item.at!.isAfter(current.at!)))) {
        newest[item.author.id] = item;
      }
    }
    return newest;
  }
}

/// Campos do animal que são comparados um a um na junção dos rebanhos.
enum AnimalField {
  name('name', 'Nome'),
  status('status', 'Status'),
  earTag('ear_tag', 'Código de orelha'),
  breedId('breed_id', 'Raça'),
  birthDate('birth_date', 'Nascimento'),
  description('description', 'Descrição');

  const AnimalField(this.key, this.label);

  /// Nome no Firestore e no arquivo.
  final String key;
  final String label;
}

/// Carimbo de um campo: quem mudou, quando e em qual cópia do app.
///
/// [replica] e [number] identificam a mudança e dizem quem já a viu; a data só
/// serve para sugerir a mais recente. Ver `data-model.md` da spec 009.
class FieldStamp {
  const FieldStamp({
    required this.replica,
    required this.number,
    required this.by,
    this.at,
    this.resolvedAt,
  });

  final String replica;
  final int number;

  /// Milissegundos UTC; `null` em dados gravados antes da 1.1.0.
  final int? at;
  final Author by;

  /// Quando a mudança foi escolhida em um conflito, se foi.
  final int? resolvedAt;

  /// Data que vale para o recorte por período.
  DateTime? get changedAt {
    final value = resolvedAt ?? at;
    return value == null ? null : DateTime.fromMillisecondsSinceEpoch(value);
  }

  DateTime? get writtenAt =>
      at == null ? null : DateTime.fromMillisecondsSinceEpoch(at!);

  bool sameChange(FieldStamp other) =>
      other.replica == replica && other.number == number;

  /// Ordem total, igual em todos os aparelhos: positivo se este for o mais
  /// recente.
  int compareRecency(FieldStamp other) {
    final byDate = (at ?? -1).compareTo(other.at ?? -1);
    if (byDate != 0) {
      return byDate;
    }
    final byReplica = replica.compareTo(other.replica);
    return byReplica != 0 ? byReplica : number.compareTo(other.number);
  }
}

/// Números de mudança já vistos de cada cópia do app (`known`).
///
/// Guarda o maior número sem lacunas e, à parte, os avulsos que chegam por
/// arquivos parciais.
class SeenNumbers {
  const SeenNumbers._(this._max, this._extra);

  static const SeenNumbers empty = SeenNumbers._({}, {});

  factory SeenNumbers(
    Map<String, int> max, [
    Map<String, Set<int>> extra = const {},
  ]) {
    final newMax = Map.of(max);
    final newExtra = <String, Set<int>>{};
    for (final MapEntry(key: replica, value: numbers) in extra.entries) {
      var top = newMax[replica] ?? -1;
      final rest = numbers.where((number) => number > top).toSet();
      while (rest.remove(top + 1)) {
        top++;
      }
      if (top >= 0) {
        newMax[replica] = top;
      }
      if (rest.isNotEmpty) {
        newExtra[replica] = rest;
      }
    }
    return SeenNumbers._(Map.unmodifiable(newMax), Map.unmodifiable(newExtra));
  }

  final Map<String, int> _max;
  final Map<String, Set<int>> _extra;

  Iterable<String> get replicas => {..._max.keys, ..._extra.keys};

  /// Maior número sem lacunas de [replica]; `-1` se nada foi visto.
  int maxOf(String replica) => _max[replica] ?? -1;

  Set<int> extraOf(String replica) => _extra[replica] ?? const {};

  bool sees(FieldStamp stamp) =>
      stamp.number <= maxOf(stamp.replica) ||
      extraOf(stamp.replica).contains(stamp.number);

  SeenNumbers union(SeenNumbers other) => SeenNumbers(
    {
      for (final replica in {..._max.keys, ...other._max.keys})
        replica: max(maxOf(replica), other.maxOf(replica)),
    },
    {
      for (final replica in {..._extra.keys, ...other._extra.keys})
        replica: {...extraOf(replica), ...other.extraOf(replica)},
    },
  );

  SeenNumbers withStamps(Iterable<FieldStamp> stamps) {
    final extra = {
      for (final key in _extra.keys) key: {..._extra[key]!},
    };
    for (final stamp in stamps) {
      extra.putIfAbsent(stamp.replica, () => {}).add(stamp.number);
    }
    return SeenNumbers(_max, extra);
  }
}

class HerdFarm {
  const HerdFarm({
    required this.id,
    required this.name,
    this.description,
    this.createdBy,
  });

  /// Também identifica o rebanho em todos os aparelhos (FR-014).
  final String id;
  final String name;
  final String? description;

  /// `null` quando não se sabe quem cadastrou.
  final Author? createdBy;
}

/// Animal como valores de texto comparáveis: nascimento em `aaaa-mm-dd`,
/// brinco ausente como `null`.
class HerdAnimal {
  HerdAnimal({
    required this.id,
    required Map<AnimalField, String?> values,
    required Map<AnimalField, FieldStamp> stamps,
  }) : values = Map.unmodifiable(values),
       stamps = Map.unmodifiable(stamps),
       assert(AnimalField.values.every(stamps.containsKey), 'Falta carimbo.');

  final String id;
  final Map<AnimalField, String?> values;
  final Map<AnimalField, FieldStamp> stamps;

  String get name => values[AnimalField.name] ?? '';
  String? get earTag => values[AnimalField.earTag];
}

class HerdEvent {
  const HerdEvent({
    required this.id,
    required this.animalId,
    required this.type,
    required this.description,
    required this.eventDate,
    required this.author,
    this.createdAt,
    this.statusFrom,
    this.statusTo,
  });

  final String id;
  final String animalId;
  final String type;
  final String description;

  /// Data e hora locais, sem fuso (research D10).
  final DateTime eventDate;
  final DateTime? createdAt;
  final Author author;
  final String? statusFrom;
  final String? statusTo;
}

/// Recorte da exportação parcial. Dias locais, incluindo os dois extremos.
class ExportScope {
  const ExportScope({this.from, this.to, this.animalIds});

  final DateTime? from;
  final DateTime? to;

  /// `null` significa todos.
  final Set<String>? animalIds;

  bool get hasPeriod => from != null || to != null;

  bool includesDay(DateTime? value) {
    if (value == null) {
      return false;
    }
    final day = DateTime(value.year, value.month, value.day);
    final first = from;
    final last = to;
    return (first == null ||
            !day.isBefore(DateTime(first.year, first.month, first.day))) &&
        (last == null ||
            !day.isAfter(DateTime(last.year, last.month, last.day)));
  }
}

/// Rebanho completo, ou o recorte levado por um arquivo parcial.
class HerdSnapshot {
  const HerdSnapshot({
    required this.farm,
    required this.known,
    required this.animals,
    required this.events,
    this.scope,
    this.exportedAt,
    this.breeds = const [],
  });

  final HerdFarm farm;
  final SeenNumbers known;
  final List<HerdAnimal> animals;
  final List<HerdEvent> events;

  /// `null` no rebanho completo.
  final ExportScope? scope;

  /// Preenchido quando veio de um arquivo.
  final DateTime? exportedAt;

  /// Raças completas usadas pelos animais exportados. Só o arquivo preenche.
  final List<Breed> breeds;

  bool get isPartial => scope != null;
}
