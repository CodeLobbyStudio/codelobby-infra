#!/bin/sh
# Większe pierwsze okno TCP dla połączeń, które przyjmuje Caddy.
#
# Nowe połączenie zaczyna od 10 pakietów (ok. 14 KB) i podwaja to co rundę, a pierwszy obraz strony to
# ok. 450 KB: pięć rund wymiany z serwerem. Przy 50 pakietach wystarczają trzy. Zmierzone na pliku
# 159 KB (30 grudnia 2026, 34 ms do serwera): 95 ms przy 10, 62 ms przy 30, 30 ms przy 60.
#
# Połączenia kończą się w przestrzeni sieciowej kontenera Caddy, więc ustawienie dotyczy tylko jego
# trasy, nie tras serwera. Kontener powstaje od nowa przy wdrożeniu i po restarcie; usługa
# codelobby-siec ustawia to za każdym razem. Cofnięcie: systemctl disable --now codelobby-siec,
# potem restart kontenera Caddy.
OKNO=${OKNO:-50}

ustaw() {
  kontener=$(docker ps -q --filter 'name=codelobby-caddy' | head -n 1)
  [ -n "$kontener" ] || return 0
  pid=$(docker inspect -f '{{.State.Pid}}' "$kontener" 2>/dev/null) || return 0
  [ "${pid:-0}" -gt 0 ] || return 0
  trasa=$(nsenter -t "$pid" -n ip -4 route show default | head -n 1)
  [ -n "$trasa" ] || return 0
  case "$trasa" in
    *"initcwnd $OKNO"*) ;;
    *)
      # Ta sama trasa z jednym dopiskiem; gdy się nie uda, zostaje, jak była.
      # shellcheck disable=SC2086
      nsenter -t "$pid" -n ip -4 route change ${trasa%% initcwnd*} initcwnd "$OKNO" &&
        echo "Pierwsze okno TCP: $OKNO pakietów (kontener $kontener)"
      ;;
  esac
  # Po chwili ciszy połączenie nie zaczyna od zera (edytor dochodzi kilka sekund po stronie).
  nsenter -t "$pid" -n sysctl -qw net.ipv4.tcp_slow_start_after_idle=0 || true
}

ustaw
[ "${1:-}" = raz ] && exit 0
docker events --filter type=container --filter event=start --format '{{.Actor.Attributes.name}}' |
  while read -r nazwa; do
    case "$nazwa" in
      codelobby-caddy*) sleep 1; ustaw ;;
    esac
  done
