#!/usr/bin/env bash
# Оставляет две последние версии myapp. По умолчанию показывает план.
set -euo pipefail

ART_URL="${ART_URL:-http://127.0.0.1:8081/artifactory}"
REPO="myapp-local"
KEEP=2

case "${1:---dry-run}" in
  --dry-run) apply=false ;;
  --apply) apply=true ;;
  *) echo "Использование: $0 [--dry-run|--apply]" >&2; exit 2 ;;
esac
if (( $# > 1 )); then
  echo "Использование: $0 [--dry-run|--apply]" >&2
  exit 2
fi

if [[ -n "${ART_NETRC:-}" ]]; then
  auth=(--netrc-file "$ART_NETRC")
else
  auth=(--user "${ART_USER:-admin}")
fi

versions=$(curl -fsS "${auth[@]}" "$ART_URL/api/storage/$REPO/myapp/" \
  | jq -r '.children[] | select(.folder) | .uri | ltrimstr("/") |
          select(test("^[0-9]+[.][0-9]+[.][0-9]+$"))' \
  | sort -V)

total=$(printf '%s\n' "$versions" | awk 'NF { n++ } END { print n+0 }')
printf 'Найдено версий: %s. Сохраняем последние %s.\n' "$total" "$KEEP"
if (( total <= KEEP )); then
  echo 'Удалять нечего.'
  exit 0
fi

to_delete=$(printf '%s\n' "$versions" | head -n "$((total - KEEP))")
while IFS= read -r version; do
  if "$apply"; then
    code=$(curl -fsS "${auth[@]}" -X DELETE -o /dev/null -w '%{http_code}' \
      "$ART_URL/$REPO/myapp/$version/")
    printf 'Удалено: %s (HTTP %s)\n' "$version" "$code"
  else
    printf 'К удалению: %s\n' "$version"
  fi
done <<< "$to_delete"
