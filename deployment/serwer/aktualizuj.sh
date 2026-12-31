#!/bin/bash
# Uruchamia wydanie, w którym leży ten skrypt. Gdy nowe nie wstanie, samo wraca poprzednie.
set -euo pipefail
trap 'echo "!! Przerwane w wierszu $LINENO" >&2' ERR
nowe=$(cd "$(dirname "$0")" && pwd -P)
K=${KATALOG:-/opt/codelobby}
[[ -f "$K/dane/.env" ]] || { echo "Najpierw przygotuj.sh (brakuje $K/dane/.env)." >&2; exit 1; }
exec 9> "$K/dane/.wydanie.lock"; flock -n 9 || { echo 'Trwa już inne wydanie.' >&2; exit 1; }
poprzednie=$(readlink -f "$K/aktualne" 2>/dev/null || true)
sklad() { docker compose --project-directory "$1" --env-file "$K/dane/.env" -f "$1/compose.yaml" "${@:2}"; }
sklad "$nowe" config -q

if [[ -n "$poprzednie" && -d "$poprzednie" ]] && sklad "$poprzednie" ps --status running -q db | grep -q .; then
  echo '== Kopia bazy przed wydaniem'
  "$K/aktualne/kopia.sh" zrob przed-wydaniem
fi
# Karty otwarte przed wydaniem proszą jeszcze o pliki tamtej wersji (mają sumę kontrolną w nazwie): zostają tydzień,
# bez nich kliknięcie w starej karcie kończyło się ekranem „Coś poszło nie tak”.
if [[ -n "$poprzednie" && "$poprzednie" != "$nowe" && -d "$poprzednie/strona/assets" ]]; then
  find "$poprzednie/strona/assets" -maxdepth 1 -type f -mtime -7 -exec cp -np -t "$nowe/strona/assets" {} +
fi
echo '== Silnik'
"$nowe/silnik.sh" start
echo '== Strona, serwer i runner'
sklad "$nowe" pull -q --ignore-buildable
if sklad "$nowe" up -d --remove-orphans --wait --wait-timeout 240; then
  ln -sfn "$nowe" "$K/aktualne"
  # Zmienione pliki strony i ustawień: Caddy czyta je bez przerwy w działaniu.
  sklad "$nowe" exec -T caddy caddy reload --config /etc/caddy/Caddyfile >/dev/null 2>&1 || true
  echo "Działa wydanie $(cat "$nowe/WERSJA" 2>/dev/null | head -1)"
  # Zostają trzy ostatnie wydania, do cofnięcia.
  find "$K/wydania" -mindepth 1 -maxdepth 1 -type d ! -path "$nowe" ! -path "${poprzednie:-/brak}" -printf '%T@ %p\n' | sort -rn | tail -n +2 | cut -d' ' -f2- | xargs -r rm -rf --
else
  echo '!! Nowe wydanie nie wstało. Ostatnie wiersze:' >&2
  sklad "$nowe" logs --tail 40 backend runner caddy >&2 || true
  if [[ -n "$poprzednie" && -d "$poprzednie" && "$poprzednie" != "$nowe" ]]; then
    echo '== Wracam do poprzedniego' >&2
    sklad "$poprzednie" up -d --remove-orphans --wait --wait-timeout 240
  fi
  exit 1
fi
