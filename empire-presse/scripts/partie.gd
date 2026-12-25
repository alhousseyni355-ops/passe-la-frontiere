extends Node
## Les règles du jeu. Ce fichier ne dessine rien : il fait avancer le temps, travailler l'équipe et compter l'argent.
## Monde (la 3D) et Interface (les menus) lisent "d" et écoutent les signaux.

const ACHATS := ["Matériel", "Recrutement", "Formation"]      # choisis par le joueur, à part des frais de tous les jours
const STUDIO := ["journaliste", "cameraman", "meteo"]        # ils vont en studio pour l'antenne, et en salle de pause le reste du temps
const HORAIRES := ["imprimeur", "agent", "technicien"]      # ils ont leurs propres horaires
const CASSETTE := ["realisateur", "monteur", "archiviste"]      # ils font voyager les cassettes, du studio aux archives
## Ce qui appartient à une seule chaîne ; l'argent, la réputation et les missions sont communs.
const PAR_VILLE := ["meubles", "pannes", "equipe", "candidats", "reportages", "grille", "fidelite", "invite", "journaux", "imprimes", "tirage", "stock", "camions", "soin", "propre", "cassettes", "armoires", "antenne", "colere", "greve", "audience", "note", "courbe", "boosts", "clients"]
const INTERVIEW := [45, 85]                                  # l'interview : de la 45e à la 85e minute du journal
const HEURES_OUVERTES := (Donnees.FERMETURE - Donnees.OUVERTURE) / 60.0

signal message(texte: String, genre: String, salle: String)      # genre : "info", "bien", "alerte", "direct"
signal changement                                                # un montant, une liste ou une salle a changé
signal evenement(nom: String, infos: Dictionary)                 # pour les animations

var fichier := "user://empire_presse_3.sav"
var d := {}
var acceleration := 1.0          # pour les essais seulement : dans le jeu, une minute dure toujours une seconde
var active := false
var charge_le := 0               # date de la partie chargée (0 : nouvelle partie)
var absence := {}                # ce qui s'est passé pendant que le jeu était fermé
var s := {}                      # totaux des effets des meubles (recalculés à chaque changement)
var _muet := false               # vrai pendant le calcul d'une absence : aucun signal
var _reste := 0.0
var _sauve := 0.0
var _tic := 0              # heure de la dernière image, en millisecondes
var _vu := 0
var _al := RandomNumberGenerator.new()
var pret := Callable()           # donné par Monde : dit ce qui manque dans un studio ("" : tout le monde est en place)


func _ready() -> void:
	_al.randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS


# ---------------------------------------------------------------- Début, sauvegarde, retour

func nouvelle_partie(graine := -1) -> void:
	if graine >= 0:
		_al.seed = graine
	Donnees.choisir_plan(0)
	_suite = {}
	_suite_de = []
	d = {"version": 6, "jour": 1, "minute": Donnees.DEBUT, "argent": float(Donnees.ARGENT_ESSAI if Donnees.ESSAI else Donnees.ARGENT_DEPART), "rep": 6.0, "abonnes": 0.0, "sujets": [], "sujet": -1,
		"recettes": {}, "depenses": {}, "heure_r": {}, "heure_p": {}, "histo": [], "pic": 0.0, "record": 0.0, "sponsors": [], "marches": [], "occasions": [], "prochaine": 0, "ville": 0, "villes": {}, "temps_qu_il_fait": "soleil",
		"tuto": 0, "missions": [], "suite": 0, "compteurs": {}, "jour_c": {}, "objectif": {}, "marketing": 0, "dernier": "", "n": 1, "sauve": 0, "heure_max": 0, "vus": 0.0}
	d.merge(chaine_neuve())
	charge_le = 0
	_nouveaux_sujets()
	_missions_suivantes()
	d.prochaine = temps() + 150
	_calculer()
	_objectif_du_jour()
	active = true
	_reste = 0.0
	absence = {}


## Une chaîne qui ouvre : un premier meuble dans chaque salle.
static func chaine_neuve() -> Dictionary:
	var v := {"meubles": {}, "pannes": {}, "equipe": [], "candidats": {}, "reportages": [], "grille": ["rediffusion", "rediffusion", "quizculture", "debat", "quizjeu"], "fidelite": {}, "invite": {}, "journaux": 0, "imprimes": 0, "tirage": 0, "stock": 0,
		"camions": {}, "soin": {}, "propre": {}, "cassettes": [], "armoires": {}, "antenne": {}, "colere": 0.0, "greve": 0, "audience": 0.0, "note": 0.0, "courbe": [], "boosts": [], "clients": 0.0}
	for cle in Donnees.DEPART:
		for i in Donnees.DEPART[cle]:
			v.meubles["%s:%d" % [cle, i]] = Donnees.DEPART[cle][i]
	return v


func sauvegarder() -> void:
	if d.is_empty():
		return
	d.sauve = int(Time.get_unix_time_from_system())
	d.heure_max = maxi(d.heure_max, d.sauve)
	var f := FileAccess.open(fichier, FileAccess.WRITE)
	if f:
		f.store_var(d)
		f.close()
	Nuage.ecrire(d)


func _notification(q: int) -> void:
	if q in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT] and active:
		sauvegarder()


func charger() -> bool:
	var v = _lire_fichier()
	var w = Nuage.lire()               # la copie gardée par la page web (téléphone et en ligne)
	if typeof(w) == TYPE_DICTIONARY and (typeof(v) != TYPE_DICTIONARY or w.get("sauve", 0) > v.get("sauve", 0)):
		v = w
	return reprendre(v)


func _lire_fichier() -> Variant:
	if not FileAccess.file_exists(fichier):
		return null
	var f := FileAccess.open(fichier, FileAccess.READ)
	return f.get_var() if f and f.get_length() > 8 else null


## Remet une partie enregistrée en route. Une partie d'une ancienne version du jeu est convertie.
func reprendre(v) -> bool:
	if typeof(v) != TYPE_DICTIONARY or not v.get("version", 0) in [4, 5, 6]:
		return false
	charge_le = v.get("sauve", 0)
	d = v
	Donnees.choisir_plan(d.get("ville", 0))
	if d.version < 6:
		_convertir()
	_calculer()
	active = true
	_reste = 0.0
	_retour()
	return true


## Ancienne version -> version 5 du jeu : l'immeuble a changé. Chaque meuble retrouve une place dans sa salle, avec son niveau et ses employés.
func _convertir() -> void:
	if d.version == 4:
		for n in Donnees.NOUVELLES_MISSIONS:
			if d.suite > n:
				d.suite += 1
	var ancien: Dictionary = d.meubles
	var neuf := chaine_neuve()
	var ou := {}                   # ancienne place -> nouvelle place
	var rendu := 0.0
	var l := ancien.keys()
	l.sort_custom(func(a, b): return ancien[a] > ancien[b])
	for id in l:
		var cle: String = id.get_slice(":", 0)
		var types: Array = Donnees.ANCIENNES.get(cle, [])
		var i := int(id.get_slice(":", 1))
		var m: String = types[i] if i < types.size() else ""
		for k in Donnees.PIECES[cle].places.size() if m != "" else 0:
			var q := "%s:%d" % [cle, k]
			if Donnees.PIECES[cle].places[k][0] == m and not ou.values().has(q):
				ou[id] = q
				neuf.meubles[q] = maxi(ancien[id], neuf.meubles.get(q, 0))
				break
		if not ou.has(id) and Donnees.MEUBLES.has(m):
			rendu += Donnees.prix(m, ancien[id])
	d.argent = maxf(d.argent + rendu, Donnees.ARGENT_ESSAI if Donnees.ESSAI else 0.0)
	d.meubles = neuf.meubles
	var equipe: Array = d.equipe.filter(func(e): return ou.has(e.poste))
	for e in equipe:
		e.poste = ou[e.poste]
		e.tache = ""
	d.equipe = equipe
	for k in ["pannes", "camions", "soin", "propre", "invite"]:
		d[k] = {}
	d.stock = d.get("imprimes", 0)
	d.imprimes = 0
	d.tirage = 0
	d.merge(neuf)
	d.merge({"ville": 0, "villes": {}, "temps_qu_il_fait": "soleil"})
	d.version = 6
	for e in d.equipe:
		if e.metier in HORAIRES:
			_prendre_service(e)


## Gains hors ligne : l'équipe continue seule, 2 heures au maximum. Changer l'horloge du téléphone ne rapporte rien.
func _retour() -> void:
	absence = {}
	var ici := int(Time.get_unix_time_from_system())
	var vrai: int = ici - maxi(d.sauve, d.heure_max)
	d.sauve = ici
	d.heure_max = maxi(d.heure_max, ici)
	if vrai < 60 or guide_bloque():
		return
	simuler_absence(vrai)


func simuler_absence(secondes: int) -> void:
	var compte_ := mini(secondes, Donnees.ABSENCE_MAX)
	var avant := {"argent": d.argent, "rep": d.rep, "abonnes": d.abonnes, "c": d.compteurs.duplicate()}
	_muet = true
	var tours := int(compte_ / 60.0 * Donnees.ABSENCE_RYTHME)
	var caisse := [0.0]
	for i in tours:
		avancer()
		if int((i + 1) * 24.0 / tours) > caisse.size() - 1:      # 24 points pour la courbe
			caisse.append(d.argent - avant.argent)
	_muet = false
	var c: Dictionary = {}
	for k in d.compteurs:
		c[k] = d.compteurs[k] - avant.c.get(k, 0)
	absence = {"duree": secondes, "compte": compte_, "recettes": c.get("total_r", 0.0), "depenses": c.get("total_p", 0.0), "solde": d.argent - avant.argent, "rep": d.rep - avant.rep,
		"abonnes": d.abonnes - avant.abonnes, "audience": d.record, "actions": c, "dernier": d.dernier, "courbe": caisse}
	changement.emit()


# ---------------------------------------------------------------- Le temps

func temps() -> int:
	return d.jour * 1440 + d.minute


func est_ouvert() -> bool:
	return d.minute >= Donnees.OUVERTURE and d.minute < Donnees.FERMETURE


## Pendant le guide, l'horloge attend que le studio soit prêt et que le premier reporter soit parti.
func guide_bloque() -> bool:
	return not d.is_empty() and d.tuto < Donnees.TUTO_LIBRE


func rythme() -> float:
	return 0.0 if guide_bloque() else Donnees.RYTHME * acceleration


func _process(delta: float) -> void:
	if not active:
		return
	var ici := int(Time.get_unix_time_from_system())
	if _vu > 0 and ici - _vu > 60 and d.sauve > 0:
		_retour()          # le téléphone ou le navigateur avait mis le jeu en sommeil
	_vu = ici
	if guide_bloque():
		_aider_guide()
	_reste += minf(delta, 0.25) * rythme()
	while _reste >= 1.0:
		_reste -= 1.0
		avancer()
	var tic := Time.get_ticks_msec()          # en temps réel : même un téléphone lent enregistre toutes les dix secondes
	_sauve += clampf((tic - _tic) / 1000.0, 0.0, 5.0)
	_tic = tic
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
	if est_ouvert():
		_antenne(m)
		_accueil()
		_equipe(m)
		_occasions()
		if m % 10 == 0:
			_dix_minutes(m)
	if d.pannes.size() > 0:
		_reparations()
	if m % 60 == 0 and m > Donnees.OUVERTURE and m <= Donnees.FERMETURE:
		_heure()
	if m == Donnees.FERMETURE:
		_soir()
	_horaires(m)
	_imprimerie(m)
	_camions(m)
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
		_sauve = maxf(_sauve, 8.0)          # chaque décision est enregistrée dans les deux secondes
		changement.emit()


func compte(k: String, n := 1.0) -> void:
	d.compteurs[k] = d.compteurs.get(k, 0.0) + n
	d.jour_c[k] = d.jour_c.get(k, 0.0) + n


# ---------------------------------------------------------------- Argent et réputation

func gagner(n: float, poste: String) -> void:
	d.argent += n
	d.recettes[poste] = d.recettes.get(poste, 0.0) + n
	d.compteurs.total_r = d.compteurs.get("total_r", 0.0) + n


## Recette ou dépense de tous les jours : mise de côté, puis comptée au changement d'heure.
func cumuler(n: float, poste: String) -> void:
	var t: Dictionary = d.heure_r if n >= 0.0 else d.heure_p
	t[poste] = t.get(poste, 0.0) + absf(n)


## Toutes les heures, de 7h à 22h : les recettes de l'heure entrent en caisse, les frais de l'heure sont payés.
func _heure() -> void:
	var c := charges()
	for k in c:
		cumuler(-c[k] / HEURES_OUVERTES, k)
	var r := roundf(somme(d.heure_r))
	var p := roundf(somme(d.heure_p))
	for k in d.heure_r:
		gagner(d.heure_r[k], k)
	for k in d.heure_p:
		depenser(d.heure_p[k], k)
	for k in d.villes:                 # les autres chaînes continuent de travailler
		var gain := net_chaine(int(k))
		gagner(gain, "Chaîne de %s" % Donnees.PLANS[int(k)].nom)
		r += gain
	d.argent = roundf(d.argent)
	_signale("heure", {"r": r, "p": p, "net": r - p, "detail": d.heure_r})
	d.courbe.append({"h": posmod(int(d.minute / 60.0) - 1, 24), "net": r - p})
	d.heure_r = {}
	d.heure_p = {}
	_change()


## Bénéfice de la journée en cours : recettes moins frais. Les achats du joueur n'y comptent pas ;
## la nuit, il est à zéro.
func net_du_jour() -> float:
	return somme(d.recettes) - somme(d.depenses) + achats_du_jour()


func achats_du_jour() -> float:
	var n := 0.0
	for k in ACHATS:
		n += d.depenses.get(k, 0.0)
	return n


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


## Prix de la prochaine étape d'un meuble (0 = déjà au maximum).
func prix_meuble(id: String) -> int:
	var n := niveau(id)
	if n >= 4:
		return 0
	return int(snappedf(Donnees.prix(place(id)[0], n + 1) * (1.0 + s.get("stock", 0.0) / 100.0), 1000))


func rang_meuble(id: String) -> int:
	return 0 if Donnees.ESSAI else Donnees.RANG_NIVEAU[mini(niveau(id) + 1, 4)]


func construire(id: String) -> bool:
	var p := prix_meuble(id)
	if p == 0 or not peut(p) or rang() < rang_meuble(id):
		return false
	depenser(p, "Matériel")
	d.meubles[id] = niveau(id) + 1
	_fin_panne(id)
	_calculer()
	_signale("meuble", {"id": id, "niveau": d.meubles[id]})
	if d.armoires.has(id):
		d.erase("plein")
	d.dernier = "%s : %s" % [Donnees.MEUBLES[place(id)[0]].nom, Donnees.NIVEAUX[d.meubles[id]].to_lower()]
	_verifier_missions()
	_change()
	return true


## Fait la somme des effets de tous les meubles qui marchent.
func _calculer() -> void:
	for e in Donnees.EFFETS:
		s[e] = 0.0
	s.niveaux = 0
	s.objets = 0
	for id in d.meubles:
		var n: int = d.meubles[id]
		var m: Dictionary = Donnees.MEUBLES[place(id)[0]]
		if not m.has("deco"):          # le décor ne coûte rien à l'usage
			s.niveaux += n
			s.objets += 1
		if d.pannes.has(id):
			continue
		var f := 1.0
		if m.has("metier"):
			f = rendement(id)
			if m.metier in STUDIO:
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


## L'humeur de l'équipe, de 10 à 100 : salle de pause, décoration, propreté, taille de l'équipe et caisse.
func moral() -> float:
	return clampf(44.0 + 60.0 * (1.0 - exp(-s.get("ambiance", 0.0) / 70.0)) + 8.0 * proprete() - d.equipe.size() * 0.38 - (25.0 if d.argent < 0 else 0.0), 10.0, 100.0)


func efficacite(e: Dictionary) -> float:
	if e.etat == "greve":
		return 0.0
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
	e.merge({"id": _id(), "poste": id, "rang": 1 if pris.has(0) else 0, "energie": 100.0, "etat": "maison", "fin": 0, "van": "", "mission": 0, "depuis": d.jour})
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
	if metier in HORAIRES:
		_prendre_service(e)
	elif d.greve > 0 and est_ouvert():
		e.etat = "poste"                          # un nouveau venu ne fait pas grève
	elif est_ouvert() and metier != "reporter":      # un reporter attend chez lui qu'on l'envoie
		e.etat = "pause" if metier in STUDIO and _veut(e, d.minute) != "poste" else "poste"
		e.fin = temps() + (30 if e.etat == "poste" else 0)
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
	_lacher(e)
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
	d.jour_c = {}
	d.courbe = []
	d.candidats = {}
	d.antenne = {}
	d.temps_qu_il_fait = ["soleil", "soleil", "nuages", "nuages", "pluie", "orage", "vent"][_al.randi() % 7]
	for e in d.equipe:
		e.energie = 100.0
		e.van = ""
		if e.metier in ["reporter", "imprimeur", "agent"]:
			continue
		# Ceux de l'antenne commencent par le petit déjeuner, en salle de pause
		e.etat = "greve" if d.greve > 0 else ("pause" if e.metier in STUDIO and _veut(e, d.minute) != "poste" else "poste")
		e.fin = temps()
	var t := temps()
	d.reportages = d.reportages.filter(func(r): return t - r.temps < 2880)
	_nouveaux_sujets()
	_objectif_du_jour()
	_calculer()
	_signale("matin")
	_change()


## 22h : l'équipe rentre ; les imprimeurs et les agents d'entretien restent. Les compteurs du jour et l'antenne repartent de zéro jusqu'au matin.
func _soir() -> void:
	for e in d.equipe:
		if e.etat in ["terrain", "ecrit", "livre"]:      # personne ne perd son travail
			_finir_mission(e)
		_lacher(e)
		e.van = ""
		if e.metier in ["imprimeur", "agent"]:
			continue
		e.etat = "maison"
	d.occasions = []
	var frais: float = somme(d.depenses) - achats_du_jour()
	var r := {"jour": d.jour, "r": somme(d.recettes), "p": frais, "achats": achats_du_jour(), "pic": d.pic, "rep": d.rep}
	r.net = r.r - r.p
	d.histo.append(r)
	if d.histo.size() > 14:
		d.histo.pop_front()
	d.recettes = {}
	d.depenses = {}
	d.pic = 0.0
	d.audience = 0.0
	d.note = 0.0
	d.antenne = {}
	d.invite = {}
	for e in d.equipe:       # on progresse un peu chaque jour
		if e.talent < 5.0:
			e.talent = minf(5.0, e.talent + 0.05)
	for k in Donnees.EMISSIONS:
		d.fidelite[k] = maxf(0.0, d.fidelite.get(k, 0.0) - (0.0 if d.grille.has(k) else 0.10))
	_signale("soir", r)
	_change()


## Frais d'une journée, payés un peu à chaque heure : {poste: montant}
func charges() -> Dictionary:
	var f: float = 1.0 + s.economie / 100.0
	var paie := 0.0
	for e in d.equipe:
		paie += e.salaire
	return {"Salaires": roundf(paie * (1.0 + s.economie / 250.0)), "Électricité": roundf(s.niveaux * 900.0 * f), "Internet": roundf((4000.0 + d.abonnes * 0.4) * f),
		"Entretien": roundf(s.objets * 1500.0 * f)}


## Le jeu n'a pas de défaite : si la caisse est vide, le fonds d'aide à la presse la remet à flot.
func _aide() -> void:
	if d.argent < 0.0:
		var n: float = Donnees.AIDE - d.argent
		gagner(n, "Aide à la presse")
		_dire("Le fonds d'aide à la presse te verse %s" % Donnees.francs(n), "bien")
		_change()


func _equipe(m: int) -> void:
	var t := temps()
	var ici := [int(m / 5.0), d.jour, d.ville, d.antenne.get("h", 0), d.antenne.get("etat", "")]
	if ici != _suite_de:                 # calculé une seule fois pour toute l'équipe, toutes les cinq minutes
		_suite_de = ici
		for cle in ["studio", "emissions", "quiz"]:
			_suite[cle] = a_venir(cle, m)
	for e in d.equipe.duplicate():
		if e.etat == "greve":
			continue
		if e.metier in STUDIO:
			var veut := _veut(e, m)
			if e.etat != veut:
				e.etat = veut
				_signale(veut, {"id": e.id})
		elif e.metier == "reporter":
			if e.etat != "maison" and t >= e.fin:
				_reporter(e, t)
		elif e.etat == "cassette":
			if t >= e.fin:
				_porter_cassette(e, t)
		elif e.metier in HORAIRES or e.etat == "maison":
			continue
		elif e.etat == "poste" and e.metier in CASSETTE and _prendre_cassette(e, t):
			continue
		elif t < e.fin:
			continue
		elif e.etat == "pause":
			e.energie = 100.0
			e.etat = "poste"
			e.fin = t + 30
			_signale("poste", {"id": e.id})
		elif e.energie < 38.0 and m < 1230:
			_pause(e)
	if _muet and m % 20 == 0 and m < 1140 and d.greve == 0:      # pendant une absence, les reporters travaillent seuls
		for e in reporters_libres():
			envoyer([e.id])


var _suite := {}
var _suite_de := []


## Où doit être quelqu'un de l'antenne à la minute m : en salle de pause, au maquillage ou en studio.
func _veut(e: Dictionary, m: int) -> String:
	var salle: String = e.poste.get_slice(":", 0)
	if en_direct() == salle and e.etat != "poste":      # la porte est fermée : plus personne n'entre
		return "pause"
	var p: Dictionary = _suite[salle] if _suite.has(salle) else a_venir(salle, m)
	if p.is_empty():
		return "pause"
	var h: int = p.debut - avance(salle)
	if e.get("appel", 0) == d.jour * 1440 + p.debut or m >= h + retard_de(e, p.debut):
		return "poste"
	if e.metier != "cameraman" and m >= h - 34 and m >= Donnees.OUVERTURE + 20 and loge_ouverte():
		return "loge"
	return "pause"


## Combien de minutes avant l'émission l'équipe se met en route : selon la distance entre la salle de pause et le studio.
func avance(salle: String) -> int:
	return maxi(Donnees.PREPARATION.equipe, 14 + maxi(trajet("pause:0", salle + ":0"), trajet("loges:0", salle + ":0")))


## Une équipe de mauvaise humeur ou fatiguée traîne en salle de pause : l'émission risque de commencer en retard.
func retard_de(e: Dictionary, h: int) -> int:
	if _muet:
		return 0
	var hasard := float((int(e.id) * 7919 + h * 13 + int(d.jour) * 131) % 100) / 100.0
	return int((clampf((62.0 - moral()) * 1.5, 0.0, 45.0) + (12.0 if e.energie < 35.0 else 0.0)) * hasard)


var _heures := {}


## La prochaine émission de ce studio (ou celle qui s'y tourne). {} s'il n'y en a plus aujourd'hui.
func a_venir(salle: String, m: int) -> Dictionary:
	if _heures.is_empty():
		_heures = {"studio": Donnees.JT.values().map(func(k): return [k.heure, Donnees.DUREE_JT]), "emissions": Donnees.CASES.map(func(c): return [c, Donnees.DUREE_EMISSION])}
		_heures.studio.sort()
	for x in _heures.studio if salle == "studio" else _heures.emissions:
		if m < x[0] + x[1] and not (d.antenne.get("h", -1) == x[0] and d.antenne.etat in ["annule", "fini"]):
			var p := programme(x[0])
			if p.salle == salle:
				return p
	return {}


## Ce qui se passe dans ce studio : "" (rien), "prepare" (tout le monde arrive), "attente" (en retard), "direct".
func etat_studio(salle: String) -> String:
	var a: Dictionary = d.antenne
	if a.get("salle", "") == salle and a.etat in ["attente", "direct"]:
		return a.etat
	var p := a_venir(salle, d.minute)
	return "prepare" if not p.is_empty() and d.minute >= p.debut - Donnees.PREPARATION.public else ""


func en_direct() -> String:
	return d.antenne.get("salle", "") if d.antenne.get("etat", "") == "direct" else ""


## Le joueur appelle l'équipe : tous ceux qui traînent vont tout de suite en studio.
func appeler(salle: String) -> int:
	var p := a_venir(salle, d.minute)
	var n := 0
	if p.is_empty() or d.greve > 0:
		return 0
	for e in d.equipe:
		if e.metier in STUDIO and e.poste.begins_with(salle + ":") and e.etat != "poste":
			e.appel = d.jour * 1440 + p.debut
			n += 1
	if n > 0:
		_equipe(d.minute)
		_signale("appel", {"salle": salle})
	return n


func loge_ouverte() -> bool:
	return d.equipe.any(func(e): return e.metier == "maquilleur" and e.etat == "poste")


# ---- Les reporters : ils ne viennent que lorsqu'on les envoie

func reporters() -> Array:
	return d.equipe.filter(func(e): return e.metier == "reporter")


func reporters_libres() -> Array:
	return reporters().filter(func(e): return e.etat == "maison" and e.energie >= 25.0)


## Les reporters partent entre 6h et 20h, pour être rentrés avant la nuit.
func heure_d_envoi() -> bool:
	return d.minute >= Donnees.OUVERTURE and d.minute < 1200 and d.greve == 0


## Envoie des reporters sur le terrain. mission : 0 pour un reportage, sinon le numéro du marché.
func envoyer(ids: Array, mission := 0, duree := 0.0, urgent := false) -> bool:
	if not heure_d_envoi():
		return false
	var partis := 0
	for id in ids:
		var e = employe(id)
		if e == null or e.metier != "reporter" or e.etat != "maison":
			continue
		e.etat = "terrain"
		e.mission = -1 if urgent else mission
		e.van = _van_libre()
		var f: float = 1.0 + (_effet(e.van, "terrain") / 100.0 if e.van != "" else -0.1)
		e.debut = temps()
		e.fin = temps() + int((duree if duree > 0.0 else _al.randf_range(60, 100)) / f)
		partis += 1
		if mission == 0:
			compte("envois")
		_signale("envoi", {"id": e.id, "van": e.van})
	if partis > 0:
		_verifier_missions()
		_change()
	return partis > 0


## Étape suivante d'un reporter : terrain -> écrit à son bureau -> donne son travail aux imprimeurs -> s'en va.
func _reporter(e: Dictionary, t: int) -> void:
	match e.etat:
		"terrain":
			e.energie = maxf(0.0, e.energie - 14.0)
			_signale("retour", {"id": e.id, "van": e.van})
			e.van = ""
			e.debut = t
			if e.mission > 0:
				_rendre_marche(e)
				e.etat = "livre"
				e.fin = t + 14
			else:
				e.etat = "ecrit"
				e.fin = t + 12 + int(20.0 / ((1.0 + _effet(e.poste, "vitesse") / 100.0) * efficacite(e)))
		"ecrit":
			e.etat = "livre"
			e.debut = t
			e.fin = t + 30
			_signale("livre", {"id": e.id, "vers": imprimante()})
		"livre":
			_finir_mission(e)
			e.etat = "maison"
			_signale("fini", {"id": e.id})
			_change()


## Le travail du reporter arrive chez les imprimeurs : il peut passer au journal télévisé et dans le journal papier.
func _finir_mission(e: Dictionary) -> void:
	if e.mission > 0:
		if e.etat == "terrain":
			_rendre_marche(e)
	else:
		var q: float = 0.24 + e.talent * 0.07 + niveau(e.poste) * 0.03 + (s.conseil + s.fonds) / 100.0 * 0.38 + _al.randf_range(-0.05, 0.05) + (0.22 if e.mission < 0 else 0.0)
		_ajouter_reportage(e, q)
	e.mission = 0


## Où les reporters donnent leur travail : l'imprimante du journal TV, sinon la machine du journal papier.
func imprimante() -> String:
	for m in ["imprimante", "presse", "pliage"]:
		for id in d.meubles:
			if place(id)[0] == m:
				return id
	return ""


func _pause(e: Dictionary) -> void:
	e.etat = "pause"
	e.fin = temps() + 28
	_signale("pause", {"id": e.id})


func _effet(id: String, e: String) -> float:
	var n := niveau(id)
	return 0.0 if n == 0 or d.pannes.has(id) else float(Donnees.MEUBLES[place(id)[0]].effets.get(e, [0, 0, 0, 0])[n - 1])


func _van_libre() -> String:
	var pris: Array = d.equipe.map(func(e): return e.van)
	var mieux := ""
	for i in Donnees.SALLES.parking.places.size():
		var id: String = "parking:%d" % i
		if place(id)[0] == "camionnette" and niveau(id) > niveau(mieux) and not pris.has(id) and not d.pannes.has(id):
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
	var l: Array = Donnees.SALLES.accueil.places
	for i in l.size():
		var id := "accueil:%d" % i if l[i][0] == "comptoir" else ""
		if d.meubles.has(id) and not d.pannes.has(id):
			places += _effet(id, "clients") * rendement(id) * 1.15
	return minf(places, (3.2 + d.rep * 0.26) * (1.0 + s.attente / 100.0))


func prix_annonce() -> float:
	return 4200.0 * (1.0 + d.rep / 45.0)


func _accueil() -> void:
	d.clients += visites_par_heure() / 60.0
	if d.clients >= 1.0:
		d.clients -= 1.0
		var n := snappedf(prix_annonce() * _al.randf_range(0.8, 1.2), 100)
		cumuler(n, "Petites annonces")
		compte("visites")
		_signale("client")
	d.abonnes += abonnes_par_heure() / 60.0


func abonnes_par_heure() -> float:
	return s.web * (0.5 + note_studio()) * (0.4 + d.rep / 60.0) - d.abonnes * 0.0008


func recette_web() -> float:         # par heure
	return d.abonnes * 2.4


func demande_journaux() -> float:
	var q := 0.0
	for r in d.reportages:
		q = maxf(q, r.q)
	return maxf(Donnees.PAQUET * 7.0, portee() * facteur_rep() * 0.026 * (0.3 + q))      # au moins un paquet à chaque tour de camion


# ---------------------------------------------------------------- La nuit : impression, camions, ménage, entretien

## Ce que fait un imprimeur, un agent ou un technicien à la minute m : maison, pause, poste, menage, entretien.
func service(e: Dictionary, m: int) -> String:
	match e.metier:
		"imprimeur":
			var h: Dictionary = Donnees.IMPRIMEURS
			if m >= h.maison and m < h.arrivee:
				return "maison"
			return "poste" if m >= h.debut or m < h.fin else "pause"
		"agent":
			if m < Donnees.MENAGE.arrivee:
				return "maison"
			return "menage" if m >= Donnees.MENAGE.debut else "poste"
		"technicien":
			if not (m >= Donnees.OUVERTURE and m < Donnees.FERMETURE):
				return "maison"
			return "entretien" if m >= Donnees.ENTRETIEN and _a_entretenir(m, e.id) != "" else "poste"
	return "poste"


## Met la personne dans l'état de son horaire, sans rien annoncer (embauche, vieille partie).
func _prendre_service(e: Dictionary) -> void:
	e.etat = service(e, d.minute)
	e.tache = ""
	e.fin = 0
	_tache_suivante(e, d.minute)


func _horaires(m: int) -> void:
	for e in d.equipe:
		if not e.metier in HORAIRES or e.etat in ["repare", "greve"]:
			continue
		var veut := service(e, m)
		if e.etat != veut:
			if e.etat == "maison":
				e.energie = 100.0
			e.etat = veut
			e.tache = ""
			e.fin = 0
			if veut not in ["menage", "entretien"]:
				_signale("fini" if veut == "maison" else veut, {"id": e.id})
		_tache_suivante(e, m)


## Le ménage passe de salle en salle, l'entretien de caméra en caméra.
func _tache_suivante(e: Dictionary, m: int) -> void:
	if e.etat not in ["menage", "entretien"] or temps() < e.fin and e.get("tache", "") != "":
		return
	var avant: String = e.get("tache", "")
	if avant != "":
		if e.etat == "menage":
			d.propre[avant] = d.jour
		else:
			d.soin[avant] = d.jour
			compte("entretiens")
	e.tache = _a_nettoyer(e.id) if e.etat == "menage" else _a_entretenir(m, e.id)
	e.fin = temps() + (Donnees.DUREE_MENAGE if e.etat == "menage" else Donnees.DUREE_ENTRETIEN)
	if e.tache != "":
		_signale(e.etat, {"id": e.id, "vers": e.tache})


func _pris(id: String, sauf: int) -> bool:
	return d.equipe.any(func(x): return x.id != sauf and x.get("tache", "") == id)


## La prochaine salle à nettoyer : les studios, la salle de pause et l'accueil, puis le reste.
func _a_nettoyer(qui: int) -> String:
	for cle in ["studio", "emissions", "quiz", "pause", "accueil", "redaction", "loges", "reunion", "regie", "montage", "archives", "imprimerie"]:
		if d.propre.get(cle, 0) != d.jour and not _pris(cle, qui):
			return cle
	return "accueil"


## La prochaine caméra ou le prochain projecteur à entretenir. Un studio en direct attend la fin de l'émission.
func _a_entretenir(m: int, qui: int) -> String:
	var direct: String = programme(m).salle
	for cle in ["emissions", "quiz", "studio"]:
		if cle == direct:
			continue
		for id in d.meubles:
			if id.begins_with(cle + ":") and Donnees.modele(place(id)[0]) in ["camera", "lumiere"] and d.soin.get(id, 0) != d.jour and not _pris(id, qui):
				return id
	return ""


## Part des salles importantes nettoyées la nuit dernière (0 à 1) : l'équipe s'y sent mieux.
func proprete() -> float:
	var n := 0
	for cle in ["studio", "emissions", "quiz", "pause", "accueil"]:
		if d.get("propre", {}).get(cle, -9) >= d.jour - 1:
			n += 1
	return n / 5.0


## Matériel entretenu hier ou aujourd'hui : deux fois moins de pannes.
func soigne(id: String) -> bool:
	return d.get("soin", {}).get(id, -9) >= d.jour - 1


## Journaux que les camions peuvent livrer en une journée, tous leurs trajets compris.
func charge_camions() -> int:
	var n := 0
	for id in camions():
		n += int(_effet(id, "livraison")) * Donnees.PAQUET * tournees(Donnees.CAMIONS.debut)
	return n


func camions() -> Array:
	return d.meubles.keys().filter(func(id): return place(id)[0] == "camion" and not d.pannes.has(id))


## Combien d'allers et retours un camion peut encore faire aujourd'hui ?
func tournees(m: int) -> int:
	var c: Dictionary = Donnees.CAMIONS
	return maxi(0, int((c.dernier - m) / float(c.charge + c.tournee)) + 1) if m <= c.dernier else 0


## Journaux qui seront imprimés cette nuit : selon les machines, les lecteurs et les camions.
func tirage_prevu() -> int:
	if d.equipe.filter(func(e): return e.metier == "imprimeur").is_empty():
		return 0
	return int(minf(minf(s.papier, demande_journaux()), charge_camions()))


## La nuit à l'imprimerie. d.tirage : ce qu'il faut imprimer · d.imprimes : ce qui est déjà sorti · d.stock : ce qui attend les camions.
func _imprimerie(m: int) -> void:
	var h: Dictionary = Donnees.IMPRIMEURS
	if m == h.debut:
		_calculer()
		d.tirage = tirage_prevu()
		d.imprimes = 0
		if d.tirage > 0:
			_dire("Les machines tournent : %s journaux cette nuit" % Donnees.nombre(d.tirage), "info", "imprimerie")
			_signale("impression", {"n": d.tirage})
			_change()
	elif d.tirage > 0 and (m > h.debut or m <= h.fin):
		d.imprimes = int(d.tirage * clampf(posmod(m - h.debut, 1440) / float(posmod(h.fin - h.debut, 1440)), 0.0, 1.0))
	if m == h.fin and d.tirage > 0:
		d.stock += d.tirage
		d.tirage = 0
		d.imprimes = 0
		_dire("%s journaux sont prêts : les camions vont charger" % Donnees.nombre(d.stock), "info", "imprimerie")
		_change()


## Les machines tournent-elles en ce moment ?
func presses_en_marche() -> bool:
	return d.tirage > 0 and (d.minute >= Donnees.IMPRIMEURS.debut or d.minute < Donnees.IMPRIMEURS.fin)


## Les camions font des allers et retours toute la journée. d.camions[place] : {etat (charge, route), fin, n}
func _camions(m: int) -> void:
	var c: Dictionary = Donnees.CAMIONS
	var t := temps()
	var l := camions() if m % 5 == 0 and d.stock > 0 else []
	for i in l.size():
		var id: String = l[i]
		if not d.camions.has(id):
			if d.stock <= 0 or m < c.debut + i * c.decalage or m > c.dernier:
				continue
			var reste := 0                         # les tours qui restent, pour tous les camions : ils se partagent les paquets
			for k in l:
				reste += tournees(m)
			var n: int = mini(mini(int(_effet(id, "livraison")), maxi(1, ceili(d.stock / float(Donnees.PAQUET) / maxi(1, reste)))) * Donnees.PAQUET, d.stock)
			d.stock -= n
			d.camions[id] = {"etat": "charge", "n": n, "fin": t + c.charge}
			_signale("camion_charge", {"id": id, "n": n})
	for id in d.camions.keys():
		var k: Dictionary = d.camions[id]
		if t < k.fin:
			continue
		if k.etat == "charge":
			k.etat = "route"
			k.fin = t + c.tournee
			_signale("camion_part", {"id": id, "n": k.n})
		else:
			_vendre_journaux(id)


## Le camion rentre de la ville avec l'argent des ventes ; l'encre et le papier sont payés dessus.
func _vendre_journaux(id: String) -> void:
	var n: int = d.camions[id].n
	d.camions.erase(id)
	gagner(n * float(Donnees.PRIX_JOURNAL), "Journal papier")
	depenser(n * Donnees.COUT_IMPRESSION, "Impression")
	compte("journaux", n)
	_dire("%s journaux vendus en ville" % Donnees.nombre(n), "bien", "imprimerie")
	_signale("camion_rentre", {"id": id, "n": n, "gain": n * (Donnees.PRIX_JOURNAL - Donnees.COUT_IMPRESSION)})
	_change()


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


## Il y a quelqu'un pour occuper ce meuble ?
func occupe(m: String, salle: String) -> bool:
	for e in d.equipe:
		if e.poste.begins_with(salle + ":") and place(e.poste)[0] == m:
			return true
	return false


## Un journal demande une table, un présentateur et un caméraman.
func jt_possible() -> bool:
	return occupe("plateau", "studio") and occupe("camera", "studio")


## Une émission ou un quiz demande, dans son studio, un journaliste et un caméraman.
func emission_possible(salle := "emissions") -> bool:
	return occupe("quiz", "quiz") and occupe("camera_q", "quiz") if salle == "quiz" else occupe("debat", "emissions") and occupe("camera_e", "emissions")


## Dans quel studio se tourne ce programme ?
func studio_de(cle: String) -> String:
	return "" if cle == "rediffusion" else Donnees.EMISSIONS[cle].get("salle", "emissions")


## Le prochain journal : {nom, heure}
func prochain_jt() -> Dictionary:
	for k in Donnees.JT:
		if Donnees.JT[k].heure > d.minute:
			return Donnees.JT[k]
	return Donnees.JT.matin


## Ce qui passe à l'antenne à la minute m : {genre, cle, nom, debut, fin, case, salle}
func programme(m: int) -> Dictionary:
	for k in Donnees.JT:
		var h: int = Donnees.JT[k].heure
		if m >= h and m < h + Donnees.DUREE_JT:
			if not jt_possible():
				return {"genre": "creux", "cle": "rediffusion", "nom": "Pas de journal", "debut": 0, "fin": 0, "case": -1, "salle": ""}
			return {"genre": "jt", "cle": k, "nom": Donnees.JT[k].nom, "debut": h, "fin": h + Donnees.DUREE_JT, "case": -1, "salle": "studio"}
	for i in Donnees.CASES.size():
		var h: int = Donnees.CASES[i]
		if m >= h and m < h + Donnees.DUREE_EMISSION:
			var cle: String = d.grille[i] if peut_programmer(d.grille[i]) else "rediffusion"
			return {"genre": "emission", "cle": cle, "nom": Donnees.EMISSIONS[cle].nom, "debut": h, "fin": h + Donnees.DUREE_EMISSION, "case": i, "salle": studio_de(cle)}
	return {"genre": "creux", "cle": "rediffusion", "nom": "Musique" if m >= Donnees.OUVERTURE and m < Donnees.FERMETURE else "Nuit", "debut": 0, "fin": 0, "case": -1, "salle": ""}


## Le moment du journal : "jt", puis "interview" si un invité est là, et "meteo" à la fin.
func moment_jt() -> String:
	if en_direct() != "studio":
		return ""
	var m: int = d.minute
	var a: Dictionary = d.antenne
	if m >= a.fin - 26 and m < a.fin - 5 and meteo_possible():
		return "meteo"
	return "interview" if d.invite.get("h", -1) == a.h and salon() != "" and m >= a.h + INTERVIEW[0] and m < a.h + INTERVIEW[1] else "jt"


func meteo_possible() -> bool:
	return d.equipe.any(func(e): return e.metier == "meteo" and e.etat == "poste")


func salon() -> String:
	for id in d.meubles:
		if place(id)[0] == "salon":
			return id
	return ""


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
	var invite := 0.0
	if d.invite.get("h", -1) == d.antenne.get("h", -2) and salon() != "":
		invite = d.invite.prestige / 100.0 * (0.05 + 0.10 * minf(1.0, s.invites / 44.0))
	return clampf(0.46 * q + 0.38 * note_studio() + 0.12 * talent("journaliste") + 0.06 * talent("redacteur") + bonus + invite + (0.04 if meteo_possible() else 0.0), 0.02, 1.0)


func note_emission(cle: String, case_: int) -> float:
	var e: Dictionary = Donnees.EMISSIONS[cle]
	if cle == "rediffusion":
		return 0.06 + 0.05 * note_studio() + minf(0.08, cassettes_rangees() * 0.002)      # les archives servent aux rediffusions
	var n: float = e.note + 0.30 * note_studio() + 0.30 * (s.jeux if studio_de(cle) == "quiz" else s.idees) / 100.0 + 0.10 * talent("journaliste") + 0.15 * d.fidelite.get(cle, 0.0)
	if case_ >= 0:
		n *= 0.45 + 0.55 * e.gout[case_]
		if d.grille.find(cle) < case_:
			n *= 0.8          # deux fois dans la même journée : on se lasse
	return clampf(n, 0.02, 1.0)


func audience_prevue(note: float, m: float) -> float:
	return portee() * public_a(m) * facteur_rep() * (0.04 + 0.96 * pow(note, 1.25)) * (1.0 + s.public / 100.0) * (1.15 if d.marketing > temps() else 1.0)


func peut_programmer(cle: String) -> bool:
	return cle == "rediffusion" or emission_possible(studio_de(cle)) and materiel_emission(cle)


func materiel_emission(cle: String) -> bool:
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
	if cle == "rediffusion" or materiel_emission(cle):
		d.grille[case_] = cle
		_verifier_missions()
		_change()


## Ce qui passe à l'antenne. Une émission ne commence que si le présentateur et les caméramans sont en place ; après, la porte est fermée.
func _antenne(m: int) -> void:
	var p := programme(m)
	var a: Dictionary = d.antenne
	if p.fin > 0 and (p.debut == m or a.get("h", -1) != p.debut):
		a = {"h": p.debut, "fin": p.fin, "salle": p.salle, "nom": p.nom, "cle": p.cle, "genre": p.genre, "etat": "attente" if p.salle != "" else "fini", "retard": 0, "motif": ""}
		if p.debut != m:                 # le jeu reprend au milieu d'une émission
			a.etat = "direct" if p.salle != "" and ce_qui_manque(p.salle, false) == "" else "fini"
			d.note = 0.05 if a.etat == "fini" else (note_jt() if p.genre == "jt" else note_emission(p.cle, p.case))
		d.antenne = a
		if p.debut == m and p.salle == "":
			cumuler(-cout_emission(p.cle), "Production")
			d.note = note_emission(p.cle, p.case)
			_signale("emission", {"cle": p.cle, "nom": p.nom, "salle": ""})
			_change()
	if p.fin > 0 and a.etat == "attente":
		var manque := ce_qui_manque(p.salle)
		if manque == "":
			_commencer(p)
		else:
			a.motif = manque
			a.retard += 1
			d.note = 0.03
			if a.retard == Donnees.PREPARATION.tolere + 1:          # quelques minutes, le temps que chacun s'installe : ce n'est pas un retard
				_dire("%s en retard : %s" % [p.nom, manque], "alerte", p.salle)
				_change()
			elif a.retard >= Donnees.PREPARATION.retard_max:
				a.etat = "annule"
				reputation(-1.5)
				compte("annulees")
				_dire("%s annulé : %s" % [p.nom, manque], "alerte", p.salle)
				_signale("annule", {"salle": p.salle})
				_change()
	elif p.genre == "creux" or a.get("etat", "") == "annule":
		d.note = 0.05 + 0.05 * note_studio()
	var f := 1.0
	var t := temps()
	for b in d.boosts:
		if b.fin > t:
			f *= b.f
	if a.get("etat", "") == "direct":
		f *= maxf(0.2, 1.0 - 0.02 * maxi(0, a.retard - Donnees.PREPARATION.tolere))
	d.audience = lerpf(d.audience, audience_prevue(d.note, m) * f, 0.10)
	d.pic = maxf(d.pic, d.audience)
	d.record = maxf(d.record, d.audience)
	cumuler(recette_pub(), "Publicité")
	cumuler(s.vente / 60.0, "Distributeurs")
	cumuler(recette_web() / 60.0, "Site et abonnés")
	if p.fin == m + 1 and a.etat in ["direct", "attente"]:
		var fini: bool = a.etat == "direct"
		a.etat = "fini"
		if not fini:
			_signale("annule", {"salle": p.salle})
		elif p.genre == "jt":
			_fin_jt(p)
		else:
			reputation(clampf((d.note * 100.0 - d.rep) * 0.02, -0.2, 0.5))
			_nouvelle_cassette(p.nom, p.salle)
			_signale("emission_fin", {"nom": p.nom, "audience": d.audience, "salle": p.salle})


func _commencer(p: Dictionary) -> void:
	var a: Dictionary = d.antenne
	a.etat = "direct"
	a.motif = ""
	var retard := ""
	if a.retard > Donnees.PREPARATION.tolere:
		retard = " avec %d min de retard" % a.retard
		reputation(-0.05 * (a.retard - Donnees.PREPARATION.tolere) - 0.2)
		compte("retards")
	else:
		compte("a_l_heure")
	if p.genre == "jt":
		d.note = note_jt()
		_signale("jt_debut", {"cle": p.cle, "nom": p.nom})
	else:
		cumuler(-cout_emission(p.cle), "Production")
		d.note = note_emission(p.cle, p.case)
		d.fidelite[p.cle] = minf(1.0, d.fidelite.get(p.cle, 0.0) + 0.08)
		compte("quiz" if p.salle == "quiz" else "emissions")
		_signale("emission", {"cle": p.cle, "nom": p.nom, "salle": p.salle})
	_dire("%s : en direct%s !" % [p.nom, retard], "direct", p.salle)
	_change()


## Ce qui empêche de commencer dans ce studio : "" si tout le monde est prêt.
func ce_qui_manque(salle: String, regarde := true) -> String:
	if d.greve > 0:
		return "l'équipe est en grève"
	var c: Array = {"studio": ["plateau", "camera"], "emissions": ["debat", "camera_e"], "quiz": ["quiz", "camera_q"]}[salle]
	var qui := ["présentateur", "caméraman"]
	for i in 2:
		var l: Array = d.equipe.filter(func(e): return e.poste.begins_with(salle + ":") and place(e.poste)[0] == c[i])
		if l.is_empty():
			return "il n'y a pas de %s" % qui[i]
		if l.all(func(e): return e.etat != "poste"):
			return "le %s n'est pas parti" % qui[i]
		if l.all(func(e): return d.pannes.has(e.poste)):
			return "%s en panne" % ("la caméra est" if i == 1 else "le plateau est")
	return pret.call(salle) if regarde and pret.is_valid() and not _muet else ""


func _fin_jt(p: Dictionary) -> void:
	compte("jt")
	var dr := clampf((d.note * 116.0 - 8.0 - d.rep) * 0.08, -0.8, 2.6)
	reputation(dr)
	for sp in d.sponsors:
		cumuler(sp.montant, "Sponsors")
		sp.reste -= 1
	d.sponsors = d.sponsors.filter(func(x): return x.reste > 0)
	if d.invite.get("h", 0) <= p.debut:
		d.invite = {}
	_nouvelle_cassette(p.nom, "studio")
	# Les sujets montrés deviennent moins neufs
	for r in meilleurs():
		r.q *= 0.55
	_dire("%s : %s téléspectateurs" % [p.nom, Donnees.nombre(d.audience)], "bien", "studio")
	_signale("jt_fin", {"cle": p.cle, "nom": p.nom, "audience": d.audience, "note": d.note, "rep": dr})
	_change()


# ---------------------------------------------------------------- Choix du joueur : sujet du jour, publicité

## Heure du prochain journal où l'on peut recevoir quelqu'un (0 : plus aujourd'hui).
func _heure_invite() -> int:
	for k in Donnees.JT:
		if Donnees.JT[k].heure > d.minute + 20:
			return Donnees.JT[k].heure
	return 0


## Un ministre, un député ou un président vient à chaque journal, si le salon d'interview est construit.
func _inviter() -> void:
	var h := _heure_invite()
	if not d.invite.is_empty() or salon() == "" or h == 0 or d.greve > 0:
		return
	var l: Array = Donnees.INVITES.filter(func(x): return x[2] <= 40 + d.rep)
	var x: Array = l[_al.randi() % l.size()]
	d.invite = {"nom": x[0], "femme": x[1], "prestige": x[2], "look": _al.randi() % 9973, "h": h}
	_signale("invite")


# ---------------------------------------------------------------- Les cassettes : studio -> régie -> montage -> archives

func _nouvelle_cassette(nom: String, salle: String) -> void:
	d.cassettes.append({"k": _id(), "nom": nom, "c": _al.randi() % 6, "ou": salle, "pret": temps(), "qui": 0})
	if d.cassettes.size() > 18:              # trop de cassettes attendent : la plus vieille est effacée
		for c in d.cassettes:
			if c.qui == 0:
				d.cassettes.erase(c)
				break
	_signale("cassette_neuve", {"salle": salle})


## Quelqu'un a-t-il une cassette à aller chercher ? Il part, et renvoie vrai.
func _prendre_cassette(e: Dictionary, t: int) -> bool:
	var ou: Array = {"realisateur": ["studio", "emissions", "quiz"], "monteur": ["regie"], "archiviste": ["montage"]}[e.metier]
	for c in d.cassettes:
		if c.qui != 0 or not c.ou in ou or c.pret > t or d.antenne.get("salle", "") == c.ou and d.antenne.etat in ["attente", "direct"]:
			continue
		if e.metier == "archiviste" and armoire_libre() == "":
			_armoires_pleines()
			return false
		c.qui = e.id
		e.k = c.k
		e.phase = 0
		e.etat = "cassette"
		e.fin = t + trajet(e.poste, c.ou) + 3
		_signale("cassette", {"id": e.id, "phase": 0, "ou": c.ou})
		return true
	return false


func _porter_cassette(e: Dictionary, t: int) -> void:
	var c := {}
	for x in d.cassettes:
		if x.k == e.get("k", -1):
			c = x
	if c.is_empty():
		_au_travail(e)
		return
	e.phase += 1
	match [e.metier, e.phase]:
		["realisateur", 1], ["monteur", 1], ["archiviste", 1]:      # il l'a prise, il revient avec
			e.cible = armoire_libre() if e.metier == "archiviste" else e.poste
			if e.cible == "":
				_lacher(e)
				_au_travail(e)
				return
			e.fin = t + trajet(e.cible, c.ou) + 3
			c.ou = "main"
			_signale("cassette", {"id": e.id, "phase": 1, "ou": e.cible, "c": c.c})
		["realisateur", 2]:
			c.ou = "regie"
			c.pret = t + Donnees.CASSETTES.regie
			c.qui = 0
			_au_travail(e)
		["monteur", 2]:                                             # il monte le film à son poste
			e.debut = t
			e.fin = t + int(Donnees.CASSETTES.montage / ((1.0 + _effet(e.poste, "montage") / 60.0) * maxf(0.4, efficacite(e))))
			_signale("cassette", {"id": e.id, "phase": 2, "ou": e.poste})
		["monteur", 3]:
			c.ou = "montage"
			c.pret = t + 6
			c.qui = 0
			compte("montages")
			_signale("cassette", {"id": e.id, "phase": 3, "ou": "montage"})
			e.etat = "poste"
			e.fin = t + 8
		["archiviste", 2]:
			_archiver(c, e.cible)
			_signale("rangee", {"id": e.id, "ou": e.cible})
			_au_travail(e, false)
	_signale("casiers")


func _archiver(c: Dictionary, id: String) -> void:
	if not d.armoires.has(id):
		d.armoires[id] = []
	d.armoires[id].append(c.c)
	d.cassettes.erase(c)
	compte("archives")
	d.abonnes += 4.0 + d.rep * 0.3 + s.fonds * 0.4          # le film revit sur le site
	_change()


func _au_travail(e: Dictionary, bouge := true) -> void:
	e.etat = "poste"
	e.k = -1
	e.fin = temps() + (2 if e.metier == "archiviste" else 12)
	if bouge:
		_signale("poste", {"id": e.id})


## Il s'arrête en plein trajet (soir, départ, grève) : la cassette est posée à la fin de l'étape, rien n'est perdu.
func _lacher(e: Dictionary) -> void:
	for c in d.cassettes.duplicate():
		if c.qui == e.id:
			c.qui = 0
			if c.ou == "main":
				c.ou = {"realisateur": "regie", "monteur": "montage" if e.get("phase", 0) >= 2 else "regie", "archiviste": "montage"}.get(e.metier, "regie")
	e.k = -1


func capacite_armoire(id: String) -> int:
	return Donnees.CAPACITE_ARMOIRE[niveau(id)]


func armoire_libre() -> String:
	for id in d.meubles:
		if place(id)[0] == "etagere" and d.armoires.get(id, []).size() < capacite_armoire(id):
			return id
	return ""


func cassettes_rangees() -> int:
	var n := 0
	for id in d.armoires:
		n += d.armoires[id].size()
	return n


## Plus de place : il faut une autre armoire (ou une plus grande). Si tout est au maximum, les plus vieilles passent sur le serveur.
func _armoires_pleines() -> void:
	var l: Array = range(Donnees.SALLES.archives.places.size()).map(func(i): return "archives:%d" % i).filter(func(id): return place(id)[0] == "etagere")
	if l.all(func(id): return niveau(id) >= 4):
		for id in l:
			d.armoires[id] = d.armoires[id].slice(8)
		_dire("Les vieilles cassettes sont passées sur le serveur : il y a de la place", "info", "archives")
	elif d.get("plein", 0) != d.jour:
		d.plein = d.jour
		_dire("Les armoires d'archives sont pleines : achètes-en une autre", "alerte", "archives")
		_change()


## Minutes de jeu pour marcher d'une place (ou d'une salle) à une autre.
func trajet(a: String, b: String) -> int:
	var p: Array = Donnees.SALLES[a.get_slice(":", 0)].porte
	var q: Array = Donnees.SALLES[b.get_slice(":", 0)].porte
	if p == q or p.is_empty() or q.is_empty():
		return 8
	return 10 + int((absf(p[0] - q[0]) + absf(p[1] - q[1])) / 2.7 * Donnees.RYTHME * 1.15)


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

func _dix_minutes(m: int) -> void:
	for e in d.equipe:
		if e.metier in HORAIRES or e.etat == "greve":
			pass                       # ils se reposent chez eux
		elif e.etat in ["poste", "cassette"]:
			e.energie = maxf(5.0, e.energie - 1.15)
		elif e.metier in STUDIO or e.metier == "reporter" and e.etat == "maison":      # au repos
			e.energie = minf(100.0, e.energie + 3.0)
	_calculer()
	_humeur()
	if not d.invite.is_empty() and m >= d.invite.get("h", 0) + INTERVIEW[1]:
		d.invite = {}                  # l'interview est finie : on appelle déjà l'invité du journal suivant
	if _heure_invite() > 0 and m >= _heure_invite() - avance("studio") - 95:
		_inviter()
	# Pannes : plus il y a de matériel, plus il faut de techniciens. Jamais dans un studio en direct.
	var risque: float = 0.0050 * sqrt(float(s.niveaux)) * (1.0 - s.fiable / 100.0) * (1.0 - s.proprete / 100.0)
	if d.pannes.size() < 3 and d.tuto >= Donnees.TUTO.size() and _al.randf() < risque:
		var l: Array = d.meubles.keys().filter(func(id): return Donnees.modele(place(id)[0]) in ["camera", "lumiere", "console", "regiemur", "serveur", "montage", "presse", "imprimante", "distrib", "murinfo", "microondes", "frigo", "meteo"] and not d.pannes.has(id) and id.get_slice(":", 0) != en_direct())
		if l.size() > 0:
			var id: String = l[_al.randi() % l.size()]
			if not (soigne(id) and _al.randf() < 0.5):      # bien entretenu la veille : il tient bon
				panne(id)


# ---------------------------------------------------------------- L'humeur de l'équipe et la grève

## Des mauvaises conditions trop longtemps, et l'équipe se met en grève. Elle s'arrête si le joueur donne une prime, améliore l'immeuble, ou au bout d'un jour.
func _humeur() -> void:
	var mo := moral()
	var avant: float = d.colere
	if d.greve > 0:
		if mo >= 56.0:
			_fin_greve("L'équipe reprend le travail : merci pour les améliorations !")
		elif temps() >= d.greve:
			_fin_greve("La grève est finie, mais l'équipe attend de meilleures conditions")
		return
	d.colere = clampf(d.colere + ((46.0 - mo) * 0.16 if mo < 46.0 else -1.5), 0.0, 100.0)
	if d.equipe.size() < 6 or _muet:           # une petite équipe ne fait pas grève, et jamais pendant une absence
		d.colere = minf(d.colere, 55.0)
	if avant < 60.0 and d.colere >= 60.0:
		_dire("L'équipe est mécontente : améliore la salle de pause ou donne une prime", "alerte", "pause")
	if d.colere >= 100.0:
		d.greve = temps() + 1440
		for e in d.equipe:
			if e.etat != "maison" and not e.metier in ["imprimeur", "agent", "reporter"]:
				_lacher(e)
				e.etat = "greve"
				_signale("greve", {"id": e.id})
		_calculer()
		_dire("Grève ! L'équipe demande de meilleures conditions de travail", "alerte", "pause")
		_change()


func _fin_greve(t: String) -> void:
	d.greve = 0
	d.colere = 15.0
	for e in d.equipe:
		if e.etat == "greve":
			e.etat = "poste"
			e.fin = temps() + 30
			_signale("poste", {"id": e.id})
	_calculer()
	_dire(t, "bien", "pause")
	_change()


func prix_prime() -> int:
	var n := 0.0
	for e in d.equipe:
		n += e.salaire
	return int(snappedf(n * (2.0 if d.greve > 0 else 0.8), 1000))


## Une prime pour tout le monde : la colère retombe, la grève s'arrête.
func donner_prime() -> bool:
	if not peut(prix_prime()) or d.equipe.is_empty():
		return false
	depenser(prix_prime(), "Salaires")
	if d.greve > 0:
		_fin_greve("Prime versée : l'équipe reprend le travail")
	else:
		d.colere = maxf(0.0, d.colere - 45.0)
		_dire("Prime versée : l'équipe te remercie", "bien", "pause")
	_change()
	return true


# ---------------------------------------------------------------- Pannes : les techniciens réparent, avec leurs outils

func panne(id: String) -> void:
	d.pannes[id] = {"t": temps(), "qui": 0}
	_calculer()
	_dire("Panne : %s" % Donnees.MEUBLES[place(id)[0]].nom, "alerte", id.get_slice(":", 0))
	_signale("panne", {"id": id})
	_change()


func _reparations() -> void:
	var t := temps()
	for id in d.pannes.keys():
		var p: Dictionary = d.pannes[id]
		var e = employe(p.qui) if p.qui != 0 else null
		if e == null or e.etat != "repare":
			p.qui = 0
			var l: Array = d.equipe.filter(func(x): return x.metier == "technicien" and x.etat in ["poste", "entretien"])
			if l.size() > 0:
				if id.get_slice(":", 0) == en_direct():
					continue                       # on n'entre pas dans un studio en direct
				l.sort_custom(func(a, b): return a.talent > b.talent)
				e = l[0]
				p.qui = e.id
				e.etat = "repare"
				e.tache = id
				e.phase = 0
				e.fin = t + trajet(e.poste, id)
				_signale("repare", {"id": e.id, "vers": id})
			elif est_ouvert() and t >= p.t + Donnees.REPARATION.sans:      # personne : un dépanneur de la ville vient, et se fait payer
				depenser(prix_reparation(id), "Réparations")
				_reparee(id, "%s : réparé par une entreprise" % Donnees.MEUBLES[place(id)[0]].nom)
		elif t >= e.fin:
			if e.phase == 0:
				e.phase = 1
				e.debut = t
				e.fin = t + int(Donnees.REPARATION.travail / (0.55 + e.talent / 5.0))
			else:
				e.etat = "poste"
				e.tache = ""
				e.fin = 0
				_reparee(id, "%s : réparé par %s" % [Donnees.MEUBLES[place(id)[0]].nom, e.nom.get_slice(" ", 0)])
				_signale("poste", {"id": e.id})


func prix_reparation(id: String) -> int:
	return int(snappedf(Donnees.prix(place(id)[0], maxi(niveau(id), 1)) * Donnees.REPARATION.prix, 500))


## Le meuble en panne est remplacé par un neuf : le technicien n'a plus rien à réparer.
func _fin_panne(id: String) -> void:
	if d.pannes.has(id):
		var e = employe(d.pannes[id].qui)
		d.pannes.erase(id)
		if e != null and e.etat == "repare":
			e.etat = "poste"
			e.tache = ""
			e.fin = 0
			_signale("poste", {"id": e.id})
		_signale("reparee", {"id": id})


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
	var n: int = d.occasions.size()
	d.occasions = d.occasions.filter(func(o): return o.fin > t)
	if n != d.occasions.size():
		_change()
	if t < d.prochaine or _muet or d.minute < 480 or d.minute > 1200 or d.tuto < Donnees.TUTO.size():
		return
	d.prochaine = t + _al.randi_range(80, 170)
	if d.occasions.size() < 3:
		proposer(["marche", "marche", "marche", "info", "info", "invite", "sponsor", "pic"][_al.randi() % 8] if d.compteurs.get("marches", 0) > 0 else "marche")


func proposer(genre: String) -> void:
	var o: Dictionary = Donnees.OCCASIONS[genre]
	if genre == "sponsor" and d.sponsors.size() >= 3 or d.occasions.any(func(x): return x.genre == genre):
		return
	var r := recette_pub()
	var qui: String = {"info": Donnees.ALERTES, "invite": Donnees.VEDETTES}.get(genre, Donnees.ANNONCEURS)[_al.randi() % 6]
	var montant: float = {"sponsor": maxf(20000, r * _al.randf_range(25, 45)), "marche": 0.0, "info": 0.0, "invite": -maxf(12000, r * 20), "pic": 0.0}[genre]
	var texte: String = (o.texte % qui) if "%s" in o.texte else o.texte
	var plus := {"n": 1 if genre == "info" else 0, "heures": 0.0}      # reporters demandés, durée de la mission
	if genre == "marche":
		var l: Array = Donnees.MARCHES.filter(func(x): return x[1] <= maxi(1, reporters().size()))
		var m: Array = l[_al.randi() % l.size()]
		texte = (m[0] % qui) if "%s" in m[0] else m[0]
		plus = {"n": m[1], "heures": m[2]}
		montant = maxf(70000, r * _al.randf_range(80, 120)) * m[1] * m[2] / 1.5
	d.occasions.append({"id": _id(), "genre": genre, "qui": qui, "texte": texte, "montant": snappedf(montant, 1000), "fin": temps() + o.duree, "duree": o.duree})
	d.occasions.back().merge(plus)
	_signale("occasion", {"id": d.occasions.back().id, "genre": genre})
	_change()


## Peut-on accepter ? Il faut l'argent, et assez de reporters libres pour partir.
func acceptable(o: Dictionary) -> bool:
	return (o.montant >= 0.0 or peut(-o.montant)) and (o.n == 0 or heure_d_envoi() and reporters_libres().size() >= o.n)


func accepter(id: int) -> bool:
	for o in d.occasions:
		if o.id != id:
			continue
		if not acceptable(o):
			return false
		d.occasions.erase(o)
		if o.montant < 0.0:
			depenser(-o.montant, "Production")
		match o.genre:
			"marche":
				var l := reporters_libres().slice(0, o.n)
				d.marches.append({"id": o.id, "titre": o.texte, "montant": o.montant, "n": o.n, "reste": o.n, "debut": temps(), "fin": temps() + int(o.heures * 60.0)})
				envoyer(l.map(func(e): return e.id), o.id, o.heures * 60.0)
				_dire("Marché accepté : %s" % ("ton reporter part" if o.n == 1 else "%d reporters partent" % o.n), "bien", "redaction")
			"info":
				d.boosts.append({"f": 1.5, "fin": temps() + 60})
				reputation(0.8)
				envoyer([reporters_libres()[0].id], 0, 45.0, true)
			"pic": d.boosts.append({"f": 1.5, "fin": temps() + 60})
			"invite": d.invite = {"nom": o.qui, "femme": o.qui.begins_with("Une ") or o.qui.begins_with("La "), "prestige": 100, "look": _al.randi() % 9973, "h": _heure_invite()}
			"sponsor":
				d.sponsors.append({"nom": o.qui, "montant": o.montant, "reste": 9})
				compte("sponsors")
		_signale("accepte", {"genre": o.genre})
		_verifier_missions()
		_change()
		return true
	return false


## Un reporter revient d'un marché. Quand toute l'équipe est rentrée, le client paie.
func _rendre_marche(e: Dictionary) -> void:
	for k in d.marches.duplicate():
		if k.id != e.mission:
			continue
		k.reste -= 1
		if k.reste <= 0:
			d.marches.erase(k)
			gagner(k.montant, "Marchés")
			compte("marches")
			reputation(0.7)
			_dire("Marché terminé : +%s" % Donnees.francs(k.montant), "bien", "redaction")
			_signale("marche_paye", {"montant": k.montant, "id": e.id})
			_change()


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
		"poste": return d.equipe.filter(func(e): return place(e.poste)[0] == b).size()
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


## Le guide ne peut pas se bloquer : s'il manque de quoi payer l'étape en cours, un coup de pouce arrive.
func _aider_guide() -> void:
	var t := tuto()
	if not guide_bloque() or t.is_empty():
		return
	var b: String = t[0].get_slice(":", 1)
	var faut := 0.0
	if t[0].begins_with("meubles:"):
		faut = Donnees.prix(b, 1)
	elif t[0].begins_with("poste:"):
		for c in candidats(Donnees.MEUBLES[b].metier):
			faut = prix_embauche(c) if faut == 0.0 else minf(faut, prix_embauche(c))
	if d.argent < faut:
		gagner(faut - d.argent, "Aide à la presse")
		_dire("Un coup de pouce pour continuer !", "bien")


func _verifier_missions() -> void:
	_etape()
	_aider_guide()


func _etape() -> void:
	var t := tuto()
	if t.size() > 0 and mission_prete(t):
		d.tuto += 1
		gagner(t[3], "Missions")
		_signale("tuto", {"texte": t[2], "gain": t[3], "fini": d.tuto >= Donnees.TUTO.size()})
		if d.tuto >= Donnees.TUTO.size():
			d.prochaine = temps() + 25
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
	var j: int = d.equipe.filter(func(e): return e.metier == "reporter").size()
	var l := [{"cle": "jour:reportages", "but": maxi(3, j * 3), "texte": "Rapporte %d reportages aujourd'hui" % maxi(3, j * 3)}, {"cle": "jour:visites", "but": maxi(15, int(visites_par_heure() * 11)), "texte": "Reçois %d visiteurs aujourd'hui" % maxi(15, int(visites_par_heure() * 11))},
		{"cle": "audience_jour", "but": int(snappedf(maxf(2000.0, d.record * 0.9), 100)), "texte": "Atteins %s téléspectateurs aujourd'hui" % Donnees.nombre(snappedf(maxf(2000.0, d.record * 0.9), 100))}]
	d.objectif = l[_al.randi() % l.size()]
	d.objectif.merge({"gain": g, "fait": false})


# ---------------------------------------------------------------- Une deuxième chaîne, dans une autre ville

## La nouvelle chaîne s'ouvre quand la première est au sommet (tout de suite dans la partie d'essai).
func chaine_possible(i: int) -> bool:
	return i < Donnees.PLANS.size() and not chaine_ouverte(i) and (Donnees.ESSAI or rang() >= 3)


func chaine_ouverte(i: int) -> bool:
	return d.ville == i or d.villes.has(str(i))


## Ce que rapporte chaque heure une chaîne où le joueur n'est pas.
func net_chaine(i: int) -> float:
	return roundf(maxf(0.0, d.villes[str(i)].get("net", 0.0)) * 0.7) if d.villes.has(str(i)) else 0.0


func ouvrir_chaine(i: int) -> bool:
	if not chaine_possible(i) or not peut(Donnees.PRIX_CHAINE):
		return false
	depenser(Donnees.PRIX_CHAINE, "Matériel")
	d.villes[str(i)] = chaine_neuve()
	d.villes[str(i)].net = 0.0
	compte("chaines")
	_dire("Ta chaîne de %s est ouverte !" % Donnees.PLANS[i].nom, "bien")
	_change()
	return true


## Va travailler dans l'autre immeuble. La chaîne que l'on quitte continue seule et rapporte de l'argent chaque heure.
func aller_a(i: int) -> void:
	if i == d.ville or not d.villes.has(str(i)):
		return
	for e in d.equipe:
		if e.etat in ["terrain", "ecrit", "livre"]:
			_finir_mission(e)
			e.etat = "maison"
		_lacher(e)
	d.marches = []
	var ici := {"net": 0.0}
	for k in PAR_VILLE:
		ici[k] = d[k]
	for c in d.courbe:
		ici.net += c.net / float(d.courbe.size())
	d.villes[str(d.ville)] = ici
	var la: Dictionary = d.villes[str(i)]
	d.villes.erase(str(i))
	for k in PAR_VILLE:
		d[k] = la[k]
	d.ville = i
	d.antenne = {}
	Donnees.choisir_plan(i)
	for e in d.equipe:
		e.tache = ""
		if e.metier in HORAIRES:
			_prendre_service(e)
		elif e.metier != "reporter":
			e.etat = "poste" if est_ouvert() and not e.metier in STUDIO else ("pause" if est_ouvert() else "maison")
	_calculer()
	_signale("ville", {"ville": i})
	_change()


# ---------------------------------------------------------------- Partie d'essai : tout voir vite

## Monte toute une salle d'un niveau et recrute ceux qui manquent. Renvoie le prix (0 : rien à faire). Ne fait rien si "pour_de_vrai" est faux.
func equiper(cle: String, pour_de_vrai := true) -> int:
	var n := 4
	for i in Donnees.SALLES[cle].places.size():
		n = mini(n, niveau("%s:%d" % [cle, i]))
	var total := 0
	for i in Donnees.SALLES[cle].places.size():
		var id := "%s:%d" % [cle, i]
		if niveau(id) == n and n < 4:
			total += prix_meuble(id)
			if pour_de_vrai:
				construire(id)
	if pour_de_vrai:
		for id in postes_libres(cle):
			embaucher(metier_de(id), 1, id)
	return total
