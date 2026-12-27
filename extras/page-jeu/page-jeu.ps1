# Page Jeu pour PhoneBox (Windows) : partie en cours, et tous les jeux installes quand rien ne tourne.
#   irm <adresse de ce fichier> | iex
# Lit les jeux installes dans les fichiers de Steam, Epic, Riot, GOG et Ubisoft (rien n'est envoye nulle part), cree un
# raccourci PhoneBox par jeu pour le bouton Jouer, et installe la page "Jeu" avec la regle qui l'ouvre pendant une partie.
# Relancez-le apres avoir installe ou supprime un jeu. Pour ajouter d'autres programmes, par leur nom dans le menu Demarrer :
#   $JeuxEnPlus = 'Minecraft Launcher', 'Battle.net'
& {
  param($plus)
  $ErrorActionPreference = 'Stop'
  $html = @'
<style>
*{box-sizing:border-box}
body{background:#0b0d10;color:#fff;font-family:"sans-serif-condensed","Roboto Condensed","Bahnschrift SemiCondensed",Roboto,sans-serif;position:relative}
#bg{position:absolute;inset:0;width:100%;height:100%;object-fit:cover;opacity:0;transition:opacity .8s}
#bg.ok{opacity:1}
#sh{position:absolute;inset:0;background:linear-gradient(90deg,rgba(0,0,0,.72),rgba(0,0,0,.3) 42%,rgba(0,0,0,0) 62%),linear-gradient(0deg,rgba(0,0,0,.6),rgba(0,0,0,0) 45%)}
#main{position:absolute;left:4vw;top:15vh;width:64vw}
#head{display:flex;align-items:center;gap:3vw}
#logo{max-width:19vw;max-height:34vh;object-fit:contain;filter:drop-shadow(0 0 1vh #000)}
#name{max-width:19vw;font-size:7.5vh;font-weight:800;line-height:1.05;text-shadow:0 0 1.5vh #000;overflow:hidden}
#since{font-size:5.6vh;opacity:.88;text-shadow:0 0 1vh #000}
#time{font-size:27vh;line-height:1;font-weight:800;letter-spacing:-.01em;font-variant-numeric:tabular-nums;white-space:nowrap;text-shadow:0 0 2.2vh rgba(255,205,60,.95),0 0 .6vh rgba(255,205,60,.9)}
#stats{position:absolute;left:4vw;bottom:9vh;display:flex;gap:4.5vw;text-shadow:0 0 1vh #000}
.l{font-size:4.6vh;opacity:.82}
.v{font-size:7.6vh;font-weight:700;line-height:1.1;white-space:nowrap}
#clock{position:absolute;right:3vw;top:5vh;font-size:9vh;font-weight:700;line-height:1;text-shadow:0 0 1.2vh #000}
#side{position:absolute;right:2.5vw;top:19vh;bottom:9vh;width:22vw;padding:3vh 1.8vw;border-radius:2.6vh;background:rgba(6,10,14,.8);border:.6vh solid #7fe3f5;box-shadow:0 0 2.6vh rgba(80,215,240,.75),inset 0 0 2vh rgba(80,215,240,.22);display:flex;flex-direction:column;justify-content:space-between}
#fps{font-size:21vh;font-weight:800;line-height:.95;font-variant-numeric:tabular-nums}
.r{display:flex;justify-content:space-between;align-items:baseline;border-top:1px solid rgba(255,255,255,.2);padding-top:2vh;font-size:5vh}
.r b{font-size:7vh}
#none{position:absolute;left:0;right:0;top:36vh;text-align:center;font-size:7vh;font-weight:700}
#pick{position:absolute;left:4vw;top:15vh;display:flex;align-items:center;gap:3vw}
#plogo{width:15vw;max-height:32vh;object-fit:contain;filter:drop-shadow(0 0 1vh #000)}
#pname{font-size:11vh;font-weight:800;line-height:1.2;max-width:56vw;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;text-shadow:0 0 1.5vh #000}
#psub{font-size:5vh;opacity:.88;margin:.4vh 0 2.6vh;text-shadow:0 0 1vh #000}
button{font:inherit;color:inherit;border:0;cursor:pointer;-webkit-tap-highlight-color:transparent}
#go{background:#f5dc1e;color:#111;font-size:7.4vh;font-weight:700;border-radius:2.4vh;padding:2.2vh 3vw;box-shadow:0 0 2.6vh rgba(245,220,30,.75);display:flex;align-items:center;gap:1.4vw}
#go:before{content:'';border-left:3.6vh solid #111;border-top:2.4vh solid transparent;border-bottom:2.4vh solid transparent}
#go.w{opacity:.7}
#go:active,.c:active{transform:scale(.97)}
#row{position:absolute;left:1vw;right:1vw;bottom:5.5vh;display:grid;grid-template-columns:repeat(7,1fr);gap:.9vw;height:27vh}
.c{position:relative;overflow:hidden;padding:0;border-radius:2.2vh;border:.5vh solid rgba(140,170,185,.6);background:linear-gradient(135deg,#1c3c40,#101519);text-align:left}
.c img{position:absolute;inset:0;width:100%;height:100%;object-fit:cover}
.c span{position:absolute;left:0;right:0;bottom:0;padding:5vh .8vw 1.2vh;font-size:4.3vh;font-weight:700;line-height:1.1;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;background:linear-gradient(0deg,rgba(0,0,0,.85),rgba(0,0,0,0))}
.c.on{border-color:#f5dc1e;box-shadow:0 0 2.2vh rgba(245,220,30,.8)}
#more{text-align:center}
#more b{position:absolute;left:0;right:0;top:4.5vh;font-size:9vh;line-height:1}
#more span{text-align:center;background:none;white-space:normal;font-size:4vh;padding:0 .3vw 1.4vh}
#all{position:absolute;inset:0;background:rgba(6,9,12,.96);padding:3vh 2vw 6vh;overflow-y:auto;touch-action:pan-y}
#allh{display:flex;justify-content:space-between;align-items:center;font-size:7vh;font-weight:700;margin-bottom:2.5vh}
#allh button{background:rgba(255,255,255,.12);border-radius:2vh;padding:1.4vh 2.4vw;font-size:5vh}
#grid{display:grid;grid-template-columns:repeat(5,1fr);gap:1.2vw}
#grid .c{height:27vh}
[hidden]{display:none!important}
</style>
<img id="bg" alt=""><div id="sh"></div>
<div id="play" hidden>
<div id="main"><div id="head"><img id="logo" alt="" hidden><div id="name"></div><div><div id="since"></div><div id="time"></div></div></div></div>
<div id="stats"><div><div class="l">Aujourd'hui</div><div class="v" id="a"></div></div><div><div class="l">Cette semaine</div><div class="v" id="b"></div></div><div><div class="l">Au total</div><div class="v" id="c"></div></div></div>
<div id="side"><div><div id="fps"></div><div class="l">images par seconde</div></div><div class="r"><span>Graphique</span><b id="gpu"></b></div><div class="r"><span>Processeur</span><b id="cpu"></b></div></div>
</div>
<div id="idle"><div id="none">Aucun jeu trouv&eacute;</div>
<div id="pick"><img id="plogo" alt="" hidden><div><div id="pname"></div><div id="psub"></div><button id="go">Jouer</button></div></div>
<div id="row"></div></div>
<div id="clock"></div>
<div id="all" hidden><div id="allh"><span>Tous mes jeux</span><button id="x">Fermer</button></div><div id="grid"></div></div>
<script>
var $=function(i){return document.getElementById(i)},G=null,S=null,seen=0,stamp=null,art=null;
var n=function(v){return typeof v==='number'&&isFinite(v)?v:null},p=function(v){return(v<10?'0':'')+v};
function dur(s){if(s==null)return '\u2014';s=Math.max(0,Math.round(s/60));if(s<60)return s+' min';var h=Math.floor(s/60),m=s%60;return h>=10||!m?h+' h':h+' h '+p(m)}
function clean(s){return String(s||'').replace(/-(Win64|Win32)-Shipping$|-Shipping$|-Win64$/i,'')}
function chain(el,list,ok,no){var i=0;el.onload=ok;el.onerror=function(){if(i<list.length)el.src=list[i++];else no()};el.onerror()}
function pic(u){return typeof u==='string'&&(/^data:image\//.test(u)||/^https:\/\/[\w.-]+\.(steamstatic\.com|s-microsoft\.com|epicgames\.com|unrealengine\.com)\//.test(u))}
var J=__JEUX__;
var CDN='https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/',OLD='https://cdn.cloudflare.steamstatic.com/steam/apps/';
function find(g){var z=same(g);if(z)return z;var nm=clean(g.n).toLowerCase(),id=String(g.appid||'');return J.filter(function(x){return id&&x.a===id})[0]||J.filter(function(x){return x.n.toLowerCase()===nm})[0]||null}
function urls(a,x,k,f){var l=[];if(a){if(x&&x[k])l.push(CDN+a+'/'+x[k]);l.push(CDN+a+'/'+f,OLD+a+'/'+f)}return l}
var DD='https://ddragon.leagueoflegends.com/cdn/img/champion/splash/',mode='';
var LOL=/^league of legends/i,TFT=/^(teamfight tactics|tft$)/i;
function riot(nm,x){var l=x&&x.p?[].concat(x.p):[];if(TFT.test(nm))l.push(DD+'Ahri_0.jpg');else if(LOL.test(nm))l.unshift(DD+'Yasuo_0.jpg');return l}
function word(a,b,c){return 'data:image/svg+xml,'+encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 300 170"><defs><linearGradient id="g" x2="0" y2="1"><stop stop-color="#fff3c4"/><stop offset="1" stop-color="'+c+'"/></linearGradient></defs><g fill="url(#g)" font-family="serif" font-weight="bold" text-anchor="middle"><text x="150" y="82" font-size="72" textLength="290" lengthAdjust="spacingAndGlyphs">'+a+'</text><text x="150" y="150" font-size="54" textLength="270" lengthAdjust="spacingAndGlyphs">'+b+'</text></g></svg>')}
function mark(nm){return TFT.test(nm)?[word('TEAMFIGHT','TACTICS','#e08a2e')]:LOL.test(nm)?[word('LEAGUE','OF LEGENDS','#c8973a')]:[]}
function same(g){return LOL.test(clean(g.n))&&mode==='tft'&&J.filter(function(x){return TFT.test(x.n)})[0]||null}
function paint(a,x,nm,img,logo,name){
var h=urls(a,x,'h','library_hero.jpg').concat(riot(nm,x),pic(img)?[img]:[],urls(a,x,'c','header.jpg')),l=urls(a,x,'l','logo.png').concat(mark(nm));
$('bg').className='';logo.hidden=true;if(name)name.hidden=false;
chain($('bg'),h,function(){$('bg').className='ok'},function(){$('bg').removeAttribute('src')});
chain(logo,l,function(){logo.hidden=false;if(name)name.hidden=true},function(){logo.removeAttribute('src')})}
function setArt(g){var id=/^\d+$/.test(String(g.appid||''))?String(g.appid):null,x=find(g),nm=same(g)?x.n:clean(g.n),key='p'+nm+id+g.img;if(key===art)return;art=key;$('name').textContent=nm;paint(id,x,nm,g.img,$('logo'),$('name'))}
var sel=null,picked=false,wait=0,lastKey='';
function when(t){if(!t)return 'Jamais lanc\u00e9';var d=new Date(t*1000),a=new Date(),k=Math.round((new Date(a.getFullYear(),a.getMonth(),a.getDate())-new Date(d.getFullYear(),d.getMonth(),d.getDate()))/864e5);
return 'Derni\u00e8re partie '+(k<=0?"aujourd'hui":k===1?'hier':k<7?'il y a '+k+' jours':'le '+p(d.getDate())+'/'+p(d.getMonth()+1)+'/'+d.getFullYear())}
function order(){var L=G&&G.last,m=L&&find(L);if(m){var t=((n(L.end)||(n(L.start)||0)+(n(L.sec)||0)*1000)/1000);if(t>(m.t||0))m.t=t}
var T=S&&S.total&&S.total.games;if(T)J.forEach(function(x){if(!x.a)T.forEach(function(y){if(y&&clean(y.n).toLowerCase()===x.n.toLowerCase()){if(n(y.sec))x.m=y.sec/60;if(n(y.last)&&y.last/1000>(x.t||0))x.t=y.last/1000}})});
J.sort(function(a,b){return(b.t||0)-(a.t||0)||a.n.localeCompare(b.n)})}
function card(x){var b=document.createElement('button'),i=document.createElement('img'),s=document.createElement('span');b.className='c'+(x===sel?' on':'');s.textContent=x.n;i.alt='';i.loading='lazy';b.appendChild(i);b.appendChild(s);
chain(i,urls(x.a,x,'c','header.jpg').concat(riot(x.n,x)),function(){},function(){i.remove()});b.onclick=function(){sel=x;picked=true;wait=0;$('all').hidden=true;menu(true)};return b}
function menu(force){order();if(!picked&&performance.now()>=wait)sel=J[0]||null;var key=J.map(function(x){return x.i}).join()+(sel&&sel.i);
$('none').hidden=!!sel;$('pick').hidden=!sel;$('row').hidden=!sel;if(!sel)return;
var ok=performance.now()>=wait;$('go').className=ok?'':'w';$('go').textContent=ok?'Jouer':'Lancement...';
$('psub').textContent=(sel.t||sel.a?when(sel.t):'Pas encore de partie enregistr\u00e9e')+(sel.m?' \u00b7 '+dur(sel.m*60)+' au total':'');$('pname').textContent=sel.n;
if('m'+sel.i!==art){art='m'+sel.i;paint(sel.a,sel,sel.n,null,$('plogo'),null)}
if(key===lastKey&&!force)return;lastKey=key;
var r=$('row');r.textContent='';var top=J.slice(0,6);if(top.indexOf(sel)<0)top[top.length>5?5:top.length]=sel;top.forEach(function(x){r.appendChild(card(x))});
var m=document.createElement('button');m.id='more';m.className='c';m.innerHTML='<b>\u229e</b><span>Tous mes jeux</span>';m.onclick=function(){var g=$('grid');g.textContent='';J.forEach(function(x){g.appendChild(card(x))});$('all').scrollTop=0;$('all').hidden=false};r.appendChild(m)}
$('x').onclick=function(){$('all').hidden=true};
$('go').onclick=function(){if(!sel||performance.now()<wait)return;wait=performance.now()+12000;if(LOL.test(sel.n))mode='lol';if(TFT.test(sel.n))mode='tft';phonebox.run(sel.i);menu()};
function week(nm){var w=S&&S.week&&S.week.games,r=null;if(w){r=0;w.forEach(function(x){if(x&&x.n===nm)r+=n(x.sec)||0});if(S.cur&&S.cur.n===nm)r+=n(S.cur.sec)||0}
else if(G&&G.week){r=0;G.week.forEach(function(x){if(x&&x.n===nm)r+=n(x.sec)||0})}return r}
var CLIENT=/^(LeagueClient|Riot ?Client)/i,lobby=false,match=0;
// League's client is a program of its own: only the match counts as playing, and its timer starts with it
function live(){if(!G||G.on!==true||!G.g||performance.now()-seen>=15000){match=0;lobby=false;return null}
var d=G;if(CLIENT.test(G.g.exe||'')){var b=(Array.isArray(G.background)?G.background:[]).filter(function(x){return x&&x.g&&LOL.test(clean(x.g.n||x.g.exe))&&!CLIENT.test(x.g.exe||'')})[0];
if(!b){lobby=true;match=0;return null}d=Object.assign({},G,b.live||{},{g:b.g})}
if(LOL.test(clean(d.g.n))){if(!match)match=lobby?Date.now():-1}else match=0;return d}
function draw(){var d=new Date();$('clock').textContent=p(d.getHours())+':'+p(d.getMinutes());
var L=live(),on=!!L;$('play').hidden=!on;$('idle').hidden=on;
if(!on){menu();return}
$('all').hidden=true;sel=null;picked=false;wait=0;var g=L.g,s=(n(L.sec)||0)+(performance.now()-seen)/1000,st=n(g.start);if(match>0){st=match;s=(Date.now()-match)/1000}setArt(g);
$('time').textContent=Math.floor(s/3600)+':'+p(Math.floor(s/60)%60)+':'+p(Math.floor(s)%60);
if(st){var q=new Date(st);$('since').textContent='En jeu depuis '+p(q.getHours())+':'+p(q.getMinutes())}else $('since').textContent='En jeu';
$('a').textContent=dur(Math.max(n(G.today)||0,s));var w=week(g.n);$('b').textContent=dur(w==null?null:Math.max(w,s));
var tot=n(g.steamMin)!=null?g.steamMin*60+s:null;if(tot==null&&S&&S.total&&S.total.games)S.total.games.forEach(function(x){if(x&&x.n===g.n&&n(x.sec)!=null)tot=x.sec+s});$('c').textContent=dur(tot);
$('fps').textContent=n(L.fps)==null?'\u2014':Math.round(L.fps)}
function temp(v,u){return n(v)!=null?Math.round(v)+'\u00b0':n(u)!=null?Math.round(u)+' %':'\u2014'}
phonebox.on('push',function(m){var i=m&&m.game,k=m&&m.gamestats;S=k&&k.data||null;var d=i&&i.data||null;if(d){var t=String(d.t)+'|'+i.at;if(t!==stamp){stamp=t;seen=performance.now()}}G=d;draw()});
phonebox.on('state',function(s){var c=s&&s.pc||{},g=c.gpu||{};$('gpu').textContent=temp(g.temp,g.util);$('cpu').textContent=temp(c.cpuTemp,c.cpu)});
setInterval(draw,1000);draw();
</script>
'@
  $u = 'http://127.0.0.1:8765'
  $jeux = New-Object Collections.ArrayList
  function Ajoute($id, $nom, $cmd, $param, $appid, $joue, $minutes, $images) {
    if (-not $nom -or -not $cmd) { return }
    if ($jeux | Where-Object { $_.n -eq $nom }) { return }
    [void]$jeux.Add([pscustomobject]@{ i = "jeu-$id"; n = "$nom".Trim(); a = $appid; t = [long]$joue; m = [int]$minutes; h = $images.h; c = $images.c; l = $images.l; p = $images.p; cmd = $cmd; param = $param })
  }
  function Cles($chemin) { Get-ChildItem -Path $chemin -ErrorAction SilentlyContinue | ForEach-Object { [pscustomobject]@{ id = $_.PSChildName; v = Get-ItemProperty -LiteralPath $_.PSPath } } }
  function Essaie($nom, $bloc) { try { & $bloc } catch { Write-Host "$nom : lecture impossible ($($_.Exception.Message))" -ForegroundColor Yellow } }

  # --- Steam : bibliotheques, temps de jeu et images deja connues
  Essaie 'Steam' {
    $steam = if ($env:PB_TEST_STEAM) { $env:PB_TEST_STEAM } else { (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamPath }
    if (-not $steam -or -not (Test-Path -LiteralPath $steam)) { return }
    $joue = @{}
    $conf = Get-ChildItem -Path (Join-Path $steam 'userdata/*/config/localconfig.vdf') -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($conf) {
      foreach ($b in [regex]::Matches([IO.File]::ReadAllText($conf.FullName), '"(\d+)"\s*\{([^{}]*)')) {
        $d = [regex]::Match($b.Groups[2].Value, '"LastPlayed"\s+"(\d+)"'); $m = [regex]::Match($b.Groups[2].Value, '"Playtime"\s+"(\d+)"')
        if ($d.Success -or $m.Success) { $joue[$b.Groups[1].Value] = @([long]('0' + $d.Groups[1].Value), [int]('0' + $m.Groups[1].Value)) }
      }
    }
    $dossiers = @($steam)
    $biblio = Join-Path $steam 'steamapps/libraryfolders.vdf'
    if (Test-Path -LiteralPath $biblio) { $dossiers += [regex]::Matches([IO.File]::ReadAllText($biblio), '"path"\s+"([^"]+)"') | ForEach-Object { $_.Groups[1].Value -replace '\\\\', '\' } }
    foreach ($d in $dossiers) {
      foreach ($f in @(Get-ChildItem -Path (Join-Path $d 'steamapps/appmanifest_*.acf') -ErrorAction SilentlyContinue)) {
        $t = [IO.File]::ReadAllText($f.FullName)
        $id = [regex]::Match($t, '"appid"\s+"(\d+)"').Groups[1].Value; $nom = [regex]::Match($t, '"name"\s+"([^"]+)"').Groups[1].Value
        if (-not $id -or $nom -match '^(Proton |Steam Linux Runtime|Steamworks|SteamVR$)') { continue }
        $img = @{}
        $cache = Join-Path $steam "appcache/librarycache/$id"
        if (Test-Path -LiteralPath $cache) {
          $base = (Get-Item -LiteralPath $cache).FullName.Length + 1
          foreach ($i in @(Get-ChildItem -LiteralPath $cache -Recurse -File -ErrorAction SilentlyContinue)) {
            $rel = $i.FullName.Substring($base) -replace '\\', '/'
            if ($rel -notmatch '^[\w./-]+$' -or $rel -notmatch '/') { continue }
            if ($i.Name -eq 'library_hero.jpg') { $img.h = $rel } elseif ($i.Name -eq 'logo.png') { $img.l = $rel } elseif ($i.Name -match '^(library_)?header\.jpg$') { $img.c = $rel }
          }
        }
        $p = $joue[$id]
        Ajoute "steam-$id" $nom "steam://rungameid/$id" $null $id $(if ($p) { $p[0] } else { 0 }) $(if ($p) { $p[1] } else { 0 }) $img
      }
    }
  }
  # l'illustration officielle d'un site de Riot : gardee seulement si c'est bien une image
  function Illustration($page) {
    try {
      [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
      $t = (Invoke-WebRequest -Uri $page -UseBasicParsing -TimeoutSec 10).Content
      $m = [regex]::Match($t, '<meta[^>]+og:image"[^>]+content="(https://[^"]+)"')
      if (-not $m.Success) { return }
      $adresse = $m.Groups[1].Value.Replace('&amp;', '&')
      if ("$((Invoke-WebRequest -Uri $adresse -UseBasicParsing -TimeoutSec 10).Headers['Content-Type'])" -like 'image/*') { $adresse }
    } catch { }
  }
  $data = if ($env:PB_TEST_DATA) { $env:PB_TEST_DATA } else { $env:ProgramData }
  # --- Epic Games
  Essaie 'Epic' {
    foreach ($f in @(Get-ChildItem -Path (Join-Path $data 'Epic/EpicGamesLauncher/Data/Manifests/*.item') -ErrorAction SilentlyContinue)) {
      $e = [IO.File]::ReadAllText($f.FullName) | ConvertFrom-Json
      if (-not $e.AppName -or ($e.AppCategories -and @($e.AppCategories) -notcontains 'games')) { continue }
      Ajoute "epic-$($e.AppName.ToLower() -replace '[^a-z0-9]+', '-')" $e.DisplayName "com.epicgames.launcher://apps/$($e.CatalogNamespace)%3A$($e.CatalogItemId)%3A$($e.AppName)?action=launch&silent=true" $null $null 0 0 @{}
    }
  }
  # --- Riot
  Essaie 'Riot' {
    $riot = Join-Path $data 'Riot Games/RiotClientInstalls.json'
    if (-not (Test-Path -LiteralPath $riot)) { return }
    $client = ([IO.File]::ReadAllText($riot) | ConvertFrom-Json).rc_default
    foreach ($r in @(@('league_of_legends', 'League of Legends'), @('valorant', 'VALORANT'), @('bacon', 'Legends of Runeterra'), @('lion', '2XKO'))) {
      if (Test-Path -LiteralPath (Join-Path $data "Riot Games/Metadata/$($r[0]).live")) {
        Ajoute "riot-$($r[0] -replace '_', '-')" $r[1] $client "--launch-product=$($r[0]) --launch-patchline=live" $null 0 0 @{ p = $(if ($r[0] -eq 'league_of_legends') { @(Illustration 'https://www.leagueoflegends.com/fr-fr/') }) }
        # sur PC, TFT se joue dans le client de League of Legends
        if ($r[0] -eq 'league_of_legends') { Ajoute 'riot-tft' 'Teamfight Tactics' $client "--launch-product=$($r[0]) --launch-patchline=live" $null 0 0 @{ p = @(Illustration 'https://teamfighttactics.leagueoflegends.com/fr-fr/') } }
      }
    }
  }
  # --- GOG et Ubisoft (registre)
  if (Test-Path 'HKLM:\SOFTWARE') {
    Essaie 'GOG' { Cles 'HKLM:\SOFTWARE\WOW6432Node\GOG.com\Games' | Where-Object { $_.v.exe -and -not $_.v.dependsOn } | ForEach-Object { Ajoute "gog-$($_.id)" $_.v.gameName $_.v.exe $_.v.launchParam $null 0 0 @{} } }
    Essaie 'Ubisoft' { Cles 'HKLM:\SOFTWARE\WOW6432Node\Ubisoft\Launcher\Installs' | Where-Object { $_.v.InstallDir } | ForEach-Object { Ajoute "ubisoft-$($_.id)" (Split-Path ($_.v.InstallDir.TrimEnd('/', '\')) -Leaf) "uplay://launch/$($_.id)/0" $null $null 0 0 @{} } }
  }
  # --- noms ajoutes a la main
  if ($plus) {
    $applis = @(Get-StartApps)
    foreach ($n in $plus) {
      $a = $applis | Where-Object { $_.Name -eq $n } | Select-Object -First 1
      if ($a) { Ajoute "plus-$(($n.ToLower() -replace '[^a-z0-9]+', '-').Trim('-'))" $n ('shell:AppsFolder\' + $a.AppID) $null $null 0 0 @{} } else { Write-Host "Introuvable dans le menu Demarrer : $n" -ForegroundColor Yellow }
    }
  }

  # --- reglages de PhoneBox
  $w = New-Object Net.WebClient
  $w.Encoding = [Text.Encoding]::UTF8
  $json = $w.DownloadString("$u/api/settings")
  $save = Join-Path $HOME ('phonebox-avant-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.json')
  [IO.File]::WriteAllText($save, $json)
  $c = $json | ConvertFrom-Json
  $gardes = @($c.shortcuts | Where-Object { $_ -and $_.id -notlike 'jeu-*' })
  # une grille sans choix montre tous les raccourcis : elle garde ceux d'avant, sans les jeux
  foreach ($g in @($c.pages | ForEach-Object { $_.widgets } | Where-Object { $_.type -eq 'shortcuts' })) {
    if (-not $g.options) { $g | Add-Member -NotePropertyName options -NotePropertyValue ([pscustomobject]@{}) -Force }
    if (-not @($g.options.ids | Where-Object { $_ }).Count) { $g.options | Add-Member -NotePropertyName ids -NotePropertyValue @($gardes | ForEach-Object { $_.id }) -Force }
  }
  $c.shortcuts = $gardes + @($jeux | ForEach-Object {
    $s = [pscustomobject]@{ id = $_.i; label = $_.n; icon = [string][char]0x25B6; color = '#f5dc1e'; cmd = $_.cmd }
    if ($_.param) { $s | Add-Member -NotePropertyName args -NotePropertyValue $_.param }
    $s })
  $liste = ConvertTo-Json -Compress -InputObject @($jeux | Select-Object i, n, a, t, m, h, c, l, p)
  $page = $html.Replace('__JEUX__', $liste.Replace('<', '\u003c'))
  $carte = [pscustomobject]@{ id = 'jeu-ecran'; type = 'html'; x = 0; y = 0; w = 12; h = 6
    options = [pscustomobject]@{ html = $page; transparent = $true; swipe = $true }
    appearance = [pscustomobject]@{ padding = 0; radius = 0; border = $false } }
  $jeu = [pscustomobject]@{ id = 'jeu'; title = 'Jeu'; icon = [string][char]0x2694; enabled = $true
    appearance = [pscustomobject]@{ gap = 0; padding = 0; pagePadding = 0 }; widgets = @($carte) }
  $autres = @($c.pages | Where-Object { $_.id -ne 'jeu' })
  $c.pages = @($autres[0]) + $jeu + @($autres | Select-Object -Skip 1)
  # la partie de League of Legends et de TFT est un programme a part : le client seul n'ouvre pas la page
  $quand = @(
    [pscustomobject]@{ when = 'process-running'; match = 'League of Legends' },
    [pscustomobject]@{ when = 'all'; conditions = @(
      [pscustomobject]@{ when = 'push'; match = 'playing' },
      [pscustomobject]@{ when = 'app-in-front'; match = 'LeagueClient|RiotClient|Riot Client'; not = $true }) })
  $regle = [pscustomobject]@{ id = 'jeu-auto'; name = 'Page Jeu quand je joue'; enabled = $true; when = 'any'; conditions = $quand; then = 'goto'; page = 'jeu'; whileActive = $true; priority = 6; countdownSec = 2 }
  $c.rules = @($c.rules | Where-Object { $_ -and $_.id -ne 'jeu-auto' }) + $regle
  $w.Headers['Content-Type'] = 'application/json'
  [void]$w.UploadData("$u/api/settings", 'PUT', [Text.Encoding]::UTF8.GetBytes(($c | ConvertTo-Json -Depth 100 -Compress)))
  $jeux | Sort-Object t -Descending | ForEach-Object { Write-Host "  $($_.n)" }
  Write-Host "OK : page Jeu installee avec $($jeux.Count) jeux" -ForegroundColor Green
  Write-Host "Anciens reglages gardes dans $save"
} $JeuxEnPlus
