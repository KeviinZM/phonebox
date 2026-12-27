# Page Jeu (Windows)

Une page PhoneBox plein écran, dessinée avec le widget **HTML personnalisé** :

- **aucun jeu lancé** : les jeux installés, du plus récent au plus ancien, avec un bouton **Jouer** et **Tous mes jeux** ;
- **pendant une partie** : illustration et logo du jeu, chrono, temps de jeu, images par seconde, carte graphique et
  processeur. Cette vue demande le collecteur [PhoneBox Games Tab](https://github.com/lucasaz/phonebox-games-tab).

## Installer

PhoneBox lancé et sa page de réglages fermée, dans PowerShell :

```powershell
irm https://raw.githubusercontent.com/KeviinZM/phonebox/claude/friendly-goldberg-3m4gjw/extras/page-jeu/page-jeu.ps1 | iex
```

À relancer après avoir installé ou supprimé un jeu. Pour ajouter un programme que le script ne trouve pas, donnez d'abord
son nom exact dans le menu Démarrer : `$JeuxEnPlus = 'Minecraft Launcher'`.

## Ce que fait le script

- Il lit les jeux installés dans les fichiers de Steam, Epic Games et Riot, et dans le registre pour GOG et Ubisoft.
- Il crée un raccourci PhoneBox (`jeu-…`) par jeu : le téléphone peut donc lancer ces jeux.
- Il remplace la page `jeu` et la règle `jeu-auto`, et garde une copie des anciens réglages (sans les clés) dans le
  dossier de l'utilisateur.
- Les images viennent des serveurs de Steam (avec le numéro du jeu dans l'adresse) et de ceux de Riot : c'est le téléphone
  qui les charge. Si League of Legends est installé, le script lit aussi la page d'accueil des sites de League of Legends
  et de Teamfight Tactics pour y trouver leur illustration.
- Teamfight Tactics ouvre le client de League of Legends, où il se joue. Windows voit le même programme pour les deux : la
  page affiche TFT pendant la partie si c'est TFT qui a été lancé depuis le téléphone, sinon League of Legends.
- Le client de League of Legends n'ouvre pas la page : elle vient avec la partie (`League of Legends.exe`), et son chrono aussi.
