import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/discard_guard.dart';
import 'package:vet_plus/components/local_data_notice.dart';
import 'package:vet_plus/components/vet_form_stage_indicator.dart';
import 'package:vet_plus/components/vet_primary_button.dart';
import 'package:vet_plus/components/vet_text_field.dart';
import 'package:vet_plus/routes/app_navigation.dart';
import 'package:vet_plus/routes/incoming_file_opener.dart';
import 'package:vet_plus/screens/animal_list_screen.dart';
import 'package:vet_plus/screens/herd_import_screen.dart';
import 'package:vet_plus/services/app_dependencies.dart';

/// Etapa 2 do cadastro (mock 04): usuário criado, dados da fazenda. Com
/// [additional], cadastra outra fazenda, a partir do perfil (spec 012).
///
/// Contrato: `contracts/ui-keys.md` (`farm-stage`, `farm-created-user`,
/// `farm-name`, `farm-description`, `farm-description-counter`, `farm-submit`,
/// `farm-error`) e `contracts/local-auth.md` §1 (`completeFarm`).
///
/// O mock 04 pede limite de 100 caracteres no nome da fazenda e 500 na
/// descrição; ambos são aplicados via `maxLength` do [VetTextField]. O nome
/// continua exigindo "não vazio"; a descrição mantém o contador customizado
/// (`farm-description-counter`).
class FarmRegistrationScreen extends StatefulWidget {
  const FarmRegistrationScreen({
    required this.dependencies,
    required this.userName,
    this.additional = false,
    super.key,
  });

  final AppDependencies dependencies;
  final String userName;
  final bool additional;

  @override
  State<FarmRegistrationScreen> createState() => _FarmRegistrationScreenState();
}

class _FarmRegistrationScreenState extends State<FarmRegistrationScreen> {
  static const int _descriptionLimit = 500;
  static const int _nameLimit = 100;

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _descriptionController.addListener(_onDescriptionChanged);
  }

  @override
  void dispose() {
    _descriptionController.removeListener(_onDescriptionChanged);
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _onDescriptionChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _submit() async {
    if (_submitting) {
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);
    final description = _descriptionController.text.trim();
    final ok = await widget.dependencies.auth.completeFarm(
      name: _nameController.text,
      description: description.isEmpty ? null : description,
    );
    if (!mounted) {
      return;
    }
    setState(() => _submitting = false);
    if (!ok) {
      return;
    }
    if (widget.additional) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Fazenda cadastrada.')),
      );
    }
    AppNavigation.resetTo(
      context,
      AnimalListScreen(
        provider: widget.dependencies.createAnimalProvider(),
        dependencies: widget.dependencies,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.additional) {
      // A lista, por baixo, já abre os arquivos recebidos.
      return DiscardGuard(
        isDirty: () =>
            _nameController.text.trim().isNotEmpty ||
            _descriptionController.text.trim().isNotEmpty,
        child: _buildScaffold(context),
      );
    }
    return IncomingFileOpener(
      dependencies: widget.dependencies,
      child: _buildScaffold(context),
    );
  }

  Widget _buildScaffold(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.additional ? 'Cadastrar outra fazenda' : 'Cadastrar fazenda',
      ),
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  const LocalDataNotice(),
                  if (!widget.additional) ...[
                    const VetFormStageIndicator(
                      current: 2,
                      total: 2,
                      key: Key('farm-stage'),
                    ),
                    Text(
                      'Usuário criado: ${widget.userName}',
                      key: const Key('farm-created-user'),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  VetTextField(
                    key: const Key('farm-name'),
                    label: 'Nome da fazenda',
                    controller: _nameController,
                    maxLength: _nameLimit,
                    validator: _validateFarmName,
                  ),
                  VetTextField(
                    key: const Key('farm-description'),
                    label: 'Descrição',
                    controller: _descriptionController,
                    maxLines: 3,
                    maxLength: _descriptionLimit,
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      '${_descriptionController.text.length}/$_descriptionLimit',
                      key: const Key('farm-description-counter'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  VetPrimaryButton(
                    key: const Key('farm-submit'),
                    label: widget.additional
                        ? 'CADASTRAR FAZENDA'
                        : 'FINALIZAR CADASTRO',
                    onPressed: _submitting ? null : _submit,
                  ),
                  if (widget.dependencies.herd case final herd?
                      when !widget.additional)
                    TextButton(
                      key: const Key('farm-import'),
                      onPressed: _submitting
                          ? null
                          : () => AppNavigation.push<void>(
                              context,
                              HerdImportScreen(
                                dependencies: widget.dependencies,
                                services: herd,
                              ),
                            ),
                      child: const Text('Já tenho um arquivo do rebanho'),
                    ),
                  if (_submitting) ...[
                    const SizedBox(height: 12),
                    const Center(
                      child: SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  ],
                  if (widget.dependencies.auth.errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      widget.dependencies.auth.errorMessage!,
                      key: const Key('farm-error'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  static String? _validateFarmName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Informe o nome da fazenda.';
    }
    return null;
  }
}
