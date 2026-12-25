#!/bin/bash
# Buduje paczkę do wysłania na serwer: paczki/codelobby-DATA.tar.gz. Uruchamiaj w Git Bash na tym komputerze.
# Nic nie zapisuje w folderach projektów: ich pliki target i dist mogą być właśnie w użyciu.
set -euo pipefail
tu=$(cd "$(dirname "$0")" && pwd)
. "$tu/${USTAWIENIA:-serwer.conf}"
for f in "$STRONA" "$BACKEND" "$RUNNER"; do [[ -d "$f" ]] || { echo "Nie ma folderu $f" >&2; exit 1; }; done
id=$(date +%Y-%m-%d_%H%M%S)
robocze=$tu/paczki/.robocze; wynik=$tu/paczki/$id
rm -rf "$wynik"; mkdir -p "$robocze" "$wynik/strona"

for f in "$STRONA" "$BACKEND" "$RUNNER"; do
  zmiany=$(git -C "$f" status --porcelain -- src | wc -l)
  [[ $zmiany -eq 0 || "${MIMO_ZMIAN:-}" == tak ]] || { echo "W $f są niezapisane zmiany ($zmiany). Zapisz je w git albo dodaj MIMO_ZMIAN=tak." >&2; exit 1; }
done

jar() { # nazwa, projekt
  local cel=$robocze/$1
  mkdir -p "$cel"; rm -rf "$cel/src"; cp -r "$2/src" "$2/pom.xml" "$2/.mvn" "$2/mvnw" "$2/mvnw.cmd" "$cel/"
  (cd "$cel" && ./mvnw -q -B -ntp -DskipTests clean package)
  cp "$cel"/target/codelobby-"$1"-*.jar "$wynik/$1.jar"
  echo "   $1.jar"
}
! grep -qE ": ['\"]UZUPEŁNIJ" "$STRONA/src/app/pages/legal/legalInfo.ts" || { echo 'Uzupełnij legalInfo.ts: w dokumentach strony zostało „UZUPEŁNIJ”.' >&2; exit 1; }
echo '== Serwer i runner'
jar backend "$BACKEND" & a=$!
jar runner "$RUNNER" & b=$!
wait $a; wait $b

echo '== Strona'
(cd "$STRONA" && VITE_API_BASE_URL=/api VITE_SIGN_IN_PROVIDERS="$LOGOWANIE" VITE_HOSTING="$HOSTING" MSYS2_ENV_CONV_EXCL='VITE_API_BASE_URL' \
  npx vite build --outDir "$(cygpath -m "$wynik/strona")" --emptyOutDir --logLevel error)
node "$tu/spakuj-pliki.mjs" "$(cygpath -m "$wynik/strona")"

echo '== Silnik i skrypty'
mkdir -p "$wynik/silnik"
cp "$RUNNER"/dev/judge0/{compose.yaml,compose.submit.yaml,compose.grading-workers.yaml,compose.large-tests.yaml,judge0.conf.example} "$wynik/silnik/"
cp -r "$RUNNER/dev/judge0/image" "$wynik/silnik/image"
cp "$tu"/serwer/* "$wynik/"
# Skrypty i ustawienia muszą mieć linuksowe końce wierszy, inaczej nie ruszą na serwerze.
find "$wynik" -maxdepth 3 -type f \( -name '*.sh' -o -name '*.rb' -o -name '*.yaml' -o -name '*.example' -o -name 'Caddyfile' -o -name 'env.wzor' \) -exec sed -i 's/\r$//' {} +
chmod +x "$wynik"/*.sh "$wynik"/silnik/image/*.sh
{ echo "$id"; for f in "$STRONA" "$BACKEND" "$RUNNER"; do echo "$(basename "$f") $(git -C "$f" rev-parse --short HEAD) $(git -C "$f" log -1 --format=%s)"; done; } > "$wynik/WERSJA"
tar -C "$tu/paczki" --owner=0 --group=0 -czf "$tu/paczki/codelobby-$id.tar.gz" "$id"
echo "Gotowe: paczki/codelobby-$id.tar.gz ($(du -h "$tu/paczki/codelobby-$id.tar.gz" | cut -f1))"
echo "$id" > "$tu/paczki/ostatnia"
