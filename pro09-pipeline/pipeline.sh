#!/usr/bin/env bash
# pipeline.sh — мини-CI/CD: публикация → деплой → проверка
# Использование: ./pipeline.sh <версия>
set -euo pipefail

VERSION="${1:?Использование: ./pipeline.sh <версия>}"

echo "=== Этап 1: публикация $VERSION ==="
# 1. ВПИШИТЕ вызов скрипта публикации из pro02 с передачей версии:
READY=$(cat ../task06-build-app/myapp/VERSION)
if [[ "$READY" != "$VERSION" ]]; then
  printf 'Ошибка публикации: подготовлена версия %s, запрошена %s\n' \
    "$READY" "$VERSION" >&2
  exit 1
fi

../pro02-publish/publish.sh "$VERSION"

echo "=== Этап 2: деплой ==="
# 2. ВПИШИТЕ вызов скрипта деплоя из pro03:
(cd ../pro03-deploy && ./deploy.sh) 

echo "=== Этап 3: проверка ==="
ACTUAL=$(cat ../pro03-deploy/deploy/VERSION)
# 3. ВПИШИТЕ условие: развёрнутая версия должна равняться запрошенной:
if [[ "$ACTUAL" == "$VERSION" ]]; then
  echo "OK: в продуктиве версия $ACTUAL"
else
  echo "ПРОВАЛ: просили $VERSION, а развернулась $ACTUAL" >&2
  exit 1
fi
