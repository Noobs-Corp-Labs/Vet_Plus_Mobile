import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/animal_filters.dart';
import '../providers/animal_provider.dart';
import '../theme/vet_plus_theme.dart';
import '../utils/animal_status_display.dart';
import '../utils/count_text.dart';
import '../utils/person_label.dart';
import 'vet_primary_button.dart';

/// Abre os filtros da lista de animais. Fechar sem tocar em "VER N ANIMAIS"
/// mantém os que já valiam.
///
/// Contrato: `specs/012-multiple-farms/contracts/ui.md`.
Future<void> showAnimalFilterSheet(
  BuildContext context,
  AnimalProvider provider,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: Theme.of(context).colorScheme.surface,
  builder: (_) => AnimalFilterSheet(provider: provider),
);

class AnimalFilterSheet extends StatefulWidget {
  const AnimalFilterSheet({required this.provider, super.key});

  final AnimalProvider provider;

  @override
  State<AnimalFilterSheet> createState() => _AnimalFilterSheetState();
}

class _AnimalFilterSheetState extends State<AnimalFilterSheet> {
  late AnimalFilters _draft = widget.provider.filters;

  @override
  void initState() {
    super.initState();
    unawaited(widget.provider.loadPeople());
  }

  void _change(AnimalFilters value) => setState(() => _draft = value);

  void _apply() {
    widget.provider.filters = _draft;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = VetPlusTokens.of(context);
    return ListenableBuilder(
      listenable: widget.provider,
      builder: (context, _) {
        final provider = widget.provider;
        final count = provider.countWith(_draft);
        return Padding(
          key: const Key('filter-sheet'),
          // O `useSafeArea` do painel não cobre a barra de navegação.
          padding:
              EdgeInsets.all(tokens.spacingLg) +
              EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Filtros',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  TextButton(
                    key: const Key('filter-clear'),
                    onPressed: _draft.count == 0
                        ? null
                        : () => _change(const AnimalFilters()),
                    child: const Text('LIMPAR'),
                  ),
                ],
              ),
              // Só as opções rolam: o botão fica sempre à vista.
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (provider.farms.length > 1)
                        _Options(
                          title: 'Fazendas',
                          children: [
                            for (final farm in provider.farms)
                              _option(
                                'filter-farm-${farm.id}',
                                provider.farmLabels[farm.id]!,
                                selected: _draft.farmIds.contains(farm.id),
                                toggled: () => _draft.toggleFarm(farm.id),
                              ),
                          ],
                        ),
                      _Options(
                        title: 'Status',
                        children: [
                          for (final MapEntry(key: status, value: label)
                              in animalStatusLabels.entries)
                            _option(
                              'filter-status-${animalStatusSlug(status)}',
                              label,
                              selected: _draft.statuses.contains(status),
                              toggled: () => _draft.toggleStatus(status),
                              visual: tokens.statusVisual(status),
                            ),
                        ],
                      ),
                      ..._buildPeople(context),
                    ],
                  ),
                ),
              ),
              SizedBox(height: tokens.spacingMd),
              VetPrimaryButton(
                key: const Key('filter-apply'),
                label: count == 0
                    ? 'NENHUM ANIMAL'
                    : 'VER ${countText(count, 'ANIMAL', 'ANIMAIS')}',
                onPressed: _apply,
              ),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _buildPeople(BuildContext context) {
    final provider = widget.provider;
    if (provider.peopleError case final error?) {
      return [
        const _Title('Registros de'),
        Text(error, key: const Key('filter-people-error')),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            key: const Key('filter-people-retry'),
            onPressed: () => unawaited(provider.loadPeople()),
            child: const Text('TENTAR NOVAMENTE'),
          ),
        ),
      ];
    }
    if (provider.isLoadingPeople && provider.people.isEmpty) {
      return const [
        _Title('Registros de'),
        LinearProgressIndicator(semanticsLabel: 'Reunindo as pessoas'),
      ];
    }
    return [
      if (provider.people.length > 1)
        _Options(
          title: 'Registros de',
          children: [
            for (final person in provider.people)
              _option(
                'filter-person-${person.id}',
                personLabel(person, provider.owner),
                selected: _draft.personIds.contains(person.id),
                toggled: () => _draft.togglePerson(person.id),
              ),
          ],
        ),
    ];
  }

  Widget _option(
    String key,
    String label, {
    required bool selected,
    required AnimalFilters Function() toggled,
    StatusVisual? visual,
  }) => FilterChip(
    key: Key(key),
    label: Text(label),
    selected: selected,
    // Com cor própria (status): ponto da cor quando solto; fundo e texto da
    // cor, com o visto no lugar do ponto, quando marcado.
    avatar: visual == null
        ? null
        : Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: visual.dot,
              shape: BoxShape.circle,
            ),
          ),
    selectedColor: visual?.background,
    labelStyle: visual == null
        ? null
        : TextStyle(
            color: selected ? visual.text : null,
            fontWeight: selected ? FontWeight.w600 : null,
          ),
    checkmarkColor: visual?.text,
    side: visual == null
        ? null
        : BorderSide(color: visual.dot, width: selected ? 2 : 1),
    // Alvo de toque de pelo menos 48 dp (constituição V).
    materialTapTargetSize: MaterialTapTargetSize.padded,
    onSelected: (_) => _change(toggled()),
  );
}

class _Options extends StatelessWidget {
  const _Options({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _Title(title),
      Wrap(
        spacing: VetPlusTokens.of(context).spacingSm,
        children: children,
      ),
    ],
  );
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = VetPlusTokens.of(context);
    return Padding(
      padding: EdgeInsets.only(
        top: tokens.spacingMd,
        bottom: tokens.spacingXs,
      ),
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}
