<p align="center">
  <img src="site/images/art-1280.webp" alt="Vet Plus: um bezerro ao lado de um notebook, no campo">
</p>

# Vet Plus

Aplicativo Android para acompanhar o rebanho leiteiro: animais, status e histórico de cada um. Funciona
inteiro sem internet, e os dados ficam só no aparelho.

**[Baixar a versão mais nova](https://noobs-corp-labs.github.io/Vet_Plus_Mobile/)** · Android 7.0 ou
superior · [Todas as versões](https://github.com/Noobs-Corp-Labs/Vet_Plus_Mobile/releases)

| Rebanho | Animal | Histórico |
|:---:|:---:|:---:|
| <img src="site/images/tela-animais.webp" width="240" alt="Lista de animais com status, raça e código de orelha"> | <img src="site/images/tela-animal.webp" width="240" alt="Ficha do animal com o calendário do mês e os dias com eventos"> | <img src="site/images/tela-eventos.webp" width="240" alt="Histórico de eventos com tipo, data e quem registrou"> |

## O que ele faz

- **Fazendas:** várias fazendas no mesmo aparelho, cada uma com os seus animais. A lista agrupa por fazenda e
  tem um painel de filtros. Cada fazenda pode ser exportada, importada ou removida do aparelho pelo perfil.
- **Rebanho:** cadastro e edição dos animais, com busca e filtro por status, fazenda e pessoa que registrou.
- **Histórico:** eventos de nutrição, reprodução, saúde e produção, em lista e no calendário do animal. As
  mudanças de status entram sozinhas.
- **Cópia e troca:** exporta o rebanho, ou parte dele, em um arquivo `.vtp` com senha. Serve para recuperar
  os dados ou juntar os registros de quem cuida do mesmo rebanho, com autoria e conferência dos conflitos.
- **Aparência:** tema claro, escuro ou igual ao do celular.
- **Atualização:** com internet, avisa quando sai uma versão nova e baixa o instalador. A lista de raças
  também se atualiza sozinha pelo site; sem internet, vale a que o aparelho já tem.

## Desenvolvimento

Requisitos: Flutter 3.50.2, Android SDK e um emulador.

```
flutter pub get
flutter run -d emulator-5554
```

Fora do modo de produção, o app é instalado como "Vet Plus Dev", com dados separados do Vet Plus oficial.

| Pasta | Conteúdo |
|---|---|
| `lib/` | telas, componentes, tema e acesso aos dados |
| `android/` | canais nativos, ícone e assinatura |
| `test/`, `integration_test/` | testes automáticos e fluxo completo no emulador |
| `site/` | página de download, publicada no GitHub Pages |
| `release-notes/` | novidades de cada versão, mostradas no site e no app |

Os dados ficam no cache local do Firestore, com a rede desligada.

### Publicar uma versão

1. Na mesma pull request, suba a versão em `pubspec.yaml` e escreva `release-notes/<versão>.md`.
2. Depois do merge, crie a tag `<versão>` na `master`. O GitHub Actions gera o APK assinado e um rascunho
   de release.
3. Confira e publique o rascunho. O site passa a oferecer a versão nova sozinho.

### Publicar uma raça

A lista de raças é o arquivo `assets/data/breeds.json`: ele vai dentro do APK e o site o serve em
`/breeds.json`, de onde os aparelhos com internet o baixam sozinhos.

1. Edite o arquivo. Cada raça tem `version`; suba a da raça que mudou e a `version` da lista (e a
   `updated_at`). Uma raça nova começa em `version: 1`. Uma raça que sai da lista deixa de ser oferecida,
   mas os animais que a usam a mantêm.
2. Confira: `python site/validate_breeds.py assets/data/breeds.json` (o CI também confere as versões
   contra a `master`).
3. Abra a pull request. Depois do merge, o site publica a lista nova; não precisa de versão do app.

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
- A internet só é usada para atualizar o app e a lista de raças: ele lê o `version.json` e o
  `breeds.json` do site do Vet Plus e, se a pessoa aceitar a atualização, baixa o instalador da release
  no GitHub, conferido por SHA-256 e pela assinatura. Nenhum dado do rebanho, da pessoa ou do aparelho
  é enviado.
- Sem a senha, o arquivo não pode ser aberto por ninguém. Quem tem o arquivo e a senha vê todo o
  conteúdo dele.

## Testes

```
flutter analyze
flutter test
python -m unittest discover -s site/tests
```

O CI exige os três em cada pull request.

### No emulador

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

### Atualização do app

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
