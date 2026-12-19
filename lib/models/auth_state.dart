enum SessionStatus { semUsuario, etapa2Pendente, bloqueado, autenticado }

class HashedSecret {
  const HashedSecret({
    required this.base64Hash,
    required this.base64Salt,
    required this.kdf,
    required this.iterations,
  });

  final String base64Hash;
  final String base64Salt;
  final String kdf;
  final int iterations;
}

class AuthSnapshot {
  const AuthSnapshot({
    required this.status,
    required this.needsPasswordMigration,
    this.profileName,
    this.farmName,
    this.farmDescription,
  });

  final SessionStatus status;
  final String? profileName;
  final String? farmName;
  final String? farmDescription;
  final bool needsPasswordMigration;
}
