class_name Donnees
extends RefCounted
## Tout ce qui se règle facilement : horaires, prix, salles, textes.
## Change une valeur ici et le jeu suit, sans toucher au reste du code.

# --- Horaires (en minutes depuis minuit) ---
const ARRIVEE := 7 * 60            # 07h00 : le personnel arrive
const BOUCLAGE := 21 * 60          # 21h00 : le journal papier part à l'imprimerie
const DESCENTE := 22 * 60          # 22h00 : tout le monde rentre à la maison
const VENTE_JOURNAL := 6 * 60      # 06h00 : le journal papier est vendu

# --- Les éditions. "marche" = nombre de personnes devant la télé à cette heure ---
const EDITIONS := {
	"matin": {"nom": "JT de 9h30", "heure": 9 * 60 + 30, "marche": 320000, "places": 3,
		"public": {"Jeunes": 0.1, "Familles": 0.3, "Actifs": 0.1, "Seniors": 0.5}},
	"midi": {"nom": "JT de midi", "heure": 12 * 60, "marche": 560000, "places": 3,
		"public": {"Jeunes": 0.3, "Familles": 0.2, "Actifs": 0.35, "Seniors": 0.15}},
	"soir": {"nom": "JT de 19h", "heure": 19 * 60, "marche": 1000000, "places": 3,
		"public": {"Jeunes": 0.15, "Familles": 0.35, "Actifs": 0.3, "Seniors": 0.2}},
	"journal": {"nom": "Journal papier", "heure": BOUCLAGE, "marche": 0, "places": 4,
		"public": {"Jeunes": 0.1, "Familles": 0.15, "Actifs": 0.4, "Seniors": 0.35}},
}
const ORDRE_EDITIONS := ["matin", "midi", "soir", "journal"]
const POIDS_PLACES := {3: [0.5, 0.3, 0.2], 4: [0.45, 0.25, 0.17, 0.13]}
const DUREE_JT := 25               # minutes à l'antenne

# --- Thèmes et goûts du public (1.0 = neutre) ---
const THEMES := ["Politique", "Économie", "Sport", "Société", "Culture", "Faits divers", "International", "Santé"]
const COULEURS_THEMES := {
	"Politique": Color("3457d5"), "Économie": Color("0f8a5f"), "Sport": Color("e0641c"), "Société": Color("8a4fc4"),
	"Culture": Color("c93a86"), "Faits divers": Color("c0272d"), "International": Color("16809c"), "Santé": Color("5a8f1d"),
}
const GOUTS := {
	"Jeunes": {"Politique": 0.6, "Économie": 0.7, "Sport": 1.5, "Société": 1.1, "Culture": 1.5, "Faits divers": 1.0, "International": 0.8, "Santé": 0.7},
	"Familles": {"Politique": 0.8, "Économie": 0.9, "Sport": 1.0, "Société": 1.4, "Culture": 1.0, "Faits divers": 1.2, "International": 0.7, "Santé": 1.4},
	"Actifs": {"Politique": 1.3, "Économie": 1.5, "Sport": 1.1, "Société": 0.9, "Culture": 0.7, "Faits divers": 0.8, "International": 1.3, "Santé": 0.8},
	"Seniors": {"Politique": 1.4, "Économie": 0.9, "Sport": 0.7, "Société": 1.1, "Culture": 0.9, "Faits divers": 1.2, "International": 1.1, "Santé": 1.5},
}

# --- Argent (en francs CFA) ---
const MONNAIE := "F"
const ARGENT_DEPART := 1500000
const PRIX_JOURNAL := 250
const COUT_IMPRESSION := 100
const TIRAGES := [500, 1000, 2000, 3000, 5000, 8000, 12000, 20000]
const COUT_PRIME := 25000
const COUT_ENTRETIEN := 60000
const FAILLITE := -500000          # sous ce montant à minuit, 2 soirs de suite : faillite

# --- Les 8 salles et leur service.
# "effet" : ce que donnent les travaux. "metier" : le poste à pourvoir dans cette salle.
# "places" : nombre d'employés possible au niveau 1, 2 et 3. "salaire" : par jour et par employé.
const SALLES := {
	"accueil": {"nom": "Accueil", "couleur": Color("e8b04a"), "prix": [350000, 900000],
		"effet": "Les annonceurs paient mieux et proposent plus de contrats.",
		"metier": "Hôte d'accueil", "metiers": "Hôtes d'accueil", "salaire": 14000, "places": [2, 3, 4], "role": "Reçoit le public : petites annonces et abonnements."},
	"journalistes": {"nom": "Salle des journalistes", "couleur": Color("8fbf87"), "prix": [450000, 1200000],
		"effet": "Plus de bureaux : 3, puis 5, puis 7 journalistes.",
		"metier": "Journaliste", "metiers": "Journalistes", "salaire": 0, "places": [3, 5, 7], "role": "Partent sur le terrain et rapportent les reportages."},
	"redaction": {"nom": "Salle de rédaction", "couleur": Color("cf8f8f"), "prix": [350000, 900000],
		"effet": "Les informations sont vérifiées plus vite, le journal papier plaît plus.",
		"metier": "Correcteur", "metiers": "Correcteurs", "salaire": 16000, "places": [1, 2, 3], "role": "Vérifient plus vite et soignent le journal papier."},
	"studio": {"nom": "Studio", "couleur": Color("3f6fc4"), "prix": [600000, 1600000],
		"effet": "Le journal télévisé attire plus de téléspectateurs.",
		"metier": "Cadreur", "metiers": "Cadreurs", "salaire": 18000, "places": [1, 2, 3], "role": "Filment le JT. Plus de caméras, plus d'audience."},
	"technique": {"nom": "Salle technique", "couleur": Color("5a6b86"), "prix": [600000, 1600000],
		"effet": "Antenne plus puissante : plus de foyers reçoivent la chaîne, moins de pannes.",
		"metier": "Technicien", "metiers": "Techniciens", "salaire": 22000, "places": [1, 2, 3], "role": "Gardent le matériel en forme et le signal clair."},
	"reunion": {"nom": "Salle de réunion", "couleur": Color("7f93c9"), "prix": [300000, 750000],
		"effet": "La réunion du jour améliore davantage les reportages.",
		"metier": "Commercial", "metiers": "Commerciaux", "salaire": 20000, "places": [1, 2, 3], "role": "Négocient : les pubs rapportent 7 % de plus chacun."},
	"pause": {"nom": "Salle de pause", "couleur": Color("e58f65"), "prix": [250000, 650000],
		"effet": "Les journalistes fatigués récupèrent plus vite.",
		"metier": "Cuisinier", "metiers": "Cuisiniers", "salaire": 11000, "places": [1, 1, 2], "role": "De bons repas : énergie et moral remontent."},
	"nettoyage": {"nom": "Salle de nettoyage", "couleur": Color("5fb7c9"), "prix": [200000, 550000],
		"effet": "L'immeuble se nettoie plus vite, l'équipe garde le moral.",
		"metier": "Agent de nettoyage", "metiers": "Agents de nettoyage", "salaire": 12000, "places": [1, 2, 3], "role": "Gardent les bureaux propres, donc le moral haut."},
}
const EFFECTIFS_DEPART := {"accueil": 1, "redaction": 0, "studio": 1, "technique": 1, "reunion": 0, "pause": 0, "nettoyage": 1}
const POSTE_RECETTE := {"studio": "Publicité", "redaction": "Journal papier", "accueil": "Accueil"}   # quel service fait rentrer quel argent
const PRIX_ANNONCE := 1500         # ce que paie en moyenne un visiteur à l'accueil
const BUREAUX := [3, 5, 7]
const PORTEE := [0.6, 0.85, 1.1]

# --- Postes toujours occupés (salaire par jour). Les autres employés se recrutent dans « Gestion » ---
const PERSONNEL := {
	"chef": {"nom": "Mme Diallo", "role": "Rédactrice en chef", "salaire": 32000, "femme": true, "salle": "redaction"},
	"presentateur": {"nom": "Inès", "role": "Présentatrice", "salaire": 34000, "femme": true, "salle": "studio"},
	"stagiaire1": {"nom": "Awa", "role": "Stagiaire", "salaire": 4000, "femme": true, "salle": "journalistes"},
	"stagiaire2": {"nom": "Karim", "role": "Stagiaire", "salaire": 4000, "femme": false, "salle": "journalistes"},
}
const PRENOMS_F := ["Fatou", "Aminata", "Claire", "Mariam", "Nadia", "Sophie", "Kadi", "Léa", "Rokia", "Yasmine", "Grace", "Hawa"]
const PRENOMS_H := ["Ibrahim", "Lucas", "Oumar", "Yann", "Seydou", "Malik", "Hugo", "Bakary", "Samir", "Éric", "Issa", "David"]
const NOMS := ["Traoré", "Martin", "Koné", "Benali", "Sow", "Dubois", "Camara", "Haddad", "Ndiaye", "Laurent", "Keïta", "Mensah", "Sanogo", "Petit"]

# --- Chaînes concurrentes ---
const RIVAUX := [
	{"nom": "Canal Flash", "force": 0.42, "progres": 0.010},
	{"nom": "Info Libre", "force": 0.34, "progres": 0.013},
]

# --- Annonceurs (marques inventées) ---
const MARQUES := ["Savon Belair", "Téléphones Zuma", "Riz Doré", "Banque Horizon", "Jus Kali", "Garage Express", "Assurances Baobab",
	"Marché Plus", "Café Matinal", "Transport Sahel", "École Avenir", "Pharmacie du Pont", "Tissus Royale", "Énergie Soleil"]

# --- Sujets par thème (tout est fictif) ---
const SUJETS := {
	"Politique": ["Le maire présente son budget devant une salle comble", "Débat tendu sur la nouvelle loi des transports", "Un conseiller municipal démissionne en pleine séance",
		"Les habitants réclament une réunion publique", "Le gouvernement promet 200 nouvelles écoles", "Une enquête s'ouvre sur un marché public", "Les jeunes élus veulent changer les règles", "Le vote de la réforme est reporté"],
	"Économie": ["Le prix du riz repart à la hausse", "Une usine va créer 300 emplois", "Les commerçants du grand marché ferment boutique", "Le carburant manque dans les stations",
		"Une jeune entreprise lève des millions", "La récolte de coton bat un record", "Les petits crédits changent la vie des artisans", "La banque du quartier baisse ses taux"],
	"Sport": ["L'équipe locale renverse le match à la 90e minute", "Une boxeuse de 19 ans devient championne", "Le stade rouvre après deux ans de travaux", "Le sélectionneur dévoile une liste surprise",
		"Finale des quartiers : le terrain était plein", "Un marathonien court pour son village", "Transfert record pour un attaquant de 20 ans", "Le club de basket sauvé par ses supporters"],
	"Société": ["Une cantine gratuite nourrit 400 élèves", "Le quartier s'organise contre les coupures d'eau", "Logement : des familles attendent depuis des mois", "Une institutrice enseigne sous un arbre depuis dix ans",
		"Les taxis-motos demandent un statut", "Un village construit seul son pont", "Rentrée scolaire : les classes débordent", "Des voisins ouvrent une bibliothèque de rue"],
	"Culture": ["Le festival de musique attire 30 000 personnes", "Un film local sélectionné à l'étranger", "Une peintre redonne vie aux murs de la ville", "Le musée retrouve une statue disparue",
		"Un conteur de 80 ans remplit les salles", "La mode locale défile dans la rue", "Un jeune rappeur casse les compteurs", "Le vieux cinéma rouvre ses portes"],
	"Faits divers": ["Un incendie maîtrisé au marché central", "Un voleur rend le sac et laisse une lettre", "Le bus tombe en panne au milieu du pont", "Une lionne aperçue près de la route",
		"Un trésor découvert sous une maison", "Mystère : les lampadaires s'éteignent chaque soir", "Un bébé naît dans un taxi", "La crue surprend tout un quartier"],
	"International": ["Sommet des pays voisins sur l'eau du fleuve", "Un accord commercial signé après dix ans", "Un satellite lancé avec succès", "La frontière rouvre après des négociations",
		"Tempête historique de l'autre côté de l'océan", "Des étudiants du monde entier en visite", "Un traité pour protéger les forêts", "Le tour du monde d'une navigatrice"],
	"Santé": ["Un hôpital de jour ouvre ses portes", "Campagne de vaccination dans 50 villages", "Les médecins alertent sur le manque de sommeil", "Une plante locale étudiée par des chercheurs",
		"Paludisme : les moustiquaires arrivent enfin", "Des sages-femmes à moto sauvent des vies", "Le don de sang en forte baisse", "Une application aide à trouver un médecin"],
}

# --- Dilemmes : un choix à faire. Effets possibles : argent, reputation, moral, risque (procès) ---
const DILEMMES := [
	{"titre": "Appel d'un puissant", "texte": "Un homme d'affaires offre 300 000 F pour que tu enterres une enquête sur lui.",
		"choix": [{"nom": "Refuser et publier", "effets": {"reputation": 4, "moral": 6}, "suite": "Le public salue ton indépendance."},
			{"nom": "Accepter l'argent", "effets": {"argent": 300000, "reputation": -7, "moral": -10}, "suite": "L'argent est là, mais la rédaction le sait."}]},
	{"titre": "Une source anonyme", "texte": "Un inconnu propose des documents secrets pour 120 000 F. Impossible de savoir s'ils sont vrais.",
		"choix": [{"nom": "Acheter et vérifier", "effets": {"argent": -120000, "scoop": 1}, "suite": "Tu obtiens un dossier solide, prêt à diffuser."},
			{"nom": "Laisser tomber", "effets": {}, "suite": "Prudence. Un concurrent s'en occupera peut-être."}]},
	{"titre": "Grève en vue", "texte": "L'équipe se plaint des longues journées et demande un geste.",
		"choix": [{"nom": "Offrir un repas à tous (50 000 F)", "effets": {"argent": -50000, "moral": 16}, "suite": "Grand sourire dans la salle de pause."},
			{"nom": "Refuser", "effets": {"moral": -14}, "suite": "L'ambiance devient lourde."}]},
	{"titre": "Erreur à l'antenne", "texte": "Un nom a été mal écrit dans un reportage. La personne concernée appelle, furieuse.",
		"choix": [{"nom": "Publier un rectificatif", "effets": {"reputation": 2}, "suite": "Reconnaître une erreur inspire confiance."},
			{"nom": "Ne rien dire", "effets": {"reputation": -3}, "suite": "Le public remarque ton silence."}]},
	{"titre": "Visite d'une école", "texte": "Trente élèves aimeraient visiter le studio aujourd'hui.",
		"choix": [{"nom": "Les accueillir", "effets": {"reputation": 3, "proprete": -15}, "suite": "Les enfants sont ravis. Le sol du hall un peu moins."},
			{"nom": "Reporter la visite", "effets": {}, "suite": "L'école rappellera le mois prochain."}]},
	{"titre": "Caméra en promotion", "texte": "Un vendeur propose une caméra presque neuve à 150 000 F.",
		"choix": [{"nom": "L'acheter", "effets": {"argent": -150000, "materiel": 45}, "suite": "L'image est bien plus belle."},
			{"nom": "Non merci", "effets": {}, "suite": "Le matériel actuel fera l'affaire."}]},
	{"titre": "Photo volée", "texte": "Un photographe propose une image privée d'une célébrité. Elle ferait vendre, mais elle a été prise sans accord.",
		"choix": [{"nom": "Refuser la photo", "effets": {"reputation": 3}, "suite": "Le respect de la vie privée, c'est ta ligne."},
			{"nom": "La publier", "effets": {"argent": 180000, "reputation": -6}, "suite": "Beaucoup de ventes, beaucoup de critiques."}]},
]

const JOURS := ["Lundi", "Mardi", "Mercredi", "Jeudi", "Vendredi", "Samedi", "Dimanche"]


static func heure(m: int) -> String:
	return "%02d:%02d" % [int(m / 60.0) % 24, m % 60]


## 1250000 -> "1 250 000"
static func nombre(n: float) -> String:
	var s := str(absi(int(round(n))))
	var r := ""
	while s.length() > 3:
		r = " " + s.right(3) + r
		s = s.left(s.length() - 3)
	return ("-" if n < -0.5 else "") + s + r


static func francs(n: float) -> String:
	return nombre(n) + " " + MONNAIE
