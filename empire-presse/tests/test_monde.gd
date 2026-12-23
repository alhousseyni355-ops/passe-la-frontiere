extends Node
## Vérifie le plan : meubles qui se touchent ou dépassent, postes inaccessibles, gens qui n'arrivent pas.
var fautes := 0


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


func _ready() -> void:
	Partie.fichier = "user://essai_monde.sav"
	var arg := OS.get_cmdline_user_args()
	# 1. Les meubles, aux 4 niveaux
	if arg.has("plan"):
		for cle in Donnees.SALLES:
			var z: Rect2 = Donnees.SALLES[cle].zone
			var nb: int = Donnees.SALLES[cle].places.size()
			for i in nb:
				var id := "%s:%d" % [cle, i]
				var pire := ""
				for n in [1, 2, 3, 4]:
					var r := _boite(id, n)
					var d := [z.position.x + 0.1 - r.position.x, z.position.y + 0.1 - r.position.y, r.end.x - z.end.x + 0.1, r.end.y - z.end.y + 0.1]
					if d.max() > 0.04:
						pire = "%s (%s) niveau %d dépasse : gauche %.2f, fond %.2f, droite %.2f, devant %.2f" % [id, Partie_place(id), n, d[0], d[1], d[2], d[3]]
				if pire != "":
					faute(pire)
				for j in range(i + 1, nb):
					var jd := "%s:%d" % [cle, j]
					for n in [4, 1]:
						var q := _boite(id, n).intersection(_boite(jd, n))
						if q.size.x > 0.06 and q.size.y > 0.06:
							faute("%s et %s (%s / %s) niveau %d se touchent : %.2f x %.2f" % [id, jd, Partie_place(id), Partie_place(jd), n, q.size.x, q.size.y])
							break
		_circulation()
		_fin()
		return
	# 2. Une journée complète : tout le monde arrive à son poste, personne ne traverse un mur
	var niveau := int(arg[0]) if arg.size() > 0 else 1
	Partie.nouvelle_partie(3)
	Partie.set_process(false)
	preload("res://tests/capture.gd").preparer(niveau)
	var p = load("res://scenes/Principal.tscn").instantiate()
	add_child(p)
	var m: Monde = p.get_node("Monde")
	m.installer()
	for id in Partie.d.meubles:
		if Partie.metier_de(id) != "":
			var e := {"poste": id, "rang": 0}
			var but := Monde.poste_de(e)
			var c := m.chemin(Vector3(14.5, 0, 43), but.p)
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
			var c := m.chemin(Vector3(14.5, 0, 43), q.p)
			if c.size() < 2 or c[-2].distance_to(q.p) > 2.6:
				faute("siège difficile à atteindre : %s (%s)" % [id, Partie_place(id)])
				break
	Partie.vitesse = 1
	Partie.set_process(true)
	var mur := 0
	var loin := 0
	var images := 0
	var absents := {}
	var trajets := 0
	while images < 30 * 150:
		await get_tree().process_frame
		images += 1
		if images % 7 == 0:
			for g in m.gens.values() + m.visiteurs:
				if g.dehors:
					continue
				for r in m.batiment.obstacles:
					if r.grow(-0.02).has_point(Vector2(g.position.x, g.position.z)) and not _porte(m, g.position):
						mur += 1
						if mur < 6:
							print("  dans un mur : ", g.infos.get("metier", "visiteur"), " ", g.position, " état ", g.etat)
		var route: Array = m.quartier._voitures.filter(func(v): return v.n.visible and v.v > 0.0)
		trajets = maxi(trajets, route.filter(func(v): return v.has("fin")).size())
		for a in route.size():
			for b in a:
				if absf(route[a].n.position.x - route[b].n.position.x) < 4.8 and absf(route[a].n.position.z - route[b].n.position.z) < 2.0:
					faute("deux véhicules se touchent : %s et %s" % [route[a].n.position, route[b].n.position])
		if images % 300 == 0:
			for id in m.gens:
				var g: Personnage = m.gens[id]
				absents[id] = absents.get(id, 0) + 1 if g.dehors and g.infos.etat in ["poste", "ecrit"] and Partie.est_ouvert() else 0
				if absents[id] > 3:
					faute("%s n'est jamais revenu" % g.infos.metier)
				if g.etat == "" and not g.occupe() and not g.dehors and g.infos.etat in ["poste", "ecrit"] and g.position.distance_to(Monde.poste_de(g.infos).p) > 0.3:
					loin += 1
	print("jour %d %s : %d passages dans un mur, %d mal placés, véhicules de reportage sur la route : %d" % [Partie.d.jour, Donnees.heure(Partie.d.minute), mur, loin, trajets])
	if mur > 25 or loin > 0:
		faute("déplacements")
	_fin()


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


## Vingt minutes de circulation : aucune voiture n'en traverse une autre, le camion du journal vient et repart.
func _circulation() -> void:
	var q := Quartier.new()
	add_child(q)
	q.construire()
	var venues := 0
	for i in 36000:
		if i % 3000 == 100:
			q.camion()
		var avant := q._camion.visible
		q.rouler(1.0 / 30.0)
		venues += 1 if q._camion.visible and not avant else 0
		for a in q._voitures.size():
			for b in a:
				var u: Dictionary = q._voitures[a]
				var v: Dictionary = q._voitures[b]
				if u.v * v.v > 0 and u.n.visible and v.n.visible and absf(u.n.position.x - v.n.position.x) < 5.5:
					faute("deux véhicules se touchent : %.1f et %.1f (image %d)" % [u.n.position.x, v.n.position.x, i])
	print("camion venu %d fois sur 12" % venues)
	if venues < 11:
		faute("le camion du journal reste bloqué")
	q.free()
