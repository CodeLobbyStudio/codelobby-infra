# Wdrożenie CodeLobby na jeden serwer

Skrypty z tego folderu budują CodeLobby i uruchamiają je na jednym serwerze: stronę, backend, runner, bazę danych i silnik uruchamiający kod, za Caddy z HTTPS.

## Wymagania

- **Serwer:** x86_64 (silnik nie działa na ARM), Debian 13 albo Ubuntu 24.04. Najlepiej z rdzeniami na wyłączność, bo ranking szybkości mierzy czas procesora i na dzielonych rdzeniach wyniki są mniej powtarzalne.
- **Domena:** rekordy `A` dla domeny i `www` wskazujące na serwer.
- **Poczta i logowanie:** dostawca poczty do kodów logowania oraz klienci OAuth Google i GitHub z adresami powrotu `https://DOMENA/api/auth/google/callback` i `https://DOMENA/api/auth/github/callback`. Szczegóły są w `codelobby-backend/docs/WDROZENIE.md`.
- **Komputer, z którego wdrażasz:** Git Bash, Node.js, Java 21, klucz SSH (`ssh-keygen -t ed25519`) oraz repozytoria `codelobby-web`, `codelobby-backend` i `codelobby-runner` obok tego.

## Dostęp do serwera

Serwer przyjmuje logowanie tylko kluczem SSH. Klucz tego komputera dodaje skrypt, który raz pyta o hasło `root` i nigdzie go nie zapisuje:

```powershell
.\podlacz-klucz.ps1 -Serwer root@ADRES_IP
```

Gdy klucz działa, wyłącz logowanie hasłem: plik `/etc/ssh/sshd_config.d/00-codelobby.conf` z wierszami `PasswordAuthentication no`, `KbdInteractiveAuthentication no` i `PermitRootLogin prohibit-password`, a potem `sshd -t && systemctl reload ssh`.

## Pierwsze uruchomienie

W Git Bash, w tym folderze. Najpierw ustawienia: skopiuj wzór i wpisz adres serwera oraz domenę.

```bash
cp serwer.conf.wzor serwer.conf
```

Przygotowanie serwera: aktualizacje, Docker, zapora, losowe hasła wewnętrzne i codzienna kopia bazy.

```bash
./wdroz.sh pierwszy
```

Klucze poczty, Google i GitHuba wpisuje się prosto na serwerze. Skrypt pyta po kolei i nie pokazuje wklejanych wartości:

```bash
ssh -t root@ADRES_IP /opt/codelobby/dane/uzupelnij.sh
```

Budowanie i uruchomienie. Pierwszy raz trwa kilkanaście minut, bo pobiera się silnik:

```bash
./wdroz.sh
```

Na końcu `sprawdz.sh` sprawdza stronę z zewnątrz: HTTPS, bazę, runner, silnik i nagłówki bezpieczeństwa.

## Na co dzień

| Co                    | Polecenie                                                                                                                       |
| --------------------- | ------------------------------------------------------------------------------------------------------------------------------- |
| Nowa wersja           | `./wdroz.sh` (przed zmianą robi kopię bazy; gdy nowa wersja nie wstanie, wraca poprzednia)                                       |
| Powrót do poprzedniej | `ssh root@ADRES_IP /opt/codelobby/aktualne/cofnij.sh`                                                                           |
| Kopia bazy teraz      | `ssh root@ADRES_IP /opt/codelobby/aktualne/kopia.sh zrob`                                                                       |
| Kopia poza serwer     | `./pobierz-kopie.sh FOLDER`                                                                                                     |
| Przywrócenie bazy     | `ssh -t root@ADRES_IP /opt/codelobby/aktualne/kopia.sh przywroc PLIK`                                                           |
| Czy działa            | `./sprawdz.sh https://DOMENA`                                                                                                   |
| Dziennik              | `ssh root@ADRES_IP "cd /opt/codelobby/aktualne && docker compose --env-file /opt/codelobby/dane/.env logs --tail 100 backend"` |

Kopie bazy robią się codziennie i leżą na tym samym serwerze co baza, więc regularnie pobieraj jedną poza serwer.

Nowej wersji nie wgrywaj w czasie zajęć: strona znika na kilkanaście sekund, a trwające uruchomienia kodu się przerywają.

## Próba przed zajęciami

`proba-zajec.mjs` odgrywa całe zajęcia na kontach testowych: wiele osób naraz, Run, oddawanie, ocenianie i ranking.

```bash
node proba-zajec.mjs https://DOMENA konta.txt
```

Konta testowe zakłada i wyłącza polecenie opisane w README backendu. Po próbie wyłącz je i usuń `konta.txt`.

## Hasła i klucze

Hasła i klucze są tylko na serwerze, w `/opt/codelobby/dane`, i nigdy nie trafiają do repozytorium. Tutaj są wyłącznie wzory z pustymi polami: `serwer/env.wzor` i `serwer.conf.wzor`. Liczbę piaskownic i przypisane im rdzenie ustawia się tam przez `LICZBA_PIASKOWNIC` i `CPU_PIASKOWNIC`.

## Co jest w folderze

| Plik                                           | Do czego służy                                            |
| ---------------------------------------------- | --------------------------------------------------------- |
| `wdroz.sh`, `zbuduj.sh`, `spakuj-pliki.mjs`    | Budowanie wydania i wysłanie go na serwer                 |
| `sprawdz.sh`, `proba-zajec.mjs`                | Sprawdzenie działającej strony i próba zajęć              |
| `podlacz-klucz.ps1`, `polaczenie.sh`           | Połączenie SSH z serwerem                                 |
| `pobierz-kopie.sh`                             | Pobranie kopii bazy poza serwer                           |
| `serwer/compose.yaml`, `serwer/Caddyfile`      | Usługi na serwerze oraz HTTPS z nagłówkami                |
| `serwer/przygotuj.sh`, `serwer/uzupelnij.sh`   | Przygotowanie serwera i wpisanie kluczy                   |
| `serwer/aktualizuj.sh`, `serwer/cofnij.sh`     | Wydanie nowej wersji i powrót do poprzedniej              |
| `serwer/kopia.sh`, `serwer/silnik.sh`          | Kopie bazy oraz silnik uruchamiający kod                  |
| `serwer/siec.sh`, `serwer/codelobby-siec.service` | Ustawienia sieci kontenera przyjmującego połączenia    |

`USTAWIENIA=inny.conf ./wdroz.sh` wdraża na inny serwer, na przykład próbny.
