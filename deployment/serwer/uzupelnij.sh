#!/bin/bash
# Pyta o brakujące klucze (poczta, Google, GitHub) i wpisuje je do dane/.env na serwerze. Wklejonych nie pokazuje.
# Można puścić ponownie. uzupelnij.sh wszystko: pyta też o te, które już są (sam Enter zostawia obecny).
set -euo pipefail
P=${KATALOG:-/opt/codelobby}/dane/.env
[[ -f "$P" ]] || { echo "Najpierw przygotuj.sh (brakuje $P)." >&2; exit 1; }
wszystko=nie; [[ "${1:-}" != wszystko ]] || wszystko=tak
wartosc() { sed -n "s/^$1=//p" "$P" | tail -1; }
zapisz() { # nazwa, wartość: ten sam plik i te same prawa, podmieniony jeden wiersz
  local nowy; nowy=$(NAZWA=$1 WARTOSC=$2 awk 'BEGIN{n=ENVIRON["NAZWA"] "="} index($0,n)==1{print n ENVIRON["WARTOSC"]; next} {print}' "$P")
  printf '%s\n' "$nowy" > "$P"
}
zapytaj() { # nazwa, pytanie, wzór, podpowiedź, tajne|jawne
  local jest odp; jest=$(wartosc "$1")
  [[ -z "$jest" || "$wszystko" == tak ]] || return 0
  while true; do
    printf '\n%s\n' "$2"
    [[ -n "$jest" ]] && echo '  (już wpisane, sam Enter zostawia)' || echo '  (sam Enter pomija)'
    printf '  > '
    if [[ "$5" == tajne ]]; then IFS= read -rs odp || odp=; echo; else IFS= read -r odp || odp=; fi
    odp=$(printf '%s' "$odp" | tr -d '[:space:]')
    [[ -n "$odp" ]] || return 0
    # Klucza nie widać, więc łatwo wkleić go dwa razy: zostaje jeden.
    local pol=$(( ${#odp} / 2 ))
    if [[ "$odp" == "${odp:0:pol}${odp:0:pol}" ]]; then odp=${odp:0:pol}; echo '  Wklejone dwa razy, biorę raz.'; fi
    if [[ "$odp" =~ $3 ]]; then zapisz "$1" "$odp"; echo "  Zapisane (${#odp} znaków)."; return 0; fi
    echo "  To nie wygląda dobrze: $4. Spróbuj jeszcze raz."
  done
}
echo 'Wklej to, o co pytam, i naciśnij Enter. Kluczy nie widać podczas wklejania, tak ma być.'
zapytaj MAIL_PASSWORD $'RESEND, klucz do wysyłania e-maili\n  Karta Resend, API keys, Create API key, Sending access. Zaczyna się od re_' '^re_[A-Za-z0-9_]{10,}$' 'klucz Resend zaczyna się od re_' tajne
zapytaj GITHUB_CLIENT_ID 'GITHUB, Client ID' '^[A-Za-z0-9.]{16,30}$' 'to ok. 20 liter i cyfr' jawne
zapytaj GITHUB_CLIENT_SECRET $'GITHUB, Client secret\n  Karta GitHub, przycisk Generate a new client secret. 40 znaków' '^[a-f0-9]{40}$' 'to 40 znaków, cyfry i litery od a do f' tajne
zapytaj GOOGLE_CLIENT_ID 'GOOGLE, identyfikator klienta' '^[A-Za-z0-9-]+\.apps\.googleusercontent\.com$' 'kończy się na .apps.googleusercontent.com' jawne
zapytaj GOOGLE_CLIENT_SECRET $'GOOGLE, Client secret\n  Karta Google, ikona (i) po prawej, Add secret. Zwykle zaczyna się od GOCSPX-' '^[A-Za-z0-9_-]{20,}$' 'to ciąg co najmniej 20 liter i cyfr' tajne
zapytaj EMAIL_CERTYFIKATU $'TWÓJ E-MAIL\n  Przyjdą na niego ostrzeżenia, gdyby certyfikat HTTPS miał wygasnąć' '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$' 'to powinien być adres e-mail' jawne
printf '\nStan:\n'
for n in EMAIL_CERTYFIKATU MAIL_PASSWORD GOOGLE_CLIENT_ID GOOGLE_CLIENT_SECRET GITHUB_CLIENT_ID GITHUB_CLIENT_SECRET; do
  [[ -n "$(wartosc $n)" ]] && echo "  jest     $n" || echo "  BRAKUJE  $n"
done
if grep -qE '^(EMAIL_CERTYFIKATU|MAIL_PASSWORD|GOOGLE_CLIENT_ID|GOOGLE_CLIENT_SECRET|GITHUB_CLIENT_ID|GITHUB_CLIENT_SECRET)=$' "$P"; then
  printf '\nUruchom jeszcze raz, gdy będziesz mieć brakujące.\n'
else
  printf '\nGOTOWE. Wszystko jest wpisane, możesz uruchomić CodeLobby.\n'
fi
