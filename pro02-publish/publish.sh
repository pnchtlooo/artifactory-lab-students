#!/usr/bin/env bash
# Использование: ./publish.sh <версия>
set -euo pipefail

version="${1:?Использование: ./publish.sh <версия>}"
if [[ $# -ne 1 || ! "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo 'Укажите одну версию в формате X.Y.Z, например 1.1.0.' >&2
  exit 2
fi

art_url="${ART_URL:-http://127.0.0.1:8081/artifactory}"
repo="myapp-local"
artifact="myapp-$version.tar.gz"
artifact_path="$repo/myapp/$version/$artifact"
script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
source_dir="$script_dir/../task06-build-app/myapp"

if [[ -n "${ART_NETRC:-}" ]]; then
  auth=(--netrc-file "$ART_NETRC")
else
  PASSWORD="${ART_PASSWORD:?Задайте переменную ART_PASSWORD}"
  auth=(--user "${ART_USER:-admin}:$PASSWORD")
fi

work_dir=$(mktemp -d)
trap 'rm -rf -- "$work_dir"' EXIT
mkdir "$work_dir/myapp"
cp -R "$source_dir/." "$work_dir/myapp/"
printf '%s\n' "$version" > "$work_dir/myapp/VERSION"

# Упаковываем содержимое myapp, сохраняя VERSION в корне архива.
COPYFILE_DISABLE=1 tar -czf "$work_dir/$artifact" -C "$work_dir/myapp" .
printf 'Собран архив: %s (VERSION=%s)\n' "$artifact" "$version"

# Отдельно проверяем сбой соединения и ответ сервера.
if ! code=$(curl -sS -o /dev/null -w '%{http_code}' "${auth[@]}" \
  -T "$work_dir/$artifact" "$art_url/$artifact_path"); then
  echo 'Ошибка публикации: запрос к Artifactory не завершился.' >&2
  exit 1
fi

if [[ "$code" == 201 ]]; then
  printf 'Опубликовано: %s (HTTP %s)\n' "$artifact_path" "$code"
else
  printf 'Ошибка публикации: HTTP %s\n' "$code" >&2
  exit 1
fi
