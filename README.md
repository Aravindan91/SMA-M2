# Warbot — TD1 + TD2

Projet Processing 4 (M2 SMA). On programme l'équipe rouge, l'équipe verte est une IA fournie.
Ce dépôt contient l'avancement sur le **TD1 et le TD2**.

## Lancer

1. Ouvrir `Warbot/Warbot.pde` dans Processing 4
2. Ctrl+R

Aucune librairie à installer, tout est dans le dossier.

## Ce qui est fait (TD1)

### II.1 — explorateur autonome

`RedExplorer` se déplace sans se détruire : `freeAhead` avant chaque pas, un seul
déplacement par cycle.

### II.2 — localiser les bases ennemies

- détection d'une base ennemie avec `perceiveRobots(ennemy, BASE)` ;
- sa position est enregistrée dans la mémoire du robot (`brain[0]`) et relue même quand
  la base n'est plus visible ;
- approche alignée sur la base, puis orbite perpendiculaire à 3-5 cases ;
- la position est transmise aux explorateurs alliés à portée de message ;
- timer anti-blocage : après 30 tours sans bouger, le robot change de mode et se décoince ;
- sacrifice : quand l'énergie descend sous 150, il percute la base ennemie.

### II.3 — créer plusieurs robots

`RedBase` crée un explorateur, puis un harvester, puis un lanceur, sur des cycles
successifs (`brain[0].x` sert d'état). Une base ne peut créer qu'un robot par cycle
(`createOK`).

## Ce qui est fait (TD2)

### I.1 — lancer des missiles

`RedRocketLauncher` choisit sa cible par priorité (lanceur d'abord, puis explorateur,
puis harvester), tire seulement s'il lui reste des balles et si aucun allié n'est dans
le cône de tir. À 3 cases ou moins il recule, sinon il tourne autour de la cible : il
ne colle plus et reste en mouvement. `RedBase` tire aussi (balles sur le harvester,
fafs sur l'explorateur et le lanceur).

### I.2 — collecter des ressources

- **harvester** : mange le burger le plus proche, et quand la benne est pleine (200)
  rentre à la base ; à 2 cases de la base il plante une graine, puis donne le reste
  à un explorateur s'il y en a un à côté, sinon directement à la base ;
- **explorateur** : il reste à côté des harvesters qui ont de la nourriture
  (`perceiveBurgers`), reçoit le chargement quand la benne est pleine et le rapporte
  à la base — il est quatre fois plus rapide que le harvester ;
- pour ne pas perdre le TD1, l'explorateur alterne deux phases : 600 tours de soutien
  près de notre base, puis 800 tours d'attaque de la base ennemie.

## Reste à faire

- la base ne recrée pas les robots morts : ce n'est demandé par aucun des deux TD.
- journal d'observation : le vérifier avec `python3 analyse_log.py` (dossier `moi/`).

## Version d'observation

Par rapport au projet fourni :

- `Parameters.pde` : sprites plus gros (`scale = 0.63`, `patchSize = 14`) ;
- `Turtles.pde` : une nuance de couleur par type de robot ;
- `Warbot.pde` : 12 cycles/s au lieu de 60 ;
- `Simulation.pde` : écrit `Warbot/data/log.txt` toutes les 5 cycles (position, énergie,
  mode et mémoire de chaque robot).

Le journal est régénéré à chaque exécution et ignoré par git.

## Équipe

- ...
