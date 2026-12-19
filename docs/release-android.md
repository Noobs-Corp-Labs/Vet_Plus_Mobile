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

## A cada versão

1. Suba `version` no `pubspec.yaml`. O número depois do `+` precisa sempre
   aumentar (ex.: `1.0.0+4` → `1.0.1+5`).
2. Rode `flutter analyze` e `flutter test`.
3. Gere o APK: `flutter build apk --release`.
4. Instale por cima do app atual, sem desinstalar:
   `adb install -r build/app/outputs/flutter-apk/app-release.apk`.

Na primeira troca da versão de desenvolvimento pela de produção, é preciso
desinstalar a anterior, porque a chave é outra. Os dados de desenvolvimento são
apagados.

Depois disso, não rode `flutter run` nesse mesmo aparelho: a chave de debug é
diferente, e o Flutter pode desinstalar a versão de produção para instalar a de
desenvolvimento, apagando os dados.

## O que muda em produção

- Sem permissão de internet: só existe nas versões de desenvolvimento.
- Sem backup automático do Android.
