# Page Ubby (Windows)

Une page PhoneBox qui s'ouvre quand l'espace **Ubby** de Zen Browser est au premier plan : prochain rendez-vous et agenda,
tâches et conversations ClickUp, tickets Intercom, courriel, et les compteurs de LinkedIn et WhatsApp.

- `ubby.ps1` installe la page, sa règle et une tâche planifiée (« PhoneBox Ubby ») qui surveille Zen.
- `zen-espaces.ps1` affiche les espaces de Zen et les sites ouverts dans l'un d'eux, sans rien modifier.

La surveillance lit les fichiers de session de Zen sur ce PC. Elle n'en garde que l'espace ouvert et le nombre entre
parenthèses dans le titre des onglets LinkedIn et WhatsApp. Les clés ClickUp et Intercom sont chiffrées par Windows pour le
compte qui les a saisies ; elles ne servent qu'à lire, et seulement pendant que la page est utilisée. L'agenda et le
courriel sont ceux de PhoneBox : ils se règlent dans **Calendriers** et **Courriel**.

Désinstaller : `Unregister-ScheduledTask 'PhoneBox Ubby'`, puis supprimer `%LOCALAPPDATA%\PhoneBoxUbby` et la page.
