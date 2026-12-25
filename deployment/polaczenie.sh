# Ustawienia i połączenie SSH, wspólne dla skryptów (USTAWIENIA=inny.conf: inny serwer, np. próbny).
conf=$(dirname "${BASH_SOURCE[0]}")/${USTAWIENIA:-serwer.conf}
[[ -f "$conf" ]] || { echo "Brakuje $conf. Skopiuj serwer.conf.wzor do serwer.conf i wpisz adres serwera." >&2; exit 1; }
. "$conf"
[[ "$SERWER" != *ADRES_IP* ]] || { echo 'Wpisz adres serwera w serwer.conf.' >&2; exit 1; }
# Nowy serwer: jego klucz zapamiętany przy pierwszym połączeniu, każda późniejsza zmiana zatrzyma skrypt.
opcje=(-o StrictHostKeyChecking=accept-new -o ConnectTimeout=15)
[[ -n "${KLUCZ_SSH:-}" ]] && opcje+=(-i "$KLUCZ_SSH" -o IdentitiesOnly=yes)
[[ -n "${ZNANE_SERWERY:-}" ]] && opcje+=(-o "UserKnownHostsFile=$ZNANE_SERWERY")
na_serwerze() { ssh "${opcje[@]}" -o BatchMode=yes "$SERWER" "$@"; }
