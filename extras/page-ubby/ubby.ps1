# Page Ubby pour PhoneBox (Windows) : agenda, ClickUp, Intercom, Gmail et LinkedIn quand l'espace Ubby de Zen est ouvert.
#   irm <adresse de ce fichier> | iex
# Installe la page et la regle dans PhoneBox, et un petit programme de surveillance qui demarre avec la session
# (tache planifiee "PhoneBox Ubby"). Les cles sont chiffrees par Windows pour ce compte et ne quittent ce PC que vers
# ClickUp et Intercom. Relancez-le pour changer une cle ; Entree garde celle qui est deja la.
# Desinstaller : Unregister-ScheduledTask 'PhoneBox Ubby', puis supprimer %LOCALAPPDATA%\PhoneBoxUbby.
& {
  $ErrorActionPreference = 'Stop'
  $surveillance = @'
# Surveillance de l'espace Ubby de Zen, installee par ubby.ps1. Journal : ubby.log, a cote de ce fichier.
$ErrorActionPreference = 'Stop'
$ici = Split-Path -Parent $MyInvocation.MyCommand.Path
$phonebox = if ($env:PB_TEST_PHONEBOX) { $env:PB_TEST_PHONEBOX } else { 'http://127.0.0.1:8765' }
$clickup = if ($env:PB_TEST_CLICKUP) { $env:PB_TEST_CLICKUP } else { 'https://api.clickup.com' }
$intercoms = if ($env:PB_TEST_INTERCOM) { @($env:PB_TEST_INTERCOM) } else { @('https://api.intercom.io', 'https://api.eu.intercom.io', 'https://api.au.intercom.io') }
$racine = if ($env:PB_TEST_ZEN) { $env:PB_TEST_ZEN } else { Join-Path $env:APPDATA 'zen\Profiles' }
$voulu = 'Ubby'
$repos = 300   # secondes sans Zen au premier plan avant de rendre l'ecran
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
function Note($t) {
  $f = Join-Path $ici 'ubby.log'
  if ((Test-Path -LiteralPath $f) -and (Get-Item -LiteralPath $f).Length -gt 200000) { Remove-Item -LiteralPath $f }
  Add-Content -LiteralPath $f -Value "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') $t"
}
Add-Type -TypeDefinition '
using System; using System.Runtime.InteropServices;
public static class PbUbby {
  [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr w, out uint p);
  public static int Front() { uint p; GetWindowThreadProcessId(GetForegroundWindow(), out p); return (int)p; }
  public static byte[] Decode(byte[] s) {
    int n = BitConverter.ToInt32(s, 8), i = 12, o = 0;
    if (n < 0 || n > 400000000) throw new Exception("taille inattendue");
    byte[] d = new byte[n];
    while (i < s.Length) {
      int t = s[i++], l = t >> 4, b;
      if (l == 15) { do { b = s[i++]; l += b; } while (b == 255); }
      Array.Copy(s, i, d, o, l); i += l; o += l;
      if (i >= s.Length) break;
      int back = s[i] | (s[i + 1] << 8); i += 2;
      int m = t & 15;
      if (m == 15) { do { b = s[i++]; m += b; } while (b == 255); }
      for (m += 4; m > 0; m--) { d[o] = d[o - back]; o++; }
    }
    return d;
  }
}'
function Octets($chemin) {
  $f = [IO.File]::Open($chemin, 'Open', 'Read', 'ReadWrite, Delete')
  try { $m = New-Object IO.MemoryStream; $f.CopyTo($m); return , $m.ToArray() } finally { $f.Dispose() }
}
function Session($chemin) { return [Text.Encoding]::UTF8.GetString([PbUbby]::Decode((Octets $chemin))) }

# --- quel espace de Zen est ouvert : le fichier ecrit en dernier a raison
$vus = @{}; $idUbby = $null; $actifs = @{}; $badges = @{}
function LireZen {
  $profil = Get-ChildItem -LiteralPath $racine -Directory -ErrorAction SilentlyContinue | Where-Object { Test-Path (Join-Path $_.FullName 'prefs.js') } |
    Sort-Object { (Get-Item (Join-Path $_.FullName 'prefs.js')).LastWriteTime } -Descending | Select-Object -First 1
  if (-not $profil) { return }
  foreach ($n in 'zen-sessions.jsonlz4', 'sessionstore-backups/recovery.jsonlz4', 'prefs.js') {
    $f = Join-Path $profil.FullName $n
    if (-not (Test-Path -LiteralPath $f)) { continue }
    $date = (Get-Item -LiteralPath $f).LastWriteTimeUtc
    if ($vus[$n] -eq $date) { continue }
    try {
      if ($n -eq 'prefs.js') { $t = [Text.Encoding]::UTF8.GetString((Octets $f)); $m = [regex]::Match($t, '"zen\.workspaces\.active",\s*"([^"]+)"') }
      else {
        $t = Session $f
        $m = [regex]::Match($t, '"activeZenSpace"\s*:\s*"([^"]+)"')
        # un espace : un objet avec "uuid" et "name", dans un ordre ou dans l'autre
        foreach ($o in [regex]::Matches($t, '\{[^{}]*"uuid"\s*:\s*"[^"]+"[^{}]*')) {
          if ([regex]::Match($o.Value, '"name"\s*:\s*"([^"]*)"').Groups[1].Value -like "*$voulu*") { $script:idUbby = [regex]::Match($o.Value, '"uuid"\s*:\s*"([^"]+)"').Groups[1].Value }
        }
        # les compteurs que LinkedIn et WhatsApp mettent dans le titre de leur onglet : "(3) ..."
        if ($n -like '*recovery*') {
          foreach ($s in @(@('linkedin', 'linkedin\.com'), @('whatsapp', 'web\.whatsapp\.com'))) {
            $b = $null
            foreach ($o in [regex]::Matches($t, '\{"url"\s*:\s*"https://(?:www\.)?' + $s[1] + '[^"]*"\s*,\s*"title"\s*:\s*"(?:\((\d+)\+?\))?')) { $b = [int]('0' + $o.Groups[1].Value) }
            $badges[$s[0]] = $b
          }
        }
      }
      if ($m.Success) { $actifs[$n] = @($date, $m.Groups[1].Value) }
      $vus[$n] = $date
    } catch { }   # Zen est en train d'ecrire : au prochain tour
  }
}
function SurUbby {
  $d = $actifs.Values | Sort-Object { $_[0] } -Descending | Select-Object -First 1
  return [bool]($idUbby -and $d -and $d[1] -eq $idUbby)
}
function ZenDevant {
  if ($env:PB_TEST_ZEN) { return $true }
  try { return (Get-Process -Id ([PbUbby]::Front()) -ErrorAction Stop).ProcessName -eq 'zen' } catch { return $false }
}

# --- ClickUp et Intercom
function Cle($nom) {
  $f = Join-Path $ici "$nom.cle"
  if (-not (Test-Path -LiteralPath $f)) { return $null }
  $s = ConvertTo-SecureString (Get-Content -LiteralPath $f -Raw).Trim()
  return (New-Object Management.Automation.PSCredential 'x', $s).GetNetworkCredential().Password
}
function Demande($url, $entetes, $corps) {
  $w = New-Object Net.WebClient
  $w.Encoding = [Text.Encoding]::UTF8
  foreach ($k in $entetes.Keys) { $w.Headers[$k] = $entetes[$k] }
  if ($corps) { $w.Headers['Content-Type'] = 'application/json'; $t = [Text.Encoding]::UTF8.GetString($w.UploadData($url, 'POST', [Text.Encoding]::UTF8.GetBytes($corps))) }
  else { $t = $w.DownloadString($url) }
  return $t | ConvertFrom-Json
}
function Raison($e) {
  $x = $e.Exception; while ($x -and $x -isnot [Net.WebException]) { $x = $x.InnerException }
  $c = if ($x -and $x.Response) { [int]$x.Response.StatusCode } else { 0 }
  if ($c -eq 401 -or $c -eq 403) { return 'refuse' }
  return 'panne'
}
function Court($t) { $t = ([regex]::Replace("$t", '<[^>]+>', ' ') -replace '\s+', ' ').Trim(); $t = [Net.WebUtility]::HtmlDecode($t); if ($t.Length -gt 90) { $t = $t.Substring(0, 90) }; return $t }
$moi = $null
function LireClickUp {
  $r = @{ taches = @(); total = 0; messages = @(); etat = 'ok'; etatMessages = 'ok' }
  $cle = Cle 'clickup'
  if (-not $cle) { $r.etat = 'cle'; $r.etatMessages = 'cle'; return $r }
  $h = @{ Authorization = $cle }
  try {
    if (-not $moi) {
      $u = (Demande "$clickup/api/v2/user" $h).user
      $noms = @{}; $equipes = @((Demande "$clickup/api/v2/team" $h).teams)
      foreach ($e in $equipes) { foreach ($m in $e.members) { $noms["$($m.user.id)"] = "$($m.user.username)" } }
      $script:moi = @{ id = "$($u.id)"; noms = $noms; equipes = @($equipes | ForEach-Object { "$($_.id)" }) }
    }
    $t = @()
    foreach ($e in $moi.equipes) { $t += @((Demande "$clickup/api/v2/team/$e/task?assignees[]=$($moi.id)&subtasks=true&include_closed=false&page=0" $h).tasks) }
    $t = @($t | Where-Object { $_ })
    $r.total = $t.Count
    $r.taches = @($t | Sort-Object @{ e = { if ($_.due_date) { [long]$_.due_date } else { [long]::MaxValue } } } | Select-Object -First 6 | ForEach-Object {
      @{ n = Court $_.name; d = $(if ($_.due_date) { [long]$_.due_date } else { $null }); c = "$($_.status.color)"; l = Court $_.list.name } })
  } catch { $r.etat = Raison $_; Note "ClickUp, taches : $($_.Exception.Message)"; if (-not $moi) { $r.etatMessages = $r.etat; return $r } }
  # les conversations passent par une API que ClickUp dit experimentale : une panne n'arrete pas les taches
  try {
    $l = @()
    foreach ($e in $moi.equipes) {
      $canaux = @((Demande "$clickup/api/v3/workspaces/$e/chat/channels?limit=50&is_follower=true" $h).data) | Where-Object { $_ } |
        Sort-Object @{ e = { "$($_.latest_comment_at)" }; Descending = $true } | Select-Object -First 5
      foreach ($c in $canaux) {
        $m = @((Demande "$clickup/api/v3/workspaces/$e/chat/channels/$($c.id)/messages?limit=5&content_format=text/plain" $h).data) | Where-Object { $_ -and "$($_.user_id)" -ne $moi.id } | Select-Object -First 1
        if ($m) { $l += @{ q = Court $moi.noms["$($m.user_id)"]; s = $(if ("$($c.type)" -eq 'CHANNEL') { Court $c.name } else { '' }); t = Court $m.content; d = [long]('0' + ("$($m.date)" -replace '\D')) } }
      }
    }
    $r.messages = @($l | Sort-Object { $_.d } -Descending | Select-Object -First 4)
  } catch { $r.etatMessages = Raison $_; Note "ClickUp, conversations : $($_.Exception.Message)" }
  return $r
}
$serveur = $null
function LireIntercom {
  $r = @{ tickets = @(); total = 0; etat = 'ok' }
  $cle = Cle 'intercom'
  if (-not $cle) { $r.etat = 'cle'; return $r }
  $h = @{ Authorization = "Bearer $cle"; Accept = 'application/json'; 'Intercom-Version' = '2.11' }
  $q = '{"query":{"field":"open","operator":"=","value":true},"sort":{"field":"updated_at","order":"descending"},"pagination":{"per_page":10}}'
  foreach ($s in $(if ($serveur) { @($serveur) } else { $intercoms })) {
    try {
      $x = Demande "$s/conversations/search" $h $q
      $script:serveur = $s
      $r.etat = 'ok'; $r.total = [int]$x.total_count
      $r.tickets = @(@($x.conversations) | Where-Object { $_ } | Select-Object -First 5 | ForEach-Object {
        $sujet = Court $_.title; if (-not $sujet) { $sujet = Court $_.source.subject }; if (-not $sujet) { $sujet = Court $_.source.body }
        @{ q = Court $_.source.author.name; t = $sujet; d = [long]$_.updated_at * 1000; a = $(if ($_.waiting_since) { [long]$_.waiting_since * 1000 } else { $null }) } })
      return $r
    } catch { $r.etat = Raison $_; $erreur = $_.Exception.Message }
  }
  Note "Intercom : $erreur"
  return $r
}
function Pousse($cle, $valeur, $duree) {
  $w = New-Object Net.WebClient
  $w.Headers['Content-Type'] = 'application/json; charset=utf-8'
  [void]$w.UploadData("$phonebox/api/push/$($cle)?ttl=$duree", 'POST', [Text.Encoding]::UTF8.GetBytes((ConvertTo-Json -InputObject $valeur -Depth 8 -Compress)))
}

$seul = New-Object Threading.Mutex $false, 'PhoneBoxUbby'
if (-not $seul.WaitOne(0)) { return }
Note 'demarrage'
$devant = [DateTime]::MinValue; $etat = $null; $dit = [DateTime]::MinValue; $lu = [DateTime]::MinValue; $fin = if ($env:PB_TEST_TOURS) { [int]$env:PB_TEST_TOURS } else { -1 }
$donnees = $null; $vuBadges = ''
while ($fin -ne 0) {
  try {
    LireZen
    $maintenant = Get-Date
    if (ZenDevant) { $devant = $maintenant }
    $on = (SurUbby) -and ($maintenant - $devant).TotalSeconds -lt $repos
    if ($on -ne $etat -or ($maintenant - $dit).TotalSeconds -ge 60) { Pousse 'ubby-actif' $on 180; if ($on -ne $etat) { Note "ecran : $on" }; $etat = $on; $dit = $maintenant }
    # les services ne sont lus que pendant que l'ecran sert, une fois par minute
    $b = "$($badges['linkedin'])/$($badges['whatsapp'])"
    if ($on -and ($maintenant - $lu).TotalSeconds -ge 60) { $donnees = @{ clickup = LireClickUp; intercom = LireIntercom }; $lu = $maintenant; $vuBadges = $null }
    if ($on -and $donnees -and $b -ne $vuBadges) { $donnees.linkedin = $badges['linkedin']; $donnees.whatsapp = $badges['whatsapp']; Pousse 'ubby' $donnees 86400; $vuBadges = $b }
  } catch { if ("$($_.Exception.Message)" -ne $derniere) { $derniere = "$($_.Exception.Message)"; Note "erreur : $derniere" } }
  if ($fin -gt 0) { $fin-- }
  Start-Sleep -Seconds 2
}
'@
  $html = @'
<style>
*{box-sizing:border-box}
body{font:14px "sans-serif-condensed","Roboto Condensed",Roboto,sans-serif;color:#eef2f4;display:flex;flex-direction:column;gap:6px}
.k{background:rgba(8,10,12,.6);border:1px solid rgba(255,255,255,.07);border-radius:6px;padding:8px 10px;overflow:hidden;min-height:0;flex:1}
.k.g{flex:1.35}
h2{margin:0 0 4px;font-size:13px;font-weight:700;color:#a3b0b8;display:flex;justify-content:space-between}
h2 b{color:#fff}
.r{display:flex;gap:8px;padding:4.5px 0;border-top:1px solid rgba(255,255,255,.09);align-items:baseline;white-space:nowrap}
.r:first-of-type{border:0}
.r p{margin:0;flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;font-size:14.5px}
.r small{color:#a3b0b8;font-size:12px;flex:none}
.late small{color:#ff9385}
.d{width:9px;height:9px;border-radius:3px;flex:none;background:#3aa9a1}
.n{color:#a3b0b8;padding:6px 0}
#pills{display:flex;gap:6px;flex:none}
#pills div{flex:1;background:rgba(8,10,12,.6);border:1px solid rgba(255,255,255,.07);border-radius:6px;padding:7px 10px;display:flex;justify-content:space-between;font-size:13px}
#pills b{border-radius:6px;padding:0 7px}
#pills .o b{background:#a23055}
</style>
<div id="root"></div>
<script>
var VUE='__VUE__',X=null,R=document.body;document.getElementById('root').remove();
function e(t,c,x){var n=document.createElement(t);if(c)n.className=c;if(x!=null)n.textContent=x;return n}
function ago(t){if(!t)return '';var m=Math.max(0,Math.round((Date.now()-t)/6e4));return m<60?m+' min':m<1440?Math.floor(m/60)+' h':Math.floor(m/1440)+' j'}
function due(t){if(!t)return ['',false];var d=new Date(t),a=new Date(),k=Math.round((new Date(d.getFullYear(),d.getMonth(),d.getDate())-new Date(a.getFullYear(),a.getMonth(),a.getDate()))/864e5);
return [k===0?"aujourd'hui":k===1?'demain':k===-1?'hier':k<0?'il y a '+-k+' j':k<7?['dim.','lun.','mar.','mer.','jeu.','ven.','sam.'][d.getDay()]:d.getDate()+'/'+(d.getMonth()+1),k<0]}
function card(title,count,state,rows,none,run,cls){var k=e('div','k '+(cls||'')),h=e('h2');h.appendChild(e('span','',title));h.appendChild(e('b','',state==='ok'&&count?count:''));k.appendChild(h);k.onclick=function(){phonebox.run(run)};
var m={cle:'Cl\u00e9 \u00e0 ajouter sur le PC',refuse:'Cl\u00e9 refus\u00e9e',panne:'Service injoignable'}[state];
if(m||!rows.length)k.appendChild(e('div','n',m||none));else rows.forEach(function(r){k.appendChild(r)});return k}
function row(b,t,s,late,dot){var r=e('div','r'+(late?' late':'')),p=e('p');if(dot){var d=e('span','d');if(/^#[0-9a-f]{3,6}$/i.test(dot))d.style.background=dot;r.appendChild(d)}
if(b)p.appendChild(e('b','',b+' '));p.appendChild(document.createTextNode(t||''));r.appendChild(p);r.appendChild(e('small','',s));return r}
function draw(){R.querySelectorAll('.k,#pills').forEach(function(n){n.remove()});if(!X){R.appendChild(card('Ubby','','ok',[],'En attente des donn\u00e9es','ubby-clickup'));return}
if(VUE==='travail'){var c=X.clickup||{};
R.appendChild(card('Mes t\u00e2ches ClickUp',c.total,c.etat,(c.taches||[]).map(function(t){var d=due(t.d);return row('',t.n,d[0],d[1],t.c||'#3aa9a1')}),'Aucune t\u00e2che ouverte','ubby-clickup','g'));
R.appendChild(card('Conversations ClickUp','',c.etatMessages,(c.messages||[]).map(function(m){return row((m.q||'')+(m.s?' #'+m.s:''),m.t,ago(m.d))}),'Aucun message','ubby-clickup'))}
else{var i=X.intercom||{},P=e('div');P.id='pills';[['LinkedIn',X.linkedin,'ubby-linkedin'],['WhatsApp',X.whatsapp,'ubby-whatsapp']].forEach(function(z){if(z[1]==null)return;var d=e('div',z[1]>0?'o':'');d.appendChild(e('span','',z[0]));d.appendChild(e('b','',z[1]));d.onclick=function(){phonebox.run(z[2])};P.appendChild(d)});if(P.firstChild)R.appendChild(P);
R.appendChild(card('Tickets Intercom',i.total?i.total+' ouverts':'',i.etat,(i.tickets||[]).map(function(t){var w=t.a&&Date.now()-t.a>36e5;return row(t.q,t.t,w?'attend '+ago(t.a):ago(t.d),w)}),'Aucun ticket ouvert','ubby-intercom'))}}
phonebox.on('push',function(m){X=m&&m.ubby&&m.ubby.data||null;draw()});setInterval(draw,30000);draw();
</script>
'@
  # --- le programme de surveillance et ses cles
  $dossier = if ($env:PB_TEST_DOSSIER) { $env:PB_TEST_DOSSIER } else { Join-Path $env:LOCALAPPDATA 'PhoneBoxUbby' }
  [void](New-Item -ItemType Directory -Force -Path $dossier)
  $fichier = Join-Path $dossier 'surveillance.ps1'
  if (Get-Command Stop-ScheduledTask -ErrorAction SilentlyContinue) { Stop-ScheduledTask -TaskName 'PhoneBox Ubby' -ErrorAction SilentlyContinue }
  [IO.File]::WriteAllText($fichier, $surveillance)
  foreach ($k in @(@('clickup', 'ClickUp'), @('intercom', 'Intercom'))) {
    if ($env:PB_TEST_DOSSIER) { continue }
    $f = Join-Path $dossier "$($k[0]).cle"
    $s = Read-Host -AsSecureString "Cle $($k[1]) (elle ne s'affiche pas ; Entree pour $(if (Test-Path -LiteralPath $f) { 'garder l''ancienne' } else { 'passer' }))"
    if ($s.Length) { [IO.File]::WriteAllText($f, (ConvertFrom-SecureString $s)) }
  }
  # --- la page, ses raccourcis et la regle
  $u = 'http://127.0.0.1:8765'
  $w = New-Object Net.WebClient
  $w.Encoding = [Text.Encoding]::UTF8
  $json = $w.DownloadString("$u/api/settings")
  $save = Join-Path $HOME ('phonebox-avant-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.json')
  [IO.File]::WriteAllText($save, $json)
  $c = $json | ConvertFrom-Json
  $gardes = @($c.shortcuts | Where-Object { $_ -and $_.id -notlike 'ubby-*' })
  foreach ($g in @($c.pages | ForEach-Object { $_.widgets } | Where-Object { $_.type -eq 'shortcuts' })) {
    if (-not $g.options) { $g | Add-Member -NotePropertyName options -NotePropertyValue ([pscustomobject]@{}) -Force }
    if (-not @($g.options.ids | Where-Object { $_ }).Count) { $g.options | Add-Member -NotePropertyName ids -NotePropertyValue @($gardes | ForEach-Object { $_.id }) -Force }
  }
  $sites = @(@('clickup', 'ClickUp', 'https://app.clickup.com'), @('intercom', 'Intercom', 'https://app.intercom.com'), @('linkedin', 'LinkedIn', 'https://www.linkedin.com/notifications/'), @('whatsapp', 'WhatsApp', 'https://web.whatsapp.com'))
  $c.shortcuts = $gardes + @($sites | ForEach-Object { [pscustomobject]@{ id = "ubby-$($_[0])"; label = $_[1]; icon = [string][char]0x25B6; color = '#3aa9a1'; cmd = $_[2] } })
  function Bloc($id, $type, $x, $y, $l, $h, $o) { [pscustomobject]@{ id = $id; type = $type; x = $x; y = $y; w = $l; h = $h; options = [pscustomobject]$o } }
  function Vue($id, $x, $y, $l, $h, $vue) { $b = Bloc $id 'html' $x $y $l $h @{ html = $html.Replace('__VUE__', $vue); transparent = $true; swipe = $true }; $b | Add-Member -NotePropertyName appearance -NotePropertyValue ([pscustomobject]@{ padding = 0; border = $false }); $b }
  $page = [pscustomobject]@{ id = 'ubby'; title = 'Ubby'; icon = [string][char]0x2600; enabled = $true
    appearance = [pscustomobject]@{ fontScale = 85; gap = 6; padding = 8; pagePadding = 6 }
    widgets = @(
      (Bloc 'suivant' 'nextup' 0 0 4 2 @{ title = 'Prochain rendez-vous' }),
      (Bloc 'agenda' 'agenda' 0 2 4 4 @{ title = 'Agenda'; days = 3; location = $false }),
      (Vue 'travail' 4 0 4 6 'travail'),
      (Vue 'support' 8 0 4 4 'support'),
      (Bloc 'mails' 'mail' 8 4 4 2 @{ latest = $true; latestCount = 3; folders = $false })) }
  $autres = @($c.pages | Where-Object { $_.id -ne 'ubby' })
  $i = [Math]::Min(2, $autres.Count)
  $c.pages = @($autres | Select-Object -First $i) + $page + @($autres | Select-Object -Skip $i)
  $regle = [pscustomobject]@{ id = 'ubby-auto'; name = 'Page Ubby dans mon espace Zen'; enabled = $true; when = 'push'; match = 'ubby-actif'; then = 'goto'; page = 'ubby'; whileActive = $true; priority = 5; countdownSec = 2 }
  $c.rules = @($c.rules | Where-Object { $_ -and $_.id -ne 'ubby-auto' }) + $regle
  $w.Headers['Content-Type'] = 'application/json'
  [void]$w.UploadData("$u/api/settings", 'PUT', [Text.Encoding]::UTF8.GetBytes(($c | ConvertTo-Json -Depth 100 -Compress)))
  Write-Host 'OK : page Ubby installee' -ForegroundColor Green
  # --- demarrage avec la session, sans fenetre
  if (Get-Command Register-ScheduledTask -ErrorAction SilentlyContinue) {
    $qui = "$env:USERDOMAIN\$env:USERNAME"
    $action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$fichier`""
    $reglages = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit ([TimeSpan]::Zero) -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1)
    [void](Register-ScheduledTask -TaskName 'PhoneBox Ubby' -Action $action -Trigger (New-ScheduledTaskTrigger -AtLogOn -User $qui) -Settings $reglages -Principal (New-ScheduledTaskPrincipal -UserId $qui -LogonType Interactive -RunLevel Limited) -Force)
    Start-ScheduledTask -TaskName 'PhoneBox Ubby'
    Write-Host 'OK : surveillance de Zen demarree' -ForegroundColor Green
  }
  Write-Host "Anciens reglages gardes dans $save"
}
