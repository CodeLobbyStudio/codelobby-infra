#!/bin/bash
# Wysyła paczkę na serwer i ją uruchamia. wdroz.sh          nowa wersja
#                                          wdroz.sh pierwszy  przygotowanie świeżego serwera, bez uruchamiania
set -euo pipefail
tu=$(cd "$(dirname "$0")" && pwd)
. "$tu/polaczenie.sh"
"$tu/zbuduj.sh"
id=$(cat "$tu/paczki/ostatnia")
echo "== Wysyłam na $SERWER"
na_serwerze 'mkdir -p /opt/codelobby/wydania'
scp "${opcje[@]}" -o BatchMode=yes "$tu/paczki/codelobby-$id.tar.gz" "$SERWER:/opt/codelobby/wydania/"
na_serwerze "cd /opt/codelobby/wydania && tar -xzf codelobby-$id.tar.gz && rm codelobby-$id.tar.gz"
if [[ "${1:-}" == pierwszy ]]; then
  na_serwerze "/opt/codelobby/wydania/$id/przygotuj.sh"
  echo "Teraz uzupełnij pocztę, Google i GitHub (ssh -t $SERWER /opt/codelobby/dane/uzupelnij.sh), a potem uruchom: ./wdroz.sh"
else
  na_serwerze "/opt/codelobby/wydania/$id/aktualizuj.sh"
  # Przy pierwszym uruchomieniu certyfikat HTTPS przychodzi po kilkunastu sekundach.
  for _ in $(seq 1 30); do curl -s ${SPRAWDZ_OPCJE:-} -o /dev/null -m 5 "https://$DOMENA/" && break; sleep 2; done
  # shellcheck disable=SC2086
  "$tu/sprawdz.sh" "https://$DOMENA" ${SPRAWDZ_OPCJE:-}
fi
