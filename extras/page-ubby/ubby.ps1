# Page Ubby pour PhoneBox (Windows) : planning et conversations ClickUp, Gmail et LinkedIn quand l'espace Ubby de Zen est ouvert.
#   irm <adresse de ce fichier> | iex
# Installe la page et la regle dans PhoneBox, et un petit programme de surveillance qui demarre avec la session
# (tache planifiee "PhoneBox Ubby"). La cle ClickUp est chiffree par Windows pour ce compte et ne quitte ce PC que vers
# ClickUp. Relancez-le pour la changer ; Entree garde celle qui est deja la.
# Desinstaller : Unregister-ScheduledTask 'PhoneBox Ubby', puis supprimer %LOCALAPPDATA%\PhoneBoxUbby.
& {
  $ErrorActionPreference = 'Stop'
  $surveillance = @'
# Surveillance de l'espace Ubby de Zen, installee par ubby.ps1. Journal : ubby.log, a cote de ce fichier.
# Avec -Lecture : lit ClickUp et Gmail une fois, envoie le resultat a PhoneBox et s'arrete.
param([switch]$Lecture)
$ErrorActionPreference = 'Stop'
$ici = Split-Path -Parent $MyInvocation.MyCommand.Path
$phonebox = if ($env:PB_TEST_PHONEBOX) { $env:PB_TEST_PHONEBOX } else { 'http://127.0.0.1:8765' }
$clickup = if ($env:PB_TEST_CLICKUP) { $env:PB_TEST_CLICKUP } else { 'https://api.clickup.com' }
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
using System; using System.Collections.Generic; using System.IO; using System.Net.Security; using System.Net.Sockets; using System.Runtime.InteropServices; using System.Text; using System.Text.RegularExpressions;
public static class PbUbby {
  [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr w, out uint p);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr w, StringBuilder t, int n);
  // le programme et le titre de la fenetre au premier plan
  public static object[] Front() { IntPtr w = GetForegroundWindow(); uint p; GetWindowThreadProcessId(w, out p); StringBuilder t = new StringBuilder(1024); GetWindowText(w, t, 1024); return new object[] { (int)p, t.ToString() }; }
  // --- les onglets de la session de Zen : un petit lecteur JSON, rapide sur un gros fichier
  static object Value(string s, ref int i) {
    Skip(s, ref i); char c = s[i];
    if (c == 123) {
      Dictionary<string, object> d = new Dictionary<string, object>(); i++; Skip(s, ref i);
      while (s[i] != 125) { string k = Text(s, ref i); Skip(s, ref i); i++; d[k] = Value(s, ref i); Skip(s, ref i); if (s[i] == 44) { i++; Skip(s, ref i); } }
      i++; return d;
    }
    if (c == 91) { List<object> l = new List<object>(); i++; Skip(s, ref i); while (s[i] != 93) { l.Add(Value(s, ref i)); Skip(s, ref i); if (s[i] == 44) { i++; Skip(s, ref i); } } i++; return l; }
    if (c == 34) return Text(s, ref i);
    int a = i; while (i < s.Length && ",]} \r\n\t".IndexOf(s[i]) < 0) i++; return s.Substring(a, i - a) == "null" ? null : s.Substring(a, i - a);
  }
  static void Skip(string s, ref int i) { while (s[i] <= 32) i++; }
  static string Text(string s, ref int i) {
    int a = ++i; while (s[i] != 34 && s[i] != 92) i++;
    if (s[i] == 34) return s.Substring(a, i++ - a);
    StringBuilder b = new StringBuilder(); b.Append(s, a, i - a);
    while (s[i] != 34) {
      if (s[i] != 92) { b.Append(s[i++]); continue; }
      char e = s[i + 1]; i += 2;
      if (e == 117) { b.Append((char)Convert.ToInt32(s.Substring(i, 4), 16)); i += 4; } else b.Append(e == 110 || e == 114 || e == 116 || e == 98 || e == 102 ? (char)32 : e);
    }
    i++; return b.ToString();
  }
  static object Get(object o, string k) { Dictionary<string, object> d = o as Dictionary<string, object>; object v; return d != null && d.TryGetValue(k, out v) ? v : null; }
  // un titre sans ses compteurs "(3)" ni le nom du navigateur
  public static string Plain(string t) { t = Regex.Replace(t, "\\s[\\u2014\\u2013-]\\s(Zen( Browser)?|Navigation priv.*)$", ""); return Regex.Replace(Regex.Replace(t, "\\(\\d+\\+?\\)", ""), "\\s+", " ").Trim().ToLowerInvariant(); }
  // titre d onglet -> son espace ; vide quand plusieurs espaces ont le meme titre
  public static Dictionary<string, string> Tabs(string json) {
    Dictionary<string, string> r = new Dictionary<string, string>(); int i = 0; object root = Value(json, ref i);
    List<object> groups = new List<object>(); groups.Add(root); List<object> w = Get(root, "windows") as List<object>; if (w != null) groups.AddRange(w);
    foreach (object g in groups) {
      List<object> tabs = Get(g, "tabs") as List<object>; if (tabs == null) continue;
      foreach (object t in tabs) {
        List<object> e = Get(t, "entries") as List<object>; if (e == null || e.Count == 0) continue;
        int at; if (!int.TryParse(Get(t, "index") as string, out at)) at = e.Count;
        string title = Get(e[Math.Max(0, Math.Min(e.Count, at) - 1)], "title") as string; if (string.IsNullOrEmpty(title)) continue;
        string space = Get(t, "zenEssential") as string == "true" ? "" : (Get(t, "zenWorkspace") as string ?? ""), k = Plain(title), old;
        r[k] = r.TryGetValue(k, out old) && old != space ? "" : space;
      }
    }
    return r;
  }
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
  // --- courrier : une lecture IMAP seule (EXAMINE et BODY.PEEK ne marquent rien comme lu)
  static readonly Encoding L1 = Encoding.GetEncoding("iso-8859-1");
  static string Line(Stream s) {
    StringBuilder b = new StringBuilder(); int c;
    while ((c = s.ReadByte()) >= 0 && c != 10) { if (c != 13) b.Append((char)c); if (b.Length > 1000000) throw new Exception("ligne trop longue"); }
    if (c < 0 && b.Length == 0) throw new IOException("connexion coupee");
    return b.ToString();
  }
  static List<string[]> Ask(Stream s, string tag, string command) {
    byte[] q = L1.GetBytes(tag + " " + command + "\r\n"); s.Write(q, 0, q.Length); s.Flush();
    List<string[]> all = new List<string[]>();
    while (true) {
      string line = Line(s), body = "";
      Match m;
      while ((m = Regex.Match(line, "\\{(\\d+)\\}$")).Success) {
        int n = int.Parse(m.Groups[1].Value), at = 0; if (n > 5000000) throw new Exception("reponse trop longue");
        byte[] d = new byte[n]; while (at < n) { int k = s.Read(d, at, n - at); if (k <= 0) throw new IOException("connexion coupee"); at += k; }
        body += L1.GetString(d); line = line.Substring(0, m.Index) + Line(s);
      }
      if (line.StartsWith(tag + " ")) { if (!line.StartsWith(tag + " OK")) throw new Exception(command.StartsWith("LOGIN") ? "refuse" : "IMAP : " + line); return all; }
      all.Add(new string[] { line, body });
    }
  }
  static string Words(string t) {
    t = Regex.Replace(t, "\\?=\\s+=\\?", "?==?");
    if (!t.Contains("=?")) { try { return new UTF8Encoding(false, true).GetString(L1.GetBytes(t)); } catch { return t; } }
    return Regex.Replace(t, "=\\?([^?*]+)(?:\\*[^?]*)?\\?([bBqQ])\\?([^?]*)\\?=", delegate(Match m) {
      try {
        byte[] d;
        if (m.Groups[2].Value.ToLowerInvariant() == "b") { string v = m.Groups[3].Value; d = Convert.FromBase64String(v.PadRight((v.Length + 3) / 4 * 4, (char)61)); }
        else {
          string v = m.Groups[3].Value.Replace("_", " "); MemoryStream o = new MemoryStream();
          for (int i = 0; i < v.Length; i++) { if (v[i] == 61 && i + 2 < v.Length) { o.WriteByte(Convert.ToByte(v.Substring(i + 1, 2), 16)); i += 2; } else o.WriteByte((byte)v[i]); }
          d = o.ToArray();
        }
        return Encoding.GetEncoding(m.Groups[1].Value).GetString(d);
      } catch { return m.Value; }
    });
  }
  static string Head(string h, string name) { Match m = Regex.Match(h, "^" + name + ":[ \\t]*(.*)$", RegexOptions.Multiline | RegexOptions.IgnoreCase); return m.Success ? Words(m.Groups[1].Value.Trim()) : ""; }
  static string Quote(string t) { return "\"" + t.Replace("\\", "\\\\").Replace("\"", "\\\"") + "\""; }
  // la premiere ligne : le nombre de non lus ; puis, du plus recent au plus ancien : lu (0 ou 1), date, expediteur, objet
  public static string[][] Mails(string host, int port, string user, string pass, int count) {
    using (TcpClient c = new TcpClient()) {
      if (!c.ConnectAsync(host, port).Wait(10000)) throw new IOException("delai depasse");
      c.ReceiveTimeout = c.SendTimeout = 15000;
      Stream s = c.GetStream();
      if (host != "127.0.0.1") { SslStream t = new SslStream(s); t.AuthenticateAsClient(host, null, System.Security.Authentication.SslProtocols.Tls12, false); s = t; }
      Line(s);
      Ask(s, "a1", "LOGIN " + Quote(user) + " " + Quote(pass));
      List<string[]> r = new List<string[]>(); string unread = "0"; int total = 0;
      foreach (string[] x in Ask(s, "a2", "STATUS INBOX (UNSEEN)")) { Match m = Regex.Match(x[0], "UNSEEN (\\d+)"); if (m.Success) unread = m.Groups[1].Value; }
      foreach (string[] x in Ask(s, "a3", "EXAMINE INBOX")) { Match m = Regex.Match(x[0], "^\\* (\\d+) EXISTS"); if (m.Success) total = int.Parse(m.Groups[1].Value); }
      if (total > 0) foreach (string[] x in Ask(s, "a4", "FETCH " + Math.Max(1, total - count + 1) + ":" + total + " (FLAGS INTERNALDATE BODY.PEEK[HEADER.FIELDS (FROM SUBJECT)])")) {
        Match d = Regex.Match(x[0], "INTERNALDATE \"([^\"]+)\""); if (!d.Success) continue;
        string h = Regex.Replace(x[1].Replace("\r\n", "\n"), "\n[ \\t]+", " "), from = Head(h, "From");
        Match n = Regex.Match(from, "^\\s*\"?(.*?)\"?\\s*<([^>]*)>");
        if (n.Success) from = n.Groups[1].Value.Trim() != "" ? n.Groups[1].Value : n.Groups[2].Value;
        DateTimeOffset at = DateTimeOffset.ParseExact(Regex.Replace(d.Groups[1].Value.Trim(), "(\\d\\d)$", ":$1"), new string[] { "d-MMM-yyyy HH:mm:ss zzz", "dd-MMM-yyyy HH:mm:ss zzz" }, System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None);
        r.Add(new string[] { x[0].Contains("\\Seen") ? "1" : "0", ((long)(at.UtcDateTime - new DateTime(1970, 1, 1)).TotalMilliseconds).ToString(), from, Head(h, "Subject") });
      }
      try { Ask(s, "a5", "LOGOUT"); } catch { }
      r.Reverse(); r.Insert(0, new string[] { unread }); return r.ToArray();
    }
  }
}'
function Octets($chemin) {
  $f = [IO.File]::Open($chemin, 'Open', 'Read', 'ReadWrite, Delete')
  try { $m = New-Object IO.MemoryStream; $f.CopyTo($m); return , $m.ToArray() } finally { $f.Dispose() }
}
function Session($chemin) { return [Text.Encoding]::UTF8.GetString([PbUbby]::Decode((Octets $chemin))) }

# --- quel espace de Zen est ouvert : le fichier ecrit en dernier a raison
$vus = @{}; $idUbby = $null; $actifs = @{}; $badges = @{}; $onglets = @{}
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
          $script:onglets = [PbUbby]::Tabs($t)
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
# Zen ecrit le changement d'espace avec retard : le titre de sa fenetre, lui, change aussitot. C'est celui de l'onglet
# ouvert, et la session dit dans quel espace est chaque onglet.
$pids = @{}
function ZenDevant {
  if ($env:PB_TEST_TITRE) { $f = @(1, (Get-Content -LiteralPath $env:PB_TEST_TITRE -Raw).Trim()); $pids[1] = $f[1] -ne 'ailleurs' }
  elseif ($env:PB_TEST_ZEN) { return $true }
  else { $f = [PbUbby]::Front() }
  if (-not $pids.ContainsKey($f[0])) { if ($pids.Count -gt 300) { $pids.Clear() }; $pids[$f[0]] = try { (Get-Process -Id $f[0] -ErrorAction Stop).ProcessName -eq 'zen' } catch { $false } }
  if (-not $pids[$f[0]]) { return $false }
  if ($f[1] -ne $titre) {
    $script:titre = $f[1]
    $e = $onglets[[PbUbby]::Plain($f[1])]
    if ($e) { $actifs['titre'] = @([DateTime]::UtcNow, $e) }
  }
  return $true
}

# --- ClickUp
function Cle($nom) {
  $f = Join-Path $ici "$nom.cle"
  if (-not (Test-Path -LiteralPath $f)) { return $null }
  $s = ConvertTo-SecureString (Get-Content -LiteralPath $f -Raw).Trim()
  return (New-Object Management.Automation.PSCredential 'x', $s).GetNetworkCredential().Password
}
function Demande($url, $entetes) {
  $w = New-Object Net.WebClient
  $w.Encoding = [Text.Encoding]::UTF8
  foreach ($k in $entetes.Keys) { $w.Headers[$k] = $entetes[$k] }
  return $w.DownloadString($url) | ConvertFrom-Json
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
  $r = @{ taches = @(); total = 0; retard = 0; messages = @(); etat = 'ok'; etatMessages = 'ok' }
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
    # les retards les plus recents d'abord, puis la suite dans l'ordre : de vieux retards ne cachent pas la journee
    $jour = [long]((Get-Date).Date.ToUniversalTime() - [DateTime]'1970-01-01').TotalMilliseconds
    $tard = @($t | Where-Object { $_.due_date -and [long]$_.due_date -lt $jour } | Sort-Object { [long]$_.due_date } -Descending)
    $r.retard = $tard.Count
    $suite = @($t | Where-Object { -not $_.due_date -or [long]$_.due_date -ge $jour } | Sort-Object @{ e = { if ($_.due_date) { [long]$_.due_date } else { [long]::MaxValue } } })
    $r.taches = @(@($tard | Select-Object -First 13) + @($suite | Select-Object -First 13) | ForEach-Object {
      @{ n = Court $_.name; d = $(if ($_.due_date) { [long]$_.due_date } else { $null }); c = "$($_.status.color)"; l = Court $_.list.name } })
  } catch { $r.etat = Raison $_; Note "ClickUp, taches : $($_.Exception.Message)"; if (-not $moi) { $r.etatMessages = $r.etat; return $r } }
  # les conversations passent par une API que ClickUp dit experimentale : une panne n'arrete pas les taches
  try {
    $l = @()
    foreach ($e in $moi.equipes) {
      $canaux = @((Demande "$clickup/api/v3/workspaces/$e/chat/channels?limit=50&is_follower=true" $h).data) | Where-Object { $_ } |
        Sort-Object @{ e = { "$($_.latest_comment_at)" }; Descending = $true } | Select-Object -First 8
      foreach ($c in $canaux) {
        $m = @((Demande "$clickup/api/v3/workspaces/$e/chat/channels/$($c.id)/messages?limit=5&content_format=text/plain" $h).data) | Where-Object { $_ -and "$($_.user_id)" -ne $moi.id } | Select-Object -First 1
        if ($m) { $l += @{ q = Court $moi.noms["$($m.user_id)"]; s = $(if ("$($c.type)" -eq 'CHANNEL') { Court $c.name } else { '' }); t = Court $m.content; d = [long]('0' + ("$($m.date)" -replace '\D')) } }
      }
    }
    $r.messages = @($l | Sort-Object { $_.d } -Descending | Select-Object -First 8)
  } catch { $r.etatMessages = Raison $_; Note "ClickUp, conversations : $($_.Exception.Message)" }
  return $r
}
# le compte que gmail.ps1 a enregistre dans PhoneBox ; le mot de passe est lu dans son fichier de reglages, sur ce PC
function LireMails {
  $r = @{ liste = @(); nonlus = 0; etat = 'ok' }
  try {
    $f = (Demande "$phonebox/api/info" @{}).configPath
    $m = ([Text.Encoding]::UTF8.GetString((Octets $f)).TrimStart([char]0xFEFF) | ConvertFrom-Json).mail
    $c = @($m.accounts | Where-Object { $_ -and $_.host -eq 'imap.gmail.com' -and $_.password } | Sort-Object { $_.name -ne 'Gmail Ubby' }) | Select-Object -First 1
    if (-not $c) { $r.etat = 'compte'; return $r }
    $h = if ($env:PB_TEST_IMAP) { '127.0.0.1' } else { 'imap.gmail.com' }; $p = if ($env:PB_TEST_IMAP) { [int]$env:PB_TEST_IMAP } else { 993 }
    $l = [PbUbby]::Mails($h, $p, $c.username, $c.password, 25)
    $r.nonlus = [int]$l[0][0]
    $r.liste = @($l | Select-Object -Skip 1 | ForEach-Object { @{ v = $_[0] -eq '1'; d = [long]$_[1]; q = Court $_[2]; t = Court $_[3] } })
  } catch { $e = $_.Exception; while ($e.InnerException) { $e = $e.InnerException }; $r.etat = if ($e.Message -eq 'refuse') { 'refuse' } else { 'panne' }; Note "Gmail : $($e.Message)" }
  return $r
}
function Pousse($cle, $valeur, $duree) {
  $w = New-Object Net.WebClient
  $w.Headers['Content-Type'] = 'application/json; charset=utf-8'
  [void]$w.UploadData("$phonebox/api/push/$($cle)?ttl=$duree", 'POST', [Text.Encoding]::UTF8.GetBytes((ConvertTo-Json -InputObject $valeur -Depth 8 -Compress)))
}

if ($Lecture) {
  try { Pousse 'ubby' @{ clickup = LireClickUp; mails = LireMails } 86400 } catch { Note "lecture : $($_.Exception.Message)" }
  return
}
$seul = New-Object Threading.Mutex $false, 'PhoneBoxUbby'
if (-not $seul.WaitOne(0)) { return }
Note 'demarrage'
$jamais = [DateTime]::MinValue
$devant = $jamais; $etat = $null; $dit = $jamais; $lu = $jamais; $fichiers = $jamais; $vuBadges = ''; $titre = $null; $lecteur = $null
$programme = if ($env:PB_TEST_PROGRAMME) { $env:PB_TEST_PROGRAMME } else { (Get-Process -Id $PID).Path }
$fin = if ($env:PB_TEST_TOURS) { [int]$env:PB_TEST_TOURS } else { -1 }
while ($fin -ne 0) {
  try {
    $maintenant = Get-Date
    if (($maintenant - $fichiers).TotalSeconds -ge 1) { $fichiers = $maintenant; LireZen }
    if (ZenDevant) { $devant = $maintenant }
    $on = (SurUbby) -and ($maintenant - $devant).TotalSeconds -lt $repos
    if ($on -ne $etat -or ($maintenant - $dit).TotalSeconds -ge 60) { Pousse 'ubby-actif' $on 180; if ($on -ne $etat) { Note "ecran : $on" }; $etat = $on; $dit = $maintenant }
    $b = "$($badges['linkedin'])/$($badges['whatsapp'])"
    if ($on -and $b -ne $vuBadges) { Pousse 'ubby-compteurs' @{ linkedin = $badges['linkedin']; whatsapp = $badges['whatsapp'] } 86400; $vuBadges = $b }
    # ClickUp et Gmail ne sont lus que pendant que l'ecran sert, une fois par minute, a part pour ne rien retarder
    if ($on -and ($maintenant - $lu).TotalSeconds -ge 60 -and (-not $lecteur -or $lecteur.HasExited)) {
      $lu = $maintenant
      $o = @{ FilePath = $programme; ArgumentList = "-NoProfile -ExecutionPolicy Bypass -File `"$($MyInvocation.MyCommand.Path)`" -Lecture"; PassThru = $true }
      if (-not $env:PB_TEST_ZEN) { $o.WindowStyle = 'Hidden' }
      $lecteur = Start-Process @o
    }
  } catch { if ("$($_.Exception.Message)" -ne $derniere) { $derniere = "$($_.Exception.Message)"; Note "erreur : $derniere" } }
  if ($fin -gt 0) { $fin-- }
  Start-Sleep -Milliseconds 200
}
'@
  $html = @'
<style>
*{box-sizing:border-box}
body{font:14px "sans-serif-condensed","Roboto Condensed",Roboto,sans-serif;color:#eef2f4;display:flex;flex-direction:column;gap:6px}
.k{background:rgba(8,10,12,.6);border:1px solid rgba(255,255,255,.07);border-radius:6px;padding:8px 10px;overflow:hidden;min-height:0;flex:1}
.g{color:#3aa9a1;font-size:12.5px;font-weight:700;padding:6px 0 1px}
.g:first-of-type{padding-top:0}
.g.x{color:#ff9385}
.g+.r{border:0}
h2{margin:0 0 4px;font-size:13px;font-weight:700;color:#a3b0b8;display:flex;justify-content:space-between}
h2 b{color:#fff}
.r{display:flex;gap:8px;padding:4.5px 0;border-top:1px solid rgba(255,255,255,.09);align-items:baseline;white-space:nowrap}
.r:first-of-type{border:0}
.r p{margin:0;flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;font-size:14.5px}
.r small{color:#a3b0b8;font-size:12px;flex:none}
.s{overflow-y:auto;touch-action:pan-y;scrollbar-width:none}
.s::-webkit-scrollbar{display:none}
.s .r{padding:4px 0}
.v p,.v b{color:#a3b0b8;font-weight:400}
.m p{white-space:normal;display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical;line-height:1.25}
.late small{color:#ff9385}
.d{width:9px;height:9px;border-radius:3px;flex:none;background:#3aa9a1}
.n{color:#a3b0b8;padding:6px 0}
#pills{display:flex;gap:6px;flex:1}
#pills div{flex:1;background:rgba(8,10,12,.6);border:1px solid rgba(255,255,255,.07);border-radius:6px;padding:4px 10px;display:flex;justify-content:space-between;align-items:center;font-size:14px}
#pills b{border-radius:6px;padding:0 7px}
#pills .o b{background:#a23055}
</style>
<div id="root"></div>
<script>
var VUE='__VUE__',X=null,C={},R=document.body;document.getElementById('root').remove();
function e(t,c,x){var n=document.createElement(t);if(c)n.className=c;if(x!=null)n.textContent=x;return n}
function ago(t){if(!t)return '';var m=Math.max(0,Math.round((Date.now()-t)/6e4));return m<60?m+' min':m<1440?Math.floor(m/60)+' h':Math.floor(m/1440)+' j'}
function due(t){if(!t)return ['',false];var d=new Date(t),a=new Date(),k=Math.round((new Date(d.getFullYear(),d.getMonth(),d.getDate())-new Date(a.getFullYear(),a.getMonth(),a.getDate()))/864e5);
return [k===0?"aujourd'hui":k===1?'demain':k===-1?'hier':k<0?'il y a '+-k+' j':k<7?['dim.','lun.','mar.','mer.','jeu.','ven.','sam.'][d.getDay()]:d.getDate()+'/'+(d.getMonth()+1),k<0]}
function card(title,count,state,rows,none,run,cls){var k=e('div','k '+(cls||'')),h=e('h2');h.appendChild(e('span','',title));h.appendChild(e('b','',state==='ok'&&count?count:''));k.appendChild(h);k.onclick=function(){phonebox.run(run)};
var m={cle:'Cl\u00e9 \u00e0 ajouter sur le PC',compte:'Compte \u00e0 brancher sur le PC',refuse:'Cl\u00e9 refus\u00e9e',panne:'Service injoignable'}[state];
if(m||!rows.length)k.appendChild(e('div','n',m||none));else rows.forEach(function(r){k.appendChild(r)});return k}
function row(b,t,s,late,dot){var r=e('div','r'+(late?' late':'')),p=e('p');if(dot){var d=e('span','d');if(/^#[0-9a-f]{3,6}$/i.test(dot))d.style.background=dot;r.appendChild(d)}
if(b)p.appendChild(e('b','',b+' '));p.appendChild(document.createTextNode(t||''));r.appendChild(p);r.appendChild(e('small','',s));return r}
// the tasks by day; 14 lines fit, so late ones never push today off the screen
function plan(L,nb){var J=['Dimanche','Lundi','Mardi','Mercredi','Jeudi','Vendredi','Samedi'],a=new Date(),G=[],o=[],left=14;a=new Date(a.getFullYear(),a.getMonth(),a.getDate());
L.forEach(function(t){var d=t.d?new Date(t.d):null,k=d?Math.round((new Date(d.getFullYear(),d.getMonth(),d.getDate())-a)/864e5):null,
n=k===null?'Sans date':k<0?'En retard':k===0?"Aujourd'hui":k===1?'Demain':k<7?J[d.getDay()]:'Plus tard',g=G.filter(function(x){return x.n===n})[0];if(!g)G.push(g={n:n,l:[]});g.l.push([t,d,k])});
if(L.length&&!G.some(function(g){return g.n==="Aujourd'hui"})){var at=G.length&&G[0].n==='En retard'?1:0;G.splice(at,0,{n:"Aujourd'hui",l:[]})}
G.forEach(function(g){if(left<2)return;var late=g.n==='En retard',max=late&&G.length>1?4:left-1,cut=g.l.slice(0,max);o.push(e('div','g'+(late?' x':''),g.n+((late?nb:g.l.length)>cut.length?' ('+(late?nb:g.l.length)+')':'')));left--;
if(!g.l.length){o.push(e('div','n','Rien de pr\u00e9vu'));left--}
cut.forEach(function(z){var h=z[1]&&(z[1].getHours()!==4||z[1].getMinutes())?('0'+z[1].getHours()).slice(-2)+':'+('0'+z[1].getMinutes()).slice(-2):'';o.push(row('',z[0].n,late?due(z[0].d)[0]:z[2]>=7?z[1].getDate()+'/'+(z[1].getMonth()+1):h,late,z[0].c||'#3aa9a1'));left--})});return o}
var at=0;
function draw(){var keep=null,k0=R.querySelector('.k');if(k0)at=k0.scrollTop;R.querySelectorAll('.k,#pills').forEach(function(n){n.remove()});if(!X&&VUE!=='compteurs'){R.appendChild(card('Ubby','','ok',[],'Chargement...','ubby-clickup'));return}
var c=X.clickup||{};if(VUE==='planning')R.appendChild(card('Planning ClickUp',c.total,c.etat,plan(c.taches||[],c.retard),'Aucune t\u00e2che ouverte','ubby-clickup'));
else if(VUE==='messages')R.appendChild(card('Conversations ClickUp','',c.etatMessages,(c.messages||[]).map(function(m){var z=row((m.q||'')+(m.s?' #'+m.s:''),m.t,ago(m.d));z.className+=' m';return z}),'Aucun message','ubby-clickup'));
else if(VUE==='mails'){var g=X.mails||{};
var K=card('Gmail',g.nonlus?g.nonlus+' non lus':'',g.etat||'ok',(g.liste||[]).map(function(m){var a=new Date(m.d),z=row(m.q,m.t,a.toDateString()===new Date().toDateString()?('0'+a.getHours()).slice(-2)+':'+('0'+a.getMinutes()).slice(-2):a.getDate()+'/'+(a.getMonth()+1),false,m.v?null:'#3aa9a1');if(m.v)z.className+=' v';return z}),'Aucun mail','ubby-gmail','s');keep=K}
else{var P=e('div');P.id='pills';[['LinkedIn',C.linkedin,'ubby-linkedin'],['WhatsApp',C.whatsapp,'ubby-whatsapp']].forEach(function(z){var d=e('div',z[1]>0?'o':'');d.appendChild(e('span','',z[0]));d.appendChild(e('b','',z[1]==null?'\u2014':z[1]));d.onclick=function(){phonebox.run(z[2])};P.appendChild(d)});R.appendChild(P)}
if(keep){R.appendChild(keep);keep.scrollTop=at}}
phonebox.on('push',function(m){X=m&&m.ubby&&m.ubby.data||null;C=m&&m['ubby-compteurs']&&m['ubby-compteurs'].data||{};draw()});setInterval(draw,30000);draw();
</script>
'@
  # --- le programme de surveillance et ses cles
  $dossier = if ($env:PB_TEST_DOSSIER) { $env:PB_TEST_DOSSIER } else { Join-Path $env:LOCALAPPDATA 'PhoneBoxUbby' }
  [void](New-Item -ItemType Directory -Force -Path $dossier)
  $fichier = Join-Path $dossier 'surveillance.ps1'
  if (Get-Command Stop-ScheduledTask -ErrorAction SilentlyContinue) { Stop-ScheduledTask -TaskName 'PhoneBox Ubby' -ErrorAction SilentlyContinue }
  [IO.File]::WriteAllText($fichier, $surveillance)
  Remove-Item -LiteralPath (Join-Path $dossier 'intercom.cle') -ErrorAction SilentlyContinue
  if (-not $env:PB_TEST_DOSSIER) {
    $f = Join-Path $dossier 'clickup.cle'
    $s = Read-Host -AsSecureString "Cle ClickUp (elle ne s'affiche pas ; Entree pour $(if (Test-Path -LiteralPath $f) { 'garder l''ancienne' } else { 'passer' }))"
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
  $sites = @(@('clickup', 'ClickUp', 'https://app.clickup.com'), @('gmail', 'Gmail', 'https://mail.google.com'), @('linkedin', 'LinkedIn', 'https://www.linkedin.com/notifications/'), @('whatsapp', 'WhatsApp', 'https://web.whatsapp.com'))
  $c.shortcuts = $gardes + @($sites | ForEach-Object { [pscustomobject]@{ id = "ubby-$($_[0])"; label = $_[1]; icon = [string][char]0x25B6; color = '#3aa9a1'; cmd = $_[2] } })
  function Bloc($id, $type, $x, $y, $l, $h, $o) { [pscustomobject]@{ id = $id; type = $type; x = $x; y = $y; w = $l; h = $h; options = [pscustomobject]$o } }
  function Vue($id, $x, $y, $l, $h, $vue) { $b = Bloc $id 'html' $x $y $l $h @{ html = $html.Replace('__VUE__', $vue); transparent = $true; swipe = $true }; $b | Add-Member -NotePropertyName appearance -NotePropertyValue ([pscustomobject]@{ padding = 0; border = $false }); $b }
  $page = [pscustomobject]@{ id = 'ubby'; title = 'Ubby'; icon = [string][char]0x2600; enabled = $true
    appearance = [pscustomobject]@{ fontScale = 85; gap = 6; padding = 8; pagePadding = 6 }
    widgets = @(
      (Vue 'planning' 0 0 4 6 'planning'),
      (Vue 'messages' 4 0 4 6 'messages'),
      (Vue 'compteurs' 8 0 4 1 'compteurs'),
      (Vue 'mails' 8 1 4 5 'mails')) }
  $autres = @($c.pages | Where-Object { $_.id -ne 'ubby' })
  $i = [Math]::Min(2, $autres.Count)
  $c.pages = @($autres | Select-Object -First $i) + $page + @($autres | Select-Object -Skip $i)
  # changer d'ecran tout de suite : sans delai entre deux changements ni compte a rebours, 2 s apres un toucher
  foreach ($k in @(@('minDwellSec', 0), @('switchCountdownSec', 0), @('touchGraceSec', 2))) { $c.display | Add-Member -NotePropertyName $k[0] -NotePropertyValue $k[1] -Force }
  $regle = [pscustomobject]@{ id = 'ubby-auto'; name = 'Page Ubby dans mon espace Zen'; enabled = $true; when = 'push'; match = 'ubby-actif'; then = 'goto'; page = 'ubby'; whileActive = $true; priority = 5; countdownSec = 0 }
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
