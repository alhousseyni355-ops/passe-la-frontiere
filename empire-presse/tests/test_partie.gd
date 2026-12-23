extends Node
## Vérifie la logique et l'équilibre : un robot joue 25 jours, plusieurs fois.
## Lancer : godot --headless --path . res://tests/Test.tscn

var erreurs := 0

func verifie(ok: bool, texte: String) -> void:
	if not ok:
		erreurs += 1
		print("  ÉCHEC : ", texte)


func _ready() -> void:
	Partie.fichier = "user://essai_regles.sav"
	Partie.set_process(false)
	_regles()
	for style in ["passif", "moyen", "bon"]:
		var fins := []
		for g in 6:
			fins.append(_jouer(style, g + 1))
		print(style, " -> ", fins)
	print("RÉSULTAT : ", "tout est bon" if erreurs == 0 else "%d erreur(s)" % erreurs)
	get_tree().quit(1 if erreurs else 0)


func _minutes(n: int) -> void:
	for i in n:
		Partie.avancer_minute()
		if Partie.en_attente:
			Partie.choisir(Donnees.DILEMMES[0].choix[0])


func _regles() -> void:
	Partie.nouvelle_partie(7)
	var d: Dictionary = Partie.d
	verifie(d.journalistes.size() == 3, "3 journalistes au départ")
	verifie(d.journalistes[0].etat == "maison", "personne avant 7h")
	verifie(not Partie.envoyer(d.journalistes[0].id, d.sujets[0].id), "pas de mission avant 7h")
	_minutes(10)
	verifie(d.minute == Donnees.ARRIVEE and d.journalistes[0].etat == "libre", "arrivée à 7h")
	verifie(Partie.envoyer(d.journalistes[0].id, d.sujets[0].id), "mission acceptée")
	verifie(d.journalistes[0].etat == "mission", "en mission")
	verifie(Partie.reunion("Sport"), "réunion")
	verifie(not Partie.reunion("Sport"), "une seule réunion par jour")
	_minutes(149)
	verifie(d.minute == 9 * 60 + 29 and not d.resultats.has("matin"), "pas de JT avant 9h30")
	_minutes(1)
	verifie(d.resultats.has("matin"), "JT diffusé à 9h30")
	_minutes(150)
	verifie(d.resultats.has("midi"), "JT diffusé à midi")
	verifie(d.reportages.size() >= 1, "le reportage est revenu")
	Partie.remplir("soir")
	verifie(d.grille.soir.reportages[0] >= 0, "remplissage automatique")
	Partie.signer(d.offres[0].id)
	Partie.placer_pub("soir", d.contrats[0].id)
	_minutes(7 * 60)
	verifie(d.resultats.has("soir") and not d.resultats.soir.vide, "JT de 19h diffusé")
	_minutes(3 * 60)
	verifie(d.minute == Donnees.DESCENTE, "il est 22h")
	for j in d.journalistes:
		verifie(j.etat in ["maison", "mission_nuit"], "tout le monde est parti à 22h")
	verifie(d.depenses.get("Salaires", 0) > 0, "salaires payés")
	_minutes(2 * 60)
	verifie(d.jour == 2 and d.minute == 0, "minuit : jour 2")
	verifie(d.comptes_hier.depenses.get("Salaires", 0) > 0 and d.depenses.is_empty(), "comptes remis à zéro à minuit")
	verifie(Partie.sauvegarde_existe(), "sauvegarde à minuit")
	verifie(d.comptes_hier.recettes.get("Accueil", 0) > 0, "l'accueil rapporte")
	verifie(d.comptes_hier.depenses.Salaires == Partie.total_salaires(), "salaires = somme des services")
	var argent: float = d.argent
	verifie(Partie.charger() and Partie.d.argent == argent and Partie.d.jour == 2, "chargement")
	verifie(Partie.absence.is_empty(), "rien gagné si on revient tout de suite")
	# Absence de 3 heures
	Partie.d.quitte -= 3.0 * 3600.0
	var f := FileAccess.open(Partie.fichier, FileAccess.WRITE)
	f.store_var(Partie.d)
	f.close()
	verifie(Partie.charger() and Partie.d.argent > argent and Partie.absence.clients > 5, "gains pendant l'absence")
	# Embauches
	d = Partie.d
	verifie(not Partie.embaucher("accueil"), "pas d'embauche la nuit")
	_minutes(8 * 60)
	var avant := Partie.salaires("accueil")
	verifie(Partie.embaucher("accueil") and Partie.salaires("accueil") == avant + Donnees.SALLES.accueil.salaire, "embauche et salaire")
	verifie(not Partie.embaucher("accueil"), "pas plus que le nombre de places")
	Partie.reduire("accueil")
	Partie.reduire("accueil")
	verifie(d.effectifs.accueil == 1, "au moins une personne à l'accueil")


func _jouer(style: String, graine: int) -> String:
	Partie.nouvelle_partie(graine)
	var perdu := [false]
	var fin := func(g): if not g: perdu[0] = true
	Partie.partie_finie.connect(fin)
	var victoire := 0
	while Partie.d.jour <= 25 and not perdu[0]:
		_minutes(15)
		var d: Dictionary = Partie.d
		if d.gagne and victoire == 0:
			victoire = d.jour
		if style == "passif" or d.minute < 420 or d.minute >= 1300:
			continue
		if style == "bon" and not d.reunion_faite and d.minute >= 420:
			Partie.reunion(d.sujets[0].theme if d.sujets.size() else "Sport")
		for j in d.journalistes:
			if j.etat == "libre" and d.sujets.size() and (style == "bon" or randf() < 0.35):
				var s = d.sujets[0]
				if style == "bon":
					for x in d.sujets:
						if x.potentiel > s.potentiel:
							s = x
				Partie.envoyer(j.id, s.id)
		if style == "bon" and d.verif.is_empty():
			for r in d.reportages:
				if not r.verifie and r.passages == 0:
					Partie.verifier(r.id)
					break
		while d.contrats.size() < 3 and d.offres.size():
			Partie.signer(d.offres[0].id if style == "moyen" else d.offres[mini(1, d.offres.size() - 1)].id)
		for cle in Donnees.ORDRE_EDITIONS:
			if d.minute <= Donnees.EDITIONS[cle].heure and Donnees.EDITIONS[cle].heure - d.minute <= 30:
				Partie.remplir(cle)
				if cle == "journal":
					while d.tirage < Partie.demande_journal(Partie.attrait("journal")) * 0.8 and d.tirage < 20000:
						Partie.changer_tirage(1)
					while d.tirage > Partie.demande_journal(Partie.attrait("journal")) * 1.3 and d.tirage > 500:
						Partie.changer_tirage(-1)
		if d.materiel < 60 and d.argent > 200000:
			Partie.entretenir()
		if style == "bon":
			for s in ["technique", "studio", "journalistes", "redaction", "accueil", "reunion", "pause", "nettoyage"]:
				if d.niveaux[s] < 3 and d.argent > Donnees.SALLES[s].prix[d.niveaux[s] - 1] + 450000:
					Partie.ameliorer(s)
					break
			for s in ["reunion", "accueil", "studio", "technique", "redaction", "nettoyage", "pause"]:
				if d.effectifs[s] < Partie.places(s) and d.argent > 700000:
					Partie.embaucher(s)
					break
			if d.journalistes.size() < Partie.places_journalistes() and d.candidats.size() and d.argent > 400000:
				Partie.recruter(d.candidats[0].id)
	Partie.partie_finie.disconnect(fin)
	var d: Dictionary = Partie.d
	return "%s j%d %dk rep%d" % ["PERDU" if perdu[0] else ("gagné j%d" % victoire if victoire else "en cours"), d.jour, d.argent / 1000, d.reputation]
