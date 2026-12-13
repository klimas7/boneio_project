#!/usr/bin/env bash
set -euo pipefail

boneio_dl_01_ip="192.168.0.103"
boneio_dl_01_serial="dim7d86e0"
boneio_dl_01_web_port=80
boneio_32_10_ip="192.168.0.104"
boneio_32_10_serial="esp39d104"
boneio_32_10_web_port=80
boneio_dl_02_ip="192.168.0.100"
boneio_dl_02_serial="dim7c8500"
boneio_dl_02_web_port=80

if [[ $# -eq 1 ]]; then
  action=compile
  config=$1
elif [[ $# -eq 2 ]]; then
  action=$1
  config=$2
else
  echo "Uzycie: $0 [config|clean|compile|install] boneIO_32_10.yaml|boneIO_dl_01.yaml|boneIO_dl_02.yaml" >&2
  exit 2
fi

case "$action" in
  config|clean|compile|install) ;;
  *) echo "Nieznane polecenie: $action" >&2; exit 2 ;;
esac

case "$config" in
  boneIO_32_10.yaml|boneIO_dl_01.yaml|boneIO_dl_02.yaml) ;;
  *) echo "Nieznana konfiguracja: $config" >&2; exit 2 ;;
esac

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(git -C "$script_dir" rev-parse --show-toplevel)

if [[ "$action" == clean ]]; then
  exec esphome clean "$script_dir/$config"
fi

if [[ "$action" == config ]]; then
  status=$(git -C "$repo_root" status --porcelain --untracked-files=normal)
  if [[ -n "$status" ]]; then
    echo "Repozytorium zawiera zmiany; konfiguracja uzyje UNVERIFIED." >&2
    exec esphome -s build_git_commit UNVERIFIED config "$script_dir/$config"
  fi
  short_commit=$(git -C "$repo_root" rev-parse --short=7 HEAD)
  exec esphome -s build_git_commit "$short_commit" config "$script_dir/$config"
fi

check_clean() {
  local status
  status=$(git -C "$repo_root" status --porcelain --untracked-files=normal)
  if [[ -n "$status" ]]; then
    echo "Repozytorium zawiera niezatwierdzone lub niesledzone zmiany:" >&2
    printf '%s\n' "$status" >&2
    return 1
  fi
}

verify_target() {
  local response status body actual octet
  local -a octets

  if [[ ! "$target_ip" =~ ^[0-9]{1,3}(\.[0-9]{1,3}){3}$ ]]; then
    echo "Niepoprawny adres IPv4 celu instalacji." >&2
    return 1
  fi
  IFS=. read -r -a octets <<< "$target_ip"
  for octet in "${octets[@]}"; do
    if (( 10#$octet > 255 )); then
      echo "Niepoprawny adres IPv4 celu instalacji." >&2
      return 1
    fi
  done
  if [[ ! "$target_serial" =~ ^(dim|esp)[0-9a-f]{6}$ ]] ||
     [[ ! "$target_web_port" =~ ^[0-9]{1,5}$ ]] ||
     (( 10#$target_web_port < 1 || 10#$target_web_port > 65535 )); then
    echo "Niepoprawny numer seryjny lub port celu instalacji." >&2
    return 1
  fi
  if ! command -v jq >/dev/null; then
    echo "Do sprawdzenia celu instalacji wymagany jest jq." >&2
    return 1
  fi
  if ! response=$(curl --silent --show-error --noproxy '*' --max-time 5 \
      --max-filesize 65536 --write-out $'\n%{http_code}' \
      "http://$target_ip:$target_web_port/text_sensor/serial_no_"); then
    echo "Nie mozna odczytac Serial No. z $target_ip." >&2
    return 1
  fi
  status=${response##*$'\n'}
  body=${response%$'\n'*}
  if [[ "$status" != 200 ]]; then
    echo "Serwer $target_ip odpowiedzial HTTP $status." >&2
    return 1
  fi
  if ! actual=$(printf '%s' "$body" | jq -er \
      'if type == "object" and .id == "text_sensor-serial_no_" and (.state | type == "string")
       then .state else error("Brak czujnika Serial No.") end'); then
    echo "Niepoprawna odpowiedz Serial No. z $target_ip." >&2
    return 1
  fi
  if [[ "$actual" != "$target_serial" ]]; then
    echo "Niezgodny Serial No. dla $target_ip: oczekiwano $target_serial, otrzymano $actual." >&2
    return 1
  fi
  echo "Potwierdzono $actual pod adresem $target_ip." >&2
}

check_clean
if [[ "$action" == install ]]; then
  case "$config" in
    boneIO_dl_01.yaml)
      target_ip=$boneio_dl_01_ip
      target_serial=$boneio_dl_01_serial
      target_web_port=$boneio_dl_01_web_port
      ;;
    boneIO_32_10.yaml)
      target_ip=$boneio_32_10_ip
      target_serial=$boneio_32_10_serial
      target_web_port=$boneio_32_10_web_port
      ;;
    boneIO_dl_02.yaml)
      target_ip=$boneio_dl_02_ip
      target_serial=$boneio_dl_02_serial
      target_web_port=$boneio_dl_02_web_port
      ;;
    *)
      echo "Brak celu instalacji dla $config w skrypcie." >&2
      exit 1
      ;;
  esac
  verify_target
fi
commit=$(git -C "$repo_root" rev-parse --verify HEAD)
short_commit=$(git -C "$repo_root" rev-parse --short=7 "$commit")
echo "Kompilowanie $config z commita $commit"
esphome -s build_git_commit "$short_commit" compile "$script_dir/$config"
if ! check_clean || [[ $(git -C "$repo_root" rev-parse --verify HEAD) != "$commit" ]]; then
  echo "Repozytorium zmienilo sie podczas kompilacji; nie uzywaj jej wyniku." >&2
  exit 1
fi

if [[ "$action" == install ]]; then
  verify_target
  if ! check_clean || [[ $(git -C "$repo_root" rev-parse --verify HEAD) != "$commit" ]]; then
    echo "Repozytorium zmienilo sie przed wgraniem; przerwano instalacje." >&2
    exit 1
  fi
  echo "Wgrywanie $config z commita $commit"
  exec esphome -s build_git_commit "$short_commit" upload "$script_dir/$config" --device "$target_ip"
fi
