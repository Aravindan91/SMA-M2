  ///////////////////////////////////////////////////////////////////////////
//
// The code for the red team
// ===========================
//
///////////////////////////////////////////////////////////////////////////

class RedTeam extends Team {

  // TD4 I.1.a : nouveau type de message, absent des 5 du prof : le harvester
  // previent les explorateurs amis que sa benne est pleine
  static final int INFORM_ABOUT_FULL_CARGO = 5;

  // TD4 I.2.a : les trois messages de la coalition, entre un harvester et un
  // explorateur
  static final int DEMANDE_COALITION = 6;
  static final int ACCEPTE_COALITION = 7;
  static final int DISSOUT_COALITION = 8;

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

// TD3 I.3.a : energie qu'un robot demande a une base (plafond de recharge)
final int plafondEnergie = 1500;

///////////////////////////////////////////////////////////////////////////
//
// The code for the red bases
//
///////////////////////////////////////////////////////////////////////////
// brain[0] : x = etape (0 explorateur, 1 harvester, 2 lanceur, 3 termine)
// brain[1] : position de la base ennemie (z = 1 quand un explorateur me l'a dite)
//
class RedBase extends Base implements RedRobot {

  RedBase(PVector p, color c, Team t) {
    super(p, c, t);
  }

  void setup() {
    brain[0].x = 0;
  }

  void go() {
    // TD3 I.2.c et I.3 : je lis d'abord ce que mes robots m'ont envoye
    handleMessages();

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

    // TD3 I.2.c : je fais circuler la position de la base ennemie
    rediffuserBaseEnnemie();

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

  //
  // handleMessages
  // ==============
  // > TD3 I.2.c et I.3 : je traite les messages de mes robots
  //
  void handleMessages() {
    for (Message m : messages) {
      // TD3 I.2.c : un explorateur m'a donne la base ennemie, je la garde
      if (m.type == INFORM_ABOUT_XYTARGET) {
        brain[1].x = m.args[0];
        brain[1].y = m.args[1];
        brain[1].z = 1;
      }
      // TD3 I.3.a : un robot me demande de l'energie
      else if (m.type == ASK_FOR_ENERGY) {
        Robot r = game.getRobot(m.alice);
        // je lui donne ce qui lui manque pour le plafond, mais seulement ce
        // que j'ai au-dessus de 1000 : une base pauvre recharge donc a
        // moitie, et deux demandes en attente ne le remplissent pas deux fois
        if (r != null) {
          float qte = min(plafondEnergie - r.energy, energy - 1000);
          if (qte > 0)
            giveEnergy(m.alice, qte);
        }
      }
      // TD3 I.3.b : un lanceur me demande des balles
      else if (m.type == ASK_FOR_BULLETS) {
        if (energy > 1000 + m.args[0] * bulletCost)
          giveBullets(m.alice, m.args[0]);
      }
    }

    flushMessages();
  }

  //
  // rediffuserBaseEnnemie
  // =====================
  // > TD3 I.2.c : je rediffuse la base ennemie a mes robots a portee
  //
  void rediffuserBaseEnnemie() {
    if (brain[1].z == 0)
      return;

    PVector cible = new PVector(brain[1].x, brain[1].y);

    ArrayList explorateurs = perceiveRobots(friend, EXPLORER);
    if (explorateurs != null) {
      for (int i = 0; i < explorateurs.size(); i++)
        informAboutXYTarget((Robot) explorateurs.get(i), cible);
    }

    ArrayList lanceurs = perceiveRobots(friend, LAUNCHER);
    if (lanceurs != null) {
      for (int i = 0; i < lanceurs.size(); i++)
        informAboutXYTarget((Robot) lanceurs.get(i), cible);
    }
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
//                    5 soutenir les harvesters, 6 me recharger,
//                    7 aller chercher la livraison d'un harvester,
//                    8 coalition avec un harvester)
//            y = compteur
// brain[2] : position au tour precedent / brain[3] : tours sans bouger
// brain[4] : benne pleine signalee par un harvester (z = quantite)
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
  // TD3 I.3.a : sous cette energie je rentre me recharger a la base
  int seuilRecharge = 300;
  // TD4 I.1.c : tours avant d'abandonner une livraison annoncee
  int dureeLivraison = 200;
  // TD4 I.2.b : harvester avec qui je suis en coalition (-1 : aucune)
  int partenaireCoalition = -1;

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
    // TD2 II.2.d / TD3 I.2.c : je lis les positions envoyees (robot ou base)
    for (Message m : messages) {
      if (m.type == INFORM_ABOUT_XYTARGET) {
        brain[0].x = m.args[0];
        brain[0].y = m.args[1];
        brain[0].z = 1;
        if (brain[1].x == 0)
          changeMode(1);
      }
      // TD4 I.1.b : un harvester m'annonce sa benne pleine et sa position
      else if (m.type == RedTeam.INFORM_ABOUT_FULL_CARGO) {
        brain[4].x = m.args[0];
        brain[4].y = m.args[1];
        brain[4].z = m.args[2];
      }
      // TD4 I.2.b : un harvester me propose une coalition ; j'accepte si je
      // suis libre et deja en soutien
      else if (m.type == RedTeam.DEMANDE_COALITION) {
        if ((partenaireCoalition < 0) && ((brain[1].x == 3) || (brain[1].x == 5))) {
          partenaireCoalition = m.alice;
          sendMessage(m.alice, RedTeam.ACCEPTE_COALITION, new float[]{pos.x, pos.y});
        }
      }
      // TD4 I.2.b : le harvester dissout la coalition
      else if (m.type == RedTeam.DISSOUT_COALITION) {
        if (partenaireCoalition == m.alice)
          partenaireCoalition = -1;
      }
    }
    flushMessages();

    brain[1].y++;
    memoriseBase();
    // TD3 I.1.a et I.1.b : je signale ce que je vois plus loin que les autres
    informerHarvester();
    informerLanceur();
    surveilleBlocage();

    // TD2 I.2.c et I.2.d : quelle mission je fais maintenant ?
    majMode();

    // en mode 3, 7 et 8 je reste immobile expres : ce n'est pas un blocage
    if ((brain[1].x == 3) || (brain[1].x == 7) || (brain[1].x == 8))
      brain[3].x = 0;

    // se decoincer passe avant tout le reste
    if ((brain[3].x > 30) && (brain[1].x != 2))
      changeMode(2);

    // TD3 I.3.a : la survie passe avant la mission
    if (energy < seuilRecharge) {
      // TD1 II.2.b : presque mort, autant percuter la base ennemie
      // TD3 I.3.a : mais seulement si elle est plus proche que la notre :
      // sinon je rentre me recharger, la survie passe avant tout
      if ((energy < 150) && (brain[0].z == 1) && baseEnnemiePlusProche())
        seSacrifier();
      // TD1 II.2.e : bloque, je me decoince d'abord : sinon seRecharger
      // me realigne sur le mur a chaque tour et je n'avance plus
      else if (brain[1].x == 2)
        seDecoincer();
      else
        seRecharger();
      return;
    }

    if (brain[1].x == 2)
      seDecoincer();
    else if (brain[1].x == 4)
      rapporterNourriture();
    else if (brain[1].x == 3)
      attendreHarvester();
    else if (brain[1].x == 7)
      allerChercherLivraison();
    else if (brain[1].x == 8)
      suivreHarvester();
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

    // TD3 I.3.a : la base m'a recharge, je reprends la mission
    if ((brain[1].x == 6) && (energy >= seuilRecharge)) {
      entrerEnSoutien();
      return;
    }

    // TD2 I.2.c : des que je porte de la recolte je la ramene a la base
    if ((carryingFood > 0) && (brain[1].x != 2) && (brain[1].x != 4) && (brain[1].x != 6)) {
      // TD4 I.1.c : livraison recuperee, le signal ne vaut plus rien
      brain[4].z = 0;
      changeMode(4);
      return;
    }

    // TD4 I.2.b : en coalition je reste pres du harvester qui me guide
    if (partenaireCoalition >= 0) {
      // la phase de soutien est finie : je quitte la coalition pour attaquer
      if (toursMission > toursSoutien)
        dissoudreCoalition();
      else {
        changeMode(8);
        return;
      }
    }

    // TD4 I.1.c : un harvester a signale sa benne pleine, je vais la chercher
    // (seulement pendant le soutien pour ne pas casser le cycle 800/600)
    if ((brain[4].z > 0) && ((brain[1].x == 3) || (brain[1].x == 5))) {
      changeMode(7);
      return;
    }

    // TD4 I.1.c : la livraison traine, je renonce et je reprends le soutien
    // (sans remettre le compteur de phase a zero : le cycle 800/600 continue)
    if ((brain[1].x == 7) && (brain[1].y > dureeLivraison)) {
      brain[4].z = 0;
      changeMode(5);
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
    // TD2 II.2.a
    Base ennemie = (Base)minDist(perceiveRobots(ennemy, BASE));

    if (ennemie != null) {
      // TD2 II.2.d : je la garde en memoire meme quand je ne la vois plus
      brain[0].x = ennemie.pos.x;
      brain[0].y = ennemie.pos.y;
      brain[0].z = 1;
      if (brain[1].x == 0)
        changeMode(1);

      // TD2 II.2.d : je transmets la position aux explorateurs amis a portee
      // (perceiveRobots renvoie null quand la liste est vide)
      ArrayList voisins = perceiveRobots(friend, EXPLORER);
      if (voisins != null) {
        for (int i = 0; i < voisins.size(); i++)
          informAboutXYTarget((Robot) voisins.get(i), brain[0]);
      }

      // TD3 I.1.c : et aux lanceurs amis, pour qu'ils viennent la detruire
      ArrayList lanceurs = perceiveRobots(friend, LAUNCHER);
      if (lanceurs != null) {
        for (int i = 0; i < lanceurs.size(); i++)
          informAboutXYTarget((Robot) lanceurs.get(i), brain[0]);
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

    if (d > 5) {
      // TD2 II.2.b : je m'aligne sur la base et j'avance
      heading = towards(cible);
      avancer();
    } else {
      // TD2 II.2.c : perpendiculaire, je lui tourne autour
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
    else {
      // je longe l'obstacle : si je tournais sans avancer, le cap serait
      // refait vers le but au tour suivant et je resterais colle au mur.
      // L'angle est variable, sinon je tourne toujours du meme cote et je
      // reste bloque dans un coin
      right(random(45, 135));
      if (freeAhead(speed))
        forward(speed);
    }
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
  // allerChercherLivraison
  // ======================
  // > TD4 I.1.c : je vais vers le harvester qui a signale sa benne pleine
  //
  void allerChercherLivraison() {
    // je prefere le harvester que je vois (il bouge) a sa position memorisee
    Harvester h = (Harvester) minDist(perceiveRobots(friend, HARVESTER));
    PVector cible = (h != null) ? h.pos : new PVector(brain[4].x, brain[4].y);

    heading = towards(cible);
    if (distance(cible) > 2) {
      avancer();
      return;
    }

    // arrive : j'attends le transbordement (giveFood demande 2 cases) ; si le
    // harvester a disparu, j'abandonne et je reprends le soutien
    if (h == null) {
      brain[4].z = 0;
      changeMode(5);
    }
  }

  //
  // suivreHarvester
  // ===============
  // > TD4 I.2.b : je reste a portee de giveFood du harvester de la coalition
  //
  void suivreHarvester() {
    Robot h = game.getRobot(partenaireCoalition);

    // le harvester est mort ou a disparu : la coalition n'a plus d'objet
    if (h == null) {
      partenaireCoalition = -1;
      changeMode(5);
      return;
    }

    // a 2 cases il peut me donner sa recolte ; au-dela j'avance
    if (distance(h) > 2) {
      heading = towards(h);
      avancer();
    }
  }

  //
  // dissoudreCoalition
  // ==================
  // > TD4 I.2.b : j'avertis le harvester et je redeviens un explorateur normal
  //
  void dissoudreCoalition() {
    if (partenaireCoalition >= 0)
      sendMessage(partenaireCoalition, RedTeam.DISSOUT_COALITION, new float[]{pos.x, pos.y});
    partenaireCoalition = -1;
    changeMode(5);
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

    // TD3 I.1.d : rentre a portee de message d'une de nos bases, je lui donne
    // la base ennemie : elle la rediffusera aux autres robots
    if ((brain[0].z == 1) && (distance(ba) < messageRange))
      informAboutXYTarget(ba, new PVector(brain[0].x, brain[0].y));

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

  //
  // seRecharger
  // ===========
  // > TD3 I.3.a : je rentre a la base la plus proche et je demande de l'energie
  //
  void seRecharger() {
    if (brain[1].x != 6)
      changeMode(6);

    Base ba = (Base) minDist(myBases);
    if (ba == null)
      return;

    heading = towards(ba);
    // askForEnergy demande une distance < messageRange et giveEnergy une
    // distance <= 2 : a 2 cases les deux sont vraies. Je n'insiste pas
    // aupres d'une base qui n'a plus rien au-dessus de sa reserve
    if (distance(ba) <= 2) {
      if (ba.energy > 1000)
        askForEnergy(ba, plafondEnergie - energy);
    } else
      avancer();
  }

  // TD1 II.2.b : presque plus d'energie, je percute la base ennemie
  void seSacrifier() {
    heading = towards(new PVector(brain[0].x, brain[0].y));
    forward(speed);
  }

  //
  // baseEnnemiePlusProche
  // =====================
  // > TD3 I.3.a : la base ennemie est-elle plus pres que la notre ?
  // > si oui, se sacrifier reste le dernier recours ; sinon je rentre
  // > me recharger : la survie passe avant tout
  //
  boolean baseEnnemiePlusProche() {
    Base ba = (Base) minDist(myBases);
    // pas de base connue : je garde le sacrifice du TD1
    if (ba == null)
      return true;
    return distance(new PVector(brain[0].x, brain[0].y)) < distance(ba);
  }

  //
  // informerHarvester
  // =================
  // > TD3 I.1.a : je vois des burgers que le harvester ne voit pas (il ne
  // > percoit qu'a 3 cases) : je lui donne la position du plus proche
  //
  void informerHarvester() {
    ArrayList burgers = perceiveBurgers();
    if (burgers == null)
      return;

    Burger b = (Burger) minDist(burgers);
    Harvester h = (Harvester) minDist(perceiveRobots(friend, HARVESTER));
    if (h != null)
      informAboutFood(h, b.pos);
  }

  //
  // informerLanceur
  // ===============
  // > TD3 I.1.b : je signale un robot ennemi a un lanceur a portee
  //
  void informerLanceur() {
    Robot cible = (Robot) minDist(perceiveRobots(ennemy));
    if (cible == null)
      return;

    RocketLauncher l = (RocketLauncher) minDist(perceiveRobots(friend, LAUNCHER));
    if (l != null)
      informAboutTarget(l, cible);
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
// brain[1] : position d'un burger signalee par un explorateur (z = 1)
//
///////////////////////////////////////////////////////////////////////////
class RedHarvester extends Harvester implements RedRobot {

  // quantite de nourriture a partir de laquelle je rentre a la base
  // (carryingFood compte des points d'energie : un burger en donne 50 a 150)
  int bennePleine = 200;
  // TD3 I.3.a : sous cette energie je rentre a la base me recharger
  int seuilRecharge = 300;
  // TD4 I.1.b : a partir de la je signale ma benne aux explorateurs
  int seuilBenneSignalee = 100;
  // TD4 I.1.b : je repete le signal tous les 100 tours, pas a chaque cycle
  int delaiSignalement = 100;
  int toursDepuisSignal = 0;
  // TD4 I.2.b : coalition avec un explorateur (-1 : aucune)
  int partenaireCoalition = -1;
  // TD4 I.2.b : je ne demande pas une coalition a chaque message recu
  int delaiDemande = 30;
  int toursDepuisDemande = 0;
  // TD4 I.2.b : sans burger vu ni signale pendant ce temps, je dissous
  int dureeSansBurger = 400;
  int toursSansBurger = 0;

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
    // TD3 I.2.a : je lis les burgers que les explorateurs m'ont signales
    for (Message m : messages) {
      if (m.type == INFORM_ABOUT_FOOD) {
        brain[1].x = m.args[0];
        brain[1].y = m.args[1];
        brain[1].z = 1;
        // TD4 I.2.b : cet explorateur me guide vers des burgers, je lui propose
        // une coalition pour qu'il reste a cote de moi
        demanderCoalition(m.alice);
      }
      // TD4 I.2.b : il accepte, il me suivra et prendra ma recolte
      else if (m.type == RedTeam.ACCEPTE_COALITION) {
        partenaireCoalition = m.alice;
        toursSansBurger = 0;
      }
      // TD4 I.2.b : la coalition est dissoute, je redeviens un harvester seul
      else if (m.type == RedTeam.DISSOUT_COALITION) {
        if (partenaireCoalition == m.alice)
          partenaireCoalition = -1;
      }
    }
    flushMessages();

    // je retiens la position de ma base quand je la vois
    Base ba = (Base) minDist(perceiveRobots(friend, BASE));

    if (ba != null) {
      brain[0].x = ba.pos.x;
      brain[0].y = ba.pos.y;
      brain[0].z = 1; // position connue
    }

    // TD4 I.1.b : benne bien remplie, j'appelle un explorateur a proximite
    prevenirExplorateur();
    // TD4 I.2.b : en coalition, je surveille l'epuisement de la ressource
    toursDepuisDemande++;
    surveillerCoalition();

    // TD3 I.3.a : energie basse, je rentre me recharger avant tout
    if (energy < seuilRecharge)
      seRecharger();
    // TD4 I.1.c : un explorateur est venu, je lui transborde la recolte
    else if (livrerExplorateur())
      return;
    // TD2 I.2.b : benne pleine, je vais la vider a la base
    else if (carryingFood >= bennePleine)
      deposer(ba);
    // TD2 I.2.a : sinon je ramasse les burgers que je vois
    else
      recolter();
  }

  //
  // prevenirExplorateur
  // ===================
  // > TD4 I.1.b : j'informe l'explorateur le plus proche que ma benne est pleine
  //
  void prevenirExplorateur() {
    if (carryingFood < seuilBenneSignalee)
      return;

    // inutile de repeter le message a chaque cycle
    toursDepuisSignal++;
    if (toursDepuisSignal < delaiSignalement)
      return;

    Explorer ex = (Explorer) minDist(perceiveRobots(friend, EXPLORER));
    if (ex == null)
      return;

    // sendMessage generique : aucun des 5 messages du prof ne dit cela
    sendMessage(ex, RedTeam.INFORM_ABOUT_FULL_CARGO, new float[]{pos.x, pos.y, carryingFood});
    toursDepuisSignal = 0;
  }

  //
  // livrerExplorateur
  // =================
  // > TD4 I.1.c : je donne ma recolte a l'explorateur venu a portee
  //
  boolean livrerExplorateur() {
    if (carryingFood < seuilBenneSignalee)
      return false;

    // TD4 I.2.b : en coalition je donne d'abord a l'explorateur qui me suit
    Explorer ex = null;
    Robot p = (partenaireCoalition >= 0) ? game.getRobot(partenaireCoalition) : null;
    if ((p != null) && (p.breed == EXPLORER) && (distance(p) <= 2))
      ex = (Explorer) p;

    if (ex == null)
      ex = (Explorer) minDist(perceiveRobots(friend, EXPLORER));

    // giveFood demande une distance <= 2
    if ((ex == null) || (distance(ex) > 2))
      return false;

    giveFood(ex, carryingFood);
    return true;
  }

  //
  // demanderCoalition
  // =================
  // > TD4 I.2.b : je propose une coalition a l'explorateur qui me signale des burgers
  //
  void demanderCoalition(int id) {
    // deja en coalition : inutile de demander
    if (partenaireCoalition >= 0)
      return;

    // pas de demande a chaque message : l'explorateur en envoie un par cycle
    if (toursDepuisDemande < delaiDemande)
      return;

    sendMessage(id, RedTeam.DEMANDE_COALITION, new float[]{pos.x, pos.y});
    toursDepuisDemande = 0;
  }

  //
  // surveillerCoalition
  // ===================
  // > TD4 I.2.b : je dissous la coalition quand la ressource est epuisee
  //
  void surveillerCoalition() {
    if (partenaireCoalition < 0)
      return;

    // l'explorateur est mort : plus personne pour prendre ma recolte
    Robot p = game.getRobot(partenaireCoalition);
    if (p == null) {
      partenaireCoalition = -1;
      return;
    }

    // ni burger en vue, ni burger signale : il n'y a plus rien a recolter ici
    if ((perceiveBurgers() == null) && (brain[1].z == 0))
      toursSansBurger++;
    else
      toursSansBurger = 0;

    if (toursSansBurger > dureeSansBurger) {
      sendMessage(partenaireCoalition, RedTeam.DISSOUT_COALITION, new float[]{pos.x, pos.y});
      partenaireCoalition = -1;
    }
  }

  //
  // recolter
  // ========
  // > TD2 I.2.a : prend le burger le plus proche, sinon se balade
  //
  void recolter() {
    Burger b = (Burger) minDist(perceiveBurgers());

    // TD3 I.2.a : un burger en vue passe avant la position memorisee
    if (b != null) {
      heading = towards(b);
      // takeFood demande une distance <= 2
      if (distance(b) <= 2)
        takeFood(b);
      else
        avancer();
      return;
    }

    // TD3 I.2.a : rien en vue, je vais a l'endroit signale par un explorateur
    if (brain[1].z == 1) {
      PVector cible = new PVector(brain[1].x, brain[1].y);
      heading = towards(cible);

      // arrive sans rien voir : la source a disparu, j'oublie
      if (distance(cible) <= 1) {
        brain[1].z = 0;
        seBalader();
      } else
        avancer();
      return;
    }

    seBalader();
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
  // seRecharger
  // ===========
  // > TD3 I.3.a : je rentre a la base la plus proche et je demande de l'energie
  //
  void seRecharger() {
    Base ba = (Base) minDist(myBases);
    if (ba == null)
      return;

    heading = towards(ba);
    // giveEnergy demande une distance <= 2 ; je n'insiste pas aupres d'une
    // base qui n'a plus rien au-dessus de sa reserve
    if (distance(ba) <= 2) {
      if (ba.energy > 1000)
        askForEnergy(ba, plafondEnergie - energy);
    } else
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
    else {
      // je longe l'obstacle au lieu de le pousser (voir l'explorateur)
      right(random(45, 135));
      if (freeAhead(speed))
        forward(speed);
    }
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
// brain[0] : cible memorisee (z = 0 aucune, 1 robot ennemi, 2 base ennemie)
//
///////////////////////////////////////////////////////////////////////////
class RedRocketLauncher extends RocketLauncher implements RedRobot {

  // sous cette distance je recule pour rester un tireur a distance
  int distanceDeTir = 3;
  // TD3 I.3.a : sous cette energie je rentre a la base me recharger
  int seuilRecharge = 300;
  // TD3 I.3.b : balles demandees a la base quand je n'en ai plus
  int munitionsDemandees = 300;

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
    // TD3 I.2.b : je lis les cibles qu'un explorateur ou une base m'a envoyees
    for (Message m : messages) {
      if ((m.type == INFORM_ABOUT_TARGET) || (m.type == INFORM_ABOUT_XYTARGET)) {
        brain[0].x = m.args[0];
        brain[0].y = m.args[1];
        // 1 = un robot ennemi, 2 = une base ; XYTARGET ne porte que x et y
        brain[0].z = ((m.type == INFORM_ABOUT_XYTARGET) || ((int) m.args[2] == BASE)) ? 2 : 1;
      }
    }
    flushMessages();

    // TD3 I.3.a : l'energie passe avant les munitions
    if (energy < seuilRecharge) {
      seRechargerEnEnergie();
      return;
    }

    // TD3 I.3.b : plus de balles, je rentre a la base en chercher
    if (bullets <= 0) {
      seRechargerEnMunitions();
      return;
    }

    Robot cible = choisirCible();

    // TD3 I.2.b : personne en vue, je vais vers la cible memorisee
    if (cible == null) {
      if (!allerVersCibleMemorisee())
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
  // allerVersCibleMemorisee
  // =======================
  // > TD3 I.2.b : je vais vers la cible signalee ; je ne la touche pas si
  // > c'est une base (une base detruit tout robot qui la touche)
  //
  boolean allerVersCibleMemorisee() {
    if (brain[0].z == 0)
      return false;

    PVector cible = new PVector(brain[0].x, brain[0].y);
    float d = distance(cible);

    // cible robot arrivee sans rien voir : elle a disparu, j'oublie
    if ((brain[0].z == 1) && (d <= 1)) {
      brain[0].z = 0;
      return false;
    }

    heading = towards(cible);

    if (d > distanceDeTir + 2)
      avancer();
    else {
      // assez pres : je tourne autour au lieu de foncer dessus
      right(90);
      avancer();
    }
    return true;
  }

  //
  // seRechargerEnEnergie
  // ====================
  // > TD3 I.3.a : je rentre a la base la plus proche et je demande de l'energie
  //
  void seRechargerEnEnergie() {
    Base ba = (Base) minDist(myBases);
    if (ba == null)
      return;

    heading = towards(ba);
    // giveEnergy demande une distance <= 2 ; je n'insiste pas aupres d'une
    // base qui n'a plus rien au-dessus de sa reserve
    if (distance(ba) <= 2) {
      if (ba.energy > 1000)
        askForEnergy(ba, plafondEnergie - energy);
    } else
      avancer();
  }

  //
  // seRechargerEnMunitions
  // ======================
  // > TD3 I.3.b : je rentre a la base la plus proche et je demande des balles
  //
  void seRechargerEnMunitions() {
    Base ba = (Base) minDist(myBases);
    if (ba == null)
      return;

    heading = towards(ba);
    // giveBullets demande une distance <= 2
    if (distance(ba) <= 2)
      askForBullets(ba, munitionsDemandees);
    else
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
    else {
      // je longe l'obstacle au lieu de le pousser (voir l'explorateur)
      right(random(45, 135));
      if (freeAhead(speed))
        forward(speed);
    }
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
