# Lit les espaces (spaces) de Zen Browser et les sites ouverts dans l'un d'eux. Ne modifie rien et n'envoie rien.
# N'affiche que les noms des espaces et les noms de domaine : ni adresses completes, ni titres d'onglets.
#   irm <adresse de ce fichier> | iex          ($Espace = 'Ubby' par defaut)
& {
  param($voulu)
  $ErrorActionPreference = 'Stop'
  if (-not ('PbLz4' -as [type])) {
    Add-Type -TypeDefinition @'
public static class PbLz4 {
  public static byte[] Decode(byte[] s) {
    int n = System.BitConverter.ToInt32(s, 8), i = 12, o = 0;
    if (n < 0 || n > 400000000) throw new System.Exception("taille inattendue");
    byte[] d = new byte[n];
    while (i < s.Length) {
      int t = s[i++], l = t >> 4, b;
      if (l == 15) { do { b = s[i++]; l += b; } while (b == 255); }
      System.Array.Copy(s, i, d, o, l); i += l; o += l;
      if (i >= s.Length) break;
      int back = s[i] | (s[i + 1] << 8); i += 2;
      int m = t & 15;
      if (m == 15) { do { b = s[i++]; m += b; } while (b == 255); }
      for (m += 4; m > 0; m--) { d[o] = d[o - back]; o++; }
    }
    return d;
  }
}
'@
  }
  function Lire($chemin) {
    $f = [IO.File]::Open($chemin, 'Open', 'Read', 'ReadWrite, Delete')
    try { $m = New-Object IO.MemoryStream; $f.CopyTo($m); $o = $m.ToArray() } finally { $f.Dispose() }
    if ([Text.Encoding]::ASCII.GetString($o, 0, 7) -ne 'mozLz40') { throw 'format inattendu' }
    $t = [Text.Encoding]::UTF8.GetString([PbLz4]::Decode($o))
    if ($PSVersionTable.PSVersion.Major -ge 6) { return , ($t | ConvertFrom-Json -AsHashtable) }
    Add-Type -AssemblyName System.Web.Extensions
    $j = New-Object Web.Script.Serialization.JavaScriptSerializer
    $j.MaxJsonLength = [int]::MaxValue; $j.RecursionLimit = 1000
    return , $j.DeserializeObject($t)
  }
  $espaces = @{}; $onglets = New-Object Collections.ArrayList; $actifs = @{}
  function Fouille($x, $prof) {
    if ($prof -gt 7 -or $null -eq $x) { return }
    if ($x -is [Collections.IDictionary]) {
      if ($x.ContainsKey('uuid') -and $x.ContainsKey('name') -and $x['uuid'] -and $x['name']) { $espaces["$($x['uuid'])"] = "$($x['name'])" }
      foreach ($k in 'activeZenSpace', 'activeWorkspace', 'activeSpace') { if ($x.ContainsKey($k) -and $x[$k] -is [string]) { $actifs[$k] = $x[$k] } }
      if ($x.ContainsKey('entries') -and @($x['entries']).Count) {
        $e = @($x['entries']); $i = [Math]::Min($e.Count, [Math]::Max(1, [int]$x['index'])) - 1
        [void]$onglets.Add(@{ espace = "$($x['zenWorkspace'])"; essentiel = [bool]$x['zenEssential']; url = "$($e[$i]['url'])" })
        return
      }
      foreach ($k in @($x.Keys)) { if ($k -notlike '_closed*' -and $k -ne 'closedGroups') { Fouille $x[$k] ($prof + 1) } }
    } elseif ($x -is [Collections.IEnumerable] -and $x -isnot [string]) { foreach ($y in $x) { Fouille $y ($prof + 1) } }
  }
  $racine = if ($env:PB_TEST_ZEN) { $env:PB_TEST_ZEN } else { Join-Path $env:APPDATA 'zen\Profiles' }
  if (-not (Test-Path -LiteralPath $racine)) { Write-Host 'Zen introuvable sur ce PC' -ForegroundColor Red; return }
  $profil = Get-ChildItem -LiteralPath $racine -Directory | Where-Object { Test-Path (Join-Path $_.FullName 'prefs.js') } |
    Sort-Object { (Get-Item (Join-Path $_.FullName 'prefs.js')).LastWriteTime } -Descending | Select-Object -First 1
  if (-not $profil) { Write-Host 'Profil Zen introuvable' -ForegroundColor Red; return }
  foreach ($n in 'zen-sessions.jsonlz4', 'sessionstore-backups/recovery.jsonlz4', 'sessionstore.jsonlz4') {
    $f = Join-Path $profil.FullName $n
    if (-not (Test-Path -LiteralPath $f)) { Write-Host "$n : absent"; continue }
    try { Fouille (Lire $f) 0; Write-Host "$n : lu, modifie il y a $([int]((Get-Date) - (Get-Item -LiteralPath $f).LastWriteTime).TotalSeconds) s" } catch { Write-Host "$n : illisible ($($_.Exception.Message))" -ForegroundColor Yellow }
  }
  $pref = Select-String -LiteralPath (Join-Path $profil.FullName 'prefs.js') -Pattern '"zen\.workspaces\.active[^"]*",\s*"([^"]+)"' | Select-Object -First 1
  if ($pref) { $actifs['prefs'] = $pref.Matches[0].Groups[1].Value }
  Write-Host "Espaces : $(@($espaces.Values | Sort-Object -Unique) -join ', ')"
  foreach ($k in $actifs.Keys) { $a = "$($actifs[$k])"; Write-Host "Espace actif ($k) : $(if ($espaces[$a]) { $espaces[$a] } else { 'inconnu' })" }
  $ids = @($espaces.Keys | Where-Object { $espaces[$_] -like "*$voulu*" })
  if (-not $ids) { Write-Host "Aucun espace ne contient '$voulu' dans son nom" -ForegroundColor Yellow; return }
  $sites = { param($l) @($l | ForEach-Object { try { $u = [uri]$_.url; if ($u.Scheme -like 'http*') { $u.Host -replace '^www\.' } } catch { } } | Group-Object | Sort-Object Name | ForEach-Object { $_.Name }) }
  Write-Host "Sites dans $($espaces[$ids[0]]) :" -ForegroundColor Green
  & $sites @($onglets | Where-Object { $ids -contains $_.espace -and -not $_.essentiel }) | ForEach-Object { Write-Host "  $_" }
  $ess = & $sites @($onglets | Where-Object { $_.essentiel })
  if ($ess) { Write-Host 'Onglets essentiels :'; $ess | ForEach-Object { Write-Host "  $_" } }
} $(if ($Espace) { $Espace } else { 'Ubby' })
