import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/vet_primary_button.dart';
import 'package:vet_plus/components/vet_secondary_button.dart';
import 'package:vet_plus/components/vet_text_field.dart';
import 'package:vet_plus/components/local_data_notice.dart';
import 'package:vet_plus/providers/user_registration_provider.dart';
import 'package:vet_plus/routes/app_navigation.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';
import 'package:vet_plus/utils/form_validators.dart';

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({required this.provider, super.key});

  final UserRegistrationProvider provider;

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmationController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    FocusScope.of(context).unfocus();
    await widget.provider.register(
      name: _nameController.text,
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (widget.provider.isSuccess) {
      _passwordController.clear();
      _confirmationController.clear();
    }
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
                children: [
                  const LocalDataNotice(),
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
                  VetTextField(
                    key: const Key('registration-password'),
                    label: 'Senha',
                    controller: _passwordController,
                    obscureText: true,
                    validator: FormValidators.validatePassword,
                  ),
                  VetTextField(
                    key: const Key('registration-confirm-password'),
                    label: 'Confirmar senha',
                    controller: _confirmationController,
                    obscureText: true,
                    validator: (value) =>
                        FormValidators.validatePasswordConfirmation(
                          value,
                          _passwordController.text,
                        ),
                  ),
                  const SizedBox(height: 20),
                  AnimatedBuilder(
                    animation: widget.provider,
                    builder: (context, _) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        VetPrimaryButton(
                          label: 'CRIAR CONTA',
                          onPressed: widget.provider.isSubmitting
                              ? null
                              : _submit,
                        ),
                        if (widget.provider.isSubmitting) ...[
                          const SizedBox(height: 12),
                          const Center(
                            child: SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        ],
                        if (widget.provider.errorMessage != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            widget.provider.errorMessage!,
                            key: const Key('registration-error'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ],
                        if (widget.provider.isSuccess) ...[
                          const SizedBox(height: 12),
                          const Text(
                            'Cadastro realizado com sucesso.',
                            textAlign: TextAlign.center,
                          ),
                          const Text(
                            'Acesso demonstrativo; nenhuma sessão foi iniciada.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  VetSecondaryButton(
                    label: 'CANCELAR',
                    onPressed: () => AppNavigation.pop(context),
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
