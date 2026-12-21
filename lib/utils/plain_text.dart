const Map<String, String> _diacritics = {
  'á': 'a',
  'à': 'a',
  'ã': 'a',
  'â': 'a',
  'ä': 'a',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'í': 'i',
  'ì': 'i',
  'î': 'i',
  'ï': 'i',
  'ó': 'o',
  'ò': 'o',
  'õ': 'o',
  'ô': 'o',
  'ö': 'o',
  'ú': 'u',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ç': 'c',
  'ñ': 'n',
};

/// [value] sem acentos, maiúsculas nem espaços nas pontas, para buscar e
/// ordenar.
String plainText(String value) {
  final buffer = StringBuffer();
  for (final char in value.trim().toLowerCase().split('')) {
    buffer.write(_diacritics[char] ?? char);
  }
  return buffer.toString();
}
