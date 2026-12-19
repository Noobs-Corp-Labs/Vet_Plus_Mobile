import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/local_data_notice.dart';
import 'package:vet_plus/components/vet_password_field.dart';
import 'package:vet_plus/components/vet_primary_button.dart';
import 'package:vet_plus/components/vet_text_field.dart';
import 'package:vet_plus/models/auth_state.dart';
import 'package:vet_plus/routes/app_navigation.dart';
import 'package:vet_plus/screens/home_screen.dart';
import 'package:vet_plus/services/app_dependencies.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';
import 'package:vet_plus/utils/form_validators.dart';

/// Tela de migração (FR-015): perfil gravado pela versão anterior, sem senha.
///
/// Na primeira abertura após a atualização, a pessoa define senha, palavra de
/// recuperação e o nome da fazenda do perfil — dados existentes são
/// preservados. Contrato: `contracts/ui-keys.md` (`migration-password`,
/// `migration-confirm`, `migration-recovery-word`, `migration-farm-name`,
/// `migration-submit`, `migration-error`) e `contracts/local-auth.md` §1
/// (`completeMigration`).
///
/// **Decisão do usuário (clarify)**: a tela ganha o campo "Nome da fazenda"
/// porque perfis da versão anterior não têm fazenda gravada e a migração
/// vincula animais e eventos existentes à fazenda do perfil (FR-015/SC-010).
class DefinePasswordScreen extends StatefulWidget {
  const DefinePasswordScreen({required this.dependencies, super.key});

  final AppDependencies dependencies;

  @override
  State<DefinePasswordScreen> createState() => _DefinePasswordScreenState();
}

class _DefinePasswordScreenState extends State<DefinePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _recoveryController = TextEditingController();
  final _farmNameController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    _recoveryController.dispose();
    _farmNameController.dispose();
    super.dispose();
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
    final farmName = _farmNameController.text.trim();
    final ok = await widget.dependencies.auth.completeMigration(
      password: _passwordController.text,
      recoveryPhrase: _recoveryController.text,
      farmName: farmName,
    );
    if (!mounted) {
      return;
    }
    setState(() => _submitting = false);
    if (!ok) {
      return;
    }
    AppNavigation.resetTo(
      context,
      HomeScreen(
        dependencies: widget.dependencies,
        status: SessionStatus.bloqueado,
        profileName: widget.dependencies.auth.profileName,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scaffold = _buildScaffold(context);
    // Mesmo raciocínio de `registration_screen.dart`: em teste a tela pode ser
    // montada sob um MaterialApp sem o tema do app; injeta os tokens só quando
    // ausentes.
    if (Theme.of(context).extension<VetPlusTokens>() != null) {
      return scaffold;
    }
    return Theme(data: VetPlusTheme.light, child: scaffold);
  }

  Widget _buildScaffold(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Defina sua senha'),
      leading: IconButton(
        onPressed: () => AppNavigation.pop(context),
        icon: const Icon(Icons.arrow_back),
        tooltip: 'Voltar',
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
                spacing: 16,
                children: [
                  const LocalDataNotice(),
                  VetPasswordField(
                    fieldKey: const Key('migration-password'),
                    label: 'Senha',
                    helperText: FormValidators.passwordHelp,
                    controller: _passwordController,
                    validator: FormValidators.validatePassword,
                  ),
                  VetPasswordField(
                    fieldKey: const Key('migration-confirm'),
                    label: 'Confirmar senha',
                    controller: _confirmController,
                    validator: (value) =>
                        FormValidators.validatePasswordConfirmation(
                          value,
                          _passwordController.text,
                        ),
                  ),
                  VetPasswordField(
                    fieldKey: const Key('migration-recovery-word'),
                    label: 'Palavra de recuperação',
                    helperText: FormValidators.recoveryWordHelp,
                    controller: _recoveryController,
                    validator: FormValidators.validateRecoveryWord,
                  ),
                  VetTextField(
                    key: const Key('migration-farm-name'),
                    label: 'Nome da fazenda',
                    controller: _farmNameController,
                    validator: _validateFarmName,
                  ),
                  VetPrimaryButton(
                    key: const Key('migration-submit'),
                    label: 'SALVAR',
                    onPressed: _submitting ? null : _submit,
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
                      key: const Key('migration-error'),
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
