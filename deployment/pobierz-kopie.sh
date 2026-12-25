#!/bin/bash
# Pobiera najnowszą kopię bazy z serwera do wskazanego folderu (np. na QNAP). Kopia na tym samym dysku co baza nie
# ochroni przed utratą serwera.
set -euo pipefail
tu=$(cd "$(dirname "$0")" && pwd); . "$tu/polaczenie.sh"
cel=${1:?Podaj folder na kopie}
mkdir -p "$cel"
plik=$(na_serwerze 'ls -t /opt/codelobby/kopie/*.dump | head -1')
scp "${opcje[@]}" -o BatchMode=yes "$SERWER:$plik" "$cel/"
echo "Pobrano $(basename "$plik") do $cel"
