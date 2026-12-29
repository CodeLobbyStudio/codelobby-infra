# Podłącza klucz SSH tego komputera do nowego serwera. Hasło root wpisujesz raz; nigdzie się nie zapisuje.
param([Parameter(Mandatory)][string]$Serwer)
$klucz = (Get-Content "$env:USERPROFILE\.ssh\id_ed25519.pub" -TotalCount 1).Trim()
$znak = "$env:TEMP\codelobby-klucz.txt"
$naSerwerze = "umask 077; mkdir -p /root/.ssh; touch /root/.ssh/authorized_keys; grep -qxF '$klucz' /root/.ssh/authorized_keys || echo '$klucz' >> /root/.ssh/authorized_keys"
Write-Host ''
Write-Host "  Podłączam ten komputer do serwera $Serwer" -ForegroundColor Cyan
Write-Host '  1. Skopiuj hasło root z e-maila z adresem IP (samo hasło, bez spacji).'
Write-Host '  2. Wróć tutaj i naciśnij Enter.'
Write-Host '  3. Gdy pojawi się "password:", wklej hasło (Ctrl+V albo prawy przycisk myszy) i naciśnij Enter.'
Write-Host '     Hasła nie widać podczas wklejania, tak ma być.'
Write-Host ''
for ($proba = 1; $proba -le 5; $proba++) {
  Read-Host '  Masz skopiowane hasło? Naciśnij Enter' -AsSecureString | Out-Null
  ssh -o StrictHostKeyChecking=yes -o PubkeyAuthentication=no -o NumberOfPasswordPrompts=2 $Serwer $naSerwerze
  if ($LASTEXITCODE -eq 0) {
    Set-Content $znak 'gotowe'
    Write-Host ''
    Write-Host '  GOTOWE. Ten komputer łączy się teraz z serwerem kluczem, bez hasła.' -ForegroundColor Green
    exit 0
  }
  Write-Host ''
  Write-Host "  Nie udało się (próba $proba z 5). Skopiuj hasło jeszcze raz, poczekaj chwilę i spróbuj ponownie." -ForegroundColor Yellow
  Start-Sleep -Seconds 5
}
Write-Host '  Nie udało się. Sprawdź adres serwera i hasło, a potem uruchom skrypt jeszcze raz.' -ForegroundColor Red
exit 1
