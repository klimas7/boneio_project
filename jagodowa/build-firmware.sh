#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "Uzycie: $0 boneIO_32_10.yaml|boneIO_dl_01.yaml|boneIO_dl_02.yaml" >&2
  exit 2
fi

case "$1" in
  boneIO_32_10.yaml|boneIO_dl_01.yaml|boneIO_dl_02.yaml) config=$1 ;;
  *) echo "Nieznana konfiguracja: $1" >&2; exit 2 ;;
esac

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(git -C "$script_dir" rev-parse --show-toplevel)

check_clean() {
  local status
  status=$(git -C "$repo_root" status --porcelain --untracked-files=normal)
  if [[ -n "$status" ]]; then
    echo "Repozytorium zawiera niezatwierdzone lub niesledzone zmiany:" >&2
    printf '%s\n' "$status" >&2
    return 1
  fi
}

check_clean
commit=$(git -C "$repo_root" rev-parse --verify HEAD)
short_commit=$(git -C "$repo_root" rev-parse --short=7 "$commit")
echo "Kompilowanie $config z commita $commit"
esphome -s build_git_commit "$short_commit" compile "$script_dir/$config"
if ! check_clean || [[ $(git -C "$repo_root" rev-parse --verify HEAD) != "$commit" ]]; then
  echo "Repozytorium zmienilo sie podczas kompilacji; nie uzywaj jej wyniku." >&2
  exit 1
fi
