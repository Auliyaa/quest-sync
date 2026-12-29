# Changelog

## Non publiée

- L'addon s'appelle maintenant **Group Quest Sync** : le dossier est `GroupQuestSync` et
  les commandes sont `/gqsync` ou `/groupquestsync`. Supprimez l'ancien dossier `QuestSync`
  de vos AddOns. Tout le groupe doit passer à cette version pour se parler. Les réglages
  (quêtes ignorées, position de la fenêtre) repartent de zéro.
- Les noms des joueurs sont affichés en entier (prénom et nom), et plus seulement le premier mot
- L'addon est en anglais quand le jeu n'est pas en français
- Les commandes marchent aussi sous leur nom anglais : `sound`, `ignored`, `help`...
- La fenêtre est un peu plus large, pour laisser la place aux noms complets
- Une seule alerte par joueur et par quête, gardée en mémoire après un `/reload` : une
  case à cocher en haut de la fenêtre, cochée par défaut, ou `/gqsync memoire`
- Plus de fausse alerte quand un joueur sans l'addon s'approche, avant que le jeu ne
  connaisse ses quêtes
- Un bouton sur la minimap : clic gauche pour vérifier tout de suite, clic droit pour
  ouvrir ou fermer la fenêtre ; `/gqsync minimap` pour le cacher
- `/gqsync verifier` vérifie tout de suite, comme ouvrir la fenêtre
- Un logo, qui sert aussi d'icône dans la liste des addons et sur la minimap
- Les textes sont rangés par langue dans `Locales/`, pour en ajouter d'autres plus tard
- Les versions sont aussi publiées sur CurseForge

## 1.0.0

- Compare votre journal de quêtes à celui du groupe toutes les 5 secondes
- Une alerte quand il manque une de vos quêtes à quelqu'un
- Un bouton pour partager la quête, si elle est partageable
- Fait la différence entre une quête manquante et une quête déjà rendue
