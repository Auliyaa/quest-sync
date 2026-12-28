# Quest Sync

Un addon World of Warcraft: Forever pour les groupes qui montent leurs personnages
ensemble. Il compare votre journal de quêtes à celui du groupe, et vous prévient quand
il manque une de vos quêtes à quelqu'un.

## Utilisation

Installez-le chez tout le monde, et c'est tout. Le journal est vérifié toutes les 5
secondes. Quand un membre du groupe n'a pas une de vos quêtes, une fenêtre s'ouvre avec
un son :

- **Manque à : ...** : ces joueurs n'ont pas la quête, et ne l'ont jamais faite.
- **Déjà rendue : ...** : ils l'ont terminée avant vous. C'est affiché pour information,
  sans déclencher d'alerte.
- **Partager** : propose la quête au groupe. Le bouton n'apparaît que si la quête est
  partageable.
- **La croix** d'une ligne : ignorer cette quête.

La fenêtre se referme toute seule quand tout est réglé. Chacun est prévenu pour ses
propres quêtes : si c'est à vous qu'il en manque une, l'alerte apparaît chez les autres.

L'alerte attend 15 secondes, pour laisser à tout le monde le temps d'accepter la quête,
et n'arrive qu'une fois par quête et par joueur. En combat, elle attend la fin.

Les noms des joueurs sont affichés en entier, avec leurs deux mots.

L'addon est en français quand le jeu est en français, et en anglais sinon.

## Commandes

Les commandes marchent dans les deux langues, quelle que soit celle du jeu.

| Commande | En anglais | |
|---|---|---|
| `/qsync` | | ouvrir ou fermer la fenêtre |
| `/qsync son` | `/qsync sound` | activer ou couper le son de l'alerte |
| `/qsync ignorees` | `/qsync ignored` | ne plus ignorer aucune quête |
| `/qsync reset` | `/qsync reset` | remettre la fenêtre à sa place |
| `/qsync aide` | `/qsync help` | la liste des commandes |

## Limites

- **Sans l'addon chez un joueur**, le jeu dit quand même s'il a la quête, mais pas s'il l'a
  déjà rendue : elle est alors affichée comme manquante. S'il est trop loin, il n'est
  pas compté. La fenêtre indique de qui l'addon n'a pas de réponse.
- **Partager** suit les règles du jeu : il faut être assez près, et avoir les prérequis.
  Un joueur ne peut recevoir qu'une quête à la fois ; attendez sa réponse avant d'en
  partager une autre.
- Le jeu peut bloquer les messages entre addons à certains moments, par exemple pendant un
  combat de boss. Les réponses reprennent ensuite.
- Seuls les groupes normaux sont comparés, pas les raids.

## Installation

Dézippez la dernière version (page *Releases*) dans
`World of Warcraft/_forever_/Interface/AddOns`. Ou, depuis une copie du dépôt :

```
./install.sh "/chemin/vers/World of Warcraft"
```

Relancez le jeu la première fois, puis `/reload` suffit après une modification.

## Développement

- `Core/Comm.lua` : les messages entre addons
- `Core/Sync.lua` : la comparaison et la décision d'alerter ; les délais sont en haut
- `Core/Panel.lua` : la fenêtre
- `Core/Locale.lua` : les textes, en anglais et en français

Les tests tournent hors du jeu, avec plusieurs faux clients qui se parlent :

```
lua5.1 tests/run.lua
```

Pousser un tag lance les tests, construit le zip et crée la release GitHub. Rien n'est
envoyé sur CurseForge.

```
git tag -a 1.0.0 -m "1.0.0"
git push origin 1.0.0
```

## Licence

MIT. Warcraft appartient à Blizzard Entertainment. Projet de fans, sans lien avec
Blizzard.
