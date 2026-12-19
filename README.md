# vet_plus

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Segurança e dados locais

O login por senha é uma **trava de uso do app**, não criptografia dos dados.

- O cache local do Firestore **não é cifrado**. Quem tiver acesso root ao aparelho pode ler
  os dados gravados (usuário, fazenda, animais e eventos).
- A senha e a palavra de recuperação são protegidas por hash (PBKDF2-HMAC-SHA256 com salt
  aleatório) e nunca são gravadas em texto puro.
- Não há sincronização nem cópia automática: apagar os dados do app ou desinstalar apaga tudo o
  que não foi exportado.
- **Exportar rebanho**, no perfil, gera um arquivo `.vtp` protegido por uma senha escolhida na hora
  (AES-256-GCM, com chave derivada por PBKDF2-HMAC-SHA256). Ele serve para recuperar o rebanho ou
  juntá-lo ao de outra pessoa, por **Importar arquivo**. O app não envia nada sozinho e não usa
  internet.
- Sem a senha, o arquivo não pode ser aberto por ninguém. Quem tem o arquivo e a senha vê todo o
  conteúdo dele.
