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
- Não há sincronização nem backup: apagar os dados do app ou desinstalar apaga tudo.
