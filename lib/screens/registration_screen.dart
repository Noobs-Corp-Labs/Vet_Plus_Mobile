import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/vet_primary_button.dart';
import 'package:vet_plus/components/vet_text_field.dart';
import 'package:vet_plus/components/vet_form_stage_indicator.dart';
import 'package:vet_plus/components/vet_password_field.dart';
import 'package:vet_plus/components/local_data_notice.dart';
import 'package:vet_plus/routes/app_navigation.dart';
import 'package:vet_plus/screens/farm_registration_screen.dart';
import 'package:vet_plus/services/app_dependencies.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';
import 'package:vet_plus/utils/form_validators.dart';

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({required this.dependencies, super.key});

  final AppDependencies dependencies;

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmationController = TextEditingController();
  final _recoveryController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmationController.dispose();
    _recoveryController.dispose();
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
    final ok = await widget.dependencies.auth.registerStage1(
      name: _nameController.text,
      email: _emailController.text,
      password: _passwordController.text,
      recoveryPhrase: _recoveryController.text,
    );
    if (!mounted) {
      return;
    }
    setState(() => _submitting = false);
    if (!ok) {
      return;
    }
    _passwordController.clear();
    _confirmationController.clear();
    _recoveryController.clear();
    AppNavigation.resetTo(
      context,
      FarmRegistrationScreen(
        dependencies: widget.dependencies,
        userName: _nameController.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scaffold = _buildScaffold(context);
    // Os componentes lêem `VetPlusTokens` via `Theme.of(context).extension` com
    // null-check. Em teste a tela é montada sob um MaterialApp sem o tema do
    // app, então injetamos os tokens só quando ausentes (tema real intocado).
    if (Theme.of(context).extension<VetPlusTokens>() != null) {
      return scaffold;
    }
    return Theme(data: VetPlusTheme.light, child: scaffold);
  }

  Widget _buildScaffold(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Criar conta'),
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
                  const VetFormStageIndicator(
                    current: 1,
                    total: 2,
                    key: Key('registration-stage'),
                  ),
                  VetTextField(
                    key: const Key('registration-name'),
                    label: 'Nome',
                    controller: _nameController,
                    validator: FormValidators.validateName,
                  ),
                  VetTextField(
                    key: const Key('registration-email'),
                    label: 'Email',
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    validator: FormValidators.validateEmail,
                  ),
                  VetPasswordField(
                    fieldKey: const Key('registration-password'),
                    label: 'Senha',
                    helperText: FormValidators.passwordHelp,
                    controller: _passwordController,
                    validator: FormValidators.validatePassword,
                  ),
                  VetPasswordField(
                    fieldKey: const Key('registration-confirm-password'),
                    label: 'Confirmar senha',
                    controller: _confirmationController,
                    validator: (value) =>
                        FormValidators.validatePasswordConfirmation(
                          value,
                          _passwordController.text,
                        ),
                  ),
                  VetPasswordField(
                    fieldKey: const Key('registration-recovery-word'),
                    label: 'Palavra de recuperação',
                    helperText: FormValidators.recoveryWordHelp,
                    controller: _recoveryController,
                    validator: FormValidators.validateRecoveryWord,
                  ),
                  AnimatedBuilder(
                    animation: widget.dependencies.auth,
                    builder: (context, _) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        VetPrimaryButton(
                          label: 'CONTINUAR',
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
                            key: const Key('registration-error'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
