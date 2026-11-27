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

    
    //1c
        // creates new bullets and fafs if the stock is low and enought energy
    if ((bullets < 10) && (energy > 1000))
      newBullets(50);
    if ((fafs < 10) && (energy > 1000))
      newFafs(10);

    // if ennemy rocket launcher in the area of perception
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
// brain[1] : x = mode (0 hasard, 1 vers la base, 2 decoincer), y = compteur
// brain[2] : position au tour precedent / brain[3] : tours sans bouger
//
///////////////////////////////////////////////////////////////////////////
class RedExplorer extends Explorer implements RedRobot {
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

    // se decoincer passe avant tout le reste
    if ((brain[3].x > 30) && (brain[1].x != 2))
      changeMode(2);

    if (brain[1].x == 2)
      seDecoincer();
    else if (brain[0].z == 1)
      versBaseEnnemie();
    else
      explorerAuHasard();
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
      if (distance(new PVector(brain[0].x, brain[0].y)) < patchSize)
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

    // au bout de 800 tours j'abandonne la cible
    if (brain[1].y > 800) {
      brain[0].z = 0;
      changeMode(0);
      return;
    }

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

  void changeMode(int m) {
    brain[1].x = m;
    brain[1].y = 0;
  }
}

///////////////////////////////////////////////////////////////////////////
//
// The code for the red harvesters
//
///////////////////////////////////////////////////////////////////////////
// map of the brain:
//
///////////////////////////////////////////////////////////////////////////
class RedHarvester extends Harvester implements RedRobot {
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

    // Mémoriser la base si elle est détectée
    Base ba = (Base) minDist(perceiveRobots(friend, BASE));

    if (ba != null) {
      brain[0].x = ba.pos.x;
      brain[0].y = ba.pos.y;
      brain[0].z = 1; // Position connue
    }

    // Si la benne est pleine
    if (carryingFood >= 10) {

      if (brain[0].z == 1) {
        PVector target = new PVector(brain[0].x, brain[0].y);
        heading = towards(target);
        forward(speed);
      }
     }

  // Sinon, continuer à récolter
    else {
      Burger b = (Burger) minDist(perceiveBurgers());

      if (b != null) {
        heading = towards(b);

        if (distance(b) <= 2) {
          takeFood(b);
        }
        else {
          forward(speed);
        }
      }
      else {
      
      }
    }
  }
}

///////////////////////////////////////////////////////////////////////////
//
// The code for the red rocket launchers
//
///////////////////////////////////////////////////////////////////////////
// map of the brain:
//
///////////////////////////////////////////////////////////////////////////
class RedRocketLauncher extends RocketLauncher implements RedRobot {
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
    // 1a,b
    //Robot r = (Robot) minDist(perceiveRobots(ennemy, EXPLORER));
    //if (r != null) {
      //launchBullet(towards(r));
    //}
    //1c
    Robot r2 = (Robot) minDist(perceiveRobots(ennemy));

    if (r2 != null) {
      heading = towards(r2);
      forward(speed);
      if (perceiveRobotsInCone(friend, heading) == null) {
        launchBullet(towards(r2));
      }
    }
    else {
      right(10);
      forward(speed);
    }
  }
}
