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
- Les images viennent des serveurs de Steam, et de ceux de Riot pour League of Legends : c'est le téléphone qui les
  charge, avec le numéro du jeu dans l'adresse.
