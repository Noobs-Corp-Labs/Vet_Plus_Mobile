# Gerar a versão de produção (Android)

## Chave de assinatura (uma única vez)

O Android só aceita atualizar o app se a nova versão tiver a mesma chave. Se a
chave ou a senha se perder, é preciso desinstalar o app, e os dados do aparelho
são apagados junto. Guarde uma cópia do `.jks` e da senha em outro lugar seguro.

No PowerShell:

```powershell
New-Item -ItemType Directory -Force D:\Chaves\vet_plus
keytool -genkeypair -v -keystore D:\Chaves\vet_plus\vet-plus-release.jks -alias vetplus -keyalg RSA -keysize 4096 -validity 10000
```

Se o `keytool` não for encontrado, use o que vem com o Android Studio, na pasta
`jbr\bin` da instalação.

Crie `android/key.properties` (já ignorado pelo Git), com barras normais no
caminho. Nas chaves PKCS12, o padrão do `keytool`, as duas senhas são iguais:

```properties
storeFile=D:/Chaves/vet_plus/vet-plus-release.jks
storePassword=SUA_SENHA
keyAlias=vetplus
keyPassword=SUA_SENHA
```

Nesse arquivo, uma barra invertida na senha precisa ser escrita como `\\`.

## Secrets do GitHub (uma única vez)

O workflow `release.yaml` assina o APK com a mesma chave. Quem tem permissão de
escrita no repositório consegue usá-la, então dê esse acesso só a quem confia.

1. No GitHub, abra **Settings → Environments → New environment** e crie
   `production`.
2. Em **Deployment branches and tags**, escolha **Selected branches and tags** e
   adicione a branch `master` e a tag `*.*.*`.
3. Copie a chave em texto para a área de transferência, no PowerShell:

   ```powershell
   [Convert]::ToBase64String([IO.File]::ReadAllBytes('D:\Chaves\vet_plus\vet-plus-release.jks')) | Set-Clipboard
   ```

4. Em **Environment secrets**, crie `ANDROID_KEYSTORE_BASE64` (cole o texto) e
   `ANDROID_KEYSTORE_PASSWORD` (a senha, sem dobrar barras invertidas).
5. Limpe a área de transferência: `Set-Clipboard $null`.

Para ensaiar sem criar release: **Actions → Release Android → Run workflow**, na
`master`. O APK fica disponível na execução por 7 dias.

## Site (uma única vez)

O workflow `site.yaml` publica <https://noobs-corp-labs.github.io/Vet_Plus_Mobile/>.

1. Em **Settings → Pages → Build and deployment**, em **Source**, escolha
   **GitHub Actions**.

O site é sempre publicado a partir da `master`. Ao publicar uma release, o
workflow **Site** roda duas vezes: a primeira só chama a segunda. Ela termina
quando o site já mostra a versão nova. Se falhar, rode **Site** de novo em
**Actions → Site → Run workflow**, na `master`.

## A cada versão

1. Em um PR, suba `version` no `pubspec.yaml`. O número depois do `+` precisa
   sempre aumentar (ex.: `1.0.0+4` → `1.0.1+5`). Crie `release-notes/<versão>.md`
   com o que mudou, em itens (`- `), para quem usa o app: o texto aparece no site
   e no aviso de atualização.
2. Depois do merge, crie a tag na `master`, igual à versão e sem "v":
   `git tag -a 1.0.1 -m "Vet Plus 1.0.1"` e `git push origin 1.0.1`.
3. O GitHub roda os testes, gera o APK assinado e cria a release como rascunho.
   Revise o texto, sem apagar a linha do SHA-256, e publique. Em alguns minutos,
   o site e o aviso dentro do app passam a oferecer a versão.
4. Baixe o APK e instale por cima do app atual, sem desinstalar:
   `adb install -r vet-plus-1.0.1.apk`.

Para gerar no computador: `flutter build apk --release`. O APK fica em
`build/app/outputs/flutter-apk/app-release.apk`.

Na primeira troca da versão de desenvolvimento pela de produção, é preciso
desinstalar a anterior, porque a chave é outra. Os dados de desenvolvimento são
apagados.

Os builds `debug` e `profile` são outro app, "Vet Plus Dev" (`rau.otavio.vet_plus.dev`).
Ele convive com o de produção, então `flutter run` não toca nos dados reais.
Nunca instale um build anterior à 1.1.0 com `flutter run` no aparelho de produção:
ele usa o mesmo pacote e pode apagar os dados.

## O que muda em produção

- Sem permissão de internet: só existe nas versões de desenvolvimento.
- Sem backup automático do Android.
