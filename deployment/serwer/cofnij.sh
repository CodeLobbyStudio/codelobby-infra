#!/bin/bash
# Wraca do poprzedniego wydania strony, serwera i runnera. Bazy nie zmienia (do tego: kopia.sh przywroc).
set -euo pipefail
K=${KATALOG:-/opt/codelobby}
teraz=$(readlink -f "$K/aktualne")
mapfile -t inne < <(find "$K/wydania" -mindepth 1 -maxdepth 1 -type d ! -path "$teraz" -printf '%T@ %p\n' | sort -rn | cut -d' ' -f2-)
cel=${1:-${inne[0]:-}}
[[ -n "$cel" && -x "$cel/aktualizuj.sh" ]] || { echo 'Nie ma wydania, do którego można wrócić.' >&2; exit 1; }
echo "Wracam do: $(head -1 "$cel/WERSJA")"
exec "$cel/aktualizuj.sh"
