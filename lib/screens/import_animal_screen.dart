import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/models/herd.dart';
import 'package:vet_plus/models/merge_plan.dart';
import 'package:vet_plus/providers/herd_import_provider.dart';
import 'package:vet_plus/utils/date_text.dart';
import 'package:vet_plus/utils/herd_field_text.dart';

/// Diferenças de um animal entre o aparelho e o arquivo, campo a campo.
///
/// Os conflitos são decididos aqui; a escolha vale na hora e só é gravada ao
/// confirmar a importação.
class ImportAnimalScreen extends StatelessWidget {
  const ImportAnimalScreen({
    required this.change,
    required this.provider,
    super.key,
  });

  final AnimalChange change;
  final HerdImportProvider provider;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(change.local.name)),
    body: SafeArea(
      child: ListenableBuilder(
        listenable: provider,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Os conflitos primeiro: são os que esperam uma decisão.
            for (final diff in change.conflicts) _buildConflict(context, diff),
            for (final diff in change.diffs)
              if (diff.outcome != FieldOutcome.conflict)
                _buildResolved(context, diff),
          ],
        ),
      ),
    ),
  );

  Widget _buildConflict(BuildContext context, FieldDiff diff) => _FieldCard(
    title: diff.field.label,
    note: 'Mudou nos dois lados. Escolha qual valor fica.',
    icon: Icons.call_split,
    child: RadioGroup<bool>(
      groupValue: provider.takesFile(change.id, diff),
      onChanged: (value) =>
          provider.choose(change.id, diff.field, takeFile: value ?? false),
      child: Column(
        children: [
          RadioListTile<bool>(
            key: Key('conflict-${diff.field.key}-local'),
            contentPadding: EdgeInsets.zero,
            value: false,
            title: Text(_text(diff.field, diff.localValue)),
            subtitle: Text(
              _origin('Seu valor', diff.localStamp, newer: !diff.fileIsNewer),
            ),
          ),
          RadioListTile<bool>(
            key: Key('conflict-${diff.field.key}-file'),
            contentPadding: EdgeInsets.zero,
            value: true,
            title: Text(_text(diff.field, diff.fileValue)),
            subtitle: Text(
              _origin(
                'Valor do arquivo',
                diff.fileStamp,
                newer: diff.fileIsNewer,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildResolved(BuildContext context, FieldDiff diff) {
    final fromFile = diff.outcome == FieldOutcome.takeFile;
    final local = _text(diff.field, diff.localValue);
    final file = _text(diff.field, diff.fileValue);
    return _FieldCard(
      title: diff.field.label,
      note: fromFile
          ? 'Será atualizado pelo arquivo.'
          : 'Seu valor é mais novo e fica.',
      icon: fromFile ? Icons.download_outlined : Icons.check,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            fromFile ? '$local → $file' : local,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 4),
          Text(
            fromFile
                ? _origin('Valor do arquivo', diff.fileStamp)
                : _origin('Seu valor', diff.localStamp),
          ),
          if (!fromFile) Text('No arquivo: $file'),
        ],
      ),
    );
  }

  String _text(AnimalField field, String? value) =>
      herdFieldText(field, value, provider.breedName);

  static String _origin(String side, FieldStamp stamp, {bool newer = false}) {
    final date = stamp.writtenAt;
    return [
      side,
      stamp.by.name,
      date == null ? 'sem data' : dayTimeText(date),
      if (newer) 'Mais recente',
    ].join(' · ');
  }
}

class _FieldCard extends StatelessWidget {
  const _FieldCard({
    required this.title,
    required this.note,
    required this.icon,
    required this.child,
  });

  final String title;
  final String note;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(icon, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text(note)),
            ],
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    ),
  );
}
