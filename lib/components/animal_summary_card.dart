import 'package:material_ui/material_ui.dart';

import '../models/animal.dart';
import '../theme/vet_plus_theme.dart';
import 'status_chip.dart';

/// Cartão-resumo do animal usado na lista (mock 06).
///
/// Contrato: `specs/004-mobile-visual-foundation/contracts/ui-components.md` §10.
///
/// Decisão de implementação: `statusLabel` **não** é parâmetro. O contrato o
/// listava porque o card ainda recebia um modelo cru; com o modelo real
/// ([Animal]) a derivação usa a mesma fonte de verdade do [StatusChip]
/// (`displayAnimalStatus`), removendo a chance de rótulo divergente entre o
/// chip e o card. `animal` é tipado como [Animal] (o contrato dizia `dynamic`).
class AnimalSummaryCard extends StatelessWidget {
  const AnimalSummaryCard({required this.animal, super.key});

  final Animal animal;

  @override
  Widget build(BuildContext context) {
    final tokens = _tokensOf(context);
    final textTheme = Theme.of(context).textTheme;
    final initial = animal.name.isEmpty
        ? ''
        : animal.name.characters.first.toUpperCase();

    return Container(
      key: key ?? const Key('animal-summary-card'),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(tokens.radiusCard),
      ),
      padding: EdgeInsets.all(tokens.spacingMd),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Largura disponível descontando a ampliação da fonte: em tela
          // estreita ou com fonte grande, o selo desce para baixo do nome.
          final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
          final identity = _buildIdentity(tokens, textTheme, initial);
          final seal = _buildSeal(tokens, textTheme);
          if (constraints.maxWidth / textScale < _minSideBySideWidth) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                identity,
                SizedBox(height: tokens.spacingMd),
                seal,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(child: identity),
              SizedBox(width: tokens.spacingMd),
              SizedBox(width: constraints.maxWidth * 0.38, child: seal),
            ],
          );
        },
      ),
    );
  }

  /// Largura mínima (em dp, com fonte normal) para nome e selo lado a lado.
  static const double _minSideBySideWidth = 300;

  Widget _buildIdentity(
    VetPlusTokens tokens,
    TextTheme textTheme,
    String initial,
  ) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Container(
        width: 56,
        height: 56,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: tokens.avatarBackground,
          borderRadius: BorderRadius.circular(tokens.radiusAvatar),
        ),
        child: Text(
          initial,
          style: textTheme.titleLarge?.copyWith(
            color: tokens.secondaryAction,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      SizedBox(width: tokens.spacingMd),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              animal.name,
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: tokens.spacingSm),
            // Reduz em vez de estourar quando o rótulo não cabe.
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: StatusChip(statusId: animal.status),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _buildSeal(VetPlusTokens tokens, TextTheme textTheme) => Container(
    padding: EdgeInsets.all(tokens.spacingSm),
    decoration: BoxDecoration(
      color: tokens.sealBackground,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          animal.breed.name,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: tokens.sealForeground),
        ),
        SizedBox(height: tokens.spacingXs),
        // Brinco sempre em uma linha: códigos longos diminuem a fonte.
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Nº ${animal.earTag ?? '—'}',
            style: textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: tokens.sealForeground,
            ),
          ),
        ),
        SizedBox(height: tokens.spacingXs),
        Text(
          _formatDate(animal.birthDate),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: tokens.sealForeground),
        ),
      ],
    ),
  );

  /// `dd/mm/aaaa` com `padLeft`, no mesmo estilo de data do restante do app.
  static String _formatDate(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/'
      '${value.month.toString().padLeft(2, '0')}/${value.year.toString().padLeft(4, '0')}';
}

/// Tokens do tema corrente, com fallback para o tema do app quando o host monta
/// o widget sem [VetPlusTokens] (mesmo padrão de `status_chip.dart`).
VetPlusTokens _tokensOf(BuildContext context) =>
    Theme.of(context).extension<VetPlusTokens>() ??
    VetPlusTheme.light.extension<VetPlusTokens>()!;
