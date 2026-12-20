import '../models/event.dart';

/// Tipos que a pessoa registra, na ordem dos botões.
///
/// `value` é o que fica gravado; `slug` compõe as Keys.
const registrableEventTypes = <({String value, String slug})>[
  (value: 'Nutricional', slug: 'nutricional'),
  (value: 'Reprodutivo', slug: 'reprodutivo'),
  (value: 'Saúde', slug: 'saude'),
  (value: 'Performance', slug: 'performance'),
  (value: generalEventType, slug: 'geral'),
];

/// Todos os tipos: os registráveis e o que o app cria ao mudar o status.
const eventTypes = <({String value, String slug})>[
  ...registrableEventTypes,
  (value: statusEventType, slug: 'status'),
];

const generalEventType = 'Geral';
