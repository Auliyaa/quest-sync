<img src="Media/logo.png" alt="" width="96" align="right">

# Group Quest Sync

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

L'alerte attend 15 secondes, pour laisser à tout le monde le temps d'accepter la quête.
En combat, elle attend la fin.

**Une alerte par joueur** (la case en haut de la fenêtre, cochée par défaut) : l'alerte
n'arrive qu'une fois par joueur et par quête, même s'il prend la quête puis la perd, et
même après un `/reload`. Le joueur reste affiché dans la fenêtre. Si vous rendez ou
abandonnez la quête puis la reprenez, l'alerte peut revenir. Décochée, l'addon oublie les
alertes passées et prévient de nouveau à chaque changement.

**Le bouton de la minimap** : clic gauche pour vérifier tout de suite (la fenêtre
s'ouvre), clic droit pour ouvrir ou fermer la fenêtre. Il se déplace en le faisant
glisser autour de la minimap.

Les noms des joueurs sont affichés en entier, avec leurs deux mots.

L'addon suit la langue du jeu : il est en français quand le jeu est en français, et en
anglais pour toutes les langues qui n'ont pas encore de traduction.

## Commandes

Les commandes marchent sous leur nom dans la langue du jeu, et toujours sous leur nom
anglais.

| Commande | En anglais | |
|---|---|---|
| `/gqsync` | | ouvrir ou fermer la fenêtre |
| `/gqsync verifier` | `/gqsync scan` | vérifier maintenant |
| `/gqsync memoire` | `/gqsync memory` | une seule alerte par joueur et par quête, ou non |
| `/gqsync minimap` | `/gqsync minimap` | afficher ou cacher le bouton de la minimap |
| `/gqsync son` | `/gqsync sound` | activer ou couper le son de l'alerte |
| `/gqsync ignorees` | `/gqsync ignored` | ne plus ignorer aucune quête |
| `/gqsync reset` | `/gqsync reset` | remettre la fenêtre à sa place |
| `/gqsync aide` | `/gqsync help` | la liste des commandes |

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
- `Core/Minimap.lua` : le bouton de la minimap
- `Locales/` : les textes, un fichier par langue. `enUS.lua` est la base, chargée en
  premier ; les autres ne remplacent les textes que si le jeu est dans leur langue.
  Pour une nouvelle langue, copiez `frFR.lua` sous le nom de la langue du jeu (`deDE`,
  `esES`...), traduisez tout et ajoutez-le au `.toc`. Les tests vérifient qu'il a les
  mêmes textes que l'anglais, avec les mêmes `%s` et `%d`.
- `Media/` : le logo (`logo-1024.png`, `logo.png` pour CurseForge) et l'icône du jeu
  (`icon.tga`, 64 × 64)
- `CURSEFORGE.html` : la description de la page CurseForge, à coller en mode HTML

Les tests tournent hors du jeu, avec plusieurs faux clients qui se parlent :

```
lua5.1 tests/run.lua
```

Pousser un tag lance les tests, construit le zip, crée la release GitHub et l'envoie sur
CurseForge ([BigWigs packager](https://github.com/BigWigsMods/packager)). Le projet
CurseForge est celui dont l'id est dans le `.toc` (`## X-Curse-Project-ID`). L'envoi a
besoin d'un jeton d'API CurseForge, enregistré sur GitHub comme secret du dépôt sous le
nom `CF_API_TOKEN` ; sans lui, seule la release GitHub est créée.

Ensuite, pour chaque version, mettez à jour `CHANGELOG.md` puis :

```
git tag -a 1.0.0 -m "1.0.0"
git push origin 1.0.0
```

## Licence

MIT. Warcraft appartient à Blizzard Entertainment. Projet de fans, sans lien avec
Blizzard.
