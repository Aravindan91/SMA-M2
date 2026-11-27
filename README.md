# Warbot — TD1

Projet Processing 4 (M2 SMA). On programme l'équipe rouge, l'équipe verte est une IA fournie.
Ce dépôt contient l'avancement sur le **TD1 uniquement**.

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

## Reste à faire (TD2)

- harvester : récolter les burgers et les déposer à la base (I.2.a-b) ;
- lanceur : `freeAhead`, filtre des cibles, ne pas tirer sur un allié (I.1).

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
