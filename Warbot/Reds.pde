  ///////////////////////////////////////////////////////////////////////////
//
// The code for the red team
// ===========================
//
///////////////////////////////////////////////////////////////////////////

class RedTeam extends Team {
  
  PVector base1, base2;

  // coordinates of the 2 bases, chosen in the rectangle with corners
  // (width/2, 0) and (width, height-100)
  RedTeam() {
    // first base
    base1 = new PVector(width/2 + 300, (height - 100)/2 - 150);
    // second base
    base2 = new PVector(width/2 + 300, (height - 100)/2 + 150);
  }  
}

interface RedRobot {
}

///////////////////////////////////////////////////////////////////////////
//
// The code for the red bases
//
///////////////////////////////////////////////////////////////////////////
class RedBase extends Base implements RedRobot {

  RedBase(PVector p, color c, Team t) {
    super(p, c, t);
  }

  void setup() {
    brain[0].x = 0;
  }

  void go() {
    if (brain[0].x == 0) {
      if (newExplorer()) {
        brain[0].x = 1;
      }
    }
    else if (brain[0].x == 1) {
      if (newHarvester()) {
        brain[0].x = 2;
      }
    }
    else if (brain[0].x == 2) {
      if (newRocketLauncher()) {
        brain[0].x = 3;
      }
    }

    // I.1 : je tire sur les ennemis a portee (balles d'abord, puis fafs)

    // je refais le plein de munitions si le stock est bas et qu'il me reste de l'energie
    if ((bullets < 10) && (energy > 1000))
      newBullets(50);
    if ((fafs < 10) && (energy > 1000))
      newFafs(10);

    // une espece a la fois : le harvester d'abord, puis l'explorateur, puis le lanceur
    Robot bob = (Robot) minDist(perceiveRobots(ennemy, HARVESTER));
    Robot bib = (Robot) minDist(perceiveRobots(ennemy, EXPLORER));
    Robot bac = (Robot) minDist(perceiveRobots(ennemy, LAUNCHER));

    if (bob != null) {
      heading = towards(bob);

      if (perceiveRobotsInCone(friend, heading) == null) {
        launchBullet(heading);
      }
    }
    else if (bib != null) {
      heading = towards(bib);

      if (perceiveRobotsInCone(friend, heading) == null) {
        launchFaf(bib);
      }
    }
    else if (bac != null) {
      heading = towards(bac);

      if (perceiveRobotsInCone(friend, heading) == null) {
        launchFaf(bac);
      }
    }
  }

  void handleMessages() {
  }
}

///////////////////////////////////////////////////////////////////////////
//
// The code for the red explorers
//
///////////////////////////////////////////////////////////////////////////
// brain[0] : position de la base ennemie (z = 1 si je l'ai vue)
// brain[1] : x = mode (0 hasard, 1 vers la base, 2 decoincer,
//                    3 attendre un harvester, 4 rapporter la recolte,
//                    5 soutenir les harvesters)
//            y = compteur
// brain[2] : position au tour precedent / brain[3] : tours sans bouger
//
///////////////////////////////////////////////////////////////////////////
class RedExplorer extends Explorer implements RedRobot {
  // TD2 I.2.d : duree des deux phases, en cycles
  int toursAttaque = 800;
  int toursSoutien = 600;
  // TD2 I.2.d : rayon de la zone que je surveille autour de notre base
  int zoneSoutien = 15;
  // TD2 I.2.d : tours passes dans la mission en cours (se decoincer ne le
  // remet pas a zero, sinon un mur suffit a repousser le retour au soutien)
  int toursMission = 0;

  //
  // constructor
  // ===========
  //
  RedExplorer(PVector pos, color c, ArrayList b, Team t) {
    super(pos, c, b, t);
  }

  //
  // setup
  // =====
  // > called at the creation of the agent
  //
  void setup() {
    // TD2 I.2.d : je commence par soutenir les harvesters pres de notre base
    entrerEnSoutien();
  }

  //
  // go
  // ==
  // > called at each iteration of the game
  // > defines the behavior of the agent
  //
  void go() {
    // II.2.d : je lis les positions que d'autres robots m'ont envoyees
    for (Message m : messages) {
      if (m.type == INFORM_ABOUT_XYTARGET) {
        brain[0].x = m.args[0];
        brain[0].y = m.args[1];
        brain[0].z = 1;
        if (brain[1].x == 0)
          changeMode(1);
      }
    }
    flushMessages();

    brain[1].y++;
    memoriseBase();
    surveilleBlocage();

    // TD2 I.2.c et I.2.d : quelle mission je fais maintenant ?
    majMode();

    // en mode 3 je reste immobile expres : ce n'est pas un blocage
    if (brain[1].x == 3)
      brain[3].x = 0;

    // se decoincer passe avant tout le reste
    if ((brain[3].x > 30) && (brain[1].x != 2))
      changeMode(2);

    if (brain[1].x == 2)
      seDecoincer();
    else if (brain[1].x == 4)
      rapporterNourriture();
    else if (brain[1].x == 3)
      attendreHarvester();
    else if (brain[1].x == 5)
      soutenir();
    else if (brain[0].z == 1)
      versBaseEnnemie();
    else
      explorerAuHasard();
  }

  //
  // majMode
  // =======
  // > TD2 I.2.c et I.2.d : choisit la mission en cours
  //
  void majMode() {
    toursMission++;

    // TD2 I.2.c : des que je porte de la recolte je la ramene a la base
    if ((carryingFood > 0) && (brain[1].x != 2) && (brain[1].x != 4)) {
      changeMode(4);
      return;
    }

    // TD2 I.2.d : la phase de soutien est finie, je repars vers la base ennemie
    if (((brain[1].x == 3) || (brain[1].x == 5)) && (toursMission > toursSoutien)) {
      changeMode((brain[0].z == 1) ? 1 : 0);
      toursMission = 0;
      return;
    }

    // TD2 I.2.d : la phase d'attaque est finie, je rentre aider les harvesters
    if (((brain[1].x == 0) || (brain[1].x == 1)) && (toursMission > toursAttaque)) {
      entrerEnSoutien();
      return;
    }

    // TD2 I.2.d : en soutien je reste a cote d'un harvester qui a de la nourriture
    if (brain[1].x == 5) {
      if (harvesterInteressant())
        changeMode(3);
    } else if (brain[1].x == 3) {
      if (!harvesterInteressant())
        changeMode(5);
    }
  }

  //
  // entrerEnSoutien
  // ===============
  // > TD2 I.2.d : debut d'une phase de soutien, le compteur de phase repart
  //
  void entrerEnSoutien() {
    changeMode(5);
    toursMission = 0;
  }

  //
  // memoriseBase
  // ============
  // > regarde si une base ennemie est visible et la garde en memoire
  //
  void memoriseBase() {
    // II.2.a
    Base ennemie = (Base)minDist(perceiveRobots(ennemy, BASE));

    if (ennemie != null) {
      // II.2.d : je la garde en memoire meme quand je ne la vois plus
      brain[0].x = ennemie.pos.x;
      brain[0].y = ennemie.pos.y;
      brain[0].z = 1;
      if (brain[1].x == 0)
        changeMode(1);

      // II.2.d : je transmets la position aux explorateurs amis a portee
      // (perceiveRobots renvoie null quand la liste est vide)
      ArrayList voisins = perceiveRobots(friend, EXPLORER);
      if (voisins != null) {
        for (int i = 0; i < voisins.size(); i++)
          informAboutXYTarget((Robot) voisins.get(i), brain[0]);
      }
    } else if (brain[0].z == 1) {
      // arrive sur place sans la voir : elle a ete detruite, j'oublie
      // (distance() renvoie des cases : en dessous d'une case je suis sur place)
      if (distance(new PVector(brain[0].x, brain[0].y)) < 1)
        brain[0].z = 0;
    }
  }

  //
  // explorerAuHasard
  // ================
  // (deplacement aleatoire, sans degats (II.1 b, c et d ))
  //
  void explorerAuHasard() {
    right(random(-40, 40));
    avancer();
  }

  //
  // versBaseEnnemie
  // ===============
  // > se dirige vers la base ennemie memorisee, puis tourne autour
  //
  void versBaseEnnemie() {
    PVector cible = new PVector(brain[0].x, brain[0].y);
    float d = distance(cible);

    // plus assez d'energie : je me sacrifie sur la base (II.2.b)
    if (energy < 150) {
      heading = towards(cible);
      forward(speed);
      return;
    }

    if (d > 5) {
      // II.2.b : je m'aligne sur la base et j'avance
      heading = towards(cible);
      avancer();
    } else {
      // II.2.c : perpendiculaire, je lui tourne autour
      if (d < 3) {
        // trop pres : je m'eloigne avant de reprendre l'orbite
        heading = towards(cible);
        right(180);
        avancer();
      } else {
        heading = towards(cible);
        right(90);
        avancer();
      }
    }
  }

  void avancer() {
    // une base detruit tout robot qui la touche, meme la notre : si elle est
    // devant moi je la contourne au lieu d'y foncer
    Robot bs = (Robot) minDist(perceiveRobots(friend, BASE));
    if ((bs != null) && (distance(bs) < 2)) {
      float ecart = abs(atan2(sin(towards(bs) - heading), cos(towards(bs) - heading)));
      if (ecart < PI / 2) {
        right(random(45, 90));
        return;
      }
    }

    if (freeAhead(speed))
      forward(speed);
    else
      right(random(45, 90));
  }

  // je compare ma position a celle du tour precedent
  void surveilleBlocage() {
    float dx = abs(pos.x - brain[2].x);
    float dy = abs(pos.y - brain[2].y);
    if (dx + dy < 0.5)
      brain[3].x++;
    else
      brain[3].x = 0;
    brain[2].x = pos.x;
    brain[2].y = pos.y;
  }

  // je tourne fort et je reessaie pendant 40 tours
  void seDecoincer() {
    if (brain[1].y > 40) {
      brain[3].x = 0;
      changeMode((brain[0].z == 1) ? 1 : 0);
    } else {
      right(random(60, 180));
      avancer();
    }
  }

  //
  // harvesterInteressant
  // ====================
  // > TD2 I.2.d : un harvester ami percoit-il des burgers a cote ?
  // > (c'est lui qui a la nourriture, pas moi)
  //
  boolean harvesterInteressant() {
    Robot h = (Robot) minDist(perceiveRobots(friend, HARVESTER));
    if (h == null)
      return false;

    // il percoit des burgers (il va se remplir) ou il a deja de la nourriture
    // dans sa benne : dans les deux cas il va bientot falloir la deposer
    return (h.perceiveBurgers() != null) || (h.carryingFood > 0);
  }

  //
  // attendreHarvester
  // =================
  // > TD2 I.2.d : je me place a portee de giveFood (2 cases) et j'attends
  //
  void attendreHarvester() {
    Robot h = (Robot) minDist(perceiveRobots(friend, HARVESTER));
    if (h == null)
      return;

    if (distance(h) > 2) {
      heading = towards(h);
      avancer();
    }
  }

  //
  // soutenir
  // ========
  // > TD2 I.2.d : je patrouille dans notre zone pour croiser les harvesters
  //
  void soutenir() {
    Base ba = (Base) minDist(myBases);
    if (ba == null) {
      explorerAuHasard();
      return;
    }

    // trop loin de notre zone : je rentre d'abord
    if (distance(ba) > zoneSoutien) {
      heading = towards(ba);
      avancer();
    } else
      explorerAuHasard();
  }

  //
  // rapporterNourriture
  // ===================
  // > TD2 I.2.c : je suis rapide, je ramene la recolte a la base
  //
  void rapporterNourriture() {
    // benne videe : je repasse en soutien pres de la base
    if (carryingFood <= 0) {
      changeMode(5);
      return;
    }

    Base ba = (Base) minDist(myBases);
    if (ba == null) {
      explorerAuHasard();
      return;
    }

    heading = towards(ba);
    // giveFood demande une distance <= 2
    if (distance(ba) <= 2)
      giveFood(ba, carryingFood);
    else
      avancer();
  }

  void changeMode(int m) {
    brain[1].x = m;
    brain[1].y = 0;
  }
}

///////////////////////////////////////////////////////////////////////////
// The code for the red harvesters
// TD2 I.2 : recolter, transferer aux explorateurs, planter et deposer
//
///////////////////////////////////////////////////////////////////////////
// map of the brain:
// brain[0] : position de la base amie (z = 1 si je l'ai deja vue)
//
///////////////////////////////////////////////////////////////////////////
class RedHarvester extends Harvester implements RedRobot {

  // quantite de nourriture a partir de laquelle je rentre a la base
  // (carryingFood compte des points d'energie : un burger en donne 50 a 150)
  int bennePleine = 200;

  //
  // constructor
  // ===========
  //
  RedHarvester(PVector pos, color c, ArrayList b, Team t) {
    super(pos, c, b, t);
  }

  //
  // setup
  // =====
  // > called at the creation of the agent
  //
  void setup() {
  }

  //
  // go
  // ==
  // > called at each iteration of the game
  // > defines the behavior of the agent
  //
  void go() {
    // je retiens la position de ma base quand je la vois
    Base ba = (Base) minDist(perceiveRobots(friend, BASE));

    if (ba != null) {
      brain[0].x = ba.pos.x;
      brain[0].y = ba.pos.y;
      brain[0].z = 1; // position connue
    }

    // TD2 I.2.b : benne pleine, je vais la vider a la base
    if (carryingFood >= bennePleine)
      deposer(ba);
    // TD2 I.2.a : sinon je ramasse les burgers que je vois
    else
      recolter();
  }

  //
  // recolter
  // ========
  // > TD2 I.2.a : prend le burger le plus proche, sinon se balade
  //
  void recolter() {
    Burger b = (Burger) minDist(perceiveBurgers());

    if (b == null) {
      seBalader();
      return;
    }

    heading = towards(b);
    // takeFood demande une distance <= 2
    if (distance(b) <= 2)
      takeFood(b);
    else
      avancer();
  }

  //
  // deposer
  // =======
  // > TD2 I.2.b : rentre a la base memorisee et vide la benne a portee
  //
  void deposer(Base ba) {
    // je ne l'ai jamais vue : je la cherche en me baladant
    if (brain[0].z == 0) {
      seBalader();
      return;
    }

    // TD2 I.2.e : a portee de la base (sphere de perception et de tir) je
    // plante une graine ; le reste peut alors partir chez un explorateur
    boolean aPortee = (ba != null) && (distance(ba) <= 2);
    if (aPortee && (carryingFood > seedCost))
      plantSeed();

    // TD2 I.2.c : un explorateur juste a cote emporte la recolte, il est
    // quatre fois plus rapide que moi
    Explorer ex = (Explorer) minDist(perceiveRobots(friend, EXPLORER));
    if ((ex != null) && (distance(ex) <= 2) && (carryingFood > 0)) {
      giveFood(ex, carryingFood);
      return;
    }

    // TD2 I.2.b : sinon je depose moi-meme a la base
    if (aPortee && (carryingFood > 0)) {
      giveFood(ba, carryingFood);
      return;
    }

    PVector cible = new PVector(brain[0].x, brain[0].y);
    heading = towards(cible);

    // arrive sur place sans la voir : elle a ete detruite, j'oublie
    if ((ba == null) && (distance(cible) < 1)) {
      brain[0].z = 0;
      seBalader();
      return;
    }

    avancer();
  }

  //
  // avancer
  // =======
  // > un pas en avant seulement si la voie est libre
  //
  void avancer() {
    if (freeAhead(speed))
      forward(speed);
    else
      right(random(45, 90));
  }

  //
  // seBalader
  // =========
  // > TD2 I.2.a : deplacement aleatoire quand il n'y a pas de burger
  //
  void seBalader() {
    right(random(-40, 40));
    avancer();
  }
}

///////////////////////////////////////////////////////////////////////////
//
// The code for the red rocket launchers
// TD2 I.1 : un lanceur n'a que des balles (launcherNbFafs = 0) ; les fafs
// sont reservees a la base, qui vise un robot mobile avec launchFaf
//
///////////////////////////////////////////////////////////////////////////
class RedRocketLauncher extends RocketLauncher implements RedRobot {

  // sous cette distance je recule pour rester un tireur a distance
  int distanceDeTir = 3;

  //
  // constructor
  // ===========
  //
  RedRocketLauncher(PVector pos, color c, ArrayList b, Team t) {
    super(pos, c, b, t);
  }

  //
  // setup
  // =====
  // > called at the creation of the agent
  //
  void setup() {
  }

  //
  // go
  // ==
  // > called at each iteration of the game
  // > defines the behavior of the agent
  //
  void go() {
    Robot cible = choisirCible();

    // personne en vue : je patrouille
    if (cible == null) {
      seBalader();
      return;
    }

    // TD2 I.1.a / I.1.e : cap sur la cible, tir seulement si le cone est libre
    heading = towards(cible);
    if ((bullets > 0) && (perceiveRobotsInCone(friend, heading) == null))
      launchBullet(heading);

    // TD2 I.1.c / I.1.d : je ne me colle pas a la cible et je bouge a chaque cycle
    if (distance(cible) <= distanceDeTir)
      right(180);
    else
      right(90);
    avancer();
  }

  //
  // choisirCible
  // ============
  // > TD2 I.1.b : je tire d'abord sur le robot le plus dangereux pour nous
  //
  Robot choisirCible() {
    Robot r = (Robot) minDist(perceiveRobots(ennemy, LAUNCHER));
    if (r == null)
      r = (Robot) minDist(perceiveRobots(ennemy, EXPLORER));
    if (r == null)
      r = (Robot) minDist(perceiveRobots(ennemy, HARVESTER));
    return r;
  }

  //
  // avancer
  // =======
  // > un pas en avant seulement si la voie est libre
  //
  void avancer() {
    if (freeAhead(speed))
      forward(speed);
    else
      right(random(45, 90));
  }

  //
  // seBalader
  // =========
  // > TD2 I.1.d : deplacement aleatoire quand il n'y a pas de cible
  //
  void seBalader() {
    right(random(-40, 40));
    avancer();
  }
}
