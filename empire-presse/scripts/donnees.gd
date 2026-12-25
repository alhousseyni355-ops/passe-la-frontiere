class_name Donnees
extends RefCounted
## Tout ce qui se règle facilement : horaires, prix, salles, meubles, métiers, émissions, missions, textes.
## Change une valeur ici et le jeu suit, sans toucher au reste du code.

# --- Temps ---
const OUVERTURE := 6 * 60              # 6h00 : l'équipe arrive
const FERMETURE := 22 * 60             # 22h00 : tout le monde rentre
const RYTHME := 2.0                    # minutes de jeu par seconde réelle : une journée entière dure 12 minutes
const DEBUT := 8 * 60                  # heure de la première journée (l'horloge attend la fin du guide)
const ABSENCE_MAX := 2 * 3600          # gains hors ligne : 2 heures au maximum (en secondes)
const ABSENCE_RYTHME := 60.0           # minutes de jeu gagnées par minute d'absence (deux fois moins vite qu'en jouant)
# La nuit à l'imprimerie et l'entretien
const IMPRIMEURS := {"arrivee": 15 * 60, "debut": 23 * 60, "fin": 5 * 60, "maison": 6 * 60}
# Les camions font des allers et retours toute la journée : les chauffeurs entrent à l'imprimerie, chargent, livrent et reviennent.
const CAMIONS := {"debut": 5 * 60 + 40, "dernier": 19 * 60, "charge": 46, "tournee": 76, "decalage": 45}
const MENAGE := {"arrivee": 15 * 60, "debut": 22 * 60, "fin": 24 * 60}     # les agents nettoient après le départ de l'équipe
const DUREE_MENAGE := 20
const ENTRETIEN := 20 * 60             # 20h : les techniciens entretiennent caméras et projecteurs, jusqu'à 22h
const DUREE_ENTRETIEN := 9
# Une panne : le technicien prend ses outils, y va et répare. Sans technicien, un dépanneur de la ville vient, plus tard, et se fait payer.
const REPARATION := {"trajet": 14, "travail": 40, "sans": 300, "prix": 0.10}
# Le public et l'équipe se préparent avant chaque émission ; les portes ferment quand elle commence.
const PREPARATION := {"public": 75, "equipe": 40, "installe": 30, "retard_max": 45}
# Les cassettes : studio -> régie -> montage -> archives (minutes de travail à chaque étape)
const CASSETTES := {"regie": 45, "montage": 70, "archives": 30}
const CAPACITE_ARMOIRE := [0, 12, 18, 24, 32]      # cassettes dans une armoire d'archives, selon son niveau

# --- Argent (francs CFA) ---
const MONNAIE := "F"
static var ESSAI := true                   # partie d'essai : beaucoup d'argent et tous les niveaux ouverts, pour tout voir vite
const ARGENT_DEPART := 1200000
const ARGENT_ESSAI := 900000000
const TARIF_PUB := 7.0                  # publicité : recette par minute = tarif x audience^0,62 (versée à chaque heure)
const PRIX_JOURNAL := 250
const COUT_IMPRESSION := 90
const PAQUET := 100                    # journaux dans un paquet
const PRIX_CHAINE := 60000000            # ouvrir une deuxième chaîne dans une autre ville
const AIDE := 400000                   # le fonds d'aide à la presse remet la caisse à ce montant

# --- Progression ---
const RANGS := [
	{"nom": "Petit studio", "rep": 0}, {"nom": "Studio régional", "rep": 25},
	{"nom": "Chaîne reconnue", "rep": 50}, {"nom": "Groupe média", "rep": 75}]
const NOUVELLES_MISSIONS := [0, 19, 20, 21]     # ajoutées dans la version 4 : les parties d'avant gardent leur avancement
const NIVEAUX := ["À construire", "Basique", "Amélioré", "Professionnel", "Premium"]
const RANG_NIVEAU := [0, 0, 0, 1, 2]   # rang nécessaire pour acheter le niveau 1, 2, 3, 4
const PRIX_NIVEAU := [0.0, 1.0, 1.9, 4.6, 10.0]

# --- Les métiers. "salaire" par jour, pour un débutant (1 étoile) ---
const METIERS := {
	"journaliste": {"nom": "Journaliste", "pluriel": "Journalistes", "icone": "studio", "salaire": 26000, "texte": "Présente le journal et les émissions. Il reçoit aussi les invités à l'interview."},
	"cameraman": {"nom": "Caméraman", "pluriel": "Caméramans", "icone": "camera", "salaire": 16000, "texte": "Filme en studio, en gilet orange. Sans lui, l'émission ne peut pas commencer."},
	"reporter": {"nom": "Reporter", "pluriel": "Reporters", "icone": "journalistes", "salaire": 15000, "texte": "Vient quand tu l'envoies en reportage, puis donne son travail aux imprimeurs."},
	"imprimeur": {"nom": "Imprimeur", "salaire": 15000, "texte": "Arrive à 15h et fait tourner les rotatives de 23h à 5h."},
	"hote": {"nom": "Hôte d'accueil", "salaire": 9000, "texte": "Reçoit les visiteurs, vend les petites annonces."},
	"redacteur": {"nom": "Rédacteur en chef", "salaire": 28000, "texte": "Choisit les sujets et relit : reportages plus forts."},
	"realisateur": {"nom": "Réalisateur", "salaire": 22000, "texte": "Dirige l'antenne, puis rapporte les cassettes du studio à la régie."},
	"technicien": {"nom": "Technicien", "salaire": 16000, "texte": "Court réparer chaque panne avec ses outils, et entretient le matériel dès 20h."},
	"monteur": {"nom": "Monteur", "salaire": 17000, "texte": "Prend les cassettes à la régie et en fait de vrais films."},
	"commercial": {"nom": "Commercial", "salaire": 20000, "texte": "Fait monter le prix des publicités, trouve des sponsors."},
	"comptable": {"nom": "Comptable", "salaire": 19000, "texte": "Réduit les factures et les charges."},
	"cm": {"nom": "Community manager", "salaire": 15000, "texte": "Anime le site et les réseaux : plus d'abonnés."},
	"meteo": {"nom": "Présentateur météo", "icone": "meteo", "salaire": 18000, "texte": "Annonce le temps à la fin de chaque journal, devant sa carte animée."},
	"maquilleur": {"nom": "Maquilleur", "icone": "loges", "salaire": 11000, "texte": "Prépare les présentateurs et les invités dans les loges."},
	"archiviste": {"nom": "Archiviste", "icone": "archives", "salaire": 12000, "texte": "Prend les films montés et les range, un par un, dans les armoires."},
	"agent": {"nom": "Agent d'entretien", "salaire": 8000, "texte": "De 22h à minuit, nettoie les studios, la salle de pause et l'accueil."},
}
const PRINCIPAUX := ["journaliste", "cameraman", "reporter"]      # en tête du recrutement

# --- Les meubles. "modele" : l'objet 3D. "effets" : valeur au niveau 1, 2, 3 et 4.
# image = note du studio, sur 100 · portee = milliers de personnes qui captent la chaîne · le reste en %
const EFFETS := {
	"clients": ["Visiteurs reçus", " / h"], "attente": ["Affluence", " %"], "vente": ["Ventes", " F / h"], "ambiance": ["Ambiance", " pts"],
	"vitesse": ["Rapidité du poste", " %"], "conseil": ["Qualité des reportages", " %"], "image": ["Note du studio", " pts"], "portee": ["Portée de l'antenne", " 000 pers."],
	"fiable": ["Pannes évitées", " %"], "montage": ["Reportages montés", " %"], "pub": ["Prix des publicités", " %"], "economie": ["Charges", " %"], "idees": ["Note des émissions", " %"],
	"web": ["Nouveaux abonnés", " / h"], "fonds": ["Qualité des reportages", " %"], "papier": ["Journaux imprimés", " / jour"], "terrain": ["Rapidité des reportages", " %"],
	"proprete": ["Usure évitée", " %"], "jeux": ["Note des quiz", " %"], "livraison": ["Paquets transportés", " / tour"], "stock": ["Prix du matériel", " %"], "public": ["Audience en studio", " %"], "invites": ["Force des interviews", " %"], "casier": ["Cassettes rangées", " places"]}
const MEUBLES := {
	"comptoir": {"nom": "Comptoir d'accueil", "prix": 90000, "metier": "hote", "effets": {"clients": [4, 6, 9, 13]}, "texte": "Les visiteurs y déposent leurs annonces."},
	"sieges": {"nom": "Sièges d'attente", "prix": 45000, "effets": {"attente": [10, 18, 28, 40]}, "texte": "Des visiteurs bien assis patientent."},
	"distrib": {"nom": "Distributeur", "prix": 60000, "effets": {"vente": [900, 2000, 4200, 8000]}, "texte": "Boissons et biscuits pour tout le monde."},
	"bureau_r": {"nom": "Bureau de reporter", "modele": "bureau", "prix": 85000, "metier": "reporter", "effets": {"vitesse": [0, 20, 45, 80]}, "texte": "Un bureau, un reporter."},
	"bureau_rc": {"nom": "Bureau du rédacteur en chef", "modele": "bureauchef", "prix": 180000, "metier": "redacteur", "effets": {"conseil": [6, 12, 20, 30]}, "texte": "Il relit tout avant l'antenne."},
	"mur_info": {"nom": "Mur d'information", "modele": "murinfo", "prix": 140000, "effets": {"conseil": [3, 6, 10, 15]}, "texte": "Les nouvelles du monde en direct."},
	"tableau": {"nom": "Tableau des idées", "prix": 40000, "effets": {"idees": [3, 6, 10, 15]}, "texte": "Les bonnes idées ne se perdent plus."},
	"plateau": {"nom": "Table du journal", "prix": 220000, "metier": "journaliste", "postes": [1, 1, 2, 2], "effets": {"image": [8, 15, 23, 32]}, "texte": "Le décor que tout le pays voit."},
	"camera": {"nom": "Caméra", "prix": 110000, "metier": "cameraman", "effets": {"image": [3, 5, 7, 9]}, "texte": "Une image nette, un caméraman derrière."},
	"lumiere": {"nom": "Éclairage", "prix": 70000, "effets": {"image": [2, 4, 6, 8]}, "texte": "Sans lumière, pas de télévision."},
	"meteo": {"nom": "Coin météo", "prix": 130000, "metier": "meteo", "effets": {"image": [3, 5, 8, 11]}, "texte": "Les nuages passent sur une carte animée."},
	"camera_m": {"nom": "Caméra de la météo", "modele": "camera", "prix": 110000, "metier": "cameraman", "effets": {"image": [2, 3, 4, 5]}, "texte": "Elle filme la météo, à part du journal."},
	"salon": {"nom": "Salon d'interview", "prix": 150000, "effets": {"invites": [8, 14, 22, 32]}, "texte": "Ministres, députés et présidents y répondent aux questions."},
	"camera_i": {"nom": "Caméra de l'interview", "modele": "camera", "prix": 110000, "metier": "cameraman", "effets": {"invites": [3, 5, 8, 12]}, "texte": "Elle filme l'invité dans son fauteuil."},
	"gradin_s": {"nom": "Tribune du journal", "modele": "gradin", "prix": 120000, "effets": {"public": [3, 6, 10, 15]}, "texte": "Le public regarde le journal, derrière les caméras."},
	"debat": {"nom": "Table des débats", "prix": 200000, "metier": "journaliste", "effets": {"idees": [6, 12, 19, 28]}, "texte": "Les invités, autour d'un journaliste."},
	"camera_e": {"nom": "Caméra des émissions", "modele": "camera", "prix": 110000, "metier": "cameraman", "effets": {"idees": [4, 7, 11, 16]}, "texte": "Une caméra, un caméraman."},
	"lumiere_e": {"nom": "Éclairage des émissions", "modele": "lumiere", "prix": 70000, "effets": {"idees": [3, 5, 8, 12]}, "texte": "Des couleurs chaudes pour les débats."},
	"gradin": {"nom": "Tribune du public", "prix": 120000, "effets": {"public": [4, 8, 13, 20]}, "texte": "Les applaudissements changent tout."},
	"console": {"nom": "Console de régie", "prix": 190000, "metier": "realisateur", "effets": {"image": [3, 5, 8, 11]}, "texte": "Le son, l'image, les enchaînements."},
	"mur": {"nom": "Grand mur d'écrans", "modele": "regiemur", "prix": 160000, "effets": {"image": [2, 4, 6, 8]}, "texte": "Un écran géant : toutes les caméras d'un coup d'œil."},
	"serveur": {"nom": "Serveur", "prix": 210000, "effets": {"portee": [10, 22, 45, 80]}, "texte": "Diffuse la chaîne plus loin."},
	"reseau": {"nom": "Réseau et courant", "prix": 130000, "effets": {"fiable": [15, 28, 42, 55]}, "texte": "Plus de coupure pendant le journal."},
	"atelier": {"nom": "Établi de technicien", "prix": 100000, "metier": "technicien", "effets": {"fiable": [6, 10, 14, 18]}, "texte": "On y répare tout, vite."},
	"montage": {"nom": "Poste de montage", "prix": 150000, "metier": "monteur", "effets": {"montage": [10, 18, 28, 40]}, "texte": "Couper, assembler, ajouter la musique."},
	"cabine": {"nom": "Cabine de voix", "prix": 170000, "effets": {"conseil": [4, 8, 13, 20]}, "texte": "Des commentaires au son parfait."},
	"table": {"nom": "Table de réunion", "prix": 150000, "effets": {"idees": [5, 10, 16, 24]}, "texte": "La conférence de rédaction s'y tient à 8h30."},
	"ecran": {"nom": "Écran de présentation", "modele": "tableau", "prix": 60000, "effets": {"pub": [3, 6, 10, 15]}, "texte": "Pour convaincre les annonceurs."},
	"bureau_pub": {"nom": "Bureau commercial", "modele": "bureau", "prix": 120000, "metier": "commercial", "effets": {"pub": [8, 14, 22, 32]}, "texte": "Il appelle les annonceurs toute la journée."},
	"bureau_compta": {"nom": "Bureau du comptable", "modele": "bureau", "prix": 120000, "metier": "comptable", "effets": {"economie": [-6, -10, -15, -22]}, "texte": "Chaque franc est compté."},
	"cuisine": {"nom": "Coin cuisine", "prix": 80000, "effets": {"ambiance": [5, 9, 14, 20]}, "texte": "Évier, plaques et four pour de bons repas."},
	"frigo": {"nom": "Réfrigérateur", "prix": 50000, "effets": {"ambiance": [3, 5, 8, 12]}, "texte": "De l'eau fraîche et de quoi grignoter."},
	"microondes": {"nom": "Coin micro-ondes", "prix": 35000, "effets": {"ambiance": [2, 4, 7, 10]}, "texte": "Micro-ondes, bouilloire et café chaud."},
	"tablecafe": {"nom": "Table de cafétéria", "prix": 45000, "effets": {"ambiance": [3, 6, 10, 15]}, "texte": "L'équipe s'y retrouve à la pause."},
	"canape": {"nom": "Canapé", "prix": 60000, "effets": {"ambiance": [4, 8, 13, 18]}, "texte": "Dix minutes ici, et l'énergie revient."},
	"bureau_web": {"nom": "Poste web", "modele": "bureau", "prix": 110000, "metier": "cm", "effets": {"web": [14, 26, 48, 85]}, "texte": "Le site, les vidéos, les réseaux."},
	"etagere": {"nom": "Armoire d'archives", "prix": 70000, "effets": {"casier": [12, 18, 24, 32]}, "texte": "Elle se remplit cassette par cassette. Pleine ? Il en faut une autre."},
	"bureau_arch": {"nom": "Bureau de l'archiviste", "modele": "bureau", "prix": 90000, "metier": "archiviste", "effets": {"fonds": [3, 6, 9, 13]}, "texte": "Il classe tout ce que la chaîne a filmé."},
	"rayonnage": {"nom": "Rayonnage", "prix": 65000, "effets": {"stock": [-3, -5, -8, -11]}, "texte": "Bien rangé, le matériel coûte moins cher."},
	"menage": {"nom": "Chariot de ménage", "prix": 40000, "metier": "agent", "effets": {"proprete": [12, 20, 30, 42]}, "texte": "Des locaux propres du matin au soir."},
	"presse": {"nom": "Rotative du journal", "prix": 320000, "metier": "imprimeur", "effets": {"papier": [1200, 3200, 8000, 18000]}, "texte": "Le journal papier sort d'ici, chaque nuit."},
	"imprimante": {"nom": "Imprimante numérique", "prix": 110000, "metier": "imprimeur", "effets": {"conseil": [3, 6, 9, 13], "papier": [200, 500, 1200, 2600]}, "texte": "Les reporters y donnent leurs textes."},
	"pliage": {"nom": "Table de pliage", "prix": 90000, "metier": "imprimeur", "effets": {"papier": [400, 1000, 2400, 5500]}, "texte": "Plier, couper, attacher les paquets."},
	"papier": {"nom": "Réserve de papier", "prix": 70000, "effets": {"papier": [300, 800, 1900, 4000]}, "texte": "Jamais à court de papier."},
	"camionnette": {"nom": "Véhicule de reportage", "prix": 260000, "effets": {"terrain": [12, 22, 34, 50]}, "texte": "Les équipes partent et reviennent plus vite."},
	"camion": {"nom": "Camion de livraison", "prix": 240000, "effets": {"livraison": [3, 9, 24, 60]}, "texte": "Il fait des allers et retours toute la journée."},
	"quiz": {"nom": "Plateau de quiz", "prix": 210000, "metier": "journaliste", "effets": {"jeux": [6, 12, 19, 28]}, "texte": "Un animateur et trois candidats."},
	"camera_q": {"nom": "Caméra des quiz", "modele": "camera", "prix": 110000, "metier": "cameraman", "effets": {"jeux": [4, 7, 11, 16]}, "texte": "Une caméra, un caméraman."},
	"lumiere_q": {"nom": "Éclairage des quiz", "modele": "lumiere", "prix": 70000, "effets": {"jeux": [3, 5, 8, 12]}, "texte": "Plein feu sur les candidats."},
	"roue": {"nom": "Roue des questions", "prix": 95000, "effets": {"jeux": [4, 8, 13, 20]}, "texte": "La roue choisit le thème du quiz."},
	"gradin_q": {"nom": "Tribune des supporters", "modele": "gradin", "prix": 120000, "effets": {"public": [3, 6, 10, 15]}, "texte": "Les familles encouragent leur candidat."},
	"coiffeuse": {"nom": "Table de maquillage", "prix": 65000, "metier": "maquilleur", "effets": {"image": [1, 2, 3, 4]}, "texte": "Un miroir entouré de lampes, pour être parfait à l'écran."},
	"portant": {"nom": "Portant de costumes", "prix": 40000, "effets": {"idees": [1, 2, 4, 6]}, "texte": "Des vestes bien coupées pour l'antenne."},
	"tablerepos": {"nom": "Table de repos", "modele": "tablecafe", "prix": 45000, "effets": {"ambiance": [3, 6, 10, 15]}, "texte": "Les imprimeurs s'y reposent le soir."},
	"deco": {"nom": "Décoration", "prix": 90000, "deco": true, "par_salle": true, "effets": {"ambiance": [3, 6, 10, 15]}, "texte": "Plantes, tableaux, lampes, accessoires : tout le décor de la pièce."},
	"tapis": {"nom": "Grand tapis", "prix": 30000, "deco": true, "par_salle": true, "effets": {"ambiance": [1, 2, 4, 6]}, "texte": "Au beau milieu de la pièce."},
	"tele": {"nom": "Télévision", "prix": 60000, "deco": true, "effets": {"ambiance": [2, 4, 6, 9]}, "texte": "La chaîne passe aussi dans la pièce."},
	"tele_a": {"nom": "Télévision de l'accueil", "modele": "tele", "prix": 60000, "deco": true, "effets": {"attente": [6, 12, 20, 30]}, "texte": "Les visiteurs regardent ta chaîne."},
	"parabole": {"nom": "Antenne satellite", "prix": 280000, "effets": {"portee": [15, 32, 65, 120]}, "texte": "La chaîne passe les frontières."},
}

# --- Les salles. "places" : [meuble, x, z, angle], mesurés depuis le coin de la salle (en haut à gauche sur l'écran).
# L'endroit de chaque salle dans l'immeuble est donné plus bas, dans PLANS.
const PIECES := {
	"accueil": {"nom": "Accueil", "icone": "accueil", "sol": "accueil", "texte": "Tout le monde passe par ici : le public, les invités et l'équipe.",
		"places": [["comptoir", 4.9, 6.1, 180], ["comptoir", 7.5, 6.1, 180], ["comptoir", 10.1, 6.1, 180], ["sieges", 0.8, 7.65, 90], ["sieges", 4.8, 8.35, 0], ["sieges", 10.2, 8.35, 0], ["sieges", 0.8, 12.6, 90], ["sieges", 3.9, 13.9, 180], ["sieges", 11.1, 13.9, 180], ["sieges", 14.2, 9.4, -90], ["sieges", 14.2, 12.9, -90],
			["distrib", 0.62, 2.0, 90], ["distrib", 0.62, 4.4, 90], ["tapis", 7.5, 11.0, 0], ["tele_a", 0.0, 12.6, 90], ["deco", 0, 0, 0]]},
	"redaction": {"nom": "Rédaction", "icone": "redaction", "sol": "parquet", "texte": "Les reporters y écrivent leurs reportages.",
		"places": [["bureau_r", 2.4, 4.35, 0], ["bureau_r", 2.4, 3.45, 180], ["bureau_r", 5.3, 4.35, 0], ["bureau_r", 5.3, 3.45, 180], ["bureau_r", 8.2, 4.35, 0], ["bureau_r", 8.2, 3.45, 180], ["bureau_r", 11.1, 4.35, 0], ["bureau_r", 11.1, 3.45, 180],
			["bureau_rc", 14.7, 3.5, 0], ["mur_info", 6.7, 0.35, 0], ["tableau", 0.42, 4.0, 90], ["canape", 4.4, 7.95, 180], ["tapis", 6.75, 3.9, 0], ["tele", 14.7, 0.0, 0], ["deco", 0, 0, 0]]},
	"studio": {"nom": "Studio du journal", "icone": "studio", "sol": "studio", "texte": "Le journal, la météo et l'interview, dans un seul grand studio.",
		"places": [["plateau", 9.6, 2.4, 0], ["camera", 9.6, 7.9, 0], ["camera", 7.2, 7.5, -16], ["camera", 12.0, 7.5, 16], ["lumiere", 5.4, 5.6, 0], ["lumiere", 13.7, 5.6, 0], ["meteo", 2.6, 1.5, 0], ["camera_m", 2.6, 6.2, 0], ["salon", 16.7, 1.9, 0], ["camera_i", 16.7, 6.6, 0],
			["gradin_s", 3.3, 11.9, 180], ["gradin_s", 8.1, 11.9, 180], ["gradin_s", 12.9, 11.9, 180], ["tapis", 9.6, 4.6, 0], ["deco", 0, 0, 0]]},
	"emissions": {"nom": "Studio des émissions", "icone": "reunion", "sol": "studio_e", "texte": "Débats, culture, sport : les émissions se font ici.",
		"places": [["debat", 7.6, 3.0, 0], ["camera_e", 7.6, 8.1, 0], ["camera_e", 5.0, 7.6, -18], ["camera_e", 10.2, 7.6, 18], ["lumiere_e", 2.6, 5.6, 0], ["lumiere_e", 12.6, 5.6, 0], ["gradin", 5.5, 11.9, 180], ["gradin", 10.3, 11.9, 180], ["tapis", 7.6, 4.8, 0], ["deco", 0, 0, 0]]},
	"quiz": {"nom": "Studio des quiz", "icone": "quiz", "sol": "studio_q", "texte": "Quiz de culture et grands jeux, avec le public.",
		"places": [["quiz", 7.4, 3.2, 0], ["camera_q", 7.4, 8.1, 0], ["camera_q", 4.8, 7.6, -18], ["camera_q", 10.0, 7.6, 18], ["lumiere_q", 2.4, 5.6, 0], ["lumiere_q", 12.4, 5.6, 0], ["roue", 1.6, 2.6, 24], ["gradin_q", 5.5, 11.9, 180], ["gradin_q", 10.3, 11.9, 180], ["tapis", 7.4, 5.0, 0], ["deco", 0, 0, 0]]},
	"loges": {"nom": "Loges", "icone": "loges", "sol": "loges", "texte": "Maquillage et costumes, avant chaque passage à l'antenne.",
		"places": [["coiffeuse", 1.8, 0.7, 0], ["coiffeuse", 4.4, 0.7, 0], ["coiffeuse", 7.0, 0.7, 0], ["portant", 0.75, 3.4, 90], ["portant", 0.75, 5.6, 90], ["canape", 4.9, 5.95, 180], ["tapis", 4.9, 3.9, 0], ["deco", 0, 0, 0]]},
	"regie": {"nom": "Régie", "icone": "regie", "sol": "regie", "texte": "Le chef d'orchestre de l'antenne, devant son mur d'écrans.",
		"places": [["mur", 4.5, 0.45, 0], ["console", 2.45, 3.7, 0], ["console", 6.45, 3.7, 0], ["console", 4.9, 6.85, 0], ["tapis", 4.5, 4.9, 0], ["deco", 0, 0, 0]]},
	"montage": {"nom": "Montage", "icone": "montage", "sol": "montage", "texte": "Les cassettes de la régie y deviennent de vrais films.",
		"places": [["montage", 1.7, 0.75, 0], ["montage", 4.5, 0.75, 0], ["montage", 7.3, 0.75, 0], ["montage", 1.7, 4.7, 0], ["montage", 4.5, 4.7, 0], ["montage", 7.3, 4.7, 0], ["cabine", 11.3, 1.3, 0], ["tapis", 4.5, 4.6, 0], ["deco", 0, 0, 0]]},
	"archives": {"nom": "Archives et web", "icone": "web", "sol": "parquet_clair", "texte": "Chaque émission y est rangée, puis revit sur le site.",
		"places": [["etagere", 1.7, 0.6, 0], ["etagere", 4.5, 0.6, 0], ["etagere", 7.3, 0.6, 0], ["etagere", 0.6, 3.6, 90], ["etagere", 0.6, 6.4, 90], ["bureau_arch", 3.6, 4.5, 0], ["bureau_web", 6.1, 4.5, 0], ["bureau_web", 8.6, 4.5, 0], ["tapis", 5.8, 4.8, 0], ["deco", 0, 0, 0]]},
	"technique": {"nom": "Salle technique", "icone": "technique", "sol": "technique", "texte": "Les techniciens y gardent leurs outils et réparent tout.",
		"places": [["serveur", 1.3, 0.62, 0], ["serveur", 3.2, 0.62, 0], ["serveur", 5.1, 0.62, 0], ["serveur", 7.0, 0.62, 0], ["reseau", 9.3, 0.75, 0], ["atelier", 2.4, 5.0, 0], ["atelier", 5.6, 5.0, 0], ["atelier", 8.8, 5.0, 0], ["tapis", 5.6, 5.4, 0], ["deco", 0, 0, 0]]},
	"reunion": {"nom": "Salle de réunion", "icone": "reunion", "sol": "bureaux", "texte": "Annonceurs, sponsors et bonnes idées.",
		"places": [["table", 4.1, 3.8, 0], ["ecran", 4.1, 0.56, 0], ["bureau_pub", 9.6, 2.0, 0], ["bureau_pub", 9.6, 4.6, 0], ["bureau_compta", 9.6, 7.2, 0], ["tapis", 4.1, 3.8, 0], ["tele", 9.6, 0.0, 0], ["deco", 0, 0, 0]]},
	"stockage": {"nom": "Stockage", "icone": "nettoyage", "sol": "beton", "texte": "Papier, matériel et chariots de ménage.",
		"places": [["rayonnage", 1.6, 0.65, 0], ["rayonnage", 4.5, 0.65, 0], ["rayonnage", 7.4, 0.65, 0], ["menage", 1.5, 3.4, 0], ["menage", 4.2, 3.4, 0], ["deco", 0, 0, 0]]},
	"pause": {"nom": "Salle de pause", "icone": "pause_cafe", "sol": "pause", "texte": "Une équipe bien traitée travaille mieux et ne fait pas grève.",
		"places": [["cuisine", 2.3, 0.6, 0], ["frigo", 5.05, 0.6, 0], ["microondes", 6.9, 0.65, 0], ["distrib", 9.3, 0.62, 0], ["tablecafe", 2.2, 3.95, 0], ["tablecafe", 5.7, 3.95, 0], ["tablecafe", 2.2, 7.2, 0], ["tablecafe", 5.7, 7.2, 0], ["canape", 9.0, 7.8, 180], ["tapis", 3.95, 5.6, 0], ["tele", 0.0, 5.6, 90], ["deco", 0, 0, 0]]},
	"imprimerie": {"nom": "Imprimerie", "icone": "imprimerie", "sol": "beton", "texte": "Les rotatives tournent la nuit, les camions chargent le jour.",
		"places": [["presse", 8.9, 1.75, 0], ["presse", 8.9, 5.15, 0], ["presse", 8.9, 8.55, 0], ["imprimante", 1.05, 4.6, 90], ["imprimante", 1.05, 7.7, 90], ["imprimante", 1.05, 10.8, 90], ["pliage", 6.2, 12.2, 0], ["pliage", 9.6, 12.2, 0], ["papier", 12.0, 14.7, 0], ["papier", 13.6, 14.7, 0], ["papier", 15.1, 14.7, 0],
			["tablerepos", 2.4, 13.9, 0], ["deco", 0, 0, 0]]},
	"parking": {"nom": "Parking", "icone": "parking", "sol": "goudron", "texte": "Véhicules de reportage et camions du journal papier.",
		"places": [["camion", 2.4, 7.4, -90], ["camion", 6.4, 7.4, -90], ["camionnette", 10.4, 8.2, -90], ["camionnette", 13.7, 8.2, -90], ["camionnette", 17.0, 8.2, -90], ["camionnette", 20.3, 8.2, -90], ["parabole", 12.0, 2.2, 0], ["parabole", 17.6, 2.2, 0]]},
}
# --- Le plan des immeubles. "salles" : [x, z, largeur, profondeur] en mètres, puis la porte [x, z, sens du mur, largeur].
# Une porte de 3 m ou plus est une ouverture sans mur : l'accueil est ouvert sur le grand hall.
# "coin" : l'immeuble s'arrête là, à droite et en bas (le parking prend la place).
const PLANS := [
	{"nom": "Bamako", "couleur": "1f4bc4", "texte": "Ta première chaîne.", "monument": "afrique", "l": 65, "p": 45, "coin": [42, 29], "entree": 18.5, "pile": Vector3(40.7, 0, 37.6), "quai": 34.6,
		"couloirs": [Rect2(0, 9, 65, 3), Rect2(20, 12, 3, 14), Rect2(47, 12, 3, 14), Rect2(0, 26, 65, 3)],
		"portes": [[18.5, 45.0, "z", 2.9, "vitree"], [42.0, 34.6, "x", 2.6, "quai"]],
		"salles": {"redaction": [Rect2(0, 0, 17, 9), [14.8, 9.0, "z", 1.6]], "montage": [Rect2(17, 0, 13, 9), [28.0, 9.0, "z", 1.4]], "archives": [Rect2(30, 0, 10, 9), [38.4, 9.0, "z", 1.4]], "technique": [Rect2(40, 0, 13, 9), [51.6, 9.0, "z", 1.4]], "reunion": [Rect2(53, 0, 12, 9), [60.0, 9.0, "z", 1.4]],
			"studio": [Rect2(0, 12, 20, 14), [18.4, 26.0, "z", 1.6]], "regie": [Rect2(23, 12, 9, 9), [23.0, 19.8, "x", 1.4]], "stockage": [Rect2(23, 21, 9, 5), [30.4, 26.0, "z", 1.5]], "emissions": [Rect2(32, 12, 15, 14), [33.6, 26.0, "z", 1.6]], "quiz": [Rect2(50, 12, 15, 14), [51.6, 26.0, "z", 1.6]],
			"loges": [Rect2(0, 29, 11, 7), [9.9, 29.0, "z", 1.4]], "pause": [Rect2(0, 36, 11, 9), [11.0, 38.9, "x", 1.6]], "accueil": [Rect2(11, 29, 15, 16), [18.5, 29.0, "z", 15.0]], "imprimerie": [Rect2(26, 29, 16, 16), [29.2, 29.0, "z", 1.9]], "parking": [Rect2(43, 31, 22, 14), []]}},
	# La deuxième chaîne : les mêmes métiers, un autre immeuble (salles à d'autres places, autres sols et autres murs), une ville de tours de verre
	{"nom": "Abidjan", "couleur": "0f8f94", "texte": "Un autre immeuble, une ville de tours de verre au bord de la lagune.", "monument": "tour", "style": "moderne", "teinte": Color(0.94, 1.0, 1.04), "l": 65, "p": 45, "coin": [42, 29], "entree": 18.5, "pile": Vector3(40.7, 0, 37.6), "quai": 34.6,
		"couloirs": [Rect2(0, 9, 65, 3), Rect2(15, 12, 3, 14), Rect2(42, 12, 3, 14), Rect2(0, 26, 65, 3)],
		"portes": [[18.5, 45.0, "z", 2.9, "vitree"], [42.0, 34.6, "x", 2.6, "quai"]],
		"sols": {"accueil": "pause", "redaction": "bureaux", "studio": "studio_q", "emissions": "studio", "quiz": "studio_e", "pause": "parquet", "reunion": "parquet_clair", "archives": "bureaux", "loges": "parquet_clair", "montage": "regie", "regie": "montage"},
		"murs": {"accueil": ["d8e4e4", "d3e8e6", "c6e2e0", "b5dad8", "eaf3f2"], "redaction": ["e6e4de", "f1ecdf", "ece3cf", "e6d9bd", "f2ede1"], "studio": ["86979c", "7fa3aa", "6b9aa3", "578d98", "437c89"], "emissions": ["8f8f9f", "8c92b6", "7a83b0", "6873a8", "56629c"], "quiz": ["9a909c", "ab8bab", "a97ba6", "a06a9d", "8f588d"],
			"loges": ["cdd0cc", "c5d8cb", "b5d0bf", "a1c4ae", "8fb59d"], "reunion": ["d6d8dc", "cfd9e4", "bfcddd", "abbfd4", "dfe6ee"], "pause": ["e2e2dc", "e3efe6", "d3e8da", "c0dfca", "eef5ef"], "archives": ["dadcdd", "dfe6ea", "d2dde4", "c2d2dc", "e6edf1"], "couloir": ["e6eef0"], "": ["dfe6ea"]},
		"bande": {"couloir": "7fb4b6", "": "5f8f9c"}, "lisere": Color("0f8f94"),
		"salles": {"reunion": [Rect2(0, 0, 12, 9), [7.0, 9.0, "z", 1.4]], "archives": [Rect2(12, 0, 10, 9), [20.4, 9.0, "z", 1.4]], "technique": [Rect2(22, 0, 13, 9), [33.6, 9.0, "z", 1.4]], "montage": [Rect2(35, 0, 13, 9), [46.0, 9.0, "z", 1.4]], "redaction": [Rect2(48, 0, 17, 9), [62.8, 9.0, "z", 1.6]],
			"quiz": [Rect2(0, 12, 15, 14), [1.6, 26.0, "z", 1.6]], "emissions": [Rect2(18, 12, 15, 14), [19.6, 26.0, "z", 1.6]], "regie": [Rect2(33, 12, 9, 9), [42.0, 19.8, "x", 1.4]], "stockage": [Rect2(33, 21, 9, 5), [40.4, 26.0, "z", 1.5]], "studio": [Rect2(45, 12, 20, 14), [63.4, 26.0, "z", 1.6]],
			"loges": [Rect2(0, 29, 11, 7), [9.9, 29.0, "z", 1.4]], "pause": [Rect2(0, 36, 11, 9), [11.0, 38.9, "x", 1.6]], "accueil": [Rect2(11, 29, 15, 16), [18.5, 29.0, "z", 15.0]], "imprimerie": [Rect2(26, 29, 16, 16), [29.2, 29.0, "z", 1.9]], "parking": [Rect2(43, 31, 22, 14), []]}},
]
static var numero_plan := 0
static var plan: Dictionary = PLANS[0]
static var SALLES: Dictionary = _salles(0)      # cle -> {nom, icone, sol, texte, places, zone, porte}


static func _salles(i: int) -> Dictionary:
	var r := {}
	for cle in PIECES:
		if PLANS[i].salles.has(cle):
			r[cle] = PIECES[cle].duplicate()
			r[cle].zone = PLANS[i].salles[cle][0]
			r[cle].porte = PLANS[i].salles[cle][1]
			r[cle].sol = PLANS[i].get("sols", {}).get(cle, r[cle].sol)
	return r


## Change d'immeuble (la deuxième chaîne, dans une autre ville).
static func choisir_plan(i: int) -> void:
	numero_plan = i
	plan = PLANS[i]
	SALLES = _salles(i)


# Chaque salle a déjà un meuble (place -> niveau) ; le studio et la rédaction sont vides : le guide apprend au joueur à les remplir.
const DEPART := {"accueil": {1: 1, 3: 1, 4: 1, 5: 1, 13: 1, 14: 1}, "redaction": {13: 1}, "studio": {10: 1, 11: 1}, "emissions": {0: 1, 6: 1}, "quiz": {0: 1, 7: 1}, "loges": {0: 1}, "parking": {0: 1, 2: 1}, "pause": {0: 1, 4: 1, 5: 1, 10: 1}, "montage": {0: 1}, "regie": {1: 1},
	"reunion": {0: 1}, "technique": {0: 1}, "stockage": {0: 1}, "archives": {0: 1}, "imprimerie": {0: 1, 11: 1}}

# --- La grille. Heure de début, nom, public devant la télé (milliers) ---
const HEURES := [6, 7, 9, 12, 13, 15, 18, 19, 20, 21, 22, 24]
const PUBLIC := [0.10, 0.34, 0.42, 0.86, 0.60, 0.40, 0.66, 1.0, 0.95, 0.72, 0.42, 0.04]
const DUREE_JT := 120                  # un journal dure 2 heures : 19h -> 21h
const JT := {"matin": {"nom": "JT de 9h30", "heure": 570}, "midi": {"nom": "JT de midi", "heure": 720}, "soir": {"nom": "JT de 19h", "heure": 1140}}
const CASES := [450, 870, 960, 1050, 1260]               # les émissions : 7h30, 14h30, 16h, 17h30, 21h
const DUREE_EMISSION := 60
# "gout" : intérêt du public pour chaque case de la grille. "besoin" : un meuble construit.
const EMISSIONS := {
	"rediffusion": {"nom": "Rediffusion", "icone": "rediffusion", "cout": 0, "note": 0.10, "gout": [0.5, 0.5, 0.5, 0.5, 0.5], "couleur": "8a93a5", "texte": "Gratuit, mais peu regardé.", "besoin": ""},
	"debat": {"nom": "Débat", "icone": "reunion", "cout": 12000, "note": 0.34, "gout": [0.9, 0.7, 0.6, 0.9, 1.4], "couleur": "2563c9", "texte": "Des invités, des avis. Fort en soirée.", "besoin": ""},
	"education": {"nom": "Éducation", "icone": "journalistes", "cout": 9000, "note": 0.32, "gout": [1.0, 0.8, 1.2, 0.8, 0.5], "couleur": "0f8a5f", "texte": "Pour les élèves. Bonne réputation.", "besoin": ""},
	"culture": {"nom": "Culture", "icone": "etoile", "cout": 14000, "note": 0.36, "gout": [0.8, 1.1, 1.3, 0.9, 1.0], "couleur": "a23b9a", "texte": "Musique, danse, cinéma.", "besoin": ""},
	"sport": {"nom": "Sport", "icone": "sport", "cout": 26000, "note": 0.42, "gout": [0.6, 0.9, 1.2, 1.4, 1.3], "couleur": "e0641c", "texte": "Le foot rassemble tout le monde.", "besoin": "camera_e:2"},
	"economie": {"nom": "Économie", "icone": "hausse", "cout": 16000, "note": 0.36, "gout": [1.4, 0.9, 0.6, 0.8, 0.9], "couleur": "16809c", "texte": "Les annonceurs l'adorent.", "besoin": "bureau_pub:1"},
	"quizculture": {"nom": "Quiz culture", "icone": "quiz", "cout": 15000, "note": 0.37, "gout": [0.7, 1.1, 1.3, 1.2, 1.0], "couleur": "0f8f94", "texte": "On apprend en jouant, en famille.", "besoin": "camera_q:1", "salle": "quiz"},
	"quizjeu": {"nom": "Quiz en fête", "icone": "bien", "cout": 32000, "note": 0.45, "gout": [0.5, 1.1, 1.1, 1.4, 1.5], "couleur": "f0547f", "texte": "Musique, défis et cadeaux.", "besoin": "roue:1", "salle": "quiz"},
	"grand": {"nom": "Grand reportage", "icone": "studio", "cout": 34000, "note": 0.46, "gout": [0.7, 1.0, 0.9, 1.0, 1.5], "couleur": "c0272d", "texte": "Une enquête longue et soignée.", "besoin": "montage:1"},
	"variete": {"nom": "Divertissement", "icone": "bien", "cout": 48000, "note": 0.50, "gout": [0.5, 1.2, 1.2, 1.2, 1.6], "couleur": "e9a800", "texte": "Jeux, humour et public en folie.", "besoin": "gradin:2"},
}

# --- Les sujets : lieu et histoire, pour des titres variés ---
const THEMES := {"Politique": "3457d5", "Économie": "0f8a5f", "Sport": "e0641c", "Société": "8a4fc4", "Culture": "c93a86", "Santé": "5a8f1d", "International": "16809c"}
const SUJETS := {
	"Politique": ["Le nouveau maire tient-il ses promesses ?", "Budget : le vote de minuit", "Les routes promises, où en est-on ?", "Élections : la jeunesse s'inscrit", "Une loi pour les petits commerces"],
	"Économie": ["Le prix du riz recule enfin", "Ces jeunes qui montent leur entreprise", "Le port tourne jour et nuit", "La Bourse finit en forte hausse", "Payer avec son téléphone, le grand changement"],
	"Sport": ["Les Lionnes en finale", "Le petit club qui bat les grands", "Un champion né dans le quartier", "Le stade rouvre ses portes", "Marathon : dix mille au départ"],
	"Société": ["Le grand pont ouvre enfin", "Le taxi le plus aimé de la ville", "Des livres pour chaque école", "Le marché de nuit fait revivre le centre", "Ils replantent la forêt"],
	"Culture": ["Le festival attire la foule", "Une styliste d'ici défile à Paris", "Le retour du grand orchestre", "Un film local bat des records", "Le musée ouvre la nuit"],
	"Santé": ["Un hôpital tout neuf ouvre ses portes", "Un nouveau vaccin arrive", "Bien manger sans se ruiner", "Les sages-femmes à l'honneur", "Bien dormir, la clé de la santé"],
	"International": ["Le sommet des chefs d'État", "La diaspora investit au pays", "Un nouveau satellite dans l'espace", "Les frontières s'ouvrent au commerce", "Nos médecins à l'étranger"]}

# --- Les occasions qui apparaissent sur le côté ---
const OCCASIONS := {
	"marche": {"nom": "Un marché t'est proposé", "icone": "argent", "couleur": "b8551a", "duree": 240, "accepte": "Accepter le marché", "texte": "%s", "effet": "Tes reporters partent faire la mission. Tu es payé à leur retour."},
	"info": {"nom": "Info de dernière minute", "icone": "eclair", "couleur": "d7352f", "duree": 150, "accepte": "Envoyer un reporter", "texte": "%s. Un reporter peut partir tout de suite.", "effet": "Audience ×1,5 pendant 1 h, et un très bon reportage au retour"},
	"invite": {"nom": "Invité spécial", "icone": "etoile", "couleur": "a23b9a", "duree": 240, "accepte": "Inviter", "texte": "%s accepte de venir sur le plateau.", "effet": "Le prochain journal gagne beaucoup de public"},
	"sponsor": {"nom": "Un sponsor appelle", "icone": "pub", "couleur": "157f4f", "duree": 300, "accepte": "Signer", "texte": "%s veut accompagner ton journal pendant 3 jours.", "effet": "Paie à chaque journal télévisé"},
	"pic": {"nom": "Pic d'audience !", "icone": "audience", "couleur": "2563c9", "duree": 110, "accepte": "Rester à l'antenne", "texte": "Tout le quartier regarde ta chaîne. Prolonge l'émission !", "effet": "Audience ×1,5 pendant 1 h"},
}
# Les marchés : [mission, reporters demandés, durée en heures]
const MARCHES := [["%s ouvre un magasin et veut un film", 1, 1.5], ["%s veut un reportage sur son usine", 1, 2.0], ["La mairie veut filmer la fête de la ville", 2, 2.5], ["%s organise un tournoi de football", 2, 2.5], ["Un grand hôtel veut une vidéo pour ses clients", 1, 2.0],
	["%s lance un nouveau produit", 1, 1.5], ["Un musée veut un film sur son exposition", 1, 2.0], ["%s veut raconter son histoire en images", 2, 3.0], ["Un festival cherche une équipe de tournage", 3, 3.0], ["Une école veut filmer sa remise des diplômes", 1, 1.5]]
# Les invités de l'interview, tous inventés : [qui, femme, prestige sur 100]
const INVITES := [["Le député de la capitale", false, 30], ["La députée des transports", true, 30], ["Le maire de la grande ville", false, 40], ["La ministre de la Santé", true, 60], ["Le ministre du Travail", false, 60], ["La ministre de l'Éducation", true, 65], ["Le Premier ministre", false, 80], ["Le président de la République", false, 100], ["La présidente du pays voisin", true, 95]]
const VEDETTES := ["Le capitaine de l'équipe nationale", "Une star de la chanson", "Le chef le plus connu du pays", "Une astronaute", "Un grand écrivain", "La championne du 100 mètres"]
const ANNONCEURS := ["Nova Télécom", "Soda Pop", "Banque Horizon", "Taxi Rapide", "Éclat Beauté", "Delta Marché", "Moto Vitesse", "Cimenterie du Port"]
const ALERTES := ["Un gros orage bloque la ville", "Un incendie au grand marché", "Visite surprise d'un président", "Internet coupé dans la moitié du monde", "Panne d'électricité dans tout le pays", "Un footballeur du pays signe à Madrid"]

# --- Les missions, dans l'ordre. [clé, but, texte, récompense, salle à montrer] ---
const TUTO := [      # le guide du début, avec la main
	["meubles:plateau", 1, "Pose la table du journal", 30000, "studio"],
	["meubles:camera", 1, "Pose la caméra", 30000, "studio"],
	["poste:plateau", 1, "Recrute un journaliste", 30000, "studio"],
	["poste:camera", 1, "Recrute un caméraman", 30000, "studio"],
	["meubles:bureau_r", 1, "Pose un bureau de reporter", 30000, "redaction"],
	["poste:bureau_r", 1, "Recrute un reporter", 30000, "redaction"],
	["envois", 1, "Envoie ton reporter sur le terrain", 50000, "redaction"]]
const TUTO_LIBRE := 7      # à partir de cette étape, l'horloge avance
const MISSIONS := [
	["jt", 1, "Présente ton premier journal", 100000, "studio"],
	["equipe:hote", 1, "Recrute un hôte d'accueil", 60000, "accueil"], ["reportages", 3, "Rapporte 3 reportages", 60000, "redaction"], ["equipe:imprimeur", 1, "Recrute un imprimeur", 70000, "imprimerie"],
	["meubles:camera_e", 1, "Pose une caméra au studio des émissions", 80000, "emissions"], ["emissions", 1, "Présente ta première émission", 100000, "emissions"], ["meubles:imprimante", 1, "Achète l'imprimante du journal TV", 80000, "imprimerie"],
	["marches", 1, "Termine un marché", 100000, "redaction"], ["equipe:reporter", 2, "Recrute un 2e reporter", 80000, "redaction"], ["audience", 15000, "Atteins 15 000 téléspectateurs", 120000, "studio"],
	["meubles:lumiere", 2, "Installe 2 éclairages au studio", 80000, "studio"], ["equipe:monteur", 1, "Recrute un monteur", 80000, "montage"], ["journaux", 500, "Vends 500 journaux papier", 100000, "imprimerie"],
	["programmes", 4, "Programme 4 émissions dans la journée", 120000, "emissions"], ["equipe:realisateur", 1, "Recrute un réalisateur", 100000, "regie"], ["sponsors", 1, "Signe un contrat avec un sponsor", 100000, "accueil"], ["archives", 5, "Range 5 cassettes aux archives", 150000, "archives"], ["a_l_heure", 10, "Commence 10 émissions à l'heure", 200000, "studio"],
	["niveau:camera", 2, "Une caméra du studio au niveau 2", 120000, "studio"], ["equipe:reporter", 4, "Une équipe de 4 reporters", 180000, "redaction"], ["niveau:plateau", 2, "La table du journal au niveau 2", 180000, "studio"],
	["meubles:camera_q", 1, "Pose une caméra au studio des quiz", 90000, "quiz"], ["quiz", 1, "Présente ton premier quiz", 120000, "quiz"], ["niveau:camion", 2, "Un camion de livraison au niveau 2", 150000, "parking"],
	["audience", 40000, "Atteins 40 000 téléspectateurs", 250000, "studio"], ["rang", 1, "Deviens « Studio régional »", 400000, "studio"], ["meubles:serveur", 2, "Installe 2 serveurs", 250000, "technique"],
	["equipe:commercial", 1, "Recrute un commercial", 200000, "reunion"], ["marches", 6, "Termine 6 marchés", 300000, "redaction"], ["abonnes", 500, "500 abonnés sur le site", 250000, "archives"],
	["equipe:agent", 1, "Recrute un agent d'entretien", 150000, "stockage"], ["meubles:gradin", 1, "Accueille du public aux émissions", 250000, "emissions"], ["niveau:camera", 3, "Une caméra professionnelle (niveau 3)", 350000, "studio"],
	["audience", 120000, "Atteins 120 000 téléspectateurs", 500000, "studio"], ["rang", 2, "Deviens « Chaîne reconnue »", 1000000, "studio"], ["journaux", 20000, "Vends 20 000 journaux papier", 700000, "imprimerie"],
	["niveau:debat", 3, "La table des débats au niveau 3", 600000, "emissions"], ["abonnes", 5000, "5 000 abonnés sur le site", 800000, "archives"], ["meubles:camionnette", 3, "3 véhicules de reportage", 700000, "parking"],
	["niveau:plateau", 4, "Une table du journal Premium (niveau 4)", 1500000, "studio"], ["audience", 400000, "Atteins 400 000 téléspectateurs", 2000000, "studio"], ["rang", 3, "Deviens un « Groupe média »", 3000000, "studio"]]

# Les places de l'immeuble d'avant (versions 3 et 4 du jeu) : pour remettre les vieilles parties dans le nouveau plan.
const ANCIENNES := {"accueil": ["comptoir", "comptoir", "sieges", "sieges", "distrib", "", "", "tapis", "deco", "tele_a", ""], "redaction": ["bureau_r", "bureau_r", "bureau_r", "bureau_r", "bureau_r", "bureau_r", "bureau_r", "bureau_r", "bureau_rc", "mur_info", "tableau", "", "", "", "tapis", "deco", "tele", ""], "studio": ["plateau", "camera", "camera", "camera", "lumiere", "lumiere", "salon", "", "", "tapis", "deco", "tele", ""], "emissions": ["debat", "camera_e", "camera_e", "camera_e", "lumiere_e", "lumiere_e", "gradin", "", "", "tapis", "deco", "tele", ""], "quiz": ["quiz", "camera_q", "camera_q", "camera_q", "lumiere_q", "lumiere_q", "roue", "gradin_q", "gradin_q", "canape", "", "", "tapis", "deco", "tele", ""], "parking": ["camionnette", "camionnette", "camionnette", "camionnette", "parabole", "parabole", "camion", "camion"], "pause": ["cuisine", "distrib", "canape", "tablecafe", "tablecafe", "tablecafe", "", "", "tapis", "deco", "tele", ""], "montage": ["montage", "montage", "montage", "montage", "montage", "cabine", "", "tapis", "deco", "tele", ""], "regie": ["mur", "console", "console", "console", "serveur", "", "tapis", "deco", "tele", ""], "reunion": ["table", "ecran", "bureau_pub", "bureau_pub", "bureau_compta", "", "", "tapis", "deco", "tele", ""], "technique": ["serveur", "serveur", "serveur", "reseau", "atelier", "atelier", "atelier", "serveur", "tapis", "deco", "tele", ""], "stockage": ["rayonnage", "rayonnage", "rayonnage", "menage", "menage", "tapis", "deco", ""], "archives": ["etagere", "etagere", "etagere", "bureau_web", "bureau_web", "", "tapis", "deco", "tele", ""], "imprimerie": ["presse", "presse", "imprimante", "pliage", "papier", "papier", "papier", "tablerepos", "tapis", "deco", "tele"]}

const PRENOMS_F := ["Awa", "Fatou", "Aminata", "Mariam", "Aïcha", "Grace", "Nadia", "Esther", "Kadi", "Rokia", "Bintou", "Safi", "Naomi", "Ruth", "Salimata", "Adjoa", "Chantal", "Inès"]
const PRENOMS_H := ["Moussa", "Ibrahim", "Kofi", "Seydou", "Jean", "Oumar", "Yao", "Karim", "Paul", "Issa", "Alassane", "Koffi", "Boubacar", "Samuel", "Cheikh", "Didier", "Idriss", "Marc"]
const NOMS := ["Traoré", "Diallo", "Koné", "Mensah", "Ouattara", "Ndiaye", "Kouassi", "Camara", "Bamba", "Sow", "Adjei", "Touré", "Keita", "Mbaye", "Cissé", "Okoro", "Zongo", "Sylla", "Fofana", "Sarr"]


## L'objet 3D d'un meuble. Les tapis et la décoration sont différents dans chaque salle.
static func modele(m: String, salle := "") -> String:
	return m + "_" + salle if MEUBLES[m].has("par_salle") else MEUBLES[m].get("modele", m)


static func postes(m: String, niveau: int) -> int:
	if not MEUBLES[m].has("metier") or niveau < 1:
		return 0
	return MEUBLES[m].postes[niveau - 1] if MEUBLES[m].has("postes") else 1


static func prix(m: String, niveau: int) -> int:
	return int(snappedf(MEUBLES[m].prix * PRIX_NIVEAU[niveau], 1000))


## 1234567 -> "1 234 567 F"
static func francs(n: float) -> String:
	return nombre(n) + "\u00a0" + MONNAIE


static func nombre(n: float) -> String:
	var s := str(int(absf(roundf(n))))
	var r := ""
	while s.length() > 3:
		r = "\u00a0" + s.right(3) + r
		s = s.left(s.length() - 3)
	return ("-" if n <= -0.5 else "") + s + r


## Version courte pour la barre du haut : 1,25 M
static func court(n: float) -> String:
	var a := absf(n)
	if a >= 1e7:
		return nombre(n / 1e6) + " M"
	if a >= 1e6:
		return ("%.2f M" % (n / 1e6)).replace(".", ",")
	return nombre(n)


static func heure(m: int) -> String:
	@warning_ignore("integer_division")
	return "%02d:%02d" % [(m / 60) % 24, m % 60]


static func heure_dite(m: int) -> String:
	@warning_ignore("integer_division")
	return "%dh%s" % [m / 60, ("%02d" % (m % 60)) if m % 60 else ""]
