# Branche un compte Gmail au bloc Courriel de PhoneBox (Windows).
#   irm <adresse de ce fichier> | iex
# Demande l'adresse et un mot de passe d'application Google (https://myaccount.google.com/apppasswords), essaie la
# connexion, et n'enregistre le compte que si elle marche. Le mot de passe reste dans les reglages de PhoneBox, sur ce PC.
& {
  $ErrorActionPreference = 'Stop'
  $u = if ($env:PB_TEST_PHONEBOX) { $env:PB_TEST_PHONEBOX } else { 'http://127.0.0.1:8765' }
  $adresse = "$(Read-Host 'Ton adresse Gmail complete')".Trim()
  if ($adresse -notmatch '^\S+@\S+\.\S+$') { Write-Host 'Ce n''est pas une adresse complete.' -ForegroundColor Red; return }
  $s = Read-Host -AsSecureString 'Mot de passe d''application, 16 lettres (il ne s''affiche pas)'
  $secret = (New-Object Management.Automation.PSCredential 'x', $s).GetNetworkCredential().Password -replace '\s'
  if ($secret -notmatch '^[a-zA-Z]{16}$') { Write-Host 'Il faut le mot de passe d''application de 16 lettres, pas celui de ton compte Google.' -ForegroundColor Red; return }
  function Envoie($chemin, $methode, $corps) {
    $w = New-Object Net.WebClient
    $w.Headers['Content-Type'] = 'application/json'
    [Text.Encoding]::UTF8.GetString($w.UploadData("$u$chemin", $methode, [Text.Encoding]::UTF8.GetBytes(($corps | ConvertTo-Json -Depth 100 -Compress))))
  }
  $compte = [pscustomobject]@{ name = 'Gmail Ubby'; host = 'imap.gmail.com'; port = 993; startTls = $false; username = $adresse; password = $secret; folders = 'INBOX' }
  Write-Host 'Essai de connexion...'
  $r = Envoie '/api/mail/test' 'POST' $compte | ConvertFrom-Json
  if (-not $r.ok) {
    Write-Host "Connexion impossible ($($r.errorKind)). Rien n'a ete enregistre." -ForegroundColor Red
    if ($r.errorKind -eq 'auth') { Write-Host 'Google refuse ce mot de passe, ou Ubby n''autorise pas ce type de connexion.' }
    return
  }
  $w = New-Object Net.WebClient
  $w.Encoding = [Text.Encoding]::UTF8
  $c = $w.DownloadString("$u/api/settings") | ConvertFrom-Json
  if (-not $c.mail) { $c | Add-Member -NotePropertyName mail -NotePropertyValue ([pscustomobject]@{}) -Force }
  $comptes = @($c.mail.accounts | Where-Object { $_ -and $_.username -ne $adresse -and $_.name -ne 'Gmail Ubby' }) + $compte
  $c.mail | Add-Member -NotePropertyName enabled -NotePropertyValue $true -Force
  $c.mail | Add-Member -NotePropertyName accounts -NotePropertyValue $comptes -Force
  [void](Envoie '/api/settings' 'PUT' $c)
  $n = 0; foreach ($d in @($r.folders)) { $n += [int]$d.unread }
  Write-Host "OK : Gmail est branche, $n non lus" -ForegroundColor Green
}
