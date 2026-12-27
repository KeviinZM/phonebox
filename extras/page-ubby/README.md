# Page Ubby (Windows)

Une page PhoneBox qui s'ouvre quand l'espace **Ubby** de Zen Browser est au premier plan : les tâches ClickUp rangées par
jour, les conversations ClickUp, le courriel, et les compteurs de LinkedIn et WhatsApp.

- `ubby.ps1` installe la page, sa règle et une tâche planifiée (« PhoneBox Ubby ») qui surveille Zen.
- `gmail.ps1` branche un compte Gmail au bloc Courriel, après avoir essayé la connexion.
- `zen-espaces.ps1` affiche les espaces de Zen et les sites ouverts dans l'un d'eux, sans rien modifier.

La surveillance lit les fichiers de session de Zen sur ce PC. Elle n'en garde que l'espace ouvert et le nombre entre
parenthèses dans le titre des onglets LinkedIn et WhatsApp. La clé ClickUp est chiffrée par Windows pour le compte
qui l'a saisie ; elle ne sert qu'à lire, et seulement pendant que la page est utilisée. Le courriel est
celui de PhoneBox : il se règle dans **Courriel**.

Désinstaller : `Unregister-ScheduledTask 'PhoneBox Ubby'`, puis supprimer `%LOCALAPPDATA%\PhoneBoxUbby` et la page.
