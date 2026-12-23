extends Node
## Les règles du jeu. Ce fichier ne dessine rien : il fait avancer le temps, travailler l'équipe et compter l'argent.
## Monde (la 3D) et Interface (les menus) lisent "d" et écoutent les signaux.

signal message(texte: String, genre: String, salle: String)      # genre : "info", "bien", "alerte", "direct"
signal changement                                                # un montant, une liste ou une salle a changé
signal evenement(nom: String, infos: Dictionary)                 # pour les animations

var fichier := "user://empire_presse_2.sav"
var d := {}
var vitesse := 1                 # 0 = pause, 1, 2 ou 3
var en_attente := false          # vrai pendant qu'une fenêtre bloque le temps
var active := false
var absence := {}                # ce qui s'est passé pendant que le jeu était fermé
var s := {}                      # totaux des effets des meubles (recalculés à chaque changement)
var _muet := false               # vrai pendant le calcul d'une absence : aucun signal
var _reste := 0.0
var _sauve := 0.0
var _vu := 0
var _al := RandomNumberGenerator.new()


func _ready() -> void:
	_al.randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS


# ---------------------------------------------------------------- Début, sauvegarde, retour

func nouvelle_partie(graine := -1) -> void:
	if graine >= 0:
		_al.seed = graine
	d = {"version": 3, "jour": 1, "minute": 7 * 60 + 40, "argent": float(Donnees.ARGENT_DEPART), "rep": 6.0, "abonnes": 0.0, "salles": {}, "meubles": {}, "pannes": {}, "equipe": [], "candidats": {},
		"reportages": [], "grille": ["rediffusion", "rediffusion", "rediffusion", "rediffusion", "rediffusion", "rediffusion"], "fidelite": {}, "sujets": [], "sujet": -1,
		"recettes": {}, "depenses": {}, "histo": [], "audience": 300.0, "pic": 0.0, "record": 0.0, "note": 0.0, "sponsors": [], "commandes": [], "occasions": [], "prochaine": 0, "boosts": [], "invite": "",
		"journaux": 0, "tuto": 0, "missions": [], "suite": 0, "compteurs": {}, "jour_c": {}, "objectif": {}, "clients": 0.0, "marketing": 0, "dernier": "", "n": 1, "sauve": 0, "heure_max": 0, "vus": 0.0}
	for cle in Donnees.DEPART:
		d.salles[cle] = true
		for i in Donnees.DEPART[cle]:
			d.meubles["%s:%d" % [cle, i]] = Donnees.DEPART[cle][i]
	for e in Donnees.EQUIPE_DEPART:
		_ajouter_employe(_profil(metier_de(e[0]), e[1]), e[0])
	for e in d.equipe:
		e.etat = "poste"
		if e.metier == "journaliste":
			e.fin = temps() + _al.randi_range(10, 40)
	_nouveaux_sujets()
	_missions_suivantes()
	d.prochaine = temps() + 200
	for i in 2:
		_ajouter_reportage(d.equipe[1 + i], 0.34 + i * 0.05)
	_calculer()
	_objectif_du_jour()
	active = true
	vitesse = 1
	absence = {}


func sauvegarder() -> void:
	if d.is_empty():
		return
	d.sauve = int(Time.get_unix_time_from_system())
	d.heure_max = maxi(d.heure_max, d.sauve)
	var f := FileAccess.open(fichier, FileAccess.WRITE)
	if f:
		f.store_var(d)
		f.close()


func _notification(q: int) -> void:
	if q in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT] and active:
		sauvegarder()


func charger() -> bool:
	if not FileAccess.file_exists(fichier):
		return false
	var f := FileAccess.open(fichier, FileAccess.READ)
	var v = f.get_var() if f and f.get_length() > 8 else null
	if typeof(v) != TYPE_DICTIONARY or v.get("version", 0) != 3:
		return false
	d = v
	_calculer()
	active = true
	vitesse = 1
	_retour()
	return true


## Gains hors ligne : l'équipe continue seule, 2 heures au maximum. Changer l'horloge du téléphone ne rapporte rien.
func _retour() -> void:
	absence = {}
	var ici := int(Time.get_unix_time_from_system())
	var vrai: int = ici - maxi(d.sauve, d.heure_max)
	d.sauve = ici
	d.heure_max = maxi(d.heure_max, ici)
	if vrai < 60:
		return
	simuler_absence(vrai)


func simuler_absence(secondes: int) -> void:
	var compte := mini(secondes, Donnees.ABSENCE_MAX)
	var avant := {"argent": d.argent, "rep": d.rep, "audience": _moyenne_audience(), "abonnes": d.abonnes, "c": d.compteurs.duplicate()}
	var r0 := _cumul("r")
	var p0 := _cumul("p")
	_muet = true
	for i in int(compte / 60.0 * Donnees.ABSENCE_RYTHME):
		avancer()
	_muet = false
	var c: Dictionary = {}
	for k in d.compteurs:
		c[k] = d.compteurs[k] - avant.c.get(k, 0)
	absence = {"duree": secondes, "compte": compte, "recettes": _cumul("r") - r0, "depenses": _cumul("p") - p0, "solde": d.argent - avant.argent, "rep": d.rep - avant.rep,
		"abonnes": d.abonnes - avant.abonnes, "audience": d.audience, "actions": c, "dernier": d.dernier}
	changement.emit()


func _cumul(k: String) -> float:
	return d.compteurs.get("total_" + k, 0.0)


func _moyenne_audience() -> float:
	return d.audience


# ---------------------------------------------------------------- Le temps

func temps() -> int:
	return d.jour * 1440 + d.minute


func est_ouvert() -> bool:
	return d.minute >= Donnees.OUVERTURE and d.minute < Donnees.FERMETURE


func rythme() -> float:
	if vitesse == 0 or en_attente:
		return 0.0
	return (Donnees.RYTHME_JOUR if est_ouvert() else Donnees.RYTHME_NUIT) * vitesse


func _process(delta: float) -> void:
	if not active:
		return
	var ici := int(Time.get_unix_time_from_system())
	if _vu > 0 and ici - _vu > 60 and d.sauve > 0:
		_retour()          # le téléphone ou le navigateur avait mis le jeu en sommeil
	_vu = ici
	_reste += minf(delta, 0.25) * rythme()
	while _reste >= 1.0:
		_reste -= 1.0
		avancer()
	_sauve += delta
	if _sauve > 10.0:
		_sauve = 0.0
		sauvegarder()


## Une minute de jeu.
func avancer() -> void:
	d.minute += 1
	if d.minute >= 1440:
		d.minute = 0
		d.jour += 1
	var m: int = d.minute
	match m:
		Donnees.OUVERTURE: _matin()
		510: _conference()
		480: _aide()
		Donnees.FERMETURE: _soir()
	_antenne(m)
	if est_ouvert():
		_accueil()
		_equipe(m)
		_occasions()
		if m % 10 == 0:
			_dix_minutes(m)
	if m % 5 == 0:
		_verifier_missions()


func _dire(t: String, genre := "info", salle := "") -> void:
	d.dernier = t
	if not _muet:
		message.emit(t, genre, salle)


func _signale(nom: String, infos := {}) -> void:
	if not _muet:
		evenement.emit(nom, infos)


func _change() -> void:
	if not _muet:
		changement.emit()


func compte(k: String, n := 1.0) -> void:
	d.compteurs[k] = d.compteurs.get(k, 0.0) + n
	d.jour_c[k] = d.jour_c.get(k, 0.0) + n


# ---------------------------------------------------------------- Argent et réputation

func gagner(n: float, poste: String) -> void:
	d.argent += n
	d.recettes[poste] = d.recettes.get(poste, 0.0) + n
	d.compteurs.total_r = d.compteurs.get("total_r", 0.0) + n


## Bénéfice de la journée en cours.
func net_du_jour() -> float:
	return somme(d.recettes) - somme(d.depenses)


func depenser(n: float, poste: String) -> void:
	d.argent -= n
	d.depenses[poste] = d.depenses.get(poste, 0.0) + n
	d.compteurs.total_p = d.compteurs.get("total_p", 0.0) + n


func peut(n: float) -> bool:
	return d.argent >= n


func somme(t: Dictionary) -> float:
	var r := 0.0
	for k in t:
		r += t[k]
	return r


func reputation(n: float) -> void:
	var avant := rang()
	d.rep = clampf(d.rep + n, 0.0, 100.0)
	if rang() > avant:
		d.rang_max = rang()          # un rang gagné ne se perd jamais
		_dire("Tu deviens « %s » !" % Donnees.RANGS[rang()].nom, "bien")
		_signale("rang", {"rang": rang()})
		_change()


func rang() -> int:
	var r := 0
	for i in Donnees.RANGS.size():
		if d.rep >= Donnees.RANGS[i].rep:
			r = i
	return maxi(r, d.get("rang_max", 0)) if not d.is_empty() else 0


## Recette de publicité, par minute.
func recette_pub() -> float:
	return Donnees.TARIF_PUB * pow(maxf(d.audience, 0.0), 0.62) * (1.0 + s.pub / 100.0)


# ---------------------------------------------------------------- Salles et meubles

func place(id: String) -> Array:
	return Donnees.SALLES[id.get_slice(":", 0)].places[int(id.get_slice(":", 1))]


func metier_de(id: String) -> String:
	return Donnees.MEUBLES[place(id)[0]].get("metier", "")


func niveau(id: String) -> int:
	return d.meubles.get(id, 0)


func ouverte(cle: String) -> bool:
	return d.salles.has(cle)


## Prix de la prochaine étape d'un meuble (0 = déjà au maximum).
func prix_meuble(id: String) -> int:
	var n := niveau(id)
	if n >= 4:
		return 0
	return int(snappedf(Donnees.prix(place(id)[0], n + 1) * (1.0 + s.get("stock", 0.0) / 100.0), 1000))


func rang_meuble(id: String) -> int:
	return Donnees.RANG_NIVEAU[mini(niveau(id) + 1, 4)]


func construire(id: String) -> bool:
	var p := prix_meuble(id)
	if p == 0 or not peut(p) or rang() < rang_meuble(id) or not ouverte(id.get_slice(":", 0)):
		return false
	depenser(p, "Matériel")
	d.meubles[id] = niveau(id) + 1
	d.pannes.erase(id)
	_calculer()
	_signale("meuble", {"id": id, "niveau": d.meubles[id]})
	d.dernier = "%s : %s" % [Donnees.MEUBLES[place(id)[0]].nom, Donnees.NIVEAUX[d.meubles[id]].to_lower()]
	_verifier_missions()
	_change()
	return true


func ouvrir_salle(cle: String) -> bool:
	var i: Dictionary = Donnees.SALLES[cle]
	if ouverte(cle) or not peut(i.prix) or rang() < i.rang:
		return false
	depenser(i.prix, "Travaux")
	d.salles[cle] = true
	_calculer()
	_signale("salle", {"salle": cle})
	_dire("%s : la salle est ouverte" % i.nom, "bien", cle)
	_verifier_missions()
	_change()
	return true


## Fait la somme des effets de tous les meubles qui marchent.
func _calculer() -> void:
	for e in Donnees.EFFETS:
		s[e] = 0.0
	s.niveaux = 0
	for id in d.meubles:
		var n: int = d.meubles[id]
		var m: Dictionary = Donnees.MEUBLES[place(id)[0]]
		s.niveaux += n
		if d.pannes.has(id):
			continue
		var f := 1.0
		if m.has("metier"):
			f = rendement(id)
			if m.metier in ["presentateur", "cadreur"]:
				f = 0.45 + 0.55 * f
		for e in m.effets:
			if e in ["vitesse", "clients", "terrain"]:
				continue
			s[e] += m.effets[e][n - 1] * f
	s.stock = maxf(s.stock, -35.0)
	s.economie = maxf(s.economie, -25.0)
	s.fiable = minf(s.fiable, 92.0)
	s.proprete = minf(s.proprete, 80.0)


## Travail fourni sur un poste, de 0 (personne) à un peu plus de 1.
func rendement(id: String) -> float:
	var r := 0.0
	var n := 0
	for e in d.equipe:
		if e.poste == id:
			r += efficacite(e)
			n += 1
	var max_: int = maxi(Donnees.postes(place(id)[0], niveau(id)), 1)
	return r / max_ if n > 0 else 0.0


func moral() -> float:
	return clampf(45.0 + s.get("ambiance", 0.0) * 1.1 - d.equipe.size() * 0.35 - (25.0 if d.argent < 0 else 0.0), 10.0, 100.0)


func efficacite(e: Dictionary) -> float:
	return (0.62 + 0.09 * e.talent) * (0.7 + 0.3 * e.energie / 100.0) * (0.85 + 0.3 * moral() / 100.0) * (0.6 if d.argent < 0 else 1.0)


func note_studio() -> float:
	return clampf(s.image / 100.0, 0.0, 1.0)


func portee() -> float:
	return (40.0 + s.portee) * 1000.0


# ---------------------------------------------------------------- L'équipe

func _id() -> int:
	d.n += 1
	return d.n


func _profil(metier: String, talent: int) -> Dictionary:
	var femme := _al.randf() < 0.5
	var p: Array = Donnees.PRENOMS_F if femme else Donnees.PRENOMS_H
	return {"nom": p[_al.randi() % p.size()] + " " + Donnees.NOMS[_al.randi() % Donnees.NOMS.size()], "femme": femme, "look": _al.randi() % 9973, "metier": metier, "talent": float(talent),
		"salaire": int(snappedf(Donnees.METIERS[metier].salaire * (0.75 + 0.25 * talent), 500))}


func _ajouter_employe(p: Dictionary, id: String) -> Dictionary:
	var e := p.duplicate()
	var pris := []
	for x in d.equipe:
		if x.poste == id:
			pris.append(x.rang)
	e.merge({"id": _id(), "poste": id, "rang": 1 if pris.has(0) else 0, "energie": 100.0, "etat": "maison", "fin": 0, "van": "", "depuis": d.jour})
	d.equipe.append(e)
	return e


func employe(id: int):
	for e in d.equipe:
		if e.id == id:
			return e
	return null


func equipe_de(cle: String) -> Array:
	return d.equipe.filter(func(e): return e.poste.begins_with(cle + ":"))


## Combien de personnes une salle peut-elle accueillir ? (avec le matériel déjà construit)
func capacite(cle: String) -> int:
	var n := 0
	for i in Donnees.SALLES[cle].places.size():
		var id := "%s:%d" % [cle, i]
		n += Donnees.postes(place(id)[0], niveau(id))
	return n


## Les postes construits où il manque quelqu'un.
func postes_libres(cle: String) -> Array:
	var r := []
	for i in Donnees.SALLES[cle].places.size():
		var id := "%s:%d" % [cle, i]
		var n: int = Donnees.postes(place(id)[0], niveau(id)) - d.equipe.filter(func(e): return e.poste == id).size()
		for k in n:
			r.append(id)
	return r


## Trois personnes proposées pour un métier. Les talents montent avec la réputation.
func candidats(metier: String) -> Array:
	if not d.candidats.has(metier):
		var l := []
		var base := 1 + int(d.rep / 28.0)
		for i in 3:
			l.append(_profil(metier, clampi(base + [-1, 0, 1][i], 1, 5)))
		d.candidats[metier] = l
	return d.candidats[metier]


func prix_embauche(c: Dictionary) -> int:
	return int(snappedf(c.salaire * 1.5, 1000))


func embaucher(metier: String, i: int, id: String) -> bool:
	var c: Dictionary = candidats(metier)[i]
	if not peut(prix_embauche(c)) or not postes_libres(id.get_slice(":", 0)).has(id) or metier_de(id) != metier:
		return false
	depenser(prix_embauche(c), "Recrutement")
	var e := _ajouter_employe(c, id)
	d.candidats.erase(metier)
	if est_ouvert():
		e.etat = "poste"
		e.fin = temps() + 45
	_calculer()
	_signale("embauche", {"id": e.id})
	_dire("%s rejoint l'équipe" % e.nom, "bien", id.get_slice(":", 0))
	_verifier_missions()
	_change()
	return true


func licencier(id: int) -> void:
	var e = employe(id)
	if e == null:
		return
	d.equipe.erase(e)
	_calculer()
	_signale("depart", {"id": id})
	_change()


func prix_formation(e: Dictionary) -> int:
	return int(snappedf(25000 * pow(1.75, e.talent), 1000))


func former(id: int) -> bool:
	var e = employe(id)
	if e == null or e.talent >= 5.0 or not peut(prix_formation(e)):
		return false
	depenser(prix_formation(e), "Formation")
	e.talent = minf(5.0, e.talent + 1.0)
	e.salaire = int(snappedf(Donnees.METIERS[e.metier].salaire * (0.75 + 0.25 * e.talent), 500))
	_calculer()
	_change()
	return true


func _matin() -> void:
	d.recettes = {}
	d.depenses = {}
	d.pic = 0.0
	d.jour_c = {}
	d.candidats = {}
	for e in d.equipe:
		e.energie = 100.0
		e.etat = "poste"
		e.van = ""
		if e.metier == "journaliste":
			e.fin = temps() + _al.randi_range(20, 60)
	var t := temps()
	d.reportages = d.reportages.filter(func(r): return t - r.temps < 2880)
	_nouveaux_sujets()
	_objectif_du_jour()
	_vendre_journaux()
	_calculer()
	_signale("matin")
	_change()


func _soir() -> void:
	for e in d.equipe:
		e.etat = "maison"
		e.van = ""
	d.occasions = []
	_payer_charges()
	_imprimer()
	var r := {"jour": d.jour, "r": somme(d.recettes), "p": somme(d.depenses), "pic": d.pic, "rep": d.rep}
	r.net = r.r - r.p
	d.histo.append(r)
	if d.histo.size() > 14:
		d.histo.pop_front()
	for e in d.equipe:       # on progresse un peu chaque jour
		if e.talent < 5.0:
			e.talent = minf(5.0, e.talent + 0.03)
	for k in Donnees.EMISSIONS:
		d.fidelite[k] = maxf(0.0, d.fidelite.get(k, 0.0) - (0.0 if d.grille.has(k) else 0.10))
	_signale("soir", r)
	_change()


## Ce que coûtera la fin de la journée (à 22h) : {poste: montant}
func charges() -> Dictionary:
	var f: float = 1.0 + s.economie / 100.0
	var paie := 0.0
	for e in d.equipe:
		paie += e.salaire
	return {"Salaires": roundf(paie * (1.0 + s.economie / 250.0)), "Électricité": roundf(s.niveaux * 900.0 * f), "Internet": roundf((4000.0 + d.abonnes * 0.4) * f),
		"Entretien": roundf((d.salles.size() * 2500.0 + d.meubles.size() * 500.0) * f)}


func _payer_charges() -> void:
	var c := charges()
	for k in c:
		depenser(c[k], k)


## Le jeu n'a pas de défaite : si la caisse est vide, le fonds d'aide à la presse la remet à flot.
func _aide() -> void:
	if d.argent < 0.0:
		var n: float = Donnees.AIDE - d.argent
		gagner(n, "Aide à la presse")
		_dire("Le fonds d'aide à la presse te verse %s" % Donnees.francs(n), "bien")
		_change()


func _equipe(m: int) -> void:
	var t := temps()
	for e in d.equipe:
		if e.etat == "maison" or t < e.fin:
			continue
		if e.etat == "pause":
			e.energie = 100.0
			e.etat = "poste"
			e.fin = t + 30
			_signale("poste", {"id": e.id})
			continue
		if e.metier != "journaliste":
			if e.energie < 38.0 and m < 1230:
				_pause(e)
			continue
		var v: float = (1.0 + _effet(e.poste, "vitesse") / 100.0) * efficacite(e)
		match e.etat:
			"poste":
				if e.energie < 30.0:
					_pause(e)
				elif m < 1190:
					e.etat = "terrain"
					e.van = _van_libre()
					var f: float = 1.0 + (_effet(e.van, "terrain") / 100.0 if e.van != "" else -0.1)
					e.fin = t + int(_al.randi_range(75, 125) / f)
					_signale("terrain", {"id": e.id, "van": e.van})
			"terrain":
				e.etat = "ecrit"
				_signale("retour", {"id": e.id, "van": e.van})
				e.van = ""
				e.energie = maxf(0.0, e.energie - 14.0)
				e.fin = t + int(38.0 / v)
			"ecrit":
				e.etat = "poste"
				e.fin = t + int(26.0 / v)
				var q: float = 0.20 + e.talent * 0.07 + niveau(e.poste) * 0.03 + (s.conseil + s.fonds) / 100.0 * 0.38 + _al.randf_range(-0.05, 0.05)
				_ajouter_reportage(e, q)


func _pause(e: Dictionary) -> void:
	e.etat = "pause"
	e.fin = temps() + (28 if ouverte("pause") else 50)
	_signale("pause", {"id": e.id})


func _effet(id: String, e: String) -> float:
	var n := niveau(id)
	return 0.0 if n == 0 or d.pannes.has(id) else float(Donnees.MEUBLES[place(id)[0]].effets.get(e, [0, 0, 0, 0])[n - 1])


func _van_libre() -> String:
	var pris: Array = d.equipe.map(func(e): return e.van)
	var mieux := ""
	for i in 4:
		var id := "parking:%d" % i
		if niveau(id) > niveau(mieux) and not pris.has(id) and not d.pannes.has(id):
			mieux = id
	return mieux


func _ajouter_reportage(e: Dictionary, q: float) -> void:
	var th: Array = Donnees.SUJETS.keys()
	var theme: String = th[_al.randi() % th.size()]
	var l: Array = Donnees.SUJETS[theme]
	var bonus: float = minf(0.24, s.get("montage", 0.0) / 100.0 * 0.13)
	d.reportages.append({"titre": l[_al.randi() % l.size()], "theme": theme, "q": clampf(q + bonus, 0.05, 1.0), "temps": temps(), "auteur": e.nom, "monte": bonus > 0.0})
	if d.reportages.size() > 14:
		d.reportages.sort_custom(func(a, b): return a.q > b.q)
		d.reportages.resize(14)
	compte("reportages")
	_signale("reportage", {"id": e.id, "titre": d.reportages.back().titre})


# ---------------------------------------------------------------- Accueil, web, journal papier

func visites_par_heure() -> float:
	var places := 0.0
	for id in d.meubles:
		if place(id)[0] == "comptoir" and not d.pannes.has(id):
			places += _effet(id, "clients") * rendement(id) * 1.15
	return minf(places, (3.2 + d.rep * 0.26) * (1.0 + s.attente / 100.0))


func prix_annonce() -> float:
	return 2300.0 * (1.0 + d.rep / 45.0)


func _accueil() -> void:
	d.clients += visites_par_heure() / 60.0
	if d.clients >= 1.0:
		d.clients -= 1.0
		var n := snappedf(prix_annonce() * _al.randf_range(0.8, 1.2), 100)
		gagner(n, "Petites annonces")
		compte("visites")
		_signale("client", {"montant": n})
	d.abonnes += abonnes_par_heure() / 60.0


func abonnes_par_heure() -> float:
	return s.web * (0.5 + note_studio()) * (0.4 + d.rep / 60.0) - d.abonnes * 0.0008


func recette_web() -> float:         # par heure
	return d.abonnes * 1.1


func demande_journaux() -> float:
	var q := 0.0
	for r in d.reportages:
		q = maxf(q, r.q)
	return portee() * facteur_rep() * 0.026 * (0.3 + q)


func _imprimer() -> void:
	d.journaux = 0
	var n: int = int(minf(s.papier, demande_journaux()))
	if n > 0:
		depenser(n * Donnees.COUT_IMPRESSION, "Impression")
		d.journaux = n
		_signale("impression", {"n": n})


func _vendre_journaux() -> void:
	if d.journaux > 0:
		gagner(d.journaux * float(Donnees.PRIX_JOURNAL), "Journal papier")
		compte("journaux", d.journaux)
		_dire("%s journaux vendus ce matin" % Donnees.nombre(d.journaux), "bien", "imprimerie")
		_signale("journaux", {"n": d.journaux})
		d.journaux = 0


# ---------------------------------------------------------------- L'antenne

func facteur_rep() -> float:
	return 0.26 + d.rep / 100.0 * 1.2


## Part du public qui regarde la télé à cette heure.
func public_a(m: float) -> float:
	var h := m / 60.0
	var H: Array = Donnees.HEURES
	if h < H[0]:
		return 0.03
	for i in H.size() - 1:
		if h <= H[i + 1]:
			return lerpf(Donnees.PUBLIC[i], Donnees.PUBLIC[i + 1], (h - H[i]) / (H[i + 1] - H[i]))
	return 0.03


## Ce qui passe à l'antenne à la minute m : {genre, cle, nom, debut, fin, case}
func programme(m: int) -> Dictionary:
	for k in Donnees.JT:
		var h: int = Donnees.JT[k].heure
		if m >= h and m < h + Donnees.DUREE_JT:
			return {"genre": "jt", "cle": k, "nom": Donnees.JT[k].nom, "debut": h, "fin": h + Donnees.DUREE_JT, "case": -1}
	for i in Donnees.CASES.size():
		var h: int = Donnees.CASES[i]
		if m >= h and m < h + Donnees.DUREE_EMISSION:
			return {"genre": "emission", "cle": d.grille[i], "nom": Donnees.EMISSIONS[d.grille[i]].nom, "debut": h, "fin": h + Donnees.DUREE_EMISSION, "case": i}
	return {"genre": "creux", "cle": "rediffusion", "nom": "Musique et rediffusions" if m >= Donnees.OUVERTURE else "Programme de nuit", "debut": 0, "fin": 0, "case": -1}


## Les trois meilleurs reportages, pour le prochain journal.
func meilleurs() -> Array:
	var l: Array = d.reportages.duplicate()
	l.sort_custom(func(a, b): return a.q > b.q)
	return l.slice(0, 3)


func talent(metier: String) -> float:
	var t := 0.0
	for e in d.equipe:
		if e.metier == metier and e.etat != "maison":
			t = maxf(t, e.talent / 5.0 * (0.7 + 0.3 * e.energie / 100.0))
	return t


func note_jt() -> float:
	var q := 0.0
	var l := meilleurs()
	for i in 3:
		q += (l[i].q if i < l.size() else 0.06) * [0.5, 0.3, 0.2][i]
	var bonus: float = d.sujets[d.sujet].bonus if d.sujet >= 0 and d.sujet < d.sujets.size() else 0.0
	return clampf(0.46 * q + 0.38 * note_studio() + 0.12 * talent("presentateur") + 0.06 * talent("redacteur") + bonus + (0.12 if d.invite != "" else 0.0), 0.02, 1.0)


func note_emission(cle: String, case_: int) -> float:
	var e: Dictionary = Donnees.EMISSIONS[cle]
	if cle == "rediffusion":
		return 0.07 + 0.05 * note_studio()
	var n: float = e.note + 0.30 * note_studio() + 0.30 * s.idees / 100.0 + 0.10 * talent("presentateur") + 0.15 * d.fidelite.get(cle, 0.0)
	if case_ >= 0:
		n *= 0.45 + 0.55 * e.gout[case_]
		if d.grille.find(cle) < case_:
			n *= 0.8          # deux fois dans la même journée : on se lasse
	return clampf(n, 0.02, 1.0)


func audience_prevue(note: float, m: float) -> float:
	return portee() * public_a(m) * facteur_rep() * (0.04 + 0.96 * pow(note, 1.25)) * (1.0 + s.public / 100.0) * (1.15 if d.marketing > temps() else 1.0)


func peut_programmer(cle: String) -> bool:
	var b: String = Donnees.EMISSIONS[cle].besoin
	if b == "":
		return true
	for id in d.meubles:
		if place(id)[0] == b.get_slice(":", 0) and d.meubles[id] >= int(b.get_slice(":", 1)):
			return true
	return false


func cout_emission(cle: String) -> int:
	return int(snappedf(Donnees.EMISSIONS[cle].cout * (1.0 + rang() * 1.4), 1000))


func programmer(case_: int, cle: String) -> void:
	if peut_programmer(cle):
		d.grille[case_] = cle
		_verifier_missions()
		_change()


func _antenne(m: int) -> void:
	var p := programme(m)
	if p.debut == m:
		if p.genre == "jt":
			d.note = note_jt()
			_signale("jt_debut", {"cle": p.cle, "nom": p.nom, "invite": d.invite})
			_dire("%s : en direct !" % p.nom, "direct", "studio")
		elif p.genre == "emission":
			var c := cout_emission(p.cle)
			if c > 0 and peut(c):
				depenser(c, "Production")
			elif c > 0:
				p.cle = "rediffusion"
			d.note = note_emission(p.cle, p.case)
			d.fidelite[p.cle] = minf(1.0, d.fidelite.get(p.cle, 0.0) + 0.08)
			_signale("emission", {"cle": p.cle, "nom": p.nom})
		_change()
	elif p.genre == "creux":
		d.note = 0.05 + 0.05 * note_studio()
	var f := 1.0
	var t := temps()
	for b in d.boosts:
		if b.fin > t:
			f *= b.f
	d.audience = lerpf(d.audience, audience_prevue(d.note, m) * f, 0.18)
	d.pic = maxf(d.pic, d.audience)
	d.record = maxf(d.record, d.audience)
	gagner(recette_pub() * (0.3 if m < Donnees.OUVERTURE else 1.0), "Publicité")
	if est_ouvert():
		gagner(s.vente / 60.0, "Distributeurs")
	gagner(recette_web() / 60.0, "Site et abonnés")
	if p.genre == "jt" and p.fin == m + 1:
		_fin_jt(p)


func _fin_jt(p: Dictionary) -> void:
	compte("jt")
	var dr := clampf((d.note * 116.0 - 8.0 - d.rep) * 0.05, -0.8, 1.7)
	reputation(dr)
	for sp in d.sponsors:
		gagner(sp.montant, "Sponsors")
		sp.reste -= 1
	d.sponsors = d.sponsors.filter(func(x): return x.reste > 0)
	d.invite = ""
	# Les sujets montrés deviennent moins neufs
	for r in meilleurs():
		r.q *= 0.72
	_dire("%s : %s téléspectateurs" % [p.nom, Donnees.nombre(d.audience)], "bien", "studio")
	_signale("jt_fin", {"cle": p.cle, "nom": p.nom, "audience": d.audience, "note": d.note, "rep": dr})
	_change()


# ---------------------------------------------------------------- Choix du joueur : sujet du jour, publicité

func _nouveaux_sujets() -> void:
	d.sujets = []
	d.sujet = -1
	var th: Array = Donnees.SUJETS.keys()
	var k := _al.randi() % th.size()
	for i in 3:
		var theme: String = th[(k + i * 2) % th.size()]
		var l: Array = Donnees.SUJETS[theme]
		d.sujets.append({"titre": l[_al.randi() % l.size()], "theme": theme, "bonus": [0.03, 0.06, 0.10][i], "cout": [0, 15000, 45000][i] * (1 + rang())})


func choisir_sujet(i: int) -> bool:
	if d.sujet >= 0 or not peut(d.sujets[i].cout):
		return false
	if d.sujets[i].cout > 0:
		depenser(d.sujets[i].cout, "Production")
	d.sujet = i
	compte("sujets")
	_change()
	return true


## 8h30 : conférence de rédaction. Sans choix du joueur, l'équipe prend le sujet gratuit.
func _conference() -> void:
	if d.sujet < 0:
		d.sujet = 0
	_signale("conference")


func prix_marketing() -> int:
	return int(snappedf(30000 + recette_pub() * 90.0, 5000))


func faire_marketing() -> bool:
	if d.marketing > temps() or not peut(prix_marketing()):
		return false
	depenser(prix_marketing(), "Marketing")
	d.marketing = temps() + 1440
	_dire("Ta chaîne s'affiche dans toute la ville : audience +15 % pendant 24 h", "bien")
	_change()
	return true


# ---------------------------------------------------------------- Pannes, énergie

func _dix_minutes(_m: int) -> void:
	for e in d.equipe:
		if e.etat in ["poste", "ecrit"]:
			e.energie = maxf(5.0, e.energie - 1.15)
	_calculer()
	# Pannes : plus il y a de matériel, plus il faut de techniciens
	var t := temps()
	for id in d.pannes.keys():
		if t >= d.pannes[id]:
			var gratuit := talent("technicien") > 0.0
			if not gratuit:
				depenser(prix_reparation(id), "Réparations")
			_reparee(id, "Réparé par l'équipe technique" if gratuit else "Réparé par une entreprise")
	var risque: float = 0.0035 * sqrt(float(s.niveaux)) * (1.0 - s.fiable / 100.0) * (1.0 - s.proprete / 100.0)
	if d.pannes.size() < 2 and d.tuto >= Donnees.TUTO.size() and _al.randf() < risque:
		var l: Array = d.meubles.keys().filter(func(id): return place(id)[0] in ["camera", "lumiere", "console", "mur", "serveur", "montage", "presse", "camionnette", "distrib", "mur_info", "bureau_web"] and not d.pannes.has(id))
		if l.size() > 0:
			var id: String = l[_al.randi() % l.size()]
			d.pannes[id] = t + (int(70.0 / (0.5 + talent("technicien"))) if talent("technicien") > 0.0 else 260)
			_calculer()
			_dire("Panne : %s" % Donnees.MEUBLES[place(id)[0]].nom, "alerte", id.get_slice(":", 0))
			_signale("panne", {"id": id})
			_change()


func prix_reparation(id: String) -> int:
	return int(snappedf(Donnees.prix(place(id)[0], maxi(niveau(id), 1)) * 0.10, 500))


func reparer(id: String) -> bool:
	if not d.pannes.has(id) or not peut(prix_reparation(id)):
		return false
	depenser(prix_reparation(id), "Réparations")
	_reparee(id, "%s : réparé" % Donnees.MEUBLES[place(id)[0]].nom)
	return true


func _reparee(id: String, t: String) -> void:
	d.pannes.erase(id)
	compte("reparations")
	_calculer()
	_dire(t, "bien", id.get_slice(":", 0))
	_signale("reparee", {"id": id})
	_change()


# ---------------------------------------------------------------- Les occasions

func _occasions() -> void:
	var t := temps()
	for c in d.commandes.duplicate():
		if t >= c.fin:
			d.commandes.erase(c)
			gagner(c.montant, "Commandes")
			compte("commandes")
			_dire("Commande livrée à %s : +%s" % [c.nom, Donnees.francs(c.montant)], "bien", "montage" if ouverte("montage") else "studio")
			_change()
	var n: int = d.occasions.size()
	d.occasions = d.occasions.filter(func(o): return o.fin > t)
	if n != d.occasions.size():
		_change()
	if t < d.prochaine or _muet or d.minute < 480 or d.minute > 1240 or d.tuto < Donnees.TUTO.size():
		return
	d.prochaine = t + _al.randi_range(110, 220)
	if d.occasions.size() < 3:
		proposer(["info", "info", "invite", "sponsor", "sponsor", "commande", "commande", "pic"][_al.randi() % 8])


func proposer(genre: String) -> void:
	var o: Dictionary = Donnees.OCCASIONS[genre]
	if genre == "sponsor" and d.sponsors.size() >= 3 or d.occasions.any(func(x): return x.genre == genre):
		return
	var r := recette_pub()
	var qui: String = {"info": Donnees.ALERTES, "invite": Donnees.INVITES}.get(genre, Donnees.ANNONCEURS)[_al.randi() % 6]
	var montant: float = {"sponsor": maxf(14000, r * _al.randf_range(35, 60)), "commande": maxf(45000, r * _al.randf_range(110, 190)), "info": -maxf(4000, r * 12), "invite": -maxf(9000, r * 25), "pic": 0.0}[genre]
	d.occasions.append({"id": _id(), "genre": genre, "qui": qui, "texte": (o.texte % qui) if "%s" in o.texte else o.texte, "montant": snappedf(montant, 1000), "fin": temps() + o.duree, "duree": o.duree})
	_signale("occasion", {"genre": genre})
	_change()


func accepter(id: int) -> bool:
	for o in d.occasions:
		if o.id != id:
			continue
		if o.montant < 0.0 and not peut(-o.montant):
			return false
		d.occasions.erase(o)
		if o.montant < 0.0:
			depenser(-o.montant, "Production")
		match o.genre:
			"info":
				d.boosts.append({"f": 1.6, "fin": temps() + 60})
				reputation(0.8)
				_ajouter_reportage({"nom": "Édition spéciale", "id": 0}, 0.72)
				d.reportages.back().titre = o.qui
			"pic": d.boosts.append({"f": 1.5, "fin": temps() + 60})
			"invite": d.invite = o.qui
			"sponsor":
				d.sponsors.append({"nom": o.qui, "montant": o.montant, "reste": 9})
				compte("sponsors")
			"commande": d.commandes.append({"nom": o.qui, "montant": o.montant, "fin": temps() + 360})
		_signale("accepte", {"genre": o.genre})
		_verifier_missions()
		_change()
		return true
	return false


func refuser(id: int) -> void:
	d.occasions = d.occasions.filter(func(o): return o.id != id)
	_change()


# ---------------------------------------------------------------- Missions

func avancement(cle: String) -> float:
	var a := cle.get_slice(":", 0)
	var b := cle.get_slice(":", 1) if ":" in cle else ""
	match a:
		"meubles", "niveau":
			var n := 0
			for id in d.meubles:
				if place(id)[0] == b:
					n = n + 1 if a == "meubles" else maxi(n, d.meubles[id])
			return n
		"equipe": return d.equipe.filter(func(e): return e.metier == b).size()
		"salle": return 1.0 if ouverte(b) else 0.0
		"programmes": return d.grille.filter(func(g): return g != "rediffusion").size()
		"audience": return d.record
		"audience_jour": return d.pic
		"rang": return rang()
		"abonnes": return d.abonnes
		"jour": return d.jour_c.get(b, 0.0)
	return d.compteurs.get(a, 0.0)


func _missions_suivantes() -> void:
	while d.missions.size() < 3:
		if d.suite < Donnees.MISSIONS.size():
			d.missions.append(Donnees.MISSIONS[d.suite].duplicate())
		else:         # la liste est finie : de nouveaux défis, sans fin
			var k: int = d.suite - Donnees.MISSIONS.size() + 1
			d.missions.append([["reportages", int(d.compteurs.get("reportages", 0)) + 40, "Rapporte encore 40 reportages", 400000 * k, "redaction"], ["audience", int(snappedf(d.record * 1.25, 1000)), "Bats ton record : %s téléspectateurs" % Donnees.nombre(snappedf(d.record * 1.25, 1000)), 600000 * k, "studio"],
				["abonnes", int(d.abonnes * 1.3) + 500, "%s abonnés sur le site" % Donnees.nombre(int(d.abonnes * 1.3) + 500), 400000 * k, "archives"]][k % 3])
		d.suite += 1


func mission_prete(m: Array) -> bool:
	return avancement(m[0]) >= m[1]


func tuto() -> Array:
	return Donnees.TUTO[d.tuto] if d.tuto < Donnees.TUTO.size() else []


func _verifier_missions() -> void:
	var t := tuto()
	if t.size() > 0 and mission_prete(t):
		d.tuto += 1
		gagner(t[3], "Missions")
		_signale("tuto", {"texte": t[2], "gain": t[3], "fini": d.tuto >= Donnees.TUTO.size()})
		if d.tuto >= Donnees.TUTO.size():
			d.prochaine = temps() + 60
		_change()
	var o: Dictionary = d.objectif
	if not o.is_empty() and not o.fait and avancement(o.cle) >= o.but:
		o.fait = true
		gagner(o.gain, "Missions")
		reputation(0.5)
		_dire("Objectif du jour réussi : +%s" % Donnees.francs(o.gain), "bien")
		_change()


## Le joueur touche une mission terminée : il reçoit la récompense, une autre mission arrive.
func recuperer(i: int) -> bool:
	var m: Array = d.missions[i]
	if not mission_prete(m):
		return false
	gagner(m[3], "Missions")
	reputation(0.6)
	d.missions.remove_at(i)
	_missions_suivantes()
	_change()
	return true


func _objectif_du_jour() -> void:
	var g := snappedf(maxf(30000.0, recette_pub() * 70.0), 5000)
	var j: int = d.equipe.filter(func(e): return e.metier == "journaliste").size()
	var l := [{"cle": "jour:reportages", "but": maxi(3, j * 3), "texte": "Rapporte %d reportages aujourd'hui" % maxi(3, j * 3)}, {"cle": "jour:visites", "but": maxi(15, int(visites_par_heure() * 11)), "texte": "Reçois %d visiteurs aujourd'hui" % maxi(15, int(visites_par_heure() * 11))},
		{"cle": "audience_jour", "but": int(snappedf(maxf(2000.0, d.record * 0.9), 100)), "texte": "Atteins %s téléspectateurs aujourd'hui" % Donnees.nombre(snappedf(maxf(2000.0, d.record * 0.9), 100))}]
	d.objectif = l[_al.randi() % l.size()]
	d.objectif.merge({"gain": g, "fait": false})
