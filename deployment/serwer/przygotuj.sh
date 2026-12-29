#!/bin/bash
# Pierwsze przygotowanie serwera (Ubuntu 24.04 albo Debian 12/13, jako root). Można puścić ponownie: robi tylko
# to, czego brakuje, a istniejących haseł nie zmienia.
set -euo pipefail
trap 'echo "!! Przerwane w wierszu $LINENO. Popraw i uruchom ponownie." >&2' ERR
[[ $EUID -eq 0 ]] || { echo 'Uruchom jako root.' >&2; exit 1; }
tu=$(cd "$(dirname "$0")" && pwd)
K=/opt/codelobby
. /etc/os-release
[[ "$ID" == ubuntu || "$ID" == debian ]] || { echo "Skrypt zna Ubuntu i Debiana, a tu jest $ID." >&2; exit 1; }
[[ $(uname -m) == x86_64 ]] || { echo 'Silnik wymaga procesora x86_64 (amd64).' >&2; exit 1; }

echo '== Aktualizacje i narzędzia'
export DEBIAN_FRONTEND=noninteractive
apt-get update -q
apt-get upgrade -y -q
apt-get install -y -q ca-certificates curl openssl ufw unattended-upgrades python3
printf 'APT::Periodic::Update-Package-Lists "1";\nAPT::Periodic::Unattended-Upgrade "1";\n' > /etc/apt/apt.conf.d/20auto-upgrades

echo '== Docker'
if ! command -v docker >/dev/null; then
  install -m 0755 -d /etc/apt/keyrings
  curl -fsSL "https://download.docker.com/linux/$ID/gpg" -o /etc/apt/keyrings/docker.asc
  echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/$ID $VERSION_CODENAME stable" > /etc/apt/sources.list.d/docker.list
  apt-get update -q
  apt-get install -y -q docker-ce docker-ce-cli containerd.io docker-compose-plugin
fi
systemctl enable --now docker
[[ $(docker info --format '{{.CgroupVersion}}') == 2 ]] || { echo 'Potrzebne cgroup v2.' >&2; exit 1; }

echo '== Zapora: z internetu tylko SSH i strona'
# Każdy port, na którym słucha SSH: zapora włączona bez niego odcięłaby od serwera.
porty_ssh=$( (sshd -T 2>/dev/null || true) | awk '$1=="port"{print $2}')
for port in ${porty_ssh:-22}; do ufw allow "$port/tcp" >/dev/null; done
ufw allow 80/tcp >/dev/null
ufw allow 443 >/dev/null
ufw --force enable >/dev/null

echo '== Pamięć wymiany (2 GB, na wypadek chwilowego braku pamięci)'
if ! swapon --show | grep -q .; then
  fallocate -l 2G /swapfile && chmod 600 /swapfile && mkswap /swapfile >/dev/null && swapon /swapfile
  grep -q '^/swapfile' /etc/fstab || echo '/swapfile none swap sw 0 0' >> /etc/fstab
fi
echo 'vm.swappiness=10' > /etc/sysctl.d/90-codelobby.conf
sysctl -q --system

echo '== Foldery i hasła'
install -d -m 0755 "$K" "$K/wydania"
install -d -m 0700 "$K/dane" "$K/kopie"
if [[ -f "$tu/uzupelnij.sh" ]]; then install -m 0700 "$tu/uzupelnij.sh" "$K/dane/uzupelnij.sh"; fi
if [[ ! -f "$K/dane/.env" ]]; then
  umask 077
  while IFS= read -r wiersz || [[ -n "$wiersz" ]]; do
    case "$wiersz" in
      *=LOSOWE) printf '%s=%s\n' "${wiersz%%=*}" "$(openssl rand -hex 32)" ;;
      *=LOSOWE_BASE64) printf '%s=%s\n' "${wiersz%%=*}" "$(openssl rand -base64 32)" ;;
      *) printf '%s\n' "$wiersz" ;;
    esac
  done < "$tu/env.wzor" > "$K/dane/.env"
  echo "   Powstał $K/dane/.env. O e-mail, pocztę, Google i GitHub zapyta $K/dane/uzupelnij.sh."
else
  echo "   $K/dane/.env już jest, zostaje bez zmian."
fi

echo '== Codzienna kopia bazy o 3:10'
cat > /etc/systemd/system/codelobby-kopia.service <<'USLUGA'
[Unit]
Description=Kopia bazy CodeLobby
[Service]
Type=oneshot
ExecStart=/opt/codelobby/aktualne/kopia.sh zrob dzienna
USLUGA
cat > /etc/systemd/system/codelobby-kopia.timer <<'ZEGAR'
[Unit]
Description=Codzienna kopia bazy CodeLobby
[Timer]
OnCalendar=*-*-* 03:10:00
Persistent=true
[Install]
WantedBy=timers.target
ZEGAR
systemctl daemon-reload
systemctl enable --now codelobby-kopia.timer >/dev/null
echo '== Większe pierwsze okno TCP dla Caddy (siec.sh)'
install -m 755 "$tu/siec.sh" /opt/codelobby/siec.sh
install -m 644 "$tu/codelobby-siec.service" /etc/systemd/system/codelobby-siec.service
systemctl daemon-reload
systemctl enable --now codelobby-siec.service >/dev/null
echo 'Serwer jest gotowy na pierwsze wydanie.'
