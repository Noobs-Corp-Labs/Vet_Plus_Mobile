import '../models/herd.dart';

/// Nome de [person], marcado quando é quem usa este aparelho.
String personLabel(Author person, Author? owner) =>
    person.id == owner?.id ? '${person.name} (você)' : person.name;
