#!/usr/bin/env bash
# PostToolUse: depois de editar um .dart em lib/ ou test/, roda `dart analyze` só nele.
# Qualquer problema volta para o Claude (exit 2) e é corrigido na hora.
input=$(cat)
path=$(printf '%s' "$input" | grep -o '"file_path" *: *"[^"]*"' | head -1 | sed 's/.*: *"//; s/"$//; s#\\\\#/#g')

case "$path" in
  */lib/*.dart | */test/*.dart | */integration_test/*.dart) ;;
  *) exit 0 ;;
esac
[ -f "$path" ] || exit 0

cd "$CLAUDE_PROJECT_DIR" || exit 0
output=$(dart analyze "$path" 2>&1)
if printf '%s' "$output" | grep -q "No issues found"; then
  exit 0
fi
printf '%s\n' "$output" >&2
exit 2
