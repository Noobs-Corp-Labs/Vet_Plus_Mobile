/// Iniciais do nome da fazenda para o selo redondo do cabeçalho da lista.
///
/// Regra (data-model.md): trim, iniciais das duas primeiras palavras, uma letra
/// por palavra; nome vazio (ou só espaços) devolve string vazia.
String farmInitials(String farmName) {
  final words = farmName
      .trim()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .toList();

  if (words.isEmpty) {
    return '';
  }

  return words.take(2).map((word) => word[0].toUpperCase()).join();
}
