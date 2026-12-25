extends Node
## Vérifie le plan : meubles qui se touchent ou dépassent, postes inaccessibles, gens qui n'arrivent pas ou traversent quelque chose.
## Arguments : « plan », ou bien niveau du matériel (1 à 4) et heure de départ. Chaque essai couvre 3 h 20 du jeu.
var fautes := 0
var compte := {"livre": 0, "retour": 0, "camion_part": 0, "camion_rentre": 0}


func faute(t: String) -> void:
	fautes += 1
	if fautes < 60:
		print("ERREUR ", t)


func _boite(id: String, n: int) -> Rect2:
	var b := Objets.boite(Monde.objet(id, n))
	var l := Monde.lieu(id)
	var t := Transform3D(Basis(Vector3.UP, deg_to_rad(l[1])).scaled(Vector3.ONE * Monde.K), l[0])
	var c := t * b
	return Rect2(c.position.x, c.position.z, c.size.x, c.size.z)


func _ailleurs() -> void:
	Partie.d.argent = 1e9
	Partie.ouvrir_chaine(1)
	Partie.aller_a(1)


func _ready() -> void:
	Partie.fichier = "user://essai_monde.sav"
	var arg := OS.get_cmdline_user_args()
	# 1. Les meubles, aux 4 niveaux
	if arg.has("plan"):
		print("niveau : plan")
		Partie.nouvelle_partie(3)
		if arg.has("2"):                     # l'immeuble de la deuxième chaîne
			_ailleurs()
		for cle in Donnees.SALLES:
			var z: Rect2 = Donnees.SALLES[cle].zone
			var nb: int = Donnees.SALLES[cle].places.size()
			for i in nb:
				var id := "%s:%d" % [cle, i]
				if Monde.genre(id) == "deco":           # elle ne doit gêner aucun meuble de la salle
					_decoration(id, nb)
					continue
				var pire := ""
				for n in [1, 2, 3, 4]:
					var r := _boite(id, n)
					var d := [z.position.x + 0.1 - r.position.x, z.position.y + 0.1 - r.position.y, r.end.x - z.end.x + 0.1, r.end.y - z.end.y + 0.1]
					if d.max() > 0.14:
						pire = "%s (%s) niveau %d dépasse : gauche %.2f, fond %.2f, droite %.2f, devant %.2f" % [id, Partie_place(id), n, d[0], d[1], d[2], d[3]]
				if pire != "":
					faute(pire)
				for j in range(i + 1, nb):
					var jd := "%s:%d" % [cle, j]
					var plats := [Monde.genre(id), Monde.genre(jd)]
					if "tapis" in plats or "deco" in plats or ("art" in plats or "tele" in plats) and not ("art" in plats and "tele" in plats):
						continue                       # sous les pieds, ou accroché au mur
					if Monde.genre(id) in ["plateau", "debat", "quiz"]:      # estrades arrondies : leur boîte est plus grande qu'elles
						continue
					for n in [4, 1]:
						var q := _boite(id, n).intersection(_boite(jd, n))
						if q.size.x > 0.06 and q.size.y > 0.06:
							faute("%s et %s (%s / %s) niveau %d se touchent : %.2f x %.2f" % [id, jd, Partie_place(id), Partie_place(jd), n, q.size.x, q.size.y])
							break
		_circulation()
		_fin()
		return
	# 2. Une partie de la journée : tout le monde arrive à son poste, personne ne traverse un mur
	var niveau := int(arg[0]) if arg.size() > 0 else 1
	Partie.nouvelle_partie(3)
	Partie.set_process(false)
	preload("res://tests/capture.gd").preparer(niveau)
	var debut := int(float(arg[1]) * 60) if arg.size() > 1 else 355
	while Partie.d.jour < 2 or Partie.d.minute < debut:
		Partie.avancer()
		if Partie.d.minute % 20 == 0:
			Partie.envoyer(Partie.reporters_libres().map(func(e): return e.id))
	var p = load("res://scenes/Principal.tscn").instantiate()
	add_child(p)
	var m: Monde = p.get_node("Monde")
	m.installer()
	for id in Partie.d.meubles:
		if Partie.metier_de(id) != "":
			var e := {"poste": id, "rang": 0}
			var but := Monde.poste_de(e)
			var c := m.chemin(Vector3(Donnees.plan.entree, 0, 46), but.p)
			if c.size() < 2:
				faute("pas de chemin vers " + id)
			for i in c.size() - 1:
				for k in 41:
					var w := c[i].lerp(c[i + 1], k / 40.0)
					for r in m.batiment.obstacles:
						if r.grow(0.08).has_point(Vector2(w.x, w.z)):
							faute("chemin trop près d'un mur vers %s : %s" % [id, w])
			if c.size() > 1 and c[-2].distance_to(but.p) > 2.4:
				faute("dernier pas trop long vers %s : %.1f m" % [id, c[-2].distance_to(but.p)])
		for q in Monde.sieges(id):
			var c := m.chemin(Vector3(Donnees.plan.entree, 0, 46), q.p)
			if c.size() < 2 or c[-2].distance_to(q.p) > (4.3 if Monde.genre(id) == "gradin" else 2.6):      # les gradins ont trois rangs
				faute("siège difficile à atteindre : %s (%s)" % [id, Partie_place(id)])
				break
	Partie.acceleration = 2.0
	Partie.set_process(true)
	var mur := 0
	var dedans := 0
	var dessus := 0
	var pas := 0
	var loin := 0
	var images := 0
	var absents := {}
	var trajets := 0
	var genes := 0             # piétons touchés par un véhicule qui traverse le trottoir
	var reposes := {}          # dernier endroit où chacun s'est arrêté
	var pauses := 0
	Partie.evenement.connect(_compter)
	var rects := []
	for id in Partie.d.meubles:
		if not id.begins_with("parking") and Monde.genre(id) not in ["tapis", "deco", "tele", "gradin"]:
			for q in Monde.emprise(id):
				if minf(q.size.x, q.size.y) > 0.25:
					rects.append([q.grow(-0.10), id])
	while images < 3000:
		await get_tree().process_frame
		images += 1
		if images > 5:
			_studios(m)
		if images % 300 == 0:
			Partie.envoyer(Partie.reporters_libres().map(func(e): return e.id))
		if images % 6 == 0:
			var foule: Array = m.gens.values() + m.public.gens + m.public.politiques.map(func(x): return x.p)
			var marche := []
			if images % 60 == 0:
				_bloques(foule, m)
			for g in foule:
				if g.dehors or not g.visible:
					reposes[g] = Vector3(0, 0, -99)
					continue
				var ici_p := Vector2(g.position.x, g.position.z)
				for b in m.batiment.obstacles:
					if b.grow(-0.02).has_point(ici_p) and not _porte(m, g.position):
						mur += 1
						if mur < 6:
							print("  dans un mur : ", g.infos.get("metier", "visiteur"), " ", g.position, " état ", g.etat, " vers ", g._but.get("p"), " par ", g._chemin)
				if not g.occupe():
					reposes[g] = g.position
					continue
				if g.position.distance_to(g._but.p) < 1.7 or g.position.distance_to(reposes.get(g, Vector3(0, 0, -99))) < 1.7:
					continue
				pas += 1
				marche.append(g)
				for q in rects:
					if q[0].has_point(ici_p):
						dedans += 1
						if dedans < 8:
							print("  dans un meuble : ", g.infos.get("metier", "visiteur"), " ", g.position, " ", q[1], " ", g.etat, " vers ", g._but.p, " par ", g._chemin)
			for a in marche.size():
				for b in a:
					if marche[a].position.distance_to(marche[b].position) < 0.30:
						dessus += 1
						if dessus % 60 == 1 and dessus < 500:
							print("  dans un meuble ? l'un sur l'autre : %s(%s) et %s(%s) à %s, vers %s et %s, %s" % [marche[a].infos.get("metier", "visiteur"), marche[a].etat, marche[b].infos.get("metier", "visiteur"), marche[b].etat, marche[a].position, marche[a]._but.get("p"), marche[b]._but.get("p"), Donnees.heure(Partie.d.minute)])
		var route: Array = m.quartier._voitures.filter(func(v): return v.n.visible and v.v != 0.0)
		trajets = maxi(trajets, route.filter(func(v): return v.has("fin")).size())
		for id in m._meubles:
			if id.begins_with("parking:") and m._meubles[id].visible and m._meubles[id].position.z > 44.5 and m._meubles[id].position.z < 50.0:
				for g in m._foule + m.passants:
					if absf(g.position.x - m._meubles[id].position.x) < 0.9 and absf(g.position.z - m._meubles[id].position.z) < 2.4:
						genes += 1
						if genes % 6 == 1:
							print("  véhicule ? gêne %s (%s) %s et %s %s" % [g.infos.get("metier", "visiteur"), g.etat, g.position, id, m._meubles[id].position])
		for a in route.size():
			for b in a:
				if absf(route[a].n.position.z - route[b].n.position.z) < 2.0 and absf(route[a].n.position.x - route[b].n.position.x) < minf(7.4, maxf(route[a].long, route[b].long)) * 0.72:      # "long" : la longueur et l'espace qui suit
					faute("deux véhicules se touchent : %s et %s" % [route[a].n.position, route[b].n.position])
		if images % 300 == 0:
			for id in m.gens:
				var g: Personnage = m.gens[id]
				var ici: bool = g.infos.etat in ["poste", "ecrit", "pause", "loge", "livre", "cassette", "repare", "menage", "entretien"]
				pauses += 1 if g.infos.etat == "pause" and Batiment.salle_en(g.position.x, g.position.z) == "pause" else 0
				absents[id] = absents.get(id, 0) + 1 if g.dehors and ici else 0
				if absents[id] > 3:
					faute("%s n'est jamais revenu" % g.infos.metier)
				if g.etat == "" and g.role.is_empty() and not g.occupe() and not g.dehors and g.infos.etat in ["poste", "ecrit"] and g.position.distance_to(Monde.poste_de(g.infos).p) > 0.3:
					loin += 1
	print("niveau %d, %s -> jour %d %s : mur %d, meuble %d, l'un sur l'autre %d (sur %d pas), mal placés %d, vus en salle de pause %d, retours %d, livraisons %d, véhicules %d, camions partis %d et revenus %d, piétons gênés %d" % [niveau, Donnees.heure(debut), Partie.d.jour, Donnees.heure(Partie.d.minute), mur, dedans, dessus, pas, loin, pauses, compte.retour, compte.livre, trajets, compte.camion_part, compte.camion_rentre, genes])
	print("  émissions : ", bilan, " bloqués ", bloques)
	print("  chauffeurs : %d paquets portés, tribunes à la fin : %s" % [paquets, m.public.tribunes.places.keys().map(func(k): return "%s %d/%d" % [k, m.public.tribunes.assis(k), m.public.tribunes.places[k].size()])])
	if mur > 25 or loin > 0 or dedans > pas * 0.004 or dessus > pas * 0.01 or genes > 12:
		faute("déplacements")
	_fin()


var bilan := []
var paquets := 0
var _porteurs := {}
var _dedans := {}              # ceux qui sont dans le studio en direct
var _direct := ""
var _motifs := {}              # pourquoi une émission attend


## Une émission ne commence qu'avec son équipe en place, et personne n'entre pendant le direct.
func _studios(m: Monde) -> void:
	for id in m.garage.chauffeurs:
		var c: Personnage = m.garage.chauffeurs[id]
		if c.paquet and not _porteurs.get(id, false):
			paquets += 1
		_porteurs[id] = c.paquet
	var cle := Partie.en_direct()
	var ici := {}
	if cle != "":
		for g in m._foule:
			if is_instance_valid(g) and Batiment.salle_en(g.position.x, g.position.z) == cle:
				ici[g] = true
	if Partie.d.antenne.get("etat", "") == "attente":
		_motifs[Partie.d.antenne.motif] = _motifs.get(Partie.d.antenne.motif, 0) + 1
	if cle != _direct:
		if cle != "":
			var a: Dictionary = Partie.d.antenne
			var eq: Array = Partie.d.equipe.filter(func(e): return e.poste.begins_with(cle + ":") and e.metier in ["journaliste", "cameraman", "meteo"])
			for e in eq if Partie.d.minute - a.h - a.retard < 3 else []:          # (l'essai peut commencer au milieu d'une émission)
				var g: Personnage = m.gens[e.id]
				if g.occupe() or g.dehors or Batiment.salle_en(g.position.x, g.position.z) != cle:
					faute("%s commence sans %s (%s, %s)" % [a.nom, e.metier, e.etat, g.etat])
			bilan.append("%s %s +%d min (%s), public %d/%d, invités %d" % [a.nom, Donnees.heure(a.h), a.retard, ", ".join(_motifs.keys().map(func(k): return "%s ×%d" % [k, _motifs[k]])), m.public.tribunes.assis(cle), m.public.tribunes.places[cle].size(), ici.keys().filter(func(g): return g.etat == "invite").size() + m.public.politiques.filter(func(q): return q.etape == 4).size()])
	elif cle != "":
		for g in ici:
			if not _dedans.has(g):
				faute("%s entre dans %s pendant le direct (%s, %s) à %s %s" % [g.infos.get("metier", "visiteur"), cle, g.etat, g.infos.get("etat", ""), Donnees.heure(Partie.d.minute), g.position])
	if cle != "":
		_motifs = {}
	_direct = cle
	_dedans = ici


## Les objets de décoration posés au sol ne touchent aucun meuble.
func _decoration(id: String, nb: int) -> void:
	var cle := id.get_slice(":", 0)
	for n in [1, 2, 3, 4]:
		Partie.d.meubles[id] = n
		for j in nb:
			var jd := "%s:%d" % [cle, j]
			if Monde.genre(jd) in ["tapis", "deco", "tele"]:
				continue
			for k in [1, 4]:
				Partie.d.meubles[jd] = k
				for a in Monde.emprise(id):
					for b in Monde.emprise(jd):
						var q: Rect2 = a.intersection(b)
						if q.size.x > 0.06 and q.size.y > 0.06:
							faute("décor %s niveau %d touche %s (%s) niveau %d : %.2f x %.2f à %s" % [id, n, jd, Partie_place(jd), k, q.size.x, q.size.y, q.get_center() - Donnees.SALLES[cle].zone.position])


var _avant := {}
var bloques := 0


## Quelqu'un qui marche doit avancer.
func _bloques(foule: Array, m: Monde) -> void:
	for g in foule:
		if g.occupe() and not g.dehors and _avant.get(g, Vector3.INF).distance_to(g.position) < 0.8:
			bloques += 1
			if bloques < 14:
				var pres := []
				for o in foule:
					if o != g and not o.dehors and o.position.distance_to(g.position) < 0.9:
						pres.append("%s %s %s" % [o.infos.get("metier", "visiteur"), o.etat, o.position - g.position])
				print("  dans un meuble ? bloqué : %s(%s) à %s chemin %s attend %s, près de %s" % [g.infos.get("metier", "visiteur"), g.etat, g.position, g._chemin.slice(0, 2), m.doit_attendre(g), pres])
		_avant[g] = g.position if g.occupe() and not g.dehors else Vector3.INF


func _compter(nom: String, _i: Dictionary) -> void:
	if compte.has(nom):
		compte[nom] += 1


func _porte(m: Monde, p: Vector3) -> bool:
	for q in m.batiment.portes:
		if q.p.distance_to(p) < 1.3:
			return true
	return false


func Partie_place(id: String) -> String:
	return Partie.place(id)[0]


func _fin() -> void:
	print("MONDE : ", "tout est bon" if fautes == 0 else "%d fautes" % fautes)
	get_tree().quit(1 if fautes else 0)


## Vingt minutes de circulation : aucune voiture n'en traverse une autre, et les véhicules de la chaîne trouvent toujours leur place.
func _circulation() -> void:
	var q := Quartier.new()
	add_child(q)
	q.construire()
	var n := Node3D.new()
	q.add_child(n)
	var c := {"partis": 0, "revenus": 0, "attente": 0.0}
	var dehors := false
	for i in 36000:
		if i % 1500 == 100:
			n.position = Vector3(50 if not dehors else 12, -0.1, 51.2)
			if dehors:
				q.engager(n, 12.0, func(): pass, func():
					c.revenus += 1
					q.quitter(n), 53.0)
			else:
				q.engager(n, 50.0, func(): c.partis += 1, n.hide, INF, Callable(), 1.9)
			dehors = not dehors
		q.rouler(1.0 / 30.0)
		for a in q._voitures.size():
			for b in a:
				var u: Dictionary = q._voitures[a]
				var v: Dictionary = q._voitures[b]
				if u.v * v.v > 0 and u.n.visible and v.n.visible and absf(u.n.position.x - v.n.position.x) < 5.5:
					faute("deux véhicules se touchent : %.1f et %.1f (image %d)" % [u.n.position.x, v.n.position.x, i])
	print("véhicule parti %d fois et revenu %d fois sur 12" % [c.partis, c.revenus])
	if c.partis < 12 or c.revenus < 12:
		faute("un véhicule de la chaîne reste bloqué")
	q.free()
