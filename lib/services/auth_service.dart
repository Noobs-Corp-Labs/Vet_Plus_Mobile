// ignore_for_file: prefer_initializing_formals
//
// O construtor público de [AuthService] expõe nomes de parâmetro estáveis
// (`users`, `profiles`, `farms`, `session`, `hasher`) definidos no contrato
// `contracts/local-auth.md`. Usar formais de inicialização (`required this._users`)
// renomearia esses parâmetros para o nome privado dos campos e quebraria o
// contrato consumido pelas telas e pelos testes.

import '../models/auth_state.dart';
import '../models/farm.dart';
import '../models/user.dart';
import '../repositories/farm_repository.dart';
import '../repositories/local_profile_repository.dart';
import '../repositories/vet_plus_repository.dart';
import 'password_hasher.dart';
import 'session_storage.dart';

/// Núcleo de autenticação local do aplicativo.
///
/// Reúne os repositórios locais, o gerenciador de sessão e o hasher de senha
/// para decidir o estado de acesso do aparelho (`AuthSnapshot`) e executar as
/// operações de cadastro, login e bloqueio.
///
/// O aparelho hospeda no máximo um perfil (constituição § III). Quando a
/// coleção de perfis tem mais de um documento, o primeiro é usado.
class AuthService {
  AuthService({
    required UserRepository users,
    required LocalProfileRepository profiles,
    required FarmRepository farms,
    required SessionStorage session,
    required PasswordHasher hasher,
    Future<StoredCredentials?> Function(String profileId)? loadStoredCredentials,
    Future<void> Function(
      String profileId,
      HashedSecret password,
      HashedSecret recovery,
    )? saveCredentials,
    Future<void> Function(String farmId)? linkRecords,
  }) : _users = users,
       _profiles = profiles,
       _farms = farms,
       _session = session,
       _hasher = hasher,
       _loadStoredCredentials = loadStoredCredentials,
       _saveCredentials = saveCredentials,
       _linkRecords = linkRecords;

  final UserRepository _users;
  final LocalProfileRepository _profiles;
  final FarmRepository _farms;
  final SessionStorage _session;
  final PasswordHasher _hasher;

  /// Carrega os segredos (senha e palavra de recuperação) do documento cru do
  /// perfil. `UserResponse` não transporta os campos de hash; quem liga este
  /// callback ao documento bruto é `AppDependencies.fromFirestore`. Enquanto
  /// for `null`, [login] não tem como verificar a senha e retorna `false`.
  final Future<StoredCredentials?> Function(String profileId)?
  _loadStoredCredentials;

  /// Grava os hashes de senha e de recuperação no documento cru do perfil,
  /// preservando os demais campos do documento.
  final Future<void> Function(
    String profileId,
    HashedSecret password,
    HashedSecret recovery,
  )?
  _saveCredentials;

  /// Vincula animais e eventos ainda sem fazenda à fazenda informada.
  final Future<void> Function(String farmId)? _linkRecords;

  UserResponse? _currentProfile;
  StoredCredentials? _storedCredentials;

  /// Credenciais do perfil atual, carregando o documento cru sob demanda.
  ///
  /// Retorna `null` quando não há perfil carregado ou quando o carregamento
  /// do documento cru não foi ligado.
  Future<StoredCredentials?> _requireCredentials() async {
    final profile = _currentProfile;
    if (profile == null) {
      return null;
    }
    final loader = _loadStoredCredentials;
    if (loader == null) {
      return null;
    }
    return _storedCredentials ??= await loader(profile.id);
  }

  /// Lê o estado do aparelho na inicialização do aplicativo.
  ///
  /// Resolve o perfil local, a fazenda do perfil e a sessão persistida,
  /// devolvendo o `AuthSnapshot` correspondente:
  ///
  /// - sem perfis → [SessionStatus.semUsuario];
  /// - perfil sem senha (migração da versão anterior) →
  ///   [SessionStatus.bloqueado] com `needsPasswordMigration: true`, sem
  ///   fazenda (ela é criada na tela de migração — decisão B do clarify);
  /// - perfil sem fazenda → [SessionStatus.etapa2Pendente];
  /// - caso contrário → [SessionStatus.autenticado] se a sessão persistida
  ///   estiver ativa, senão [SessionStatus.bloqueado].
  Future<AuthSnapshot> loadInitial() async {
    final profiles = await _profiles.listLocalProfiles();
    if (profiles.isEmpty) {
      _currentProfile = null;
      _storedCredentials = null;
      return const AuthSnapshot(
        status: SessionStatus.semUsuario,
        needsPasswordMigration: false,
      );
    }

    final profile = profiles.first;
    _currentProfile = profile;

    final farm = await _farms.getFarmForProfile(profile.id);
    final sessionState = await _session.read();

    if (!profile.hasPassword) {
      _storedCredentials = null;
      return AuthSnapshot(
        status: SessionStatus.bloqueado,
        profileName: profile.name,
        needsPasswordMigration: true,
      );
    }

    if (farm == null) {
      return AuthSnapshot(
        status: SessionStatus.etapa2Pendente,
        profileName: profile.name,
        needsPasswordMigration: false,
      );
    }

    final isActive = sessionState?.active ?? false;
    return AuthSnapshot(
      status: isActive ? SessionStatus.autenticado : SessionStatus.bloqueado,
      profileName: profile.name,
      farmName: farm.name,
      farmDescription: farm.description,
      needsPasswordMigration: false,
    );
  }

  /// Verifica [password] contra a senha gravada do perfil carregado.
  ///
  /// Retorna `false` quando não há perfil, quando o perfil não tem senha
  /// (perfil legado) ou quando o carregamento do documento cru ainda não foi
  /// ligado ([loadStoredPassword] nulo).
  Future<bool> login(String password) async {
    final profile = _currentProfile;
    if (profile == null || !profile.hasPassword) {
      return false;
    }

    final credentials = await _requireCredentials();
    final stored = credentials?.password;
    if (stored == null) {
      return false;
    }

    final isValid = await _hasher.verify(password, stored);
    if (isValid) {
      // Login bem-sucedido reativa a sessão persistida (FR-016): a pessoa só
      // volta a digitar a senha depois de tocar em "BLOQUEAR APP".
      await _session.setActive(profile.id);
    }
    return isValid;
  }

  /// Persiste o perfil da etapa 1 do cadastro com seus hashes de senha e de
  /// palavra de recuperação.
  ///
  /// Devolve o perfil gravado ([UserResponse]) para que o chamador possa
  /// concluir a etapa 2 sem recarregar o estado do aparelho.
  Future<UserResponse> registerStage1(
    UserRegistration registration, {
    required HashedSecret password,
    required HashedSecret recovery,
  }) async {
    return await _users.register(
      registration,
      password: password,
      recovery: recovery,
    );
  }

  /// Perfil local resolvido na última chamada de [loadInitial] ou de
  /// [registerStage1].
  UserResponse? get currentProfile => _currentProfile;

  /// Conclui a etapa 2 do cadastro: cria a fazenda de [profileId] e inicia a
  /// sessão.
  Future<void> completeFarm(FarmCreate farm, String profileId) async {
    await _farms.createFarm(farm, profileId);
    await _session.setActive(profileId);
  }

  /// Inicia a sessão de quem acabou de importar um rebanho, sem passar pelo
  /// cadastro da fazenda.
  Future<void> startSession() async {
    final profile = _currentProfile;
    if (profile != null) {
      await _session.setActive(profile.id);
    }
  }

  /// Encerra a sessão ativa (ação "BLOQUEAR APP").
  Future<void> block() async {
    await _session.setInactive();
  }

  /// Aplica a migração de dados dos perfis da versão anterior.
  ///
  /// No-op: a detecção do perfil legado acontece em [loadInitial]
  /// (`needsPasswordMigration`) e a migração efetiva — senha, palavra de
  /// recuperação, fazenda e vínculo dos registros — ocorre em
  /// [completeMigration] (decisão B do clarify).
  Future<void> migrateLegacyData() async {
    // A migração efetiva ocorre em completeMigration (decisão B); detecção em
    // loadInitial (needsPasswordMigration).
  }

  /// Conclui a migração de um perfil legado sem senha, criando a fazenda com
  /// [farmName] (ou reusando a fazenda existente do perfil), gravando os
  /// hashes de senha e de recuperação e vinculando animais/eventos órfãos.
  Future<void> completeMigration({
    required String profileId,
    required String farmName,
    required HashedSecret password,
    required HashedSecret recovery,
  }) async {
    final existing = await _farms.getFarmForProfile(profileId);
    final farmId = existing?.id ??
        (await _farms.createFarm(FarmCreate(name: farmName), profileId)).id;

    final linkRecords = _linkRecords;
    final saveCredentials = _saveCredentials;
    if (linkRecords == null || saveCredentials == null) {
      throw UnimplementedError(
        'AuthService sem linkRecords/saveCredentials ligados '
        '(AppDependencies.fromFirestore).',
      );
    }

    // A senha vai por último: é ela que marca o perfil como migrado. Se o app
    // fechar antes, a próxima abertura refaz a migração, que reusa a fazenda
    // e só vincula o que ainda falta.
    await linkRecords(farmId);
    await saveCredentials(profileId, password, recovery);
  }

  /// Vincula animais e eventos ainda sem fazenda à fazenda [farmId].
  ///
  /// Delega ao callback [linkRecords] ligado no construtor.
  Future<void> linkUnlinkedAnimalsAndEvents(String farmId) async {
    final linkRecords = _linkRecords;
    if (linkRecords == null) {
      throw UnimplementedError(
        'AuthService sem linkRecords ligado (AppDependencies.fromFirestore).',
      );
  }
    await linkRecords(farmId);
  }

  /// Verifica se [word] confere com a palavra de recuperação gravada.
  ///
  /// Retorna `false` quando não há perfil, não há credenciais carregáveis ou
  /// o perfil não tem palavra de recuperação.
  Future<bool> beginPasswordRecovery(String word) async {
    final recovery = (await _requireCredentials())?.recovery;
    if (recovery == null) {
      return false;
    }
    return _hasher.verify(word, recovery);
  }

  /// Verifica a palavra de recuperação e, se válida, redefine a senha para
  /// [newPassword], preservando a palavra de recuperação atual (FR-017).
  ///
  /// Retorna `false` quando a palavra não confere ou não há credenciais
  /// carregáveis. A verificação acontece uma única vez, aqui.
  Future<bool> resetPasswordWithRecoveryWord(
    String word,
    String newPassword,
  ) async {
    final recovery = (await _requireCredentials())?.recovery;
    if (recovery == null) {
      return false;
    }
    if (!await _hasher.verify(word, recovery)) {
      return false;
    }

    final profile = _currentProfile;
    final saveCredentials = _saveCredentials;
    if (profile == null || saveCredentials == null) {
      throw UnimplementedError(
        'AuthService sem saveCredentials ligado (AppDependencies.fromFirestore).',
      );
    }

    final newPasswordHash = await _hasher.hash(newPassword);
    await saveCredentials(profile.id, newPasswordHash, recovery);
    // Invalida o cache: o próximo login precisa reler o hash novo do doc.
    _storedCredentials = null;
    return true;
}
}

/// Segredos brutos de um perfil, lidos do documento cru de `profiles`.
  ///
/// `password` ou `recovery` são `null` quando o documento não tem o campo de
/// hash correspondente (por exemplo, perfis da versão anterior, sem senha).
class StoredCredentials {
  const StoredCredentials({this.password, this.recovery});

  final HashedSecret? password;
  final HashedSecret? recovery;
}
