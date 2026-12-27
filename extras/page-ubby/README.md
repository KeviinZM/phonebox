# Page Ubby (Windows)

Une page PhoneBox qui s'ouvre quand l'espace **Ubby** de Zen Browser est au premier plan : les tâches ClickUp rangées par
jour, les conversations ClickUp, le courriel, et les compteurs de LinkedIn et WhatsApp.

- `ubby.ps1` installe la page, sa règle et une tâche planifiée (« PhoneBox Ubby ») qui surveille Zen.
- `gmail.ps1` enregistre un compte Gmail dans PhoneBox, après avoir essayé la connexion. La page montre ses 25 derniers
  mails, lus ou non : expéditeur, objet et heure, sans rien marquer comme lu.
- `zen-espaces.ps1` affiche les espaces de Zen et les sites ouverts dans l'un d'eux, sans rien modifier.

Zen n'écrit son changement d'espace qu'après plusieurs secondes : la surveillance reconnaît donc aussi l'onglet ouvert au
titre de la fenêtre de Zen, et sa session dit dans quel espace il est. Un titre inconnu, ou présent dans deux espaces, attend
les fichiers. L'installation enlève aussi les délais de PhoneBox entre deux changements d'écran automatiques.

La surveillance lit les fichiers de session de Zen sur ce PC. Elle n'en garde que l'espace ouvert et le nombre entre
parenthèses dans le titre des onglets LinkedIn et WhatsApp. La clé ClickUp est chiffrée par Windows pour le compte
qui l'a saisie ; elle ne sert qu'à lire, et seulement pendant que la page est utilisée. Le mot de passe de Gmail est
celui des réglages de PhoneBox : la surveillance le lit sur ce PC et ne l'envoie qu'à `imap.gmail.com`.

Désinstaller : `Unregister-ScheduledTask 'PhoneBox Ubby'`, puis supprimer `%LOCALAPPDATA%\PhoneBoxUbby` et la page.
