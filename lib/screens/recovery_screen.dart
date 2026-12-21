import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/password_requirements.dart';
import 'package:vet_plus/components/vet_password_field.dart';
import 'package:vet_plus/components/vet_primary_button.dart';
import 'package:vet_plus/routes/app_navigation.dart';
import 'package:vet_plus/screens/login_screen.dart';
import 'package:vet_plus/services/app_dependencies.dart';
import 'package:vet_plus/utils/form_validators.dart';

/// Tela "Esqueci minha senha" (FR-017).
///
/// Sem servidor não existe recuperação por email: a pessoa informa a palavra de
/// recuperação definida no cadastro e, se ela conferir, escolhe uma nova senha
/// sem perder nenhum dado do aparelho.
///
/// Contrato: `specs/005-local-user-auth/contracts/ui-keys.md` (keys
/// `recovery-word`, `recovery-submit`, `recovery-new-password`,
/// `recovery-new-confirm`) e `contracts/local-auth.md` §1.
class RecoveryScreen extends StatefulWidget {
  const RecoveryScreen({required this.dependencies, super.key});

  final AppDependencies dependencies;

  @override
  State<RecoveryScreen> createState() => _RecoveryScreenState();
}

class _RecoveryScreenState extends State<RecoveryScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _wordController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

  /// `false` = fase 1 (palavra de recuperação); `true` = fase 2 (nova senha).
  bool _wordAccepted = false;
  bool _submitting = false;

  @override
  void dispose() {
    _wordController.dispose();
    _newPasswordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _confirmWord() async {
    if (_submitting) {
      return;
    }
    setState(() => _submitting = true);

    final accepted = await widget.dependencies.auth.beginPasswordRecovery(
      _wordController.text,
    );

    if (!mounted) {
      return;
    }
    if (accepted) {
      setState(() {
        _wordAccepted = true;
        _submitting = false;
      });
      return;
    }
    _wordController.clear();
    setState(() => _submitting = false);
  }

  Future<void> _saveNewPassword() async {
    if (_submitting) {
      return;
    }
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }
    setState(() => _submitting = true);

    final saved = await widget.dependencies.auth.resetPasswordWithRecoveryWord(
      _wordController.text,
      _newPasswordController.text,
    );

    if (!mounted) {
      return;
    }
    if (!saved) {
      _newPasswordController.clear();
      _confirmController.clear();
      setState(() => _submitting = false);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Senha alterada. Entre com a nova senha.')),
    );
    AppNavigation.pushReplacement(
      context,
      LoginScreen(dependencies: widget.dependencies),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.dependencies.auth,
      builder: (context, _) {
        final errorMessage = widget.dependencies.auth.errorMessage;

        return Scaffold(
          appBar: AppBar(title: const Text('Esqueci minha senha')),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!_wordAccepted)
                          ..._wordPhase()
                        else
                          ..._passwordPhase(),
                        if (errorMessage != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            errorMessage,
                            key: const Key('recovery-error'),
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
      },
    );
  }

  List<Widget> _wordPhase() => [
    VetPasswordField(
      fieldKey: const Key('recovery-word'),
      label: 'Palavra de recuperação',
      controller: _wordController,
      enabled: !_submitting,
    ),
    const SizedBox(height: 24),
    VetPrimaryButton(
      label: 'CONFIRMAR',
      key: const Key('recovery-submit'),
      loading: _submitting,
      onPressed: _confirmWord,
    ),
  ];

  List<Widget> _passwordPhase() => [
    VetPasswordField(
      fieldKey: const Key('recovery-new-password'),
      label: 'Nova senha',
      controller: _newPasswordController,
      enabled: !_submitting,
      validator: FormValidators.validatePassword,
    ),
    const SizedBox(height: 12),
    PasswordRequirements(controller: _newPasswordController),
    const SizedBox(height: 16),
    VetPasswordField(
      fieldKey: const Key('recovery-new-confirm'),
      label: 'Confirmar nova senha',
      controller: _confirmController,
      enabled: !_submitting,
      validator: (value) => FormValidators.validatePasswordConfirmation(
        value,
        _newPasswordController.text,
      ),
    ),
    const SizedBox(height: 24),
    VetPrimaryButton(
      label: 'SALVAR NOVA SENHA',
      key: const Key('recovery-save'),
      loading: _submitting,
      onPressed: _saveNewPassword,
    ),
  ];
}
