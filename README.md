# Warbot — TD1 + TD2 + TD3

Projet Processing 4 (M2 SMA). On programme l'équipe rouge, l'équipe verte est une IA fournie.
Ce dépôt contient l'avancement sur le **TD1, le TD2 et le TD3**.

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

## Ce qui est fait (TD3)

### I.1 — envoyer des messages

L'explorateur voit à 10 cases, le harvester à 3 et le lanceur à 5 : c'est lui qui
signale ce que les autres ne peuvent pas voir.

- **I.1.a — burgers** : il envoie la position du burger le plus proche au harvester
  ami le plus proche (`informAboutFood`).
- **I.1.b — robots ennemis** : il envoie la position, le type et l'id du robot
  ennemi le plus proche au lanceur ami le plus proche (`informAboutTarget`).
- **I.1.c — base ennemie** : quand il voit une base ennemie, il la transmet aussi
  aux lanceurs, en plus des explorateurs (`informAboutXYTarget`).
- **I.1.d — nos bases** : en revenant vers nos bases (phase de soutien du TD2), il
  leur donne la base ennemie dès qu'il est à portée de message.
- **I.1.e** : laissé ouvert (le sujet finit par des points de suspension).

### I.2 — traiter les messages

- **I.2.a — harvester** : il garde la position du burger signalé (`brain[1]`) et y
  va quand il ne voit rien. Un burger en vue passe avant la mémoire ; en arrivant
  sans rien voir, il oublie la position.
- **I.2.b — lanceur** : il garde la cible signalée (`brain[0]`, 1 = robot ennemi,
  2 = base ennemie). Un ennemi visible passe avant la cible mémorisée, sinon il va
  vers elle. Il ne touche jamais une base : elle détruit tout robot au contact,
  donc il tourne autour à distance de tir.
- **I.2.c — base** : elle stocke la base ennemie reçue et la rediffuse chaque tour
  aux explorateurs et aux lanceurs à portée.

### I.3 — assurer sa survie

- **I.3.a — énergie** : sous 300 d'énergie, les trois types de robots rentrent à la
  base la plus proche et demandent une recharge (plafond 1500) ; chez le lanceur,
  l'énergie passe avant les munitions. La base donne ce qu'elle a au-dessus de 1000 :
  une base pauvre recharge à moitié, et un robot ne s'acharne pas sur une base qui
  n'a plus rien. L'explorateur passe en mode 6, visible dans le journal, et repart
  en soutien une fois rechargé.
- **I.3.b — munitions** : à 0 balle, le lanceur rentre à la base et demande 300
  balles.
- **I.3.c** : laissé ouvert.

### Résultats mesurés

Partie de référence `moi/logs_ia/log_td3_final.txt` (3570 cycles) :

| Preuve | Mesure |
|---|---|
| messages reçus par un explorateur | 681 positions de base, dont **512 rediffusées par une base** (I.2.c) |
| messages reçus par un harvester | 974 positions de burger (I.1.a / I.2.a) |
| messages reçus par un lanceur | 1762 cibles robot (I.1.b) et 1738 base ennemie (I.1.c) |
| messages reçus par une base | 202 positions de base ennemie (I.1.d) |
| mémoire remplie | base 58 % des tours, harvester 36 %, lanceur 93 % |
| modes des explorateurs | 0=13 % · 1=36 % · 2=1 % · 3=27 % · 4=5 % · 5=17 % (TD2 conservé) |
| récolte | 24 dépôts, dont 17 donnés à un explorateur |
| survie | **0 robot rouge sous 0 d'énergie**, les 8 robots vivants à la fin |
| combat | 22 tirs touchés, 19 fafs, 3 collisions |
| score final | ROUGE **72978** / VERT 32733 (TD2 : 63387 / 34555) |

Deux scénarios de test, avec le même `Reds.pde` (seule une dotation de départ
change dans la copie, sinon la situation n'arrive jamais) :

- **I.3.a** (`log_td3_test_recharge.txt`, `explorerNrj = 500`, `harvesterNrj = 400`) :
  un harvester passe de 300 à 1500 d'énergie à 2 cases de la base, un autre de 293
  à 1499 à 1 case ; un explorateur reste en mode 6 pendant 6 relevés en rentrant,
  puis passe de 297 à 1499.
- **I.3.a pour le lanceur** (`log_td3_test_recharge_lanceur.txt`, `launcherNrj = 350`) :
  un lanceur passe de 298 à 1499 d'énergie à 2 cases de la base, sans perdre ses
  balles.
- **I.3.b** (`log_td3_test_munitions.txt`, `launcherNbBullets = 40`) : un lanceur
  tombe à 0 balle, rentre, et repart à 300 balles à 2 cases de la base.

### Effets de bord

- le sacrifice du TD1 devient rare : l'explorateur repart se recharger avant
  d'atteindre 150. Il ne se sacrifie plus que s'il tombe sous 150 d'un coup (un
  faf enlève 200) ;
- quand les deux explorateurs sont morts, plus personne n'émet : la base ne recrée
  pas les robots (limite déjà connue, aucun TD ne le demande) ;
- les lanceurs vont maintenant vers la base ennemie signalée : ils tirent plus
  et restent exposés plus longtemps.

## Reste à faire

- la base ne recrée pas les robots morts : ce n'est demandé par aucun des trois TD ;
- les questions ouvertes du TD3 (I.1.e, I.2.d, I.3.c) ne sont pas traitées.
- journal d'observation : le vérifier avec `python3 analyse_log.py` (dossier `moi/`).
- `test/Warbot/Reds.pde` fait 1012 lignes ; le détail des ajouts du TD3, question par
  question et ligne par ligne, est dans `modifi_justif.txt`, et le résumé question
  par question (choix, justification, phrase pour l'oral) est dans
  `TD3_justif_9_questions.txt`.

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
