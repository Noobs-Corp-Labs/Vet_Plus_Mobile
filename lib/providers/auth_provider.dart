// ignore_for_file: prefer_initializing_formals
//
// O construtor público de [SessionController] expõe nomes de parâmetro
// estáveis (`authService`, `hasher`, `now`) definidos no contrato
// `contracts/local-auth.md` §1. Usar formais de inicialização
// (`required this._authService`) renomearia esses parâmetros para o nome
// privado dos campos e quebraria o contrato consumido pelas telas e testes.

import 'package:flutter/foundation.dart';

import '../models/auth_state.dart';
import '../models/farm.dart';
import '../models/herd.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../services/local_store_exception.dart';
import '../services/password_hasher.dart';

/// Controller de sessão do aplicativo (contracts/local-auth.md §1).
///
/// Traduz o estado do aparelho (`AuthSnapshot`) em estado observável pela UI,
/// comanda o cadastro, o login e o bloqueio, e mantém a regra de bloqueio
/// temporário progressivo após tentativas de senha erradas (FR-019).
///
/// O time source é injetado (`now`) para que a regra de bloqueio seja testável
/// sem espera real (research D7).
class SessionController extends ChangeNotifier {
  SessionController({
    required AuthService authService,
    required PasswordHasher hasher,
    required DateTime Function() now,
  }) : _authService = authService,
       _hasher = hasher,
       _now = now;

  /// Quantidade de tentativas erradas seguidas que dispara um bloqueio.
  static const int _attemptsPerCycle = 5;

  /// Espera base do primeiro bloqueio (dobra a cada novo ciclo).
  static const Duration _baseLockout = Duration(seconds: 30);

  final AuthService _authService;
  final PasswordHasher _hasher;
  final DateTime Function() _now;

  AuthSnapshot? _snapshot;
  int _failedAttempts = 0;
  DateTime? _lockedUntil;
  String? _errorMessage;

  /// Estado atual do aparelho. Sem snapshot carregado, o aparelho está sem
  /// usuário.
  SessionStatus get status => _snapshot?.status ?? SessionStatus.semUsuario;

  /// Nome do titular do perfil local, quando houver.
  String? get profileName => _snapshot?.profileName;

  /// Fazendas do aparelho, em ordem alfabética.
  List<Farm> get farms => _snapshot?.farms ?? const [];

  /// Pessoa deste aparelho, como aparece nos registros que faz.
  Author? get owner => switch (_authService.currentProfile) {
    null => null,
    final profile => Author(id: profile.id, name: profile.name),
  };

  /// Email do titular do perfil local, quando houver.
  ///
  /// Vem do perfil resolvido em [AuthService.currentProfile], que é o mesmo
  /// documento de onde sai o `profileName` do snapshot.
  String? get email => _authService.currentProfile?.email;

  /// Data de criação da conta do perfil local, quando houver.
  ///
  /// Vem do mesmo documento de onde saem [profileName] e [email].
  /// O perfil guarda `created_at` como texto ISO-8601; aqui ele é convertido
  /// para [DateTime]. Retorna `null` quando o campo está ausente ou ilegível —
  /// perfis legados e fakes não trazem `created_at`.
  DateTime? get accountCreatedAt {
    final raw = _authService.currentProfile?.createdAt;
    if (raw == null || raw.isEmpty) {
      return null;
    }
    return DateTime.tryParse(raw);
  }

  /// Indica que o perfil local foi gravado pela versão anterior e ainda não
  /// tem senha (migração da tela dedicada).
  bool get needsPasswordMigration =>
      _snapshot?.needsPasswordMigration ?? false;

  /// Última mensagem de erro apresentável, em pt-BR.
  String? get errorMessage => _errorMessage;

  /// Descarta a última mensagem de erro.
  ///
  /// As telas de acesso compartilham [errorMessage]: sem isto, "Senha
  /// incorreta." apareceria na tela de recuperação, e vice-versa.
  void clearError() {
    if (_errorMessage == null) {
      return;
    }
    _errorMessage = null;
    notifyListeners();
  }

  /// Quantidade de tentativas de senha erradas seguidas no ciclo atual.
  int get failedAttempts => _failedAttempts;

  /// Tempo restante de bloqueio temporário.
  ///
  /// Retorna [Duration.zero] quando não há bloqueio em vigor (nunca houve ou o
  /// prazo já passou).
  Duration lockoutRemaining() {
    final until = _lockedUntil;
    if (until == null) {
      return Duration.zero;
    }
    final remaining = until.difference(_now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  /// Carrega o estado do aparelho na abertura do aplicativo.
  Future<void> loadInitial() async {
    _snapshot = await _authService.loadInitial();
    _errorMessage = null;
    notifyListeners();
  }

  /// Executa a etapa 1 do cadastro (usuário) e recarrega o estado do aparelho.
  ///
  /// Retorna `true` quando o perfil foi gravado.
  Future<bool> registerStage1({
    required String name,
    required String email,
    required String password,
    required String recoveryPhrase,
  }) async {
    clearError();
    try {
      final hashedPassword = await _hasher.hash(password);
      final hashedRecovery = await _hasher.hash(recoveryPhrase);
      await _authService.registerStage1(
        UserRegistration(name: name, email: email, password: password),
        password: hashedPassword,
        recovery: hashedRecovery,
      );
      await loadInitial();
      return true;
    } on LocalStoreException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Não foi possível criar o cadastro.';
    }
    notifyListeners();
    return false;
  }

  /// Cadastra uma fazenda, a da etapa 2 ou outra, e recarrega o estado do
  /// aparelho.
  ///
  /// Retorna `false` quando não há perfil local para vincular a fazenda.
  Future<bool> completeFarm({required String name, String? description}) async {
    clearError();
    final owner = this.owner;
    if (owner == null) {
      _errorMessage = 'Não foi possível concluir o cadastro.';
      notifyListeners();
      return false;
    }

    try {
      await _authService.completeFarm(
        FarmCreate(name: name, description: description),
        owner,
      );
      await loadInitial();
      return true;
    } on LocalStoreException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Não foi possível criar a fazenda.';
    }
    notifyListeners();
    return false;
  }

  /// Recarrega as fazendas depois de uma importação, já com a sessão iniciada.
  Future<void> enterImportedHerd() async {
    await _authService.startSession();
    await loadInitial();
  }

  /// Verifica a senha digitada, aplicando o bloqueio temporário progressivo.
  ///
  /// Após 5 tentativas erradas seguidas, aguarda 30 segundos; o tempo dobra a
  /// cada novo ciclo de 5 (FR-019).
  Future<bool> login(String password) async {
    clearError();
    if (lockoutRemaining() > Duration.zero) {
      _errorMessage =
          'Muitas tentativas. Aguarde ${lockoutRemaining().inSeconds} segundos.';
      notifyListeners();
      return false;
    }

    final bool isValid;
    try {
      isValid = await _authService.login(password);
      if (isValid) {
        _failedAttempts = 0;
        _lockedUntil = null;
        await loadInitial();
        return true;
      }
    } on LocalStoreException catch (error) {
      // Falha do armazenamento não conta como senha errada.
      _errorMessage = error.message;
      notifyListeners();
      return false;
    }

    _failedAttempts++;
    if (_failedAttempts % _attemptsPerCycle == 0) {
      final cycles = _failedAttempts ~/ _attemptsPerCycle;
      final wait = _baseLockout * (1 << (cycles - 1));
      _lockedUntil = _now().add(wait);
      _errorMessage =
          'Muitas tentativas. Aguarde ${wait.inSeconds} segundos.';
    } else {
      _errorMessage = 'Senha incorreta.';
    }
    notifyListeners();
    return false;
  }

  /// Encerra a sessão (ação "BLOQUEAR APP") e marca o aparelho como bloqueado.
  Future<void> block() async {
    await _authService.block();
    final current = _snapshot;
    _snapshot = AuthSnapshot(
      status: SessionStatus.bloqueado,
      profileName: current?.profileName,
      farms: current?.farms ?? const [],
      needsPasswordMigration: current?.needsPasswordMigration ?? false,
    );
    notifyListeners();
  }

  /// Fluxo de migração (FR-015): define senha, palavra de recuperação e cria a
  /// fazenda informada, vinculando os registros órfãos (decisão B).
  ///
  /// Retorna `true` quando a migração foi concluída e o estado recarregado.
  Future<bool> completeMigration({
    required String password,
    required String recoveryPhrase,
    required String farmName,
  }) async {
    clearError();
    final owner = this.owner;
    if (owner == null) {
      _errorMessage = 'Não foi possível concluir a migração.';
      notifyListeners();
      return false;
    }

    try {
      final hashedPassword = await _hasher.hash(password);
      final hashedRecovery = await _hasher.hash(recoveryPhrase);
      await _authService.completeMigration(
        owner: owner,
        farmName: farmName,
        password: hashedPassword,
        recovery: hashedRecovery,
      );
      await loadInitial();
      return true;
    } on LocalStoreException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Não foi possível concluir a migração.';
    }
    notifyListeners();
    return false;
  }

  /// Verifica se a palavra de recuperação confere antes de permitir a nova
  /// senha (fase 1 da tela de recuperação).
  ///
  /// A verificação acontece no AuthService; aqui só surface a mensagem em
  /// pt-BR quando a palavra não confere.
  Future<bool> beginPasswordRecovery(String word) async {
    clearError();
    final ok = await _authService.beginPasswordRecovery(word);
    if (!ok) {
      _errorMessage = 'Palavra de recuperação incorreta.';
      notifyListeners();
    }
    return ok;
  }

  /// Redefine a senha usando a palavra de recuperação, sem apagar dados.
  ///
  /// O AuthService verifica a palavra uma única vez e grava o novo hash;
  /// aqui só surface a mensagem em pt-BR conforme o resultado.
  Future<bool> resetPasswordWithRecoveryWord(
    String word,
    String newPassword,
  ) async {
    clearError();
    final bool ok;
    try {
      ok = await _authService.resetPasswordWithRecoveryWord(word, newPassword);
    } on LocalStoreException catch (error) {
      _errorMessage = error.message;
      notifyListeners();
      return false;
    }
    if (!ok) {
      _errorMessage = 'Palavra de recuperação incorreta.';
    } else {
      _errorMessage = null;
    }
    notifyListeners();
    return ok;
  }
}
