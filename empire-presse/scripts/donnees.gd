class_name Donnees
extends RefCounted
## Tout ce qui se règle facilement : horaires, prix, salles, meubles, métiers, émissions, missions, textes.
## Change une valeur ici et le jeu suit, sans toucher au reste du code.

# --- Temps ---
const OUVERTURE := 6 * 60              # 6h00 : l'équipe arrive
const FERMETURE := 22 * 60             # 22h00 : tout le monde rentre
const RYTHME := 1.0                    # minutes de jeu par seconde réelle : une minute du jeu dure une seconde, jour et nuit
const DEBUT := 8 * 60                  # heure de la première journée (l'horloge attend la fin du guide)
const ABSENCE_MAX := 2 * 3600          # gains hors ligne : 2 heures au maximum (en secondes)
const ABSENCE_RYTHME := 30.0           # minutes de jeu gagnées par minute d'absence (deux fois moins vite qu'en jouant)
# La nuit à l'imprimerie et l'entretien
const IMPRIMEURS := {"arrivee": 15 * 60, "debut": 23 * 60, "fin": 5 * 60, "chargement": 5 * 60 + 30, "depart": 5 * 60 + 50, "maison": 7 * 60}
const RETOUR_CAMION := [7 * 60 + 15, 7 * 60 + 25]      # les camions reviennent de la ville, avec l'argent des ventes
const MENAGE := {"arrivee": 15 * 60, "debut": 22 * 60, "fin": 24 * 60}     # les agents nettoient après le départ de l'équipe
const DUREE_MENAGE := 20
const ENTRETIEN := 20 * 60             # 20h : les techniciens entretiennent caméras et projecteurs, jusqu'à 22h
const DUREE_ENTRETIEN := 9

# --- Argent (francs CFA) ---
const MONNAIE := "F"
const ARGENT_DEPART := 1200000
const TARIF_PUB := 7.0                  # publicité : recette par minute = tarif x audience^0,62 (versée à chaque heure)
const PRIX_JOURNAL := 250
const COUT_IMPRESSION := 90
const PAQUET := 100                    # journaux dans un paquet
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
	"journaliste": {"nom": "Journaliste", "pluriel": "Journalistes", "icone": "studio", "salaire": 26000, "texte": "Présente le journal télévisé et les émissions, en studio."},
	"cameraman": {"nom": "Caméraman", "pluriel": "Caméramans", "icone": "camera", "salaire": 16000, "texte": "Filme en studio, en gilet orange. Sans lui, la caméra reste fixe."},
	"reporter": {"nom": "Reporter", "pluriel": "Reporters", "icone": "journalistes", "salaire": 15000, "texte": "Vient quand tu l'envoies en reportage, puis donne son travail aux imprimeurs."},
	"imprimeur": {"nom": "Imprimeur", "salaire": 15000, "texte": "Arrive à 15h, imprime le journal de 23h à 5h, charge le camion, puis rentre à 7h."},
	"hote": {"nom": "Hôte d'accueil", "salaire": 9000, "texte": "Reçoit les visiteurs, vend les petites annonces."},
	"redacteur": {"nom": "Rédacteur en chef", "salaire": 28000, "texte": "Choisit les sujets et relit : reportages plus forts."},
	"realisateur": {"nom": "Réalisateur", "salaire": 22000, "texte": "Dirige l'antenne depuis la régie."},
	"technicien": {"nom": "Technicien", "salaire": 16000, "texte": "Répare les pannes. Dès 20h, il entretient les caméras et les projecteurs."},
	"monteur": {"nom": "Monteur", "salaire": 17000, "texte": "Monte les reportages : ils plaisent davantage."},
	"commercial": {"nom": "Commercial", "salaire": 20000, "texte": "Fait monter le prix des publicités, trouve des sponsors."},
	"comptable": {"nom": "Comptable", "salaire": 19000, "texte": "Réduit les factures et les charges."},
	"cm": {"nom": "Community manager", "salaire": 15000, "texte": "Anime le site et les réseaux : plus d'abonnés."},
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
	"proprete": ["Usure évitée", " %"], "jeux": ["Note des quiz", " %"], "livraison": ["Paquets transportés", " / nuit"], "stock": ["Prix du matériel", " %"], "public": ["Audience en studio", " %"]}
const MEUBLES := {
	"comptoir": {"nom": "Comptoir d'accueil", "prix": 90000, "metier": "hote", "effets": {"clients": [4, 6, 9, 13]}, "texte": "Les visiteurs y déposent leurs annonces."},
	"sieges": {"nom": "Sièges d'attente", "prix": 45000, "effets": {"attente": [10, 18, 28, 40]}, "texte": "Des visiteurs bien assis patientent."},
	"distrib": {"nom": "Distributeur", "prix": 60000, "effets": {"vente": [900, 2000, 4200, 8000]}, "texte": "Boissons et biscuits pour tout le monde."},
	"plante": {"nom": "Plantes", "prix": 20000, "effets": {"ambiance": [2, 4, 7, 10]}, "texte": "Un peu de vert, et l'équipe sourit."},
	"bureau_r": {"nom": "Bureau de reporter", "modele": "bureau", "prix": 85000, "metier": "reporter", "effets": {"vitesse": [0, 20, 45, 80]}, "texte": "Un bureau, un reporter."},
	"bureau_rc": {"nom": "Bureau du rédacteur en chef", "modele": "bureauchef", "prix": 180000, "metier": "redacteur", "effets": {"conseil": [6, 12, 20, 30]}, "texte": "Il relit tout avant l'antenne."},
	"mur_info": {"nom": "Mur d'information", "modele": "mur", "prix": 140000, "effets": {"conseil": [3, 6, 10, 15]}, "texte": "Les nouvelles du monde en direct."},
	"tableau": {"nom": "Tableau des idées", "prix": 40000, "effets": {"idees": [3, 6, 10, 15]}, "texte": "Les bonnes idées ne se perdent plus."},
	"plateau": {"nom": "Table du journal", "prix": 220000, "metier": "journaliste", "postes": [1, 1, 2, 2], "effets": {"image": [8, 15, 23, 32]}, "texte": "Le décor que tout le pays voit."},
	"camera": {"nom": "Caméra", "prix": 110000, "metier": "cameraman", "effets": {"image": [3, 5, 7, 9]}, "texte": "Une image nette, un caméraman derrière."},
	"lumiere": {"nom": "Éclairage", "prix": 70000, "effets": {"image": [2, 4, 6, 8]}, "texte": "Sans lumière, pas de télévision."},
	"debat": {"nom": "Table des débats", "prix": 200000, "metier": "journaliste", "effets": {"idees": [6, 12, 19, 28]}, "texte": "Les invités, autour d'un journaliste."},
	"camera_e": {"nom": "Caméra des émissions", "modele": "camera", "prix": 110000, "metier": "cameraman", "effets": {"idees": [4, 7, 11, 16]}, "texte": "Une caméra, un caméraman."},
	"lumiere_e": {"nom": "Éclairage des émissions", "modele": "lumiere", "prix": 70000, "effets": {"idees": [3, 5, 8, 12]}, "texte": "Des couleurs chaudes pour les débats."},
	"gradin": {"nom": "Gradins du public", "prix": 120000, "effets": {"public": [4, 8, 13, 20]}, "texte": "Les applaudissements changent tout."},
	"salon": {"nom": "Salon d'interview", "modele": "canape", "prix": 90000, "effets": {"idees": [4, 8, 13, 20]}, "texte": "Un canapé, et les invités se confient."},
	"console": {"nom": "Console de régie", "prix": 190000, "metier": "realisateur", "effets": {"image": [3, 5, 8, 11]}, "texte": "Le son, l'image, les enchaînements."},
	"mur": {"nom": "Mur d'écrans", "prix": 160000, "effets": {"image": [2, 4, 6, 8]}, "texte": "Toutes les caméras d'un coup d'œil."},
	"serveur": {"nom": "Serveur", "prix": 210000, "effets": {"portee": [10, 22, 45, 80]}, "texte": "Diffuse la chaîne plus loin."},
	"reseau": {"nom": "Réseau et courant", "prix": 130000, "effets": {"fiable": [15, 28, 42, 55]}, "texte": "Plus de coupure pendant le journal."},
	"atelier": {"nom": "Établi de technicien", "prix": 100000, "metier": "technicien", "effets": {"fiable": [6, 10, 14, 18]}, "texte": "On y répare tout, vite."},
	"montage": {"nom": "Poste de montage", "prix": 150000, "metier": "monteur", "effets": {"montage": [10, 18, 28, 40]}, "texte": "Couper, assembler, ajouter la musique."},
	"cabine": {"nom": "Cabine de voix", "prix": 170000, "effets": {"conseil": [4, 8, 13, 20]}, "texte": "Des commentaires au son parfait."},
	"table": {"nom": "Table de réunion", "prix": 150000, "effets": {"idees": [5, 10, 16, 24]}, "texte": "La conférence de rédaction s'y tient à 8h30."},
	"ecran": {"nom": "Écran de présentation", "modele": "tableau", "prix": 60000, "effets": {"pub": [3, 6, 10, 15]}, "texte": "Pour convaincre les annonceurs."},
	"bureau_pub": {"nom": "Bureau commercial", "modele": "bureau", "prix": 120000, "metier": "commercial", "effets": {"pub": [8, 14, 22, 32]}, "texte": "Il appelle les annonceurs toute la journée."},
	"bureau_compta": {"nom": "Bureau du comptable", "modele": "bureau", "prix": 120000, "metier": "comptable", "effets": {"economie": [-6, -10, -15, -22]}, "texte": "Chaque franc est compté."},
	"cuisine": {"nom": "Coin cuisine", "prix": 80000, "effets": {"ambiance": [5, 9, 14, 20]}, "texte": "Café, thé, attiéké le midi."},
	"tablecafe": {"nom": "Table de cafétéria", "prix": 45000, "effets": {"ambiance": [3, 6, 10, 15]}, "texte": "L'équipe s'y retrouve à la pause."},
	"canape": {"nom": "Canapé", "prix": 60000, "effets": {"ambiance": [4, 8, 13, 18]}, "texte": "Dix minutes ici, et l'énergie revient."},
	"bureau_web": {"nom": "Poste web", "modele": "bureau", "prix": 110000, "metier": "cm", "effets": {"web": [14, 26, 48, 85]}, "texte": "Le site, les vidéos, les réseaux."},
	"etagere": {"nom": "Étagères d'archives", "prix": 70000, "effets": {"fonds": [3, 6, 9, 13]}, "texte": "Des images rares pour illustrer les sujets."},
	"rayonnage": {"nom": "Rayonnage", "prix": 65000, "effets": {"stock": [-3, -5, -8, -11]}, "texte": "Bien rangé, le matériel coûte moins cher."},
	"menage": {"nom": "Chariot de ménage", "prix": 40000, "metier": "agent", "effets": {"proprete": [12, 20, 30, 42]}, "texte": "Des locaux propres du matin au soir."},
	"presse": {"nom": "Machine du journal papier", "prix": 320000, "metier": "imprimeur", "effets": {"papier": [1200, 3200, 8000, 18000]}, "texte": "Le journal papier sort d'ici, chaque nuit."},
	"imprimante": {"nom": "Imprimante du journal TV", "prix": 110000, "metier": "imprimeur", "effets": {"conseil": [5, 10, 16, 24]}, "texte": "Les reporters y donnent leurs textes."},
	"pliage": {"nom": "Table de pliage", "prix": 90000, "metier": "imprimeur", "effets": {"papier": [400, 1000, 2400, 5500]}, "texte": "Plier, couper, attacher les paquets."},
	"papier": {"nom": "Réserve de papier", "prix": 70000, "effets": {"papier": [300, 800, 1900, 4000]}, "texte": "Jamais à court de papier."},
	"camionnette": {"nom": "Véhicule de reportage", "prix": 260000, "effets": {"terrain": [12, 22, 34, 50]}, "texte": "Les équipes partent et reviennent plus vite."},
	"camion": {"nom": "Camion de livraison", "prix": 240000, "effets": {"livraison": [10, 30, 80, 200]}, "texte": "Un paquet, c'est 100 journaux."},
	"quiz": {"nom": "Plateau de quiz", "prix": 210000, "metier": "journaliste", "effets": {"jeux": [6, 12, 19, 28]}, "texte": "Un animateur et trois candidats."},
	"camera_q": {"nom": "Caméra des quiz", "modele": "camera", "prix": 110000, "metier": "cameraman", "effets": {"jeux": [4, 7, 11, 16]}, "texte": "Une caméra, un caméraman."},
	"lumiere_q": {"nom": "Éclairage des quiz", "modele": "lumiere", "prix": 70000, "effets": {"jeux": [3, 5, 8, 12]}, "texte": "Plein feu sur les candidats."},
	"roue": {"nom": "Roue des questions", "prix": 95000, "effets": {"jeux": [4, 8, 13, 20]}, "texte": "La roue choisit le thème du quiz."},
	"gradin_q": {"nom": "Gradins des supporters", "modele": "gradin", "prix": 120000, "effets": {"public": [3, 6, 10, 15]}, "texte": "Les familles encouragent leur candidat."},
	"tablerepos": {"nom": "Table de repos", "modele": "tablecafe", "prix": 45000, "effets": {"ambiance": [3, 6, 10, 15]}, "texte": "Les imprimeurs s'y reposent le soir."},
	"tapis": {"nom": "Tapis de sol", "prix": 24000, "deco": true, "effets": {"ambiance": [1, 2, 4, 6]}, "texte": "La pièce devient plus chaleureuse."},
	"art": {"nom": "Tableau d'art", "prix": 30000, "deco": true, "effets": {"ambiance": [1, 3, 5, 8]}, "texte": "Des œuvres d'artistes du pays."},
	"tele": {"nom": "Télévision", "prix": 60000, "deco": true, "effets": {"ambiance": [2, 4, 6, 9]}, "texte": "La chaîne passe aussi dans la pièce."},
	"tele_a": {"nom": "Télévision de l'accueil", "modele": "tele", "prix": 60000, "deco": true, "effets": {"attente": [6, 12, 20, 30]}, "texte": "Les visiteurs regardent ta chaîne."},
	"gueridon": {"nom": "Petite table", "prix": 22000, "deco": true, "effets": {"ambiance": [1, 2, 3, 5]}, "texte": "Des fleurs et un peu de douceur."},
	"parabole": {"nom": "Antenne satellite", "prix": 280000, "effets": {"portee": [15, 32, 65, 120]}, "texte": "La chaîne passe les frontières."},
}

# --- Le plan. "zone" : x, z, largeur, profondeur (mètres). "porte" : milieu de la porte et côté.
# "places" : [meuble, x, z, angle], mesurés depuis le coin de la salle.
const SALLES := {
	"accueil": {"nom": "Accueil", "icone": "accueil", "zone": Rect2(0, 36, 13, 9), "sol": "accueil", "porte": [13.0, 40.5, "x", 5.4], "texte": "Les visiteurs apportent les petites annonces.",
		"places": [["comptoir", 4.2, 3.0, -90], ["comptoir", 4.2, 6.3, -90], ["sieges", 9.6, 8.25, 180], ["sieges", 9.0, 0.85, 0], ["distrib", 6.2, 0.62, 0], ["plante", 11.9, 1.0, 0], ["plante", 1.05, 7.95, 0],
			["tapis", 9.4, 4.6, 0], ["art", 2.3, 0.0, 0], ["tele_a", 9.0, 0.0, 0], ["gueridon", 9.9, 5.3, 0]]},
	"redaction": {"nom": "Rédaction", "icone": "redaction", "zone": Rect2(33, 14, 14, 17), "sol": "parquet", "porte": [33.0, 25.5, "x", 1.6], "texte": "Les reporters y écrivent leurs reportages.",
		"places": [["bureau_r", 3.7, 4.35, 0], ["bureau_r", 3.7, 3.45, 180], ["bureau_r", 9.0, 4.35, 0], ["bureau_r", 9.0, 3.45, 180], ["bureau_r", 3.7, 9.55, 0], ["bureau_r", 3.7, 8.65, 180], ["bureau_r", 9.0, 9.55, 0], ["bureau_r", 9.0, 8.65, 180],
			["bureau_rc", 9.6, 14.2, 0], ["mur_info", 6.0, 0.35, 0], ["tableau", 13.3, 6.4, -90], ["plante", 12.9, 1.05, 0], ["plante", 1.0, 15.9, 0], ["plante", 12.9, 11.6, 0],
			["tapis", 9.6, 14.4, 0], ["art", 0.0, 3.6, 90], ["tele", 10.2, 0.0, 0], ["gueridon", 4.4, 14.2, 0]]},
	"studio": {"nom": "Studio TV", "icone": "studio", "zone": Rect2(0, 12, 20, 12), "sol": "studio", "porte": [17.6, 24.0, "z", 1.6], "texte": "Le journal est présenté ici à 9h30, midi et 19h.",
		"places": [["plateau", 7.6, 2.5, 0], ["camera", 7.6, 8.5, 0], ["camera", 5.0, 8.0, -18], ["camera", 10.2, 8.0, 18], ["lumiere", 2.0, 7.0, 150], ["lumiere", 13.2, 7.0, 205], ["salon", 16.4, 0.9, 0], ["plante", 1.05, 10.9, 0], ["plante", 18.9, 6.4, 0],
			["tapis", 16.4, 2.3, 0], ["art", 16.4, 0.0, 0], ["tele", 0.0, 3.0, 90], ["gueridon", 18.75, 1.1, 0]]},
	"emissions": {"nom": "Studio des émissions", "icone": "reunion", "zone": Rect2(47, 0, 18, 11), "sol": "studio_e", "porte": [50.0, 11.0, "z", 1.6], "texte": "Débats, culture, sport : les émissions se font ici.",
		"places": [["debat", 8.6, 3.2, 0], ["camera_e", 8.6, 9.2, 0], ["camera_e", 5.4, 8.7, -20], ["camera_e", 11.8, 8.7, 20], ["lumiere_e", 2.2, 5.6, 150], ["lumiere_e", 15.2, 3.7, 235], ["gradin", 16.0, 7.6, -90], ["plante", 1.05, 1.1, 0], ["plante", 16.9, 1.1, 0],
			["tapis", 8.6, 3.9, 0], ["art", 0.0, 2.3, 90], ["tele", 14.2, 0.0, 0], ["gueridon", 1.4, 8.4, 0]]},
	"quiz": {"nom": "Studio des quiz", "icone": "quiz", "zone": Rect2(47, 14, 18, 17), "sol": "studio_q", "porte": [50.0, 14.0, "z", 1.6], "texte": "Quiz de culture et grands jeux, dans le même studio.",
		"places": [["quiz", 9.2, 3.2, 0], ["camera_q", 9.2, 10.4, 0], ["camera_q", 5.9, 9.8, -18], ["camera_q", 12.4, 9.8, 18], ["lumiere_q", 2.8, 5.6, 150], ["lumiere_q", 15.8, 3.6, 235], ["roue", 1.5, 9.0, 70], ["gradin_q", 16.0, 7.8, -90], ["gradin_q", 16.0, 12.6, -90], ["canape", 1.0, 13.4, 90], ["plante", 16.9, 1.1, 0], ["plante", 1.05, 15.9, 0],
			["tapis", 3.2, 13.4, 0], ["art", 0.0, 10.9, 90], ["tele", 0.0, 13.4, 90], ["gueridon", 3.4, 13.4, 0]]},
	"parking": {"nom": "Parking", "icone": "parking", "zone": Rect2(35, 33, 30, 12), "sol": "goudron", "porte": [], "texte": "Véhicules de reportage et camions du journal papier.",
		"places": [["camionnette", 11.6, 6.0, -90], ["camionnette", 15.4, 6.0, -90], ["camionnette", 19.2, 6.0, -90], ["camionnette", 23.0, 6.0, -90], ["parabole", 27.6, 3.0, 0], ["parabole", 27.6, 7.4, 0], ["camion", 3.0, 6.4, -90], ["camion", 7.4, 6.4, -90]]},
	"pause": {"nom": "Salle de pause", "icone": "pause_cafe", "zone": Rect2(0, 27, 13, 9), "sol": "pause", "porte": [13.0, 32.5, "x", 1.4], "texte": "Une équipe reposée travaille plus vite.",
		"places": [["cuisine", 3.0, 0.6, 0], ["distrib", 6.6, 0.62, 0], ["canape", 9.45, 0.72, 0], ["tablecafe", 3.2, 4.4, 0], ["tablecafe", 6.6, 4.4, 0], ["tablecafe", 4.9, 7.2, 0], ["plante", 11.9, 1.0, 0], ["plante", 1.05, 7.75, 0],
			["tapis", 9.5, 2.3, 0], ["art", 9.45, 0.0, 0], ["tele", 0.0, 4.4, 90], ["gueridon", 9.6, 3.1, 0]]},
	"montage": {"nom": "Montage", "icone": "montage", "zone": Rect2(17, 0, 16, 9), "sol": "montage", "porte": [28.6, 9.0, "z", 1.4], "texte": "Les reportages montés ont plus de succès.",
		"places": [["montage", 2.2, 0.75, 0], ["montage", 5.2, 0.75, 0], ["montage", 8.2, 0.75, 0], ["montage", 2.2, 5.0, 0], ["montage", 5.2, 5.0, 0], ["cabine", 14.4, 1.2, 0], ["plante", 11.4, 0.95, 0],
			["tapis", 10.0, 5.6, 0], ["art", 0.0, 2.8, 90], ["tele", 11.4, 0.0, 0], ["gueridon", 10.0, 5.6, 0]]},
	"regie": {"nom": "Régie", "icone": "regie", "zone": Rect2(20, 12, 10, 12), "sol": "regie", "porte": [30.0, 21.5, "x", 1.4], "texte": "Le chef d'orchestre de l'antenne.",
		"places": [["mur", 4.8, 0.35, 0], ["console", 3.0, 4.2, 0], ["console", 6.6, 4.2, 0], ["console", 4.8, 8.2, 0], ["serveur", 9.2, 1.6, -90], ["plante", 1.05, 10.9, 0],
			["tapis", 4.8, 8.8, 0], ["art", 0.0, 7.6, 90], ["tele", 0.0, 2.4, 90], ["gueridon", 8.8, 5.4, 0]]},
	"reunion": {"nom": "Salle de réunion", "icone": "reunion", "zone": Rect2(33, 0, 14, 11), "sol": "bureaux", "porte": [33.0, 10.0, "x", 1.4], "texte": "Annonceurs, sponsors et bonnes idées.",
		"places": [["table", 6.6, 3.8, 0], ["ecran", 6.6, 0.56, 0], ["bureau_pub", 5.4, 8.4, 0], ["bureau_pub", 8.4, 8.4, 0], ["bureau_compta", 11.6, 8.4, 0], ["plante", 12.9, 1.0, 0], ["plante", 1.05, 1.0, 0],
			["tapis", 6.6, 3.8, 0], ["art", 0.0, 4.8, 90], ["tele", 10.6, 0.0, 0], ["gueridon", 12.4, 4.4, 0]]},
	"technique": {"nom": "Salle technique", "icone": "technique", "zone": Rect2(0, 0, 17, 9), "sol": "technique", "porte": [14.0, 9.0, "z", 1.4], "texte": "Une chaîne captée plus loin, et moins de pannes.",
		"places": [["serveur", 1.4, 0.62, 0], ["serveur", 3.4, 0.62, 0], ["serveur", 5.4, 0.62, 0], ["reseau", 8.0, 0.75, 0], ["atelier", 2.6, 5.4, 0], ["atelier", 6.0, 5.4, 0], ["atelier", 9.4, 5.4, 0], ["serveur", 11.4, 0.62, 0],
			["tapis", 13.6, 5.2, 0], ["art", 0.0, 3.8, 90], ["tele", 14.6, 0.0, 0], ["gueridon", 13.6, 4.4, 0]]},
	"stockage": {"nom": "Stockage", "icone": "nettoyage", "zone": Rect2(24, 27, 9, 8), "sol": "beton", "porte": [32.0, 27.0, "z", 1.5], "texte": "Entretien et réserve : tout s'use moins vite.",
		"places": [["rayonnage", 1.55, 0.7, 0], ["rayonnage", 4.35, 0.7, 0], ["rayonnage", 1.0, 4.4, 90], ["menage", 4.0, 5.4, 0], ["menage", 6.8, 5.4, 0],
			["tapis", 5.6, 3.1, 0], ["art", 0.0, 6.75, 90], ["gueridon", 7.9, 3.0, 0]]},
	"archives": {"nom": "Archives et web", "icone": "web", "zone": Rect2(16, 27, 8, 8), "sol": "parquet_clair", "porte": [16.0, 32.0, "x", 1.4], "texte": "Le site internet et ses abonnés naissent ici.",
		"places": [["etagere", 1.5, 0.62, 0], ["etagere", 4.2, 0.62, 0], ["etagere", 7.36, 3.6, -90], ["bureau_web", 2.4, 4.2, 0], ["bureau_web", 5.0, 4.2, 0], ["plante", 6.9, 6.95, 0],
			["tapis", 3.7, 4.6, 0], ["art", 0.0, 2.2, 90], ["tele", 0.0, 6.9, 90], ["gueridon", 4.4, 6.7, 0]]},
	"imprimerie": {"nom": "Imprimerie", "icone": "imprimerie", "zone": Rect2(16, 35, 17, 10), "sol": "beton", "porte": [16.0, 41.5, "x", 2.0], "texte": "Les reporters y donnent leur travail : journal TV et journal papier.",
		"places": [["presse", 5.0, 1.3, 0], ["presse", 12.0, 1.3, 0], ["imprimante", 5.0, 6.4, 0], ["pliage", 8.6, 6.4, 0], ["papier", 15.8, 6.4, 0], ["papier", 14.2, 6.4, 0], ["papier", 15.8, 8.4, 0],
			["tablerepos", 11.5, 7.7, 0], ["tapis", 11.5, 7.7, 0], ["art", 0.0, 3.0, 90], ["tele", 8.5, 0.0, 0]]},
}
# Toutes les salles sont ouvertes dès le début. Chacune a déjà un meuble (place -> niveau) ;
# le studio et la rédaction sont vides : le guide apprend au joueur à les remplir.
const DEPART := {"accueil": {0: 1, 7: 1, 8: 1, 9: 1, 10: 1}, "redaction": {14: 1, 15: 1}, "studio": {10: 1}, "emissions": {0: 1, 10: 1}, "quiz": {0: 1, 13: 1}, "parking": {0: 1, 6: 1}, "pause": {3: 1, 4: 1, 8: 1, 9: 1, 10: 1}, "montage": {0: 1, 8: 1}, "regie": {1: 1, 7: 1},
	"reunion": {0: 1, 7: 1, 8: 1}, "technique": {0: 1, 9: 1}, "stockage": {0: 1, 6: 1}, "archives": {0: 1, 7: 1}, "imprimerie": {0: 1, 7: 1, 9: 1}}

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
	"culture": {"nom": "Culture", "icone": "etoile", "cout": 14000, "note": 0.36, "gout": [0.8, 1.1, 1.3, 0.9, 1.0], "couleur": "a23b9a", "texte": "Musique, danse, cinéma d'ici.", "besoin": ""},
	"sport": {"nom": "Sport", "icone": "sport", "cout": 26000, "note": 0.42, "gout": [0.6, 0.9, 1.2, 1.4, 1.3], "couleur": "e0641c", "texte": "Le foot rassemble tout le monde.", "besoin": "camera_e:2"},
	"economie": {"nom": "Économie", "icone": "hausse", "cout": 16000, "note": 0.36, "gout": [1.4, 0.9, 0.6, 0.8, 0.9], "couleur": "16809c", "texte": "Les annonceurs l'adorent.", "besoin": "bureau_pub:1"},
	"quizculture": {"nom": "Quiz culture", "icone": "quiz", "cout": 15000, "note": 0.37, "gout": [0.7, 1.1, 1.3, 1.2, 1.0], "couleur": "0f8f94", "texte": "On apprend en jouant, en famille.", "besoin": "camera_q:1", "salle": "quiz"},
	"quizjeu": {"nom": "Quiz en fête", "icone": "bien", "cout": 32000, "note": 0.45, "gout": [0.5, 1.1, 1.1, 1.4, 1.5], "couleur": "f0547f", "texte": "Musique, défis et cadeaux.", "besoin": "roue:1", "salle": "quiz"},
	"grand": {"nom": "Grand reportage", "icone": "studio", "cout": 34000, "note": 0.46, "gout": [0.7, 1.0, 0.9, 1.0, 1.5], "couleur": "c0272d", "texte": "Une enquête longue et soignée.", "besoin": "montage:1"},
	"variete": {"nom": "Divertissement", "icone": "bien", "cout": 48000, "note": 0.50, "gout": [0.5, 1.2, 1.2, 1.2, 1.6], "couleur": "e9a800", "texte": "Jeux, humour et public en folie.", "besoin": "gradin:1"},
}

# --- Les sujets : lieu et histoire, pour des titres variés ---
const THEMES := {"Politique": "3457d5", "Économie": "0f8a5f", "Sport": "e0641c", "Société": "8a4fc4", "Culture": "c93a86", "Santé": "5a8f1d", "International": "16809c"}
const SUJETS := {
	"Politique": ["Le nouveau maire tient-il ses promesses ?", "Budget : le vote de minuit", "Les routes promises, où en est-on ?", "Élections : la jeunesse s'inscrit", "Une loi pour les petits commerces"],
	"Économie": ["Le prix du riz recule enfin", "Ces jeunes qui montent leur entreprise", "Le port tourne jour et nuit", "Cacao : une année record", "Le mobile money change tout"],
	"Sport": ["Les Lionnes en finale", "Le petit club qui bat les grands", "Un champion né dans le quartier", "Le stade rouvre ses portes", "Marathon : dix mille au départ"],
	"Société": ["Un village construit seul son pont", "Le taxi le plus aimé de la ville", "Des livres pour chaque école", "Le marché de nuit fait revivre le centre", "Ils replantent la forêt"],
	"Culture": ["Le festival attire la foule", "Une styliste d'ici défile à Paris", "Le retour du grand orchestre", "Un film local bat des records", "Les masques racontent"],
	"Santé": ["Un hôpital mobile dans les villages", "Paludisme : le vaccin arrive", "Bien manger sans se ruiner", "Les sages-femmes à l'honneur", "Eau potable : le puits qui sauve"],
	"International": ["Le sommet des chefs d'État", "La diaspora investit au pays", "Un satellite africain dans l'espace", "Les frontières s'ouvrent au commerce", "Nos médecins à l'étranger"]}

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
const INVITES := ["La ministre de la Santé", "Le capitaine de l'équipe nationale", "Une star de la chanson", "Le chef le plus connu du pays", "Une astronaute", "Un grand écrivain", "La championne du 100 mètres"]
const ANNONCEURS := ["Baobab Telecom", "Soleil Boissons", "La Banque du Fleuve", "Taxi Rapide", "Karité Beauté", "Les Riz du Delta", "Moto Savane", "Cimenterie du Port"]
const ALERTES := ["Un gros orage bloque la ville", "Un incendie au grand marché", "Visite surprise d'un président", "Un éléphant se promène sur l'autoroute", "Panne d'électricité dans tout le pays", "Un footballeur du pays signe à Madrid"]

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
	["programmes", 4, "Programme 4 émissions dans la journée", 120000, "emissions"], ["equipe:realisateur", 1, "Recrute un réalisateur", 100000, "regie"], ["sponsors", 1, "Signe un contrat avec un sponsor", 100000, "accueil"],
	["niveau:camera", 2, "Une caméra du studio au niveau 2", 120000, "studio"], ["equipe:reporter", 4, "Une équipe de 4 reporters", 180000, "redaction"], ["niveau:plateau", 2, "La table du journal au niveau 2", 180000, "studio"],
	["meubles:camera_q", 1, "Pose une caméra au studio des quiz", 90000, "quiz"], ["quiz", 1, "Présente ton premier quiz", 120000, "quiz"], ["niveau:camion", 2, "Un camion de livraison au niveau 2", 150000, "parking"],
	["audience", 40000, "Atteins 40 000 téléspectateurs", 250000, "studio"], ["rang", 1, "Deviens « Studio régional »", 400000, "studio"], ["meubles:serveur", 2, "Installe 2 serveurs", 250000, "technique"],
	["equipe:commercial", 1, "Recrute un commercial", 200000, "reunion"], ["marches", 6, "Termine 6 marchés", 300000, "redaction"], ["abonnes", 500, "500 abonnés sur le site", 250000, "archives"],
	["equipe:agent", 1, "Recrute un agent d'entretien", 150000, "stockage"], ["meubles:gradin", 1, "Accueille du public aux émissions", 250000, "emissions"], ["niveau:camera", 3, "Une caméra professionnelle (niveau 3)", 350000, "studio"],
	["audience", 120000, "Atteins 120 000 téléspectateurs", 500000, "studio"], ["rang", 2, "Deviens « Chaîne reconnue »", 1000000, "studio"], ["journaux", 20000, "Vends 20 000 journaux papier", 700000, "imprimerie"],
	["niveau:debat", 3, "La table des débats au niveau 3", 600000, "emissions"], ["abonnes", 5000, "5 000 abonnés sur le site", 800000, "archives"], ["meubles:camionnette", 3, "3 véhicules de reportage", 700000, "parking"],
	["niveau:plateau", 4, "Une table du journal Premium (niveau 4)", 1500000, "studio"], ["audience", 400000, "Atteins 400 000 téléspectateurs", 2000000, "studio"], ["rang", 3, "Deviens un « Groupe média »", 3000000, "studio"]]

const PRENOMS_F := ["Awa", "Fatou", "Aminata", "Mariam", "Aïcha", "Grace", "Nadia", "Esther", "Kadi", "Rokia", "Bintou", "Safi", "Naomi", "Ruth", "Salimata", "Adjoa", "Chantal", "Inès"]
const PRENOMS_H := ["Moussa", "Ibrahim", "Kofi", "Seydou", "Jean", "Oumar", "Yao", "Karim", "Paul", "Issa", "Alassane", "Koffi", "Boubacar", "Samuel", "Cheikh", "Didier", "Idriss", "Marc"]
const NOMS := ["Traoré", "Diallo", "Koné", "Mensah", "Ouattara", "Ndiaye", "Kouassi", "Camara", "Bamba", "Sow", "Adjei", "Touré", "Keita", "Mbaye", "Cissé", "Okoro", "Zongo", "Sylla", "Fofana", "Sarr"]


static func modele(m: String) -> String:
	return MEUBLES[m].get("modele", m)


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
