import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/local_data_notice.dart';
import 'package:vet_plus/providers/user_registration_provider.dart';
import 'package:vet_plus/routes/app_navigation.dart';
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
  Widget build(BuildContext context) => Scaffold(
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
                  TextFormField(
                    key: const Key('registration-name'),
                    controller: _nameController,
                    decoration: const InputDecoration(labelText: 'Nome'),
                    textCapitalization: TextCapitalization.words,
                    validator: FormValidators.validateName,
                  ),
                  TextFormField(
                    key: const Key('registration-email'),
                    controller: _emailController,
                    decoration: const InputDecoration(labelText: 'Email'),
                    keyboardType: TextInputType.emailAddress,
                    validator: FormValidators.validateEmail,
                  ),
                  TextFormField(
                    key: const Key('registration-password'),
                    controller: _passwordController,
                    decoration: const InputDecoration(labelText: 'Senha'),
                    obscureText: true,
                    validator: FormValidators.validatePassword,
                  ),
                  TextFormField(
                    key: const Key('registration-confirm-password'),
                    controller: _confirmationController,
                    decoration: const InputDecoration(
                      labelText: 'Confirmar senha',
                    ),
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
                        SizedBox(
                          height: 52,
                          child: ElevatedButton(
                            onPressed: widget.provider.isSubmitting
                                ? null
                                : _submit,
                            child: widget.provider.isSubmitting
                                ? const CircularProgressIndicator()
                                : const Text('CRIAR CONTA'),
                          ),
                        ),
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
                  OutlinedButton(
                    onPressed: () => AppNavigation.pop(context),
                    child: const Text('CANCELAR'),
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
