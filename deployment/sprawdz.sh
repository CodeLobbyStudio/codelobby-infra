#!/bin/bash
# Czy strona działa z zewnątrz: HTTPS, nagłówki, API, pliki. sprawdz.sh [adres] (-k: własny certyfikat, do prób)
set -uo pipefail
adres=${1:-https://codelobby.dev}; k=${2:-}; zle=0
czy() { if [[ "$2" == "$3" ]]; then echo "  ok   $1"; else echo "  ŹLE  $1: $2 zamiast $3"; zle=1; fi; }
kod() { curl -s $k -o /dev/null -m 20 -w '%{http_code}' "$@"; }
naglowki=$(curl -s $k -m 20 -D - -o /dev/null "$adres/" | tr -d '\r')
ma() { grep -qi "^$1" <<<"$naglowki" && echo tak || echo nie; }
czy 'strona główna' "$(kod "$adres/")" 200
czy 'podstrona po odświeżeniu' "$(kod "$adres/lobbies")" 200
czy 'serwer i baza' "$(curl -s $k -m 20 "$adres/zdrowie" | grep -o '"status":"UP"' | head -1)" '"status":"UP"'
czy 'API bez logowania odmawia' "$(kod "$adres/api/lobbies")" 401
czy 'runner i silnik' "$(curl -s $k -m 20 "$adres/api/capacity" | grep -o '"workers":[0-9]*' | cut -d: -f1)" '"workers"'
czy 'brakujący plik to 404' "$(kod "$adres/assets/nie-ma.js")" 404
czy 'HSTS' "$(ma strict-transport-security)" tak
czy 'Content-Security-Policy' "$(ma content-security-policy)" tak
skrypt=$(curl -s $k -m 20 "$adres/" | grep -o '/assets/index-[^"]*\.js' | head -1)
czy 'skrypty ściśnięte' "$(curl -s $k -m 20 -H 'Accept-Encoding: br' -D - -o /dev/null "$adres$skrypt" | tr -d '\r' | sed -n 's/^[Cc]ontent-[Ee]ncoding: //p')" br
[[ $zle -eq 0 ]] && echo 'Wszystko działa.' || echo 'Coś wymaga poprawy.'
exit $zle
