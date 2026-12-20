#!/usr/bin/env bash
# PreToolUse: recusa editar a chave de assinatura, as senhas dela e o pubspec.lock.
# O pubspec.lock só muda com `flutter pub get`, nunca à mão.
input=$(cat)
path=$(printf '%s' "$input" | grep -o '"file_path" *: *"[^"]*"' | head -1 | sed 's/.*: *"//; s/"$//')

case "$path" in
  *key.properties* | *.jks | *.keystore | *pubspec.lock)
    echo "Bloqueado: '$path' é protegido (chave de assinatura ou arquivo gerado). Peça ao responsável." >&2
    exit 2
    ;;
esac
exit 0
