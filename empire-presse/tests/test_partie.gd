extends Node
## Vérifie les règles et l'équilibre : un robot joue plusieurs journées.
## Lancer : godot --headless --path . res://tests/Test.tscn

var erreurs := 0


func verifie(ok: bool, texte: String) -> void:
	if not ok:
		erreurs += 1
		print("  ÉCHEC : ", texte)


func _ready() -> void:
	Partie.fichier = "user://essai_regles.sav"
	Partie.set_process(false)
	_plan()
	_regles()
	_absence()
	var a := OS.get_cmdline_user_args()
	for style in (["passif", "joueur"] if a.is_empty() else a):
		for g in (0 if style == "rien" else 2):
			_jouer(style, g + 1, 30 if style == "joueur" else 12)
	print("RÈGLES : ", "tout est bon" if erreurs == 0 else "%d erreur(s)" % erreurs)
	get_tree().quit(1 if erreurs else 0)


func _minutes(n: int) -> void:
	for i in n:
		Partie.avancer()


## Chaque salle, chaque place et chaque mission citent des choses qui existent.
func _plan() -> void:
	for cle in Donnees.SALLES:
		var s: Dictionary = Donnees.SALLES[cle]
		for p in s.places:
			verifie(Donnees.MEUBLES.has(p[0]), "%s : meuble inconnu %s" % [cle, p[0]])
			verifie(p[1] >= 0.0 and p[2] >= 0.0 and p[1] <= s.zone.size.x and p[2] <= s.zone.size.y, "%s : %s hors de la salle" % [cle, p[0]])
	for m in Donnees.MEUBLES:
		var i: Dictionary = Donnees.MEUBLES[m]
		if i.has("metier"):
			verifie(Donnees.METIERS.has(i.metier), "métier inconnu : " + i.metier)
		for e in i.effets:
			verifie(Donnees.EFFETS.has(e) and i.effets[e].size() == 4, "effet inconnu : " + e)
			for k in 3:
				verifie(absf(i.effets[e][k + 1]) > absf(i.effets[e][k]), "%s : le niveau %d n'apporte rien" % [m, k + 2])
	Partie.nouvelle_partie(1)
	for m in Donnees.TUTO + Donnees.MISSIONS:
		verifie(m[4] == "" or Donnees.SALLES.has(m[4]), "mission : salle inconnue " + m[4])
		var b: String = m[0].get_slice(":", 1) if ":" in m[0] else ""
		verifie(b == "" or Donnees.MEUBLES.has(b) or Donnees.METIERS.has(b) or Donnees.SALLES.has(b), "mission : but inconnu " + m[0])
	for e in Donnees.EMISSIONS:
		var b: String = Donnees.EMISSIONS[e].besoin
		verifie(b == "" or Donnees.MEUBLES.has(b.get_slice(":", 0)), "émission : besoin inconnu " + b)


func _regles() -> void:
	Partie.nouvelle_partie(1)
	var d: Dictionary = Partie.d
	verifie(d.equipe.size() == 5, "5 personnes au départ")
	verifie(Partie.postes_libres("redaction").is_empty(), "aucun poste libre au départ")
	# Construire
	d.tuto = 9
	var argent: float = d.argent
	var p := Partie.prix_meuble("redaction:1")
	verifie(Partie.construire("redaction:1"), "construire un bureau")
	verifie(is_equal_approx(d.argent, argent - p), "le bureau est payé")
	verifie(Partie.postes_libres("redaction") == ["redaction:1"], "un poste à pourvoir")
	verifie(Partie.construire("redaction:1") and Partie.niveau("redaction:1") == 2, "améliorer au niveau 2")
	d.argent = 1e9
	verifie(not Partie.ouvrir_salle("imprimerie"), "l'imprimerie demande un rang")
	Partie.construire("redaction:1")
	verifie(Partie.niveau("redaction:1") == 2, "le niveau 3 demande un rang")
	d.rep = 80.0
	verifie(Partie.construire("redaction:1") and Partie.construire("redaction:1") and not Partie.construire("redaction:1"), "niveau 4 au maximum")
	# Recruter, former, licencier
	verifie(Partie.candidats("journaliste").size() == 3, "3 candidats")
	verifie(Partie.embaucher("journaliste", 1, "redaction:1"), "recruter")
	verifie(not Partie.embaucher("journaliste", 1, "redaction:1"), "pas deux personnes sur un bureau")
	var e: Dictionary = d.equipe.back()
	var talent: float = e.talent
	verifie(Partie.former(e.id) and e.talent > talent, "former")
	verifie(Partie.efficacite(e) > 0.5, "efficacité")
	Partie.licencier(e.id)
	verifie(Partie.employe(e.id) == null, "licencier")
	# Une journée complète
	Partie.nouvelle_partie(2)
	d = Partie.d
	while d.minute < 9 * 60 + 31:
		Partie.avancer()
	verifie(Partie.programme(d.minute).genre == "jt", "le journal de 9h30")
	verifie(d.sujet >= 0, "un sujet du jour est choisi à 8h30")
	while d.minute < 22 * 60:
		Partie.avancer()
	verifie(int(d.compteurs.jt) == 3, "3 journaux dans la journée (%s)" % d.compteurs.jt)
	verifie(d.equipe.all(func(x): return x.etat == "maison"), "tout le monde rentre à 22h")
	verifie(d.depenses.has("Salaires") and d.depenses.has("Électricité") and d.depenses.has("Internet") and d.depenses.has("Entretien"), "les charges sont payées")
	verifie(d.histo.size() == 1, "le bilan du jour est gardé")
	print("  premier jour : +%s  -%s  record %d  réputation %.1f" % [Donnees.francs(d.histo[0].r), Donnees.francs(d.histo[0].p), d.record, d.rep])
	_minutes(8 * 60 + 5)
	verifie(d.jour == 2 and d.equipe.all(func(x): return x.etat != "maison"), "tout le monde revient à 6h")
	# Jamais de défaite : la caisse vide est remise à flot
	d.argent = -900000.0
	_minutes(1440)
	verifie(d.argent > 0.0, "l'aide relance la caisse")
	# Occasions
	d.tuto = 9
	for g in Donnees.OCCASIONS:
		while d.minute < 600 or d.minute > 1100:
			Partie.avancer()
		d.occasions = []
		d.argent = 1e7
		Partie.proposer(g)
		verifie(d.occasions.size() == 1 and Partie.accepter(d.occasions[0].id) and d.occasions.is_empty(), "occasion : " + g)
	verifie(d.sponsors.size() == 1 and d.commandes.size() == 1 and d.invite != "", "sponsor, commande et invité enregistrés")
	_minutes(400)
	verifie(d.commandes.is_empty() and d.compteurs.commandes >= 1, "la commande est livrée et payée")
	# Panne et réparation
	d.pannes["studio:1"] = Partie.temps() + 500
	Partie._calculer()
	var panne: float = Partie.s.image
	verifie(Partie.reparer("studio:1") and Partie.s.image > panne, "réparer rend la note du studio")
	# Grille
	Partie.programmer(0, "variete")
	verifie(d.grille[0] == "rediffusion", "une émission qui demande du matériel est refusée")
	Partie.programmer(0, "debat")
	verifie(d.grille[0] == "debat" and Partie.programme(460).nom == "Débat", "programmer une émission")
	# Missions
	d.missions = [["salle:studio", 1, "x", 5000, "studio"], ["rang", 9, "y", 1, "studio"], ["rang", 9, "y", 1, "studio"]]
	argent = d.argent
	verifie(Partie.recuperer(0) and d.argent > argent and d.missions.size() == 3 and not Partie.recuperer(0), "mission récompensée puis remplacée")
	verifie(Donnees.francs(1234567) == "1\u00a0234\u00a0567\u00a0F" and Donnees.nombre(-1500) == "-1\u00a0500" and Donnees.court(1250000) == "1,25 M", "écriture des montants")


func _absence() -> void:
	Partie.nouvelle_partie(3)
	Partie.sauvegarder()
	var d: Dictionary = Partie.d
	var j: int = d.jour * 1440 + d.minute
	Partie.simuler_absence(3600 * 9)
	verifie(Partie.temps() - j == 1440, "2 heures d'absence au plus : une journée de jeu")
	verifie(Partie.absence.recettes > 0 and Partie.absence.depenses > 0, "recettes et dépenses pendant l'absence")
	verifie(absf(Partie.absence.solde - (Partie.absence.recettes - Partie.absence.depenses)) < 2.0, "solde = recettes - dépenses")
	# Horloge du téléphone reculée puis avancée : rien à gagner
	d.sauve = int(Time.get_unix_time_from_system())
	d.heure_max = d.sauve + 5000
	var argent: float = d.argent
	Partie._retour()
	verifie(Partie.absence.is_empty() and d.argent == argent, "changer l'horloge ne rapporte rien")
	# Sauvegarde et chargement
	d.argent = 777.0
	Partie.sauvegarder()
	Partie.d = {}
	verifie(Partie.charger() and Partie.d.argent == 777.0, "sauvegarde relue")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Partie.fichier))
	verifie(not Partie.charger(), "pas de sauvegarde : nouvelle partie")


## Un robot joue. "passif" ne touche à rien ; "joueur" achète, recrute et programme, avec quelques secondes entre deux gestes.
func _jouer(style: String, graine: int, jours: int) -> void:
	Partie.nouvelle_partie(graine)
	var d: Dictionary = Partie.d
	var gestes := 0
	var suivi := []
	while d.jour <= jours:
		Partie.avancer()
		if style == "joueur" and d.minute % 25 == 0 and Partie.est_ouvert():
			gestes += 1 if _geste() else 0
		if d.minute == 1330:
			if d.jour in [1, 2, 3, 5, 8, 12, 16, 20, 25, 30]:
				var h: Dictionary = d.histo.back()
				suivi.append("j%d r%.0f net %dk caisse %dk aud %dk niv %d eq %d" % [d.jour, d.rep, h.net / 1000, d.argent / 1000, d.pic / 1000, Partie.s.niveaux, d.equipe.size()])
	print("  ", style, " ", graine, " (", gestes, " gestes)\n    ", "\n    ".join(suivi))
	verifie(d.argent > -2000000, "la caisse ne s'effondre pas")
	if style == "joueur":
		verifie(Partie.rang() >= 2, "un joueur actif atteint « Chaîne reconnue »")
		verifie(d.salles.size() == Donnees.SALLES.size(), "toutes les salles sont ouvertes (%d)" % d.salles.size())


func _geste() -> bool:
	var d: Dictionary = Partie.d
	for i in 3:
		if Partie.recuperer(i):
			return true
	for o in d.occasions:
		if Partie.accepter(o.id):
			return true
	for id in d.pannes:
		if Partie.reparer(id):
			return true
	for c in 6:
		if d.grille[c] == "rediffusion":
			for e in ["debat", "culture", "education", "economie"].slice(c % 3):
				if d.argent > 200000 and Partie.peut_programmer(e):
					Partie.programmer(c, e)
					return true
	for cle in d.salles:
		for id in Partie.postes_libres(cle):
			var m := Partie.metier_de(id)
			if d.argent > Partie.prix_embauche(Partie.candidats(m)[1]) * 3 and Partie.embaucher(m, 1, id):
				return true
	# Le moins cher d'abord : salle, meuble ou amélioration
	var mieux := ""
	var prix := 1e12
	for cle in Donnees.SALLES:
		if not Partie.ouverte(cle):
			if Partie.rang() >= Donnees.SALLES[cle].rang and Donnees.SALLES[cle].prix * 0.5 < prix:
				mieux = cle
				prix = Donnees.SALLES[cle].prix * 0.5
			continue
		for i in Donnees.SALLES[cle].places.size():
			var id := "%s:%d" % [cle, i]
			var p := Partie.prix_meuble(id)
			if p > 0 and Partie.rang() >= Partie.rang_meuble(id) and p < prix:
				mieux = id
				prix = p
	if mieux == "" or d.argent < 120000:
		return false
	return Partie.construire(mieux) if ":" in mieux else Partie.ouvrir_salle(mieux)
