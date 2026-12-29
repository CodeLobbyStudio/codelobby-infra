#!/bin/bash
# Silnik uruchamiający kod uczestników (Judge0). silnik.sh start | stop | stan
set -euo pipefail
trap 'echo "!! Przerwane w wierszu $LINENO" >&2' ERR
cd "$(dirname "$0")/silnik"
D=${DANE:-/opt/codelobby/dane}
[[ -f "$D/.env" ]] || { echo "Brakuje $D/.env" >&2; exit 1; }
wartosc() { sed -n "s/^$1=//p" "$D/.env" | tail -1; }
conf=$D/judge0.conf
piaskownice=$(wartosc LICZBA_PIASKOWNIC); piaskownice=${piaskownice:-3}
if [[ ! -f "$conf" ]]; then
  umask 077
  while IFS= read -r wiersz || [[ -n "$wiersz" ]]; do
    case "$wiersz" in
      POSTGRES_PASSWORD=|REDIS_PASSWORD=|SECRET_KEY_BASE=) printf '%s=%s\n' "${wiersz%%=*}" "$(openssl rand -hex 32)" ;;
      *) printf '%s\n' "$wiersz" ;;
    esac
  done < judge0.conf.example > "$conf"
fi
# Te wartości idą za ustawieniami serwera i limitami runnera także później; hasła zostają.
# Nowy plik tylko przy zmianie: Docker sam jej nie zauważa, więc wtedy silnik powstaje od nowa.
odswiez=()
nowy=$(sed "s/^COUNT=.*/COUNT=$piaskownice/; s/^MAX_MAX_FILE_SIZE=.*/MAX_MAX_FILE_SIZE=4096/; s/^MAX_CPU_TIME_LIMIT=.*/MAX_CPU_TIME_LIMIT=20/; s/^MAX_WALL_TIME_LIMIT=.*/MAX_WALL_TIME_LIMIT=32/" "$conf")
if [[ "$nowy" != "$(cat "$conf")" ]]; then
  printf '%s\n' "$nowy" > "$conf"
  odswiez=(--force-recreate)
fi
# Silnik czyta ten plik jako użytkownik 1000 (judge0 w jego obrazie). Folder nad nim otwiera tylko root.
chown 1000:0 "$conf"
chmod 400 "$conf"
export JUDGE0_CONFIG_FILE=$conf
export CODELOBBY_ARTIFACT_KEY=$(wartosc KLUCZ_SILNIKA)
export CODELOBBY_GRADING_CPUS=$(wartosc CPU_PIASKOWNIC)
[[ ${#CODELOBBY_ARTIFACT_KEY} -ge 32 && -n "$CODELOBBY_GRADING_CPUS" ]] || { echo 'Uzupełnij KLUCZ_SILNIKA i CPU_PIASKOWNIC w .env' >&2; exit 1; }
sklad=(docker compose --env-file "$conf" -f compose.yaml -f compose.submit.yaml -f compose.grading-workers.yaml -f compose.large-tests.yaml)
case "${1:-}" in
  start) "${sklad[@]}" up -d --wait --wait-timeout 300 "${odswiez[@]}" ;;
  stop) "${sklad[@]}" stop ;;
  stan) "${sklad[@]}" ps ;;
  *) echo 'silnik.sh start | stop | stan' >&2; exit 2 ;;
esac
