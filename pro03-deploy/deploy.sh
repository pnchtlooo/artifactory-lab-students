#!/usr/bin/env bash
# deploy.sh — находит последнюю версию myapp и распаковывает в deploy/
set -euo pipefail

PASSWORD="Polina_2002"   # ВПИШИТЕ пароль
REPO="myapp-local"
ART_URL="http://localhost:8081/artifactory"

versions=$(curl -fsS -u admin "$ART_URL/api/storage/$REPO/myapp/" \
  | jq -r '.children[] | select(.folder) | .uri | ltrimstr("/") |
           select(test("^[0-9]+[.][0-9]+[.][0-9]+$"))' \
  | sort -V)

# 1. ВПИШИТЕ: как взять последнюю строку списка:
latest=$(printf '%s\n' "$versions" | tail -n 1)
echo "Последняя версия: $latest"

file="myapp-$latest.tar.gz"
curl -fsS -u "admin:$PASSWORD" -o "/tmp/$file" \
  "$ART_URL/$REPO/myapp/$latest/$file"

rm -rf deploy && mkdir deploy
tar -xzf "/tmp/$file" -C deploy

echo "Развёрнута версия: $(cat deploy/VERSION)"
