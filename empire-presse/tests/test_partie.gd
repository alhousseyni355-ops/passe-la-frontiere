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
	Donnees.ESSAI = false              # l'équilibre se vérifie avec le vrai budget
	_plan()
	_regles()
	_emissions()
	_absence()
	var a := OS.get_cmdline_user_args()
	for q in (["passif:1", "passif:2", "joueur:1", "joueur:2"] if a.is_empty() else a):      # style:partie
		if q != "rien":
			_jouer(q.get_slice(":", 0), int(q.get_slice(":", 1)), 16 if q.begins_with("joueur") else 8)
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


## Le guide du début, fait par un joueur qui suit la main.
func _guide() -> void:
	for id in ["studio:0", "studio:1"]:
		verifie(Partie.construire(id), "guide : construire " + id)
	verifie(Partie.embaucher("journaliste", 0, "studio:0") and Partie.embaucher("cameraman", 0, "studio:1"), "guide : recruter au studio")
	verifie(Partie.construire("redaction:0") and Partie.embaucher("reporter", 0, "redaction:0"), "guide : recruter un reporter")
	verifie(Partie.guide_bloque() and Partie.rythme() == 0.0, "l'horloge attend la fin du guide")
	verifie(Partie.envoyer([Partie.reporters_libres()[0].id]), "guide : envoyer le reporter")
	verifie(not Partie.guide_bloque() and Partie.rythme() == 2.0, "ensuite, la journée dure 12 minutes")


func _jusqu_a(h: float) -> void:
	while Partie.d.minute != int(h * 60.0):
		Partie.avancer()


func _regles() -> void:
	Partie.nouvelle_partie(1)
	var d: Dictionary = Partie.d
	verifie(d.equipe.is_empty() and Partie.niveau("studio:0") == 0, "le studio et l'équipe sont vides au départ")
	for cle in Donnees.SALLES:
		if cle not in ["studio", "redaction"]:
			verifie(d.meubles.keys().any(func(id): return id.begins_with(cle + ":")), "%s : un meuble au départ" % cle)
	verifie(not Partie.jt_possible(), "pas de journal sans table ni journaliste")
	_guide()
	# Construire
	d.tuto = 9
	var argent: float = d.argent
	var p := Partie.prix_meuble("redaction:1")
	verifie(Partie.construire("redaction:1"), "construire un bureau")
	verifie(is_equal_approx(d.argent, argent - p), "le bureau est payé")
	verifie(Partie.postes_libres("redaction") == ["redaction:1"], "un poste à pourvoir")
	verifie(Partie.construire("redaction:1") and Partie.niveau("redaction:1") == 2, "améliorer au niveau 2")
	d.argent = 1e9
	Partie.construire("redaction:1")
	verifie(Partie.niveau("redaction:1") == 2, "le niveau 3 demande un rang")
	d.rep = 80.0
	verifie(Partie.construire("redaction:1") and Partie.construire("redaction:1") and not Partie.construire("redaction:1"), "niveau 4 au maximum")
	# Recruter, former, licencier
	verifie(Partie.candidats("reporter").size() == 3, "3 candidats")
	verifie(Partie.embaucher("reporter", 1, "redaction:1"), "recruter")
	verifie(not Partie.embaucher("reporter", 1, "redaction:1"), "pas deux personnes sur un bureau")
	var e: Dictionary = d.equipe.back()
	var talent: float = e.talent
	verifie(Partie.former(e.id) and e.talent > talent, "former")
	verifie(Partie.efficacite(e) > 0.5, "efficacité")
	Partie.licencier(e.id)
	verifie(Partie.employe(e.id) == null, "licencier")
	# Une journée complète
	Partie.nouvelle_partie(2)
	d = Partie.d
	_guide()
	var j: Dictionary = d.equipe[0]
	var c: Dictionary = d.equipe[1]
	var r: Dictionary = d.equipe[2]
	verifie(j.etat == "pause" and c.etat == "pause", "le matin, journaliste et caméraman sont en salle de pause")
	verifie(r.etat == "terrain", "le reporter est sur le terrain")
	argent = d.argent
	_jusqu_a(8.9)
	verifie(d.argent == argent, "l'argent ne bouge pas pendant l'heure")
	_jusqu_a(9.0)
	verifie(d.argent != argent and d.recettes.has("Publicité") and d.depenses.has("Salaires"), "à 9h, l'heure est comptée")
	_jusqu_a(9.45)
	verifie(j.etat == "poste" and c.etat == "poste", "avant le journal, ils vont au studio")
	_jusqu_a(9.5)
	verifie(Partie.programme(d.minute).genre == "jt" and d.sujet >= 0, "le journal de 9h30")
	_jusqu_a(11.4)
	verifie(Partie.programme(d.minute).genre == "jt", "à 11h24, le journal dure encore")
	verifie(r.etat == "maison" and d.reportages.size() == 1, "le reporter a donné son reportage, puis il est parti")
	_jusqu_a(11.6)
	verifie(Partie.programme(d.minute).genre != "jt", "le journal dure 2 heures")
	verifie(Partie.programme(19 * 60).genre == "jt" and Partie.programme(20 * 60 + 59).genre == "jt" and Partie.programme(21 * 60).genre != "jt", "le journal du soir : 19h -> 21h")
	_jusqu_a(16.0)
	verifie(j.etat == "pause" and c.etat == "pause", "sans rien à faire, ils sont en salle de pause")
	verifie(r.etat == "maison", "un reporter ne vient pas tout seul")
	_jusqu_a(21.99)
	verifie(int(d.compteurs.jt) == 3, "3 journaux dans la journée (%s)" % d.compteurs.jt)
	var net := Partie.net_du_jour()
	Partie.avancer()
	verifie(d.equipe.all(func(x): return x.etat == "maison"), "l'équipe rentre à 22h")
	verifie(d.histo.size() == 1 and d.histo[0].net != 0.0 and absf(d.histo[0].net - net) < 200000, "le bilan du jour est gardé")
	print("  premier jour : +%s  -%s  record %d  réputation %.1f" % [Donnees.francs(d.histo[0].r), Donnees.francs(d.histo[0].p), d.record, d.rep])
	argent = d.argent
	for i in 300:
		Partie.avancer()
		if d.argent != argent or Partie.net_du_jour() != 0.0 or d.audience != 0.0:
			verifie(false, "la nuit, tout est à zéro et la caisse ne baisse pas (%s, %s, %s, %s, %s)" % [Donnees.heure(d.minute), d.argent - argent, Partie.net_du_jour(), d.audience, d.depenses])
			break
	Partie.construire("studio:4")
	verifie(Partie.net_du_jour() == 0.0, "un achat de nuit ne fait pas baisser le compteur du jour")
	_jusqu_a(6.1)
	verifie(d.jour == 2 and j.etat == "pause" and r.etat == "maison", "à 6h : petit déjeuner pour le studio, le reporter attend qu'on l'envoie")
	# Jamais de défaite : la caisse vide est remise à flot
	d.argent = -900000.0
	_minutes(1440)
	verifie(d.argent > 0.0, "l'aide relance la caisse")
	# Occasions et marchés
	d.tuto = 9
	for g in Donnees.OCCASIONS:
		_jusqu_a(10.0)
		d.occasions = []
		d.argent = 1e7
		r.energie = 100.0
		Partie.proposer(g)
		verifie(d.occasions.size() == 1 and Partie.accepter(d.occasions[0].id) and d.occasions.is_empty(), "occasion : " + g)
		if g == "marche":
			verifie(r.etat == "terrain" and d.marches.size() == 1, "marché : le reporter part")
			Partie.proposer(g)
			verifie(not Partie.accepter(d.occasions[0].id), "pas de deuxième marché sans reporter libre")
			argent = d.argent
			var prix: float = d.marches[0].montant
			_jusqu_a(17.0)
			verifie(d.marches.is_empty() and d.compteurs.marches == 1.0 and d.recettes.get("Marchés", 0.0) == prix, "marché : payé au retour")
	verifie(d.sponsors.size() == 1 and not d.invite.is_empty(), "sponsor et invité enregistrés")
	# Panne et réparation
	_panne()
	# Émissions
	verifie(not Partie.emission_possible() and Partie.programme(1050).cle == "rediffusion", "sans équipe au studio des émissions : rediffusion")
	Partie.construire("emissions:1")
	verifie(Partie.embaucher("journaliste", 0, "emissions:0") and Partie.embaucher("cameraman", 0, "emissions:1"), "une équipe pour les émissions")
	verifie(Partie.programme(1050).cle == "debat" and Partie.programme(1050).salle == "emissions", "le débat de 17h30")
	Partie.programmer(0, "variete")
	verifie(d.grille[0] == "rediffusion", "une émission qui demande du matériel est refusée")
	Partie.programmer(0, "culture")
	verifie(d.grille[0] == "culture" and Partie.programme(460).nom == "Culture", "programmer une émission")
	_nuit()
	_quiz()
	# Missions
	d.missions = [["equipe:reporter", 1, "x", 5000, "studio"], ["rang", 9, "y", 1, "studio"], ["rang", 9, "y", 1, "studio"]]
	argent = d.argent
	verifie(Partie.recuperer(0) and d.argent > argent and d.missions.size() == 3 and not Partie.recuperer(0), "mission récompensée puis remplacée")
	verifie(Donnees.francs(1234567) == "1\u00a0234\u00a0567\u00a0F" and Donnees.nombre(-1500) == "-1\u00a0500" and Donnees.court(1250000) == "1,25 M", "écriture des montants")


## La nuit : ménage de 22h à minuit, impression de 23h à 5h. Le jour, les camions font des allers et retours.
func _nuit() -> void:
	var d: Dictionary = Partie.d
	d.argent = 1e7
	_sans_panne()
	_jusqu_a(9.0)
	for q in [["imprimeur", "imprimerie:0"], ["agent", "stockage:3"], ["technicien", "technique:5"]]:
		if Partie.niveau(q[1]) == 0:
			Partie.construire(q[1])
		verifie(Partie.embaucher(q[0], 2, q[1]), "recruter : " + q[0])
	var qui := {}
	for e in d.equipe:
		qui[e.metier] = e
	verifie(qui.imprimeur.etat == "maison" and qui.agent.etat == "maison" and qui.technicien.etat == "poste", "à 9h : l'imprimeur et l'agent sont chez eux, le technicien travaille")
	_jusqu_a(15.0)
	verifie(qui.imprimeur.etat == "pause" and qui.agent.etat == "poste", "à 15h, l'imprimeur arrive et se repose")
	_jusqu_a(20.0)
	_sans_panne()
	verifie(qui.technicien.etat in ["entretien", "repare"], "à 20h, le technicien entretient le matériel (%s)" % qui.technicien.etat)
	_jusqu_a(21.99)
	Partie.avancer()
	verifie(qui.technicien.etat == "maison" and qui.agent.etat == "menage" and qui.agent.tache == "studio" and qui.imprimeur.etat == "pause", "à 22h : le ménage commence, le technicien rentre")
	var argent: float = d.argent
	_jusqu_a(23.0)
	verifie(qui.imprimeur.etat == "poste" and d.tirage > 0 and Partie.presses_en_marche(), "à 23h, l'impression commence")
	verifie(d.tirage <= Partie.charge_camions(), "pas plus de journaux que les camions ne peuvent en livrer")
	_jusqu_a(23.5)
	verifie(d.imprimes > 0 and d.imprimes < d.tirage, "les journaux sortent peu à peu")
	_jusqu_a(23.9)
	for cle in ["studio", "emissions", "quiz", "pause"]:
		verifie(d.propre.get(cle, 0) == d.jour, "nettoyé avant minuit : " + cle)
	_jusqu_a(0.1)
	verifie(qui.agent.etat == "maison" and Partie.proprete() >= 0.8, "à minuit, l'agent rentre et les salles sont propres")
	var tirage: int = d.tirage
	_jusqu_a(5.0)
	verifie(d.stock >= tirage and qui.imprimeur.etat == "pause" and not Partie.presses_en_marche(), "à 5h, tout est imprimé")
	_jusqu_a(5.7)
	verifie(d.camions.has("parking:0") and d.camions["parking:0"].etat == "charge" and d.argent == argent, "à 5h40, le chauffeur charge ; la nuit n'a rien coûté")
	_jusqu_a(6.6)
	verifie(qui.imprimeur.etat == "maison" and d.camions["parking:0"].etat == "route", "le camion est en ville, l'imprimeur est rentré")
	var tours := {"n": 0}
	var compter := func(nom, _i): tours.n += 1 if nom == "camion_rentre" else 0
	Partie.evenement.connect(compter)
	_jusqu_a(20.5)
	Partie.evenement.disconnect(compter)
	verifie(tours.n >= 4 and d.stock == 0, "le camion fait des allers et retours toute la journée (%d)" % tours.n)
	verifie(d.recettes["Journal papier"] > d.depenses["Impression"], "le journal papier rapporte plus qu'il ne coûte")
	var charge := Partie.charge_camions()
	Partie.construire("parking:0")
	verifie(Partie.charge_camions() > charge, "un camion amélioré porte plus de paquets")
	charge = Partie.charge_camions()
	Partie.construire("parking:1")
	verifie(Partie.charge_camions() > charge, "deux camions portent encore plus")


func _sans_panne() -> void:
	for id in Partie.d.pannes.keys():
		Partie._fin_panne(id)


## Une panne : c'est le technicien qui vient réparer, sans que le joueur ne fasse rien.
func _panne() -> void:
	var d: Dictionary = Partie.d
	_jusqu_a(8.2)
	_sans_panne()
	Partie.panne("accueil:11" if Partie.niveau("accueil:11") > 0 else "studio:1")
	var id: String = d.pannes.keys()[0]
	var argent: float = d.argent
	if d.equipe.all(func(e): return e.metier != "technicien"):
		_minutes(Donnees.REPARATION.sans + 60)
		verifie(not d.pannes.has(id) and d.depenses.get("Réparations", 0.0) > 0.0, "sans technicien, une entreprise vient et se fait payer")
		if Partie.niveau("technique:5") == 0:
			Partie.construire("technique:5")
		verifie(Partie.embaucher("technicien", 2, "technique:5"), "recruter un technicien")
	_jusqu_a(8.2)
	_sans_panne()
	Partie.panne(id)
	Partie.avancer()
	var t: Dictionary = d.equipe.filter(func(e): return e.metier == "technicien")[0]
	verifie(t.etat == "repare" and t.tache == id, "le technicien part réparer tout de suite")
	argent = d.depenses.get("Réparations", 0.0)
	_minutes(140)
	verifie(not d.pannes.has(id) and t.etat == "poste" and d.depenses.get("Réparations", 0.0) == argent, "le technicien a réparé, sans facture")
	Partie.licencier(t.id)


## Pas d'émission sans présentateur ni caméraman ; un retard coûte de la réputation ; les cassettes vont jusqu'aux archives.
func _emissions() -> void:
	Partie.nouvelle_partie(8)
	var d: Dictionary = Partie.d
	_guide()
	d.tuto = 9
	d.argent = 1e8
	d.rep = 80.0
	for cle in Donnees.SALLES:
		Partie.equiper(cle)
	verifie(d.equipe.size() > 40 and Partie.postes_libres("studio").is_empty(), "tout équiper : %d personnes" % d.equipe.size())
	_jusqu_a(5.0)
	d.compteurs = {}
	d.armoires = {}
	_jusqu_a(9.45)
	verifie(Partie.etat_studio("studio") == "prepare", "avant le journal, le studio se prépare")
	Partie.pret = func(cle): return "le caméraman s'installe" if cle == "studio" and d.minute < 585 else ""
	_jusqu_a(9.7)
	verifie(Partie.en_direct() == "" and d.antenne.etat == "attente", "le journal attend le caméraman")
	var rep: float = d.rep
	_jusqu_a(9.76)
	verifie(Partie.en_direct() == "studio" and d.antenne.retard == 15 and d.rep < rep and d.compteurs.get("retards", 0) == 1.0, "il commence en retard, et la réputation baisse")
	_jusqu_a(10.4)
	verifie(Partie.moment_jt() == ("interview" if d.invite.get("h", 0) == 570 else "jt"), "pendant le journal : l'interview")
	_jusqu_a(11.4)
	verifie(Partie.moment_jt() == "meteo", "à la fin du journal : la météo")
	Partie.pret = Callable()
	_jusqu_a(20.0)
	verifie(d.compteurs.get("montages", 0) >= 3.0 and Partie.cassettes_rangees() >= 2 and d.compteurs.get("archives", 0) == Partie.cassettes_rangees(), "les cassettes : studio, régie, montage, archives (%s, %d)" % [d.compteurs.get("montages", 0), Partie.cassettes_rangees()])
	# Une grève
	d.colere = 99.9
	for e in d.equipe:
		e.energie = 5.0
	for id in d.meubles.keys():
		if id.begins_with("pause"):
			d.meubles.erase(id)
	d.propre = {}
	_jusqu_a(10.0)
	d.colere = 99.99
	d.greve = Partie.temps() + 900
	verifie(Partie.ce_qui_manque("studio") == "l'équipe est en grève", "pendant une grève, pas d'émission")
	verifie(Partie.donner_prime() and d.greve == 0 and d.colere < 30.0, "une prime arrête la grève")


## Le studio des quiz : culture et divertissement, au même endroit.
func _quiz() -> void:
	var d: Dictionary = Partie.d
	verifie(not Partie.peut_programmer("quizculture"), "pas de quiz sans caméra ni animateur")
	Partie.construire("quiz:1")
	verifie(Partie.embaucher("journaliste", 0, "quiz:0") and Partie.embaucher("cameraman", 0, "quiz:1"), "une équipe pour les quiz")
	verifie(Partie.peut_programmer("quizculture") and not Partie.peut_programmer("quizjeu"), "le quiz culture est prêt, le quiz en fête attend la roue")
	Partie.construire("quiz:6")
	Partie.programmer(2, "quizjeu")
	verifie(Partie.programme(960).salle == "quiz" and Partie.programme(960).nom == "Quiz en fête", "le quiz en fête passe à 16h, au studio des quiz")
	_jusqu_a(15.9)
	verifie(d.equipe.filter(func(e): return e.poste.begins_with("quiz:")).all(func(e): return e.etat == "poste"), "l'équipe des quiz est en place avant l'heure")
	var quiz: float = d.compteurs.get("quiz", 0.0)
	_jusqu_a(17.1)
	verifie(d.compteurs.get("quiz", 0.0) == quiz + 1.0, "un quiz présenté")
	# Le décor : il rend l'équipe plus heureuse et ne coûte rien chaque jour
	var avant := Partie.moral()
	var frais: float = Partie.charges()["Entretien"]
	Partie.construire("redaction:14")
	verifie(Partie.moral() > avant and Partie.charges()["Entretien"] == frais, "le décor rend l'équipe plus heureuse, sans frais")
	for k in 3:
		d.rep = 80.0
		Partie.construire("redaction:14")
	verifie(Partie.niveau("redaction:14") == 4, "le décor va jusqu'au niveau 4")


func _absence() -> void:
	Partie.nouvelle_partie(3)
	_guide()
	Partie.sauvegarder()
	var d: Dictionary = Partie.d
	var j: int = d.jour * 1440 + d.minute
	Partie.simuler_absence(3600 * 9)
	verifie(Partie.temps() - j == int(120 * Donnees.ABSENCE_RYTHME), "2 heures d'absence au plus")
	verifie(Partie.absence.actions.get("reportages", 0) > 1, "pendant l'absence, les reporters travaillent seuls")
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
	# Le texte gardé par la page web, et une partie de la version 3 du jeu
	var texte := Nuage.coder(Partie.d)
	verifie(Nuage.decoder(texte) is Dictionary and Nuage.decoder(texte).argent == 777.0 and Nuage.decoder("") == null, "la partie passe en texte et revient")
	var vieille: Dictionary = Nuage.decoder(texte)
	vieille.version = 5
	for k in ["stock", "greve", "colere", "cassettes", "armoires", "antenne", "ville", "villes"]:
		vieille.erase(k)
	vieille.camions = {}
	vieille.meubles = {"studio:0": 3, "studio:1": 2, "accueil:0": 2, "redaction:0": 4, "redaction:8": 1, "parking:6": 2, "archives:0": 1, "archives:3": 2}
	vieille.equipe = vieille.equipe.filter(func(e): return e.poste in ["studio:0", "studio:1", "redaction:0"])
	var n: int = vieille.equipe.size()
	verifie(Partie.reprendre(vieille) and Partie.d.version == 6 and Partie.niveau("parking:0") == 2 and Partie.niveau("studio:0") == 3 and Partie.d.equipe.size() == n, "une partie de la version 4 est reprise dans le nouvel immeuble")
	_minutes(1500)
	verifie(not Partie.reprendre({"version": 2}) and not Partie.reprendre(null), "une partie illisible est refusée")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Partie.fichier))
	verifie(not Partie.charger(), "pas de sauvegarde : nouvelle partie")


## Un robot joue. "passif" ne touche à rien ; "joueur" achète, recrute et programme, avec quelques secondes entre deux gestes.
func _jouer(style: String, graine: int, jours: int) -> void:
	Partie.nouvelle_partie(graine)
	var d: Dictionary = Partie.d
	_guide()
	var gestes := 0
	var suivi := []
	while d.jour <= jours:
		Partie.avancer()
		if style == "joueur" and d.minute % 20 == 0 and Partie.est_ouvert():
			gestes += 1 if _geste() else 0
		if d.minute == 1330 and d.jour <= jours:
			if d.jour in [1, 2, 3, 4, 5, 7, 9, 12, 16]:
				var h: Dictionary = d.histo.back()
				suivi.append("j%d r%.0f net %dk caisse %dk aud %dk niv %d eq %d" % [d.jour, d.rep, h.net / 1000, d.argent / 1000, h.pic / 1000, Partie.s.niveaux, d.equipe.size()])
	print("  ", style, " ", graine, " (", gestes, " gestes)\n    ", "\n    ".join(suivi))
	verifie(d.argent > -2000000, "la caisse ne s'effondre pas")
	if style == "joueur":
		verifie(Partie.rang() >= 2, "un joueur actif atteint « Chaîne reconnue »")


func _geste() -> bool:
	var d: Dictionary = Partie.d
	for i in 3:
		if Partie.recuperer(i):
			return true
	for o in d.occasions:
		if Partie.accepter(o.id):
			return true
	if Partie.envoyer(Partie.reporters_libres().map(func(x): return x.id)):
		return true
	for c in 5:
		if d.grille[c] == "rediffusion":
			for e in ["debat", "culture", "education", "economie"].slice(c % 3):
				if Partie.peut_programmer(e):
					Partie.programmer(c, e)
					return true
	for cle in Donnees.SALLES:
		for id in Partie.postes_libres(cle):
			var m := Partie.metier_de(id)
			if d.argent > Partie.prix_embauche(Partie.candidats(m)[1]) * 3 and Partie.embaucher(m, 1, id):
				return true
	# Le moins cher d'abord : meuble ou amélioration
	var mieux := ""
	var prix := 1e12
	for cle in Donnees.SALLES:
		for i in Donnees.SALLES[cle].places.size():
			var id := "%s:%d" % [cle, i]
			var p := Partie.prix_meuble(id)
			if p > 0 and Partie.rang() >= Partie.rang_meuble(id) and p < prix:
				mieux = id
				prix = p
	if mieux == "" or d.argent < 120000:
		return false
	return Partie.construire(mieux)
