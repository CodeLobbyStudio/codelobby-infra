// Obok każdego pliku tekstowego strony zapisuje jego wersje .br i .gz: serwer wysyła je gotowe, zamiast ściskać
// przy każdym wejściu. Pliki zmienione tak mało, że to się nie opłaca, zostają bez nich.
import { readdirSync, readFileSync, statSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { brotliCompressSync, constants, gzipSync } from 'node:zlib';
let przed = 0, po = 0;
for (const nazwa of readdirSync(process.argv[2], { recursive: true })) {
  const plik = join(process.argv[2], nazwa);
  if (!/\.(js|css|html|svg|json|txt|xml|wasm)$/.test(plik) || !statSync(plik).isFile()) continue;
  const tresc = readFileSync(plik);
  if (tresc.length < 1024) continue;
  const br = brotliCompressSync(tresc, { params: { [constants.BROTLI_PARAM_QUALITY]: 11, [constants.BROTLI_PARAM_SIZE_HINT]: tresc.length } });
  if (br.length > tresc.length * 0.95) continue;
  writeFileSync(plik + '.br', br); writeFileSync(plik + '.gz', gzipSync(tresc, { level: 9 }));
  przed += tresc.length; po += br.length;
}
console.log(`   ściśnięte: ${(przed / 1e6).toFixed(1)} MB -> ${(po / 1e6).toFixed(1)} MB`);
