extends Node
## Partie : toute la logique du jeu (temps, argent, équipe, éditions).
## Ce script ne dessine rien : le monde 3D et l'interface l'écoutent grâce aux signaux.

signal message(texte: String, genre: String)          # genre : "info", "bien", "alerte", "direct"
signal changement                                     # une liste ou un montant a changé
signal edition_diffusee(resultat: Dictionary)
signal evenement(nom: String, infos: Dictionary)      # sert aux animations 3D
signal dilemme_ouvert(dilemme: Dictionary)
signal jour_termine(bilan: Dictionary)
signal partie_finie(gagne: bool)

var fichier := "user://empire_presse.sav"   # les tests utilisent un autre fichier
const VERSION_SAUVEGARDE := 2

var d := {}                    # toutes les données sauvegardées
var vitesse := 1               # 0 = pause, 1, 2 ou 4
var en_attente := false        # vrai quand une fenêtre bloque le temps
var active := false
var absence := {}              # ce qui a été gagné pendant que le jeu était fermé
var _reste := 0.0
var _depuis_sauvegarde := 0.0
var _hasard := RandomNumberGenerator.new()


func _ready() -> void:
	_hasard.randomize()


# ---------------------------------------------------------------- Départ, sauvegarde

func nouvelle_partie(graine := -1) -> void:
	if graine >= 0:
		_hasard.seed = graine
	d = {
		"version": VERSION_SAUVEGARDE, "jour": 1, "minute": Donnees.ARRIVEE - 10, "argent": float(Donnees.ARGENT_DEPART),
		"reputation": 20.0, "proprete": 90.0, "materiel": 90.0, "moral": 70.0,
		"niveaux": {}, "effectifs": Donnees.EFFECTIFS_DEPART.duplicate(), "clients": 0.0, "clients_jour": 0, "journalistes": [], "candidats": [], "sujets": [], "reportages": [],
		"offres": [], "contrats": [], "grille": {}, "tirage": 1000, "theme": "", "reunion_faite": false,
		"verif": {}, "impression": {}, "rivaux": [], "historique": [], "resultats": {}, "prochain_id": 1,
		"recettes": {}, "depenses": {}, "dettes": 0, "comptes_hier": {}, "dilemme_a": -1, "dilemmes_vus": [], "tuto": 0, "gagne": false,
	}
	for s in Donnees.SALLES:
		d.niveaux[s] = 1
	for r in Donnees.RIVAUX:
		d.rivaux.append({"nom": r.nom, "force": r.force, "progres": r.progres})
	_vider_grille(true)
	for i in 3:
		var j := _creer_journaliste(35 + i * 6)
		j.etat = "maison"
		d.journalistes.append(j)
	# Deux reportages d'hier pour ne pas rater le premier JT
	for t in [["Un village construit seul son pont", "Société", 52.0], ["Campagne de vaccination dans 50 villages", "Santé", 47.0]]:
		d.reportages.append({"id": _id(), "titre": t[0], "theme": t[1], "qualite": t[2], "verifie": true, "risque": 0.0,
			"cree": temps(), "passages": 0, "auteur": "La rédaction"})
	_nouveaux_candidats()
	_nouvelles_offres()
	for i in 4:
		_nouveau_sujet()
	_preparer_dilemme()
	active = true
	en_attente = false
	vitesse = 1
	changement.emit()


func sauvegarder() -> void:
	d.quitte = Time.get_unix_time_from_system()
	var f := FileAccess.open(fichier, FileAccess.WRITE)
	if f:
		f.store_var(d)


## Sauvegarde aussi quand on quitte le jeu ou qu'on change d'application.
func _notification(quoi: int) -> void:
	if quoi in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST]:
		if active and not d.is_empty():
			sauvegarder()


func sauvegarde_existe() -> bool:
	return FileAccess.file_exists(fichier)


func charger() -> bool:
	if not sauvegarde_existe():
		return false
	var f := FileAccess.open(fichier, FileAccess.READ)
	if f == null:
		return false
	var lu = f.get_var()
	if typeof(lu) != TYPE_DICTIONARY or lu.get("version", 0) != VERSION_SAUVEGARDE:
		return false
	d = lu
	active = true
	en_attente = false
	vitesse = 1
	_retour_absence()
	changement.emit()
	return true


## Pendant ton absence, l'accueil continue de recevoir du monde (8 heures au plus).
func _retour_absence() -> void:
	absence = {}
	var heures: float = (Time.get_unix_time_from_system() - d.get("quitte", 0.0)) / 3600.0
	if heures < 0.1:
		return
	var comptees := minf(heures, 8.0)
	var clients := int(clients_par_heure() * comptees)
	if clients < 1:
		return
	var gain := snappedf(clients * Donnees.PRIX_ANNONCE, 100.0)
	_gagner(gain, "Accueil")
	absence = {"heures": heures, "comptees": comptees, "clients": clients, "gain": gain}


# ---------------------------------------------------------------- Le temps

func temps() -> int:
	return (d.jour - 1) * 1440 + d.minute


func est_nuit() -> bool:
	return d.minute >= Donnees.DESCENTE + 30 or d.minute < Donnees.ARRIVEE - 15


## Minutes de jeu par seconde réelle (la nuit passe toute seule plus vite).
func rythme() -> float:
	if vitesse == 0 or en_attente or not active:
		return 0.0
	return 60.0 if est_nuit() else 2.5 * vitesse


func _process(delta: float) -> void:
	if active and not en_attente:
		_depuis_sauvegarde += delta
		if _depuis_sauvegarde > 10.0:      # sauvegarde automatique toutes les 10 secondes
			_depuis_sauvegarde = 0.0
			sauvegarder()
	_reste += delta * rythme()
	while _reste >= 1.0 and not en_attente:
		_reste -= 1.0
		avancer_minute()


func avancer_minute() -> void:
	d.minute += 1
	if d.minute >= 1440:
		_minuit()
	var m: int = d.minute
	if m == Donnees.VENTE_JOURNAL:
		_vendre_journal()
	if m == Donnees.ARRIVEE:
		_arrivee()
	if m == Donnees.DESCENTE:
		_descente()
	for cle in Donnees.EDITIONS:
		var h: int = Donnees.EDITIONS[cle].heure
		if m == h - 30:
			_rappel(cle)
		if cle != "journal":
			if m == h - 50:
				evenement.emit("preparation", {"edition": cle})
			if m == h:
				_diffuser(cle)
			if m == h + Donnees.DUREE_JT:
				evenement.emit("antenne_fin", {})
	if m == Donnees.BOUCLAGE:
		_boucler_journal()
	if m >= Donnees.ARRIVEE and m < Donnees.DESCENTE:
		_vie_de_bureau(m)
	if m == d.dilemme_a:
		_ouvrir_dilemme()


func _vie_de_bureau(m: int) -> void:
	var t := temps()
	# Nouveaux sujets toutes les 75 minutes environ
	if m % 75 == 0 and m < 20 * 60 and d.sujets.size() < 8:
		_nouveau_sujet()
	for s in d.sujets.duplicate():
		if t >= s.expire:
			d.sujets.erase(s)
			changement.emit()
	# Missions, repos
	for j in d.journalistes:
		match j.etat:
			"mission":
				if t >= j.fin:
					_rentrer_mission(j)
			"pause":
				j.energie = minf(100.0, j.energie + 0.35 + 0.2 * d.niveaux.pause + 0.25 * d.effectifs.pause)
				if j.energie >= 85.0:
					j.etat = "libre"
					evenement.emit("libre", {"id": j.id})
					changement.emit()
			"libre":
				if j.energie < 20.0:
					mettre_en_pause(j.id)
	# Vérification
	if not d.verif.is_empty() and t >= d.verif.fin:
		var r = reportage(d.verif.id)
		if r:
			r.verifie = true
			if _hasard.randf() < r.risque:
				r.qualite = maxf(5.0, r.qualite - 12.0)
				message.emit("Vérifié : une erreur corrigée dans « %s »" % r.titre, "bien")
			else:
				message.emit("Vérifié : « %s »" % r.titre, "bien")
		d.verif = {}
		changement.emit()
	# Réunion
	if d.get("reunion_fin", -1) == t:
		for j in d.journalistes:
			if j.etat == "reunion":
				j.etat = "libre"
				evenement.emit("libre", {"id": j.id})
		evenement.emit("reunion_fin", {})
		changement.emit()
	_guichet(m)
	# Propreté et matériel
	if m % 10 == 0:
		d.proprete = clampf(d.proprete + 0.6 * (d.effectifs.nettoyage - 1) - 1.9 - 0.12 * d.journalistes.size() + 1.35 + 0.45 * d.niveaux.nettoyage, 0.0, 100.0)
		d.materiel = clampf(d.materiel + 0.12 * d.effectifs.technique + 0.12 * d.niveaux.technique, 0.0, 100.0)
		var cible: float = 45.0 + d.proprete * 0.3 + 5.0 * d.effectifs.pause
		for j in d.journalistes:
			j.moral = clampf(j.moral + signf(cible - j.moral) * 0.12, 0.0, 100.0)


## Le public à l'accueil : chaque visiteur servi achète une annonce ou un abonnement.
func clients_par_heure() -> float:
	return minf(3.0 + d.reputation * 0.09, d.effectifs.accueil * (4.0 + d.niveaux.accueil))


func _guichet(m: int) -> void:
	if m < 8 * 60 or m >= 20 * 60:
		return
	d.clients += clients_par_heure() / 60.0
	if d.clients >= 1.0:
		d.clients -= 1.0
		d.clients_jour += 1
		var paye := snappedf(Donnees.PRIX_ANNONCE * _hasard.randf_range(0.6, 1.4), 100.0)
		_gagner(paye, "Accueil")
		evenement.emit("client", {"montant": paye})


# ---------------------------------------------------------------- Employés des services

func effectif(salle: String) -> int:
	return d.journalistes.size() if salle == "journalistes" else d.effectifs[salle]


func places(salle: String) -> int:
	return Donnees.SALLES[salle].places[d.niveaux[salle] - 1]


## Salaires d'un service pour une journée.
func salaires(salle: String) -> int:
	var n := 0
	for k in Donnees.PERSONNEL:
		if Donnees.PERSONNEL[k].salle == salle:
			n += Donnees.PERSONNEL[k].salaire
	if salle == "journalistes":
		for j in d.journalistes:
			n += j.salaire
	else:
		n += d.effectifs[salle] * Donnees.SALLES[salle].salaire
	return n


func total_salaires() -> int:
	var n := 0
	for s in Donnees.SALLES:
		n += salaires(s)
	return n


## Ce que le service a fait rentrer aujourd'hui.
func gains(salle: String) -> float:
	return d.recettes.get(Donnees.POSTE_RECETTE.get(salle, ""), 0.0)


func embaucher(salle: String) -> bool:
	var s: Dictionary = Donnees.SALLES[salle]
	if d.effectifs[salle] >= places(salle):
		message.emit("Plus de place : améliore d'abord « %s »." % s.nom, "alerte")
		return false
	if d.minute < Donnees.ARRIVEE or d.minute >= Donnees.DESCENTE:
		message.emit("Les entretiens se font entre 7h et 22h.", "alerte")
		return false
	if not peut_payer(s.salaire * 2):
		return false
	_depenser(s.salaire * 2, "Recrutement")
	d.effectifs[salle] += 1
	evenement.emit("effectif", {"salle": salle})
	message.emit("Nouveau poste occupé : %s." % s.metier, "bien")
	changement.emit()
	return true


func reduire(salle: String) -> void:
	if d.effectifs[salle] <= mini(1, Donnees.EFFECTIFS_DEPART[salle]):
		message.emit("Il faut garder au moins une personne à ce poste.", "alerte")
		return
	d.effectifs[salle] -= 1
	evenement.emit("effectif", {"salle": salle})
	changement.emit()


func _arrivee() -> void:
	d.reunion_faite = false
	d.theme = ""
	for j in d.journalistes:
		j.energie = minf(100.0, j.energie + 65.0)
		if j.etat == "mission_nuit":
			j.etat = "mission"
			j.fin = temps() + j.reste
		else:
			j.etat = "libre"
	_nouvelles_offres()
	_nouveaux_candidats()
	for i in 3:
		if d.sujets.size() < 8:
			_nouveau_sujet()
	evenement.emit("arrivee", {})
	message.emit("07:00 : l'équipe arrive. Bonne journée !", "info")
	changement.emit()


## 22h00 : la descente, tout le monde rentre à la maison.
func _descente() -> void:
	var total := total_salaires()
	for j in d.journalistes:
		if j.etat == "mission":
			j.etat = "mission_nuit"
			j.reste = maxi(20, j.fin - temps())
		else:
			j.etat = "maison"
	if not d.verif.is_empty():
		d.verif.fin += 9 * 60
	_depenser(total, "Salaires")
	evenement.emit("descente", {})
	message.emit("22:00 : la descente ! Tout le monde rentre. Salaires : %s" % Donnees.francs(total), "info")
	changement.emit()


func _minuit() -> void:
	d.minute = 0
	d.jour += 1
	var bilan := {"jour": d.jour - 1, "recettes": d.recettes.duplicate(), "depenses": d.depenses.duplicate(),
		"argent": d.argent, "reputation": d.reputation}
	d.comptes_hier = bilan
	d.historique.append({"jour": bilan.jour, "argent": d.argent, "reputation": d.reputation, "gain": _somme(d.recettes) - _somme(d.depenses)})
	if d.historique.size() > 30:
		d.historique.pop_front()
	d.recettes = {}
	d.depenses = {}
	d.clients_jour = 0
	for r in d.rivaux:
		r.force = minf(1.05, r.force + r.progres * _hasard.randf_range(0.4, 1.6))
	# Les vieux reportages partent aux archives
	for r in d.reportages.duplicate():
		if temps() - r.cree > 60 * 60:
			_retirer_reportage(r)
	_preparer_dilemme()
	if d.argent < Donnees.FAILLITE:
		d.dettes += 1
		message.emit("La banque s'inquiète : remonte au-dessus de %s avant demain soir !" % Donnees.francs(Donnees.FAILLITE), "alerte")
	else:
		d.dettes = 0
	sauvegarder()
	jour_termine.emit(bilan)
	if d.dettes >= 2:
		active = false
		if FileAccess.file_exists(fichier):
			DirAccess.remove_absolute(fichier)
		partie_finie.emit(false)
	elif d.reputation >= 100.0 and not d.gagne:
		d.gagne = true
		partie_finie.emit(true)


func _rappel(cle: String) -> void:
	var vides := 0
	for id in d.grille[cle].reportages:
		if id < 0:
			vides += 1
	if vides > 0:
		message.emit("%s dans 30 min : il manque %d reportage%s !" % [Donnees.EDITIONS[cle].nom, vides, "s" if vides > 1 else ""], "alerte")


# ---------------------------------------------------------------- Argent et réputation

func _somme(t: Dictionary) -> float:
	var s := 0.0
	for k in t:
		s += t[k]
	return s


func _gagner(n: float, poste: String) -> void:
	d.argent += n
	d.recettes[poste] = d.recettes.get(poste, 0.0) + n


func _depenser(n: float, poste: String) -> void:
	d.argent -= n
	d.depenses[poste] = d.depenses.get(poste, 0.0) + n


func _reputation(n: float) -> void:
	d.reputation = clampf(d.reputation + n, 0.0, 100.0)


func peut_payer(n: float) -> bool:
	if d.argent >= n:
		return true
	message.emit("Pas assez d'argent : il faut %s" % Donnees.francs(n), "alerte")
	return false


# ---------------------------------------------------------------- Sujets et reportages

func _id() -> int:
	d.prochain_id += 1
	return d.prochain_id


func _nouveau_sujet() -> void:
	var theme: String = Donnees.THEMES[_hasard.randi() % Donnees.THEMES.size()]
	var liste: Array = Donnees.SUJETS[theme]
	var titre: String = liste[_hasard.randi() % liste.size()]
	for s in d.sujets:
		if s.titre == titre:
			return
	for r in d.reportages:
		if r.titre == titre:
			return
	var potentiel := clampi(1 + int(_hasard.randf() * 3.2) + (1 if _hasard.randf() < 0.22 else 0), 1, 5)
	var s := {"id": _id(), "titre": titre, "theme": theme, "potentiel": potentiel,
		"duree": 45 + potentiel * 18 + _hasard.randi_range(0, 4) * 10,
		"risque": snappedf(_hasard.randf_range(0.02, 0.06) * potentiel, 0.01),
		"expire": temps() + _hasard.randi_range(5, 12) * 60}
	d.sujets.append(s)
	if potentiel == 5:
		message.emit("SCOOP ! %s" % titre, "direct")
	changement.emit()


func sujet(id: int):
	for s in d.sujets:
		if s.id == id:
			return s
	return null


func reportage(id: int):
	for r in d.reportages:
		if r.id == id:
			return r
	return null


func journaliste(id: int):
	for j in d.journalistes:
		if j.id == id:
			return j
	return null


func duree_mission(j: Dictionary, s: Dictionary) -> int:
	return int(s.duree * (1.3 - j.talent / 200.0))


func envoyer(id_journaliste: int, id_sujet: int) -> bool:
	var j = journaliste(id_journaliste)
	var s = sujet(id_sujet)
	if j == null or s == null or j.etat != "libre":
		return false
	if d.minute < Donnees.ARRIVEE or d.minute >= Donnees.DESCENTE:
		message.emit("L'équipe est à la maison. Reviens à 7h !", "alerte")
		return false
	j.etat = "mission"
	j.sujet = s.duplicate()
	j.sujet.bonus_reunion = 6.0 + 4.0 * d.niveaux.reunion if d.theme == s.theme else 0.0
	j.debut = temps()
	j.fin = temps() + duree_mission(j, s)
	d.sujets.erase(s)
	evenement.emit("mission", {"id": j.id})
	message.emit("%s part sur le terrain : %s" % [j.nom, s.titre], "info")
	_tuto(0)
	changement.emit()
	return true


func _rentrer_mission(j: Dictionary) -> void:
	var s: Dictionary = j.sujet
	var q: float = 14.0 + s.potentiel * 8.5 + j.talent * 0.34 + (10.0 if j.specialite == s.theme else 0.0)
	q += s.get("bonus_reunion", 0.0) + d.niveaux.journalistes * 2.0 + (j.moral - 60.0) * 0.12 + _hasard.randf_range(-7.0, 7.0)
	var r := {"id": _id(), "titre": s.titre, "theme": s.theme, "qualite": clampf(q, 5.0, 100.0), "verifie": false,
		"risque": s.risque, "cree": temps(), "passages": 0, "auteur": j.nom}
	d.reportages.append(r)
	j.energie = maxf(0.0, j.energie - 14.0 - s.duree * 0.09)
	j.talent = minf(100.0, j.talent + 0.6)
	j.etat = "libre"
	j.sujet = {}
	evenement.emit("retour", {"id": j.id})
	message.emit("%s rentre avec un reportage (%d/100) : %s" % [j.nom, int(r.qualite), r.titre], "bien")
	changement.emit()


## Un reportage perd de la valeur avec le temps et à chaque passage.
func fraicheur(r: Dictionary) -> float:
	var heures: float = (temps() - r.cree) / 60.0
	return clampf(1.0 - heures / 40.0, 0.2, 1.0) * pow(0.55, r.passages)


func valeur(r: Dictionary) -> float:
	return r.qualite * fraicheur(r)


func duree_verification() -> int:
	return int([40, 28, 16][d.niveaux.redaction - 1] * (1.0 - 0.15 * d.effectifs.redaction))


func verifier(id: int) -> bool:
	var r = reportage(id)
	if r == null or r.verifie:
		return false
	if not d.verif.is_empty():
		message.emit("La rédaction vérifie déjà un reportage.", "alerte")
		return false
	if d.minute < Donnees.ARRIVEE or d.minute >= Donnees.DESCENTE:
		message.emit("La rédaction est fermée la nuit.", "alerte")
		return false
	d.verif = {"id": id, "debut": temps(), "fin": temps() + duree_verification()}
	evenement.emit("verification", {})
	changement.emit()
	return true


func _retirer_reportage(r: Dictionary) -> void:
	d.reportages.erase(r)
	for cle in d.grille:
		for i in d.grille[cle].reportages.size():
			if d.grille[cle].reportages[i] == r.id:
				d.grille[cle].reportages[i] = -1


# ---------------------------------------------------------------- La grille des éditions

func _vider_grille(tout := false) -> void:
	for cle in Donnees.EDITIONS:
		if tout or not d.grille.has(cle):
			_vider_edition(cle)


func _vider_edition(cle: String) -> void:
	var places := []
	for i in Donnees.EDITIONS[cle].places:
		places.append(-1)
	d.grille[cle] = {"reportages": places, "pub": -1}


func placer(cle: String, place: int, id: int) -> void:
	var liste: Array = d.grille[cle].reportages
	for i in liste.size():
		if liste[i] == id and id >= 0:
			liste[i] = -1
	liste[place] = id
	if id >= 0:
		_tuto(1)
	changement.emit()


func placer_pub(cle: String, id: int) -> void:
	if cle == "journal":
		return
	d.grille[cle].pub = id
	if id >= 0:
		_tuto(2)
	changement.emit()


## Note d'un reportage pour une édition : qualité, fraîcheur et goûts du public.
func note_pour(r: Dictionary, cle: String) -> float:
	var n := 0.0
	var public: Dictionary = Donnees.EDITIONS[cle].public
	for p in public:
		n += public[p] * Donnees.GOUTS[p][r.theme]
	return n * valeur(r)


func themes_aimes(cle: String) -> Array:
	var public: Dictionary = Donnees.EDITIONS[cle].public
	var notes := []
	for t in Donnees.THEMES:
		var n := 0.0
		for p in public:
			n += public[p] * Donnees.GOUTS[p][t]
		notes.append([n, t])
	notes.sort_custom(func(a, b): return a[0] > b[0])
	return [notes[0][1], notes[1][1], notes[2][1]]


## Remplit les places vides avec les meilleurs reportages (pas deux fois le même thème si possible).
func remplir(cle: String) -> int:
	var liste: Array = d.grille[cle].reportages
	var themes := []
	for id in liste:
		if id >= 0 and reportage(id):
			themes.append(reportage(id).theme)
	var mis := 0
	for i in liste.size():
		if liste[i] >= 0:
			continue
		var meilleur = null
		var note := 0.0
		for r in d.reportages:
			if r.id in liste:
				continue
			var n: float = note_pour(r, cle) * (0.8 if r.theme in themes else 1.0) * (1.0 if r.verifie else 1.0 - r.risque * 0.5)
			if n > note:
				note = n
				meilleur = r
		if meilleur:
			liste[i] = meilleur.id
			themes.append(meilleur.theme)
			mis += 1
	if cle != "journal" and d.grille[cle].pub < 0:
		var prevue := audience_prevue(cle)
		var prix := 0.0
		for c in d.contrats:
			if c.reste > 0 and c.minimum <= prevue * 0.95 and c.prix > prix:
				prix = c.prix
				d.grille[cle].pub = c.id
	if mis == 0 and d.reportages.is_empty():
		message.emit("Aucun reportage en stock. Envoie un journaliste sur un sujet.", "alerte")
	if mis > 0:
		_tuto(1)
	changement.emit()
	return mis


func attrait(cle: String) -> float:
	var liste: Array = d.grille[cle].reportages
	var poids: Array = Donnees.POIDS_PLACES[liste.size()]
	var vus := []
	var total := 0.0
	for i in liste.size():
		var r = reportage(liste[i]) if liste[i] >= 0 else null
		if r == null:
			continue
		var n := note_pour(r, cle) / 100.0
		if r.theme in vus:
			n *= 0.8
		vus.append(r.theme)
		total += poids[i] * n
	return total


func _force_jt(cle: String) -> float:
	var f: float = attrait(cle) * (0.92 + 0.12 * d.niveaux.studio + 0.03 * (d.effectifs.studio - 1)) * (0.75 + 0.25 * d.materiel / 100.0)
	return f * (0.85 + d.reputation * 0.003)


func audience_prevue(cle: String) -> float:
	var f := pow(maxf(_force_jt(cle), 0.0), 1.6)
	var total := f
	for r in d.rivaux:
		total += pow(r.force, 1.6)
	return Donnees.EDITIONS[cle].marche * Donnees.PORTEE[d.niveaux.technique - 1] * f / total


func _controle_infos(cle: String) -> Array:
	var fausses := []
	for id in d.grille[cle].reportages:
		var r = reportage(id) if id >= 0 else null
		if r and not r.verifie and r.passages == 0 and _hasard.randf() < r.risque:
			fausses.append(r)
	return fausses


func _sanction(fausses: Array) -> void:
	for r in fausses:
		_reputation(-4.0)
		_depenser(50000, "Procès")
		r.verifie = true
		r.qualite *= 0.6
		message.emit("Fausse information dans « %s » ! Procès : -50 000 F, réputation -4" % r.titre, "alerte")


func _diffuser(cle: String) -> void:
	var e: Dictionary = Donnees.EDITIONS[cle]
	evenement.emit("antenne_debut", {"edition": cle})
	var force := _force_jt(cle)
	var panne := force > 0.0 and _hasard.randf() < maxf(0.0, (55.0 - d.materiel) / 100.0)
	if panne:
		force *= 0.55
	var scores := [{"nom": "Toi", "force": force, "moi": true}]
	for r in d.rivaux:
		scores.append({"nom": r.nom, "force": r.force * _hasard.randf_range(0.82, 1.18), "moi": false})
	var total := 0.0
	for s in scores:
		total += pow(s.force, 1.6)
	for s in scores:
		s.part = pow(s.force, 1.6) / maxf(total, 0.0001)
		s.audience = e.marche * s.part * (Donnees.PORTEE[d.niveaux.technique - 1] if s.moi else 0.72)
	var moi: Dictionary = scores[0]
	scores.sort_custom(func(a, b): return a.audience > b.audience)
	var rang := scores.find(moi) + 1
	var res := {"edition": cle, "nom": e.nom, "audience": moi.audience, "rang": rang, "scores": scores, "pub": 0.0, "panne": panne,
		"marque": "", "pub_ratee": false, "vide": force <= 0.0, "reputation": 0.0, "titre": ""}
	if force <= 0.0:
		res.reputation = -5.0
		message.emit("Écran noir au %s ! Aucun reportage à montrer." % e.nom, "alerte")
	else:
		res.reputation = [1.6, 0.4, -0.8][rang - 1]
		var c = contrat(d.grille[cle].pub)
		if c and c.reste > 0:
			res.marque = c.marque
			if moi.audience >= c.minimum:
				res.pub = c.prix
				_gagner(c.prix, "Publicité")
				c.reste -= 1
			else:
				res.pub_ratee = true
		if panne:
			message.emit("Panne pendant le %s ! Pense à entretenir le matériel." % e.nom, "alerte")
	_reputation(res.reputation)
	for id in d.grille[cle].reportages:
		if id >= 0 and reportage(id) and res.titre == "":
			res.titre = reportage(id).titre
	_sanction(_controle_infos(cle))
	for id in d.grille[cle].reportages:
		var r = reportage(id) if id >= 0 else null
		if r:
			r.passages += 1
	d.materiel = maxf(0.0, d.materiel - [11.0, 8.0, 5.5][d.niveaux.technique - 1])
	d.resultats[cle] = res
	_vider_edition(cle)
	for c in d.contrats.duplicate():
		if c.reste <= 0:
			d.contrats.erase(c)
	_tuto(3)
	edition_diffusee.emit(res)
	sauvegarder()
	changement.emit()


# ---------------------------------------------------------------- Journal papier

func demande_journal(attrait_une: float) -> float:
	return 7000.0 * pow(attrait_une, 1.35) * (0.35 + d.reputation / 55.0) * (0.9 + 0.12 * d.niveaux.redaction + 0.04 * d.effectifs.redaction)


func _boucler_journal() -> void:
	var a := attrait("journal")
	if a <= 0.0:
		message.emit("21:00 : pas de journal papier demain, il n'y a aucun article.", "alerte")
		d.impression = {}
	else:
		# L'imprimeur ne fait crédit que jusqu'à 100 000 F
		var tirage_ce_soir: int = d.tirage
		for n in range(Donnees.TIRAGES.size() - 1, -1, -1):
			if Donnees.TIRAGES[n] < tirage_ce_soir and tirage_ce_soir * Donnees.COUT_IMPRESSION > d.argent + 100000.0:
				tirage_ce_soir = Donnees.TIRAGES[n]
		if tirage_ce_soir < d.tirage:
			message.emit("Pas assez d'argent : l'imprimeur tire seulement %s journaux." % Donnees.nombre(tirage_ce_soir), "alerte")
		var cout: float = tirage_ce_soir * Donnees.COUT_IMPRESSION
		_depenser(cout, "Impression")
		var une = reportage(d.grille.journal.reportages[0])
		_sanction(_controle_infos("journal"))
		d.impression = {"attrait": a, "tirage": tirage_ce_soir, "une": une.titre if une else "Édition spéciale"}
		for id in d.grille.journal.reportages:
			var r = reportage(id) if id >= 0 else null
			if r:
				r.passages += 1
		message.emit("21:00 : bouclage ! %s exemplaires partent à l'imprimerie." % Donnees.nombre(tirage_ce_soir), "bien")
		evenement.emit("bouclage", {})
	_vider_edition("journal")
	changement.emit()


func _vendre_journal() -> void:
	if d.impression.is_empty():
		return
	var demande := demande_journal(d.impression.attrait) * _hasard.randf_range(0.85, 1.15)
	var vendus: float = minf(demande, d.impression.tirage)
	_gagner(vendus * Donnees.PRIX_JOURNAL, "Journal papier")
	var rep := clampf((d.impression.attrait - 0.45) * 3.0, -0.5, 1.2)
	_reputation(rep)
	var res := {"edition": "journal", "nom": "Journal papier", "vendus": vendus, "tirage": d.impression.tirage, "demande": demande,
		"titre": d.impression.une, "reputation": rep, "recette": vendus * Donnees.PRIX_JOURNAL}
	d.resultats["journal"] = res
	d.impression = {}
	evenement.emit("livraison", {})
	message.emit("06:00 : %s journaux vendus sur %s" % [Donnees.nombre(vendus), Donnees.nombre(res.tirage)], "bien" if vendus > res.tirage * 0.7 else "alerte")
	edition_diffusee.emit(res)
	sauvegarder()
	changement.emit()


func changer_tirage(pas: int) -> void:
	var i := clampi(Donnees.TIRAGES.find(d.tirage) + pas, 0, Donnees.TIRAGES.size() - 1)
	d.tirage = Donnees.TIRAGES[i]
	changement.emit()


# ---------------------------------------------------------------- Publicité

func _nouvelles_offres() -> void:
	d.offres = []
	var niveau: int = d.niveaux.accueil
	for i in 3 + niveau:
		var portee: float = Donnees.PORTEE[d.niveaux.technique - 1]
		var minimum := snappedf(1000000.0 * portee * _hasard.randf_range(0.03, 0.42) * (0.55 + d.reputation / 110.0), 5000.0)
		minimum = maxf(minimum, 15000.0)
		var prix := snappedf((16000.0 + minimum * _hasard.randf_range(0.95, 1.35)) * (0.92 + 0.08 * niveau + 0.07 * d.effectifs.reunion), 1000.0)
		d.offres.append({"id": _id(), "marque": Donnees.MARQUES[_hasard.randi() % Donnees.MARQUES.size()], "minimum": minimum,
			"prix": prix, "reste": _hasard.randi_range(2, 5)})
	d.offres.sort_custom(func(a, b): return a.minimum < b.minimum)


func contrat(id: int):
	for c in d.contrats:
		if c.id == id:
			return c
	return null


func signer(id: int) -> bool:
	if d.contrats.size() >= 5:
		message.emit("5 contrats au maximum : diffuse d'abord ceux que tu as.", "alerte")
		return false
	for o in d.offres:
		if o.id == id:
			d.offres.erase(o)
			d.contrats.append(o)
			message.emit("Contrat signé avec %s : %d diffusions à %s" % [o.marque, o.reste, Donnees.francs(o.prix)], "bien")
			changement.emit()
			return true
	return false


func rompre(id: int) -> void:
	var c = contrat(id)
	if c:
		d.contrats.erase(c)
		for cle in d.grille:
			if d.grille[cle].pub == id:
				d.grille[cle].pub = -1
		changement.emit()


# ---------------------------------------------------------------- L'équipe

func _creer_journaliste(talent: float) -> Dictionary:
	var femme := _hasard.randf() < 0.5
	var prenoms: Array = Donnees.PRENOMS_F if femme else Donnees.PRENOMS_H
	talent = clampf(talent, 10.0, 95.0)
	return {"id": _id(), "nom": "%s %s" % [prenoms[_hasard.randi() % prenoms.size()], Donnees.NOMS[_hasard.randi() % Donnees.NOMS.size()]],
		"femme": femme, "specialite": Donnees.THEMES[_hasard.randi() % Donnees.THEMES.size()], "talent": talent,
		"energie": 90.0, "moral": 65.0, "salaire": int(snappedf(8000 + talent * 330, 500)), "etat": "libre", "sujet": {},
		"debut": 0, "fin": 0, "reste": 0, "look": _hasard.randi() % 1000}


func _nouveaux_candidats() -> void:
	d.candidats = []
	for i in 3:
		d.candidats.append(_creer_journaliste(_hasard.randf_range(22, 52) + d.reputation * 0.42))


func places_journalistes() -> int:
	return Donnees.BUREAUX[d.niveaux.journalistes - 1]


func recruter(id: int) -> bool:
	if d.journalistes.size() >= places_journalistes():
		message.emit("Plus de bureau libre. Agrandis la salle des journalistes.", "alerte")
		return false
	if d.minute < Donnees.ARRIVEE or d.minute >= Donnees.DESCENTE:
		message.emit("Les entretiens se font entre 7h et 22h.", "alerte")
		return false
	for c in d.candidats:
		if c.id == id:
			if not peut_payer(c.salaire * 2):
				return false
			_depenser(c.salaire * 2, "Recrutement")
			d.candidats.erase(c)
			c.etat = "libre"
			d.journalistes.append(c)
			evenement.emit("recrue", {"id": c.id})
			message.emit("%s rejoint l'équipe !" % c.nom, "bien")
			changement.emit()
			return true
	return false


func licencier(id: int) -> void:
	var j = journaliste(id)
	if j == null or d.journalistes.size() <= 1:
		message.emit("Il faut garder au moins un journaliste.", "alerte")
		return
	d.journalistes.erase(j)
	for k in d.journalistes:
		k.moral = maxf(0.0, k.moral - 8.0)
	evenement.emit("depart", {"id": id})
	message.emit("%s quitte l'équipe." % j.nom, "info")
	changement.emit()


func prime(id: int) -> void:
	var j = journaliste(id)
	if j and peut_payer(Donnees.COUT_PRIME):
		_depenser(Donnees.COUT_PRIME, "Primes")
		j.moral = minf(100.0, j.moral + 20.0)
		message.emit("Prime pour %s : le moral remonte." % j.nom, "bien")
		changement.emit()


func mettre_en_pause(id: int) -> void:
	var j = journaliste(id)
	if j and j.etat == "libre":
		j.etat = "pause"
		evenement.emit("pause", {"id": id})
		changement.emit()


func reunion(theme: String) -> bool:
	if d.reunion_faite:
		message.emit("La réunion du jour est déjà faite.", "alerte")
		return false
	if d.minute < Donnees.ARRIVEE or d.minute >= 20 * 60:
		message.emit("La réunion se fait entre 7h et 20h.", "alerte")
		return false
	d.reunion_faite = true
	d.theme = theme
	d.reunion_fin = temps() + 30
	for j in d.journalistes:
		if j.etat == "libre":
			j.etat = "reunion"
			j.moral = minf(100.0, j.moral + 6.0)
	evenement.emit("reunion", {})
	message.emit("Réunion de rédaction : priorité à « %s » aujourd'hui." % theme, "info")
	changement.emit()
	return true


func ameliorer(salle: String) -> bool:
	var n: int = d.niveaux[salle]
	if n >= 3:
		return false
	var prix: int = Donnees.SALLES[salle].prix[n - 1]
	if not peut_payer(prix):
		return false
	_depenser(prix, "Travaux")
	d.niveaux[salle] = n + 1
	evenement.emit("travaux", {"salle": salle})
	message.emit("%s passe au niveau %d !" % [Donnees.SALLES[salle].nom, n + 1], "bien")
	changement.emit()
	return true


func entretenir() -> void:
	if peut_payer(Donnees.COUT_ENTRETIEN):
		_depenser(Donnees.COUT_ENTRETIEN, "Entretien")
		d.materiel = 100.0
		d.proprete = 100.0
		message.emit("Grand ménage et matériel révisé : tout est comme neuf.", "bien")
		changement.emit()


# ---------------------------------------------------------------- Dilemmes

func _preparer_dilemme() -> void:
	d.dilemme_a = _hasard.randi_range(10 * 60 + 5, 17 * 60) if d.jour >= 2 and _hasard.randf() < 0.65 else -1


func _ouvrir_dilemme() -> void:
	if d.dilemmes_vus.size() >= Donnees.DILEMMES.size():
		d.dilemmes_vus = []
	var i := _hasard.randi() % Donnees.DILEMMES.size()
	while i in d.dilemmes_vus:
		i = (i + 1) % Donnees.DILEMMES.size()
	d.dilemmes_vus.append(i)
	d.dilemme_a = -1
	en_attente = true
	dilemme_ouvert.emit(Donnees.DILEMMES[i])


func choisir(choix: Dictionary) -> void:
	var e: Dictionary = choix.effets
	if e.get("argent", 0) > 0:
		_gagner(e.argent, "Divers")
	elif e.get("argent", 0) < 0:
		_depenser(-e.argent, "Divers")
	_reputation(e.get("reputation", 0))
	d.proprete = clampf(d.proprete + e.get("proprete", 0), 0.0, 100.0)
	d.materiel = clampf(d.materiel + e.get("materiel", 0), 0.0, 100.0)
	for j in d.journalistes:
		j.moral = clampf(j.moral + e.get("moral", 0), 0.0, 100.0)
	if e.has("scoop"):
		d.reportages.append({"id": _id(), "titre": "Enquête : les documents qui dérangent", "theme": "Politique", "qualite": 88.0,
			"verifie": true, "risque": 0.0, "cree": temps(), "passages": 0, "auteur": "La rédaction"})
	en_attente = false
	message.emit(choix.suite, "info")
	changement.emit()


# ---------------------------------------------------------------- Aide du premier jour

func _tuto(etape: int) -> void:
	if d.tuto == etape:
		d.tuto += 1


func objectif() -> String:
	match int(d.tuto):
		0: return "Étape 1 sur 4 : ouvre « Sujets » et envoie un journaliste sur le terrain."
		1:
			for cle in ["matin", "midi", "soir"]:
				if d.minute < Donnees.EDITIONS[cle].heure:
					return "Étape 2 sur 4 : ouvre « Éditions » et place un reportage dans le %s." % Donnees.EDITIONS[cle].nom
			return "Étape 2 sur 4 : ouvre « Éditions » et prépare le JT de demain matin."
		2: return "Étape 3 sur 4 : ouvre « Pub », signe un contrat, puis ajoute cette pub dans un JT."
		3: return "Étape 4 sur 4 : regarde le résultat à la prochaine édition."
	return ""
