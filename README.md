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
  juntá-lo ao de outra pessoa, por **Importar arquivo**. O app não envia nada sozinho.
- A internet só é usada para atualizar o app: ele lê o `version.json` do site do Vet Plus e, se a
  pessoa aceitar, baixa o instalador da release no GitHub, conferido por SHA-256 e pela assinatura.
  Nenhum dado do rebanho, da pessoa ou do aparelho é enviado.
- Sem a senha, o arquivo não pode ser aberto por ninguém. Quem tem o arquivo e a senha vê todo o
  conteúdo dele.

## Testes no emulador

Fluxo completo (cadastro, animal, bloqueio e login) pelo app real:

```
flutter test integration_test -d emulator-5554
```

O teste **apaga os dados** do "Vet Plus Dev" e remove esse app ao terminar. Ele recusa o pacote de
produção. Use sempre `-d` com um emulador.

Para controlar o app pelo Flutter Driver, com hot reload (o teclado do aparelho não funciona):

```
flutter run -d emulator-5554 -t test_driver/main_driver.dart --print-dtd
```

## Testar a atualização

O "Vet Plus Dev" só procura versões novas quando recebe um endereço, porque a versão oficial
instalaria outro app:

```
flutter run -d emulator-5554 --dart-define=VET_PLUS_UPDATE_URL=http://10.0.2.2:8000/version.json
```

O endereço pode ser `http` e apontar para qualquer instalador somente fora do build de produção.

O teste de integração da oferta traz o próprio servidor e só roda com este endereço:

```
flutter test integration_test/app_update_test.dart -d emulator-5554 --dart-define=VET_PLUS_UPDATE_URL=http://127.0.0.1:8123/version.json
```
