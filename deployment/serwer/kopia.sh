#!/bin/bash
# Kopie bazy. kopia.sh zrob [nazwa] | lista | przywroc PLIK
set -euo pipefail
K=${KATALOG:-/opt/codelobby}
sklad() { docker compose --project-directory "$K/aktualne" --env-file "$K/dane/.env" -f "$K/aktualne/compose.yaml" "$@"; }
case "${1:-}" in
  zrob)
    plik=$K/kopie/$(date +%Y-%m-%d_%H%M)-${2:-reczna}.dump
    umask 077
    sklad exec -T db pg_dump -U codelobby -d codelobby -Fc > "$plik.tmp"
    # Kopia, której nie da się odczytać, nie jest kopią.
    sklad exec -T db pg_restore --list < "$plik.tmp" > /dev/null
    mv "$plik.tmp" "$plik"
    echo "$plik ($(du -h "$plik" | cut -f1))"
    # Dzienne z dwóch tygodni; robione przed wydaniami i ręczne: ostatnie dwadzieścia.
    find "$K/kopie" -name '*-dzienna.dump' -mtime +14 -delete
    find "$K/kopie" -name '*.dump' ! -name '*-dzienna.dump' -printf '%T@ %p\n' | sort -rn | tail -n +21 | cut -d' ' -f2- | xargs -r rm --
    ;;
  lista) ls -lh "$K/kopie" ;;
  przywroc)
    [[ -f "${2:-}" ]] || { echo 'Podaj plik kopii.' >&2; exit 2; }
    echo "Obecna baza zostanie ZASTĄPIONA kopią $2. Najpierw robię kopię obecnej."
    read -r -p 'Wpisz TAK, żeby kontynuować: ' odp
    [[ "$odp" == TAK ]] || exit 1
    "$0" zrob przed-przywroceniem
    sklad stop backend
    sklad exec -T db pg_restore -U codelobby -d codelobby --clean --if-exists --no-owner --single-transaction < "$2"
    sklad up -d --wait backend
    echo 'Przywrócono.'
    ;;
  *) echo 'kopia.sh zrob [nazwa] | lista | przywroc PLIK' >&2; exit 2 ;;
esac
