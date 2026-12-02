# TD3 — ce que le sujet demande, ce que le code fait, ce qu'on voit

Ce fichier vérifie **question par question** le TD3, sur une partie complète
(**3 715 ticks**, journal enregistré un bloc toutes les 5 itérations).
Les numéros de ligne renvoient à `Warbot/Reds.pde` (995 lignes).

Trois colonnes : ce que demande le sujet, le mécanisme dans le code, et le
repère visible dans la partie. Les chiffres de trafic (section 2) viennent d'une
partie équivalente enregistrée avec deux colonnes de plus dans le journal.

## 1. Correspondance question par question

| # | Ce que le sujet demande | Ce que fait le code | Ce qu'on voit dans la partie |
|---|---|---|---|
| **I.1.a** | Un Explorer repère des Harvesters amis et leur transmet la position des burgers. | `informerHarvester()` (l.570) : burger le plus proche, harvester le plus proche à portée, puis `informAboutFood()`. | À t=150, le harvester (89,15) vide ses 146 de benne sur un explorateur à 2 cases : les deux se sont donné rendez-vous. Même chose à t=1675. |
| **I.1.b** | Idem, mais pour des robots ennemis vers les RocketLaunchers. | `informerLanceur()` (l.586) : robot ennemi le plus proche, lanceur le plus proche à portée, puis `informAboutTarget()`. | Les deux lanceurs tirent 494 balles et font tomber les verts de 20 à 9 explorateurs. |
| **I.1.c** | Idem, mais pour une base ennemie vers les RocketLaunchers. | `memoriseBase()` (l.351-356) : `informAboutXYTarget()` à chaque lanceur perçu. | Les deux lanceurs arrivent à 4 cases de la base verte à t≈1510, sans l'avoir jamais vue. |
| **I.1.d** | La base ennemie vers ses propres bases, en retournant vers elles. | `soutenir()` (l.495-497) : à moins de 10 cases d'une base, `informAboutXYTarget(ba, …)`. | En fin de mission l'explorateur rentre et s'arrête à 5 cases de (81,19) : c'est le moment où il peut transmettre (t=1405 → 1445). |
| **I.2.a** | Traiter l'info burgers côté Harvester (prendre l'info ou garder la source connue ?). | `RedHarvester.go()` (l.646-652) mémorise dans `brain[1]` ; `recolter()` (l.678-707) : un burger vu passe avant le point mémorisé, et le point est oublié si sur place il n'y a rien. | Un harvester part vers un point précis sans burger visible, puis revient benne pleine. |
| **I.2.b** | Traiter l'info cibles côté RocketLauncher (prendre l'info ou garder la cible courante ?). | Une cible vue passe par `choisirCible()` ; sinon `allerVersCibleMemorisee()` (l.907-930), qui oublie une cible robot disparue mais jamais une base. | Un lanceur part vers un point où il ne voit rien, puis tourne autour en arrivant. |
| **I.2.c** | La Base stocke la ou les bases ennemies puis la rediffuse. | `handleMessages()` (l.110-138) : la position va dans `brain[1]` ; `rediffuserBaseEnnemie()` (l.145-162) la renvoie aux explorateurs et aux lanceurs à portée. | La base relaie : un lanceur apprend la base par un autre robot, c'est ce qui l'amène au siège. |
| **I.3.a** | Énergie sous un seuil : revenir à la base la plus proche pour être rechargé. | Explorateur (l.245-257), harvester (l.656), lanceur (l.853) demandent ; la base donne (l.118-127) en plafonnant à ce qui manque. | t≈3005 : l'explorateur passe de 200 à 1 499 à 2 cases de la base. |
| **I.3.b** | Munitions nulles : revenir à la base la plus proche pour être rechargé en balles. | Lanceur (l.859-863) : `seRechargerEnMunitions()` puis `askForBullets`. | **Invisible dans la partie** : il lui restait 709 balles à la fin. Visible dans le test dédié (section 5). |

Les trois « … » du sujet (I.1.e, I.2.d, I.3.c) correspondent aux questions de
l'autre équipe : non traitées, par construction.

## 2. Mesures de trafic

Partie équivalente enregistrée avec deux colonnes supplémentaires dans le
journal (même code, 3 570 ticks) :

| Mesure | Valeur |
|---|---|
| Infos burger envoyées | 974 |
| Cibles robots envoyées | 1 762 |
| Positions de base envoyées | 1 738 |
| Positions de base transmises par un explorateur | 681, dont **512 relayées par une base (75 %)** |
| Mémoire renseignée (base / harvester / lanceur) | 58,1 % / 35,8 % / 93,2 % |
| Dépôts de récolte | 24, dont 17 par un explorateur |
| Impacts | 22 balles, 19 fafs, 3 collisions |
| Score | ROUGE 72 978 / VERT 32 733 |

Ces mesures servent la question I.2.c : sans la rediffusion par la base, 75 %
des transmissions de position n'auraient pas eu lieu.

## 3. Ce qui n'est pas visible à l'écran

Les messages eux-mêmes ne s'affichent nulle part : on ne voit que leur effet,
c'est-à-dire un robot qui change de cap vers un point qu'il n'a pas vu. C'est
normal, le TD3 ne demande aucun affichage — et c'est pour cela que les chiffres
de la section 2 ont été mesurés dans le journal plutôt qu'à l'écran.

## 4. Les limites assumées

1. **Une seule base ennemie est mémorisée** (un seul `brain[1]`), alors que le
   sujet dit « la ou les bases ennemies ». Conséquence visible : les deux
   lanceurs ont siégé la même base verte.
2. **I.2.a** : le sujet écrit « aux Explorers » mais la parenthèse parle du
   Harvester. Le traitement est implémenté côté **Harvester**, comme le décrit
   la parenthèse (et comme le fait l'équipe verte).
3. **I.3.b et le sacrifice ne se déclenchent jamais en partie normale** : les
   robots ont trop d'énergie et de balles. Ils sont vérifiés par les tests
   dédiés ci-dessous.

## 5. Les tests dédiés

Protocole : on ne change **qu'un paramètre de départ** (`Parameters.pde`), le
code est identique. Cela isole un comportement qu'une partie normale ne
provoque pas.

| Ce qu'on teste | Paramètre changé | Résultat observé |
|---|---|---|
| Recharge d'un explorateur | `explorerNrj = 500` | mode 6 à t=2000-2025, puis 297 → 1 499 à t=2030, à 2 cases de la base |
| Recharge d'un harvester | `harvesterNrj = 400` | 300 → 1 500 à t=1005, puis 293 → 1 499 à t=1075 |
| Recharge d'un lanceur | `launcherNrj = 350` | 298 → 1 499 à t=520, à 2 cases de la base, 973 balles conservées |
| Munitions nulles | `launcherNbBullets = 40` | 0 → 300 balles à t=580 puis à t=740 |

## 6. Comment vérifier

1. Lancer `Warbot/Warbot.pde` dans Processing 4 (Ctrl+R) : le journal s'écrit
   dans `data/log.txt`, un bloc toutes les 5 itérations, et il est vidé sur le
   disque après chaque bloc (on peut fermer la fenêtre à tout moment).
2. La position des robots se lit en cases ; les colonnes sont décrites en tête
   du journal.
3. Les repères de temps de la section 1 sont ceux de la partie filmée ; avec
   `frameRate(12)`, 1 000 ticks valent environ 83 secondes.
