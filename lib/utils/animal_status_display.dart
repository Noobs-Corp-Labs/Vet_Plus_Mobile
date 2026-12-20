/// Rótulos de tela para os valores gravados de status do animal.
///
/// Os valores gravados (`_id` em `assets/data/animal_statuses.json`) NÃO mudam
/// (FR-013); este mapa apenas traduz o valor persistido para o rótulo exibido.
const Map<String, String> animalStatusLabels = {
  'Disponivel': 'Disponível',
  'Lactante': 'Lactante',
  'Gravida': 'Grávida',
  'Inseminada': 'Inseminada',
  'Fim da Vida': 'Fim da vida',
};

/// Status sem espaços nem maiúsculas, para as Keys: `fim-da-vida`.
String animalStatusSlug(String raw) => raw.toLowerCase().replaceAll(' ', '-');

/// Retorna o rótulo de exibição do status; desconhecidos caem no valor original.
String displayAnimalStatus(String raw) => animalStatusLabels[raw] ?? raw;
