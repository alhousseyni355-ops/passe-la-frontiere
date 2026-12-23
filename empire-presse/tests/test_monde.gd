extends Node
## Vérifie le plan : toutes les places sont accessibles et personne ne traverse un mur.
## godot --headless --path . --fixed-fps 30 res://tests/TestMonde.tscn
var erreurs := 0
var murs := []      # [axe, position, début, fin] : les murs avec leurs ouvertures


func _ready() -> void:
	seed(7)
	Partie.fichier = "user://essai_monde.sav"
	for niv in [1, 2, 3]:
		await _niveau(niv)
	print("MONDE : tout est bon" if erreurs == 0 else "MONDE : %d erreur(s)" % erreurs)
	get_tree().quit(0 if erreurs == 0 else 1)


func erreur(t: String) -> void:
	erreurs += 1
	if erreurs < 15:
		print("  ERREUR : ", t)


func _murs() -> void:
	murs = []
	for r in Decor.PLAN.values():     # murs de gauche des salles (le long de z)
		murs.append(["x", r.position.x, r.position.y, r.end.y])
	murs.append(["x", Decor.L, 0.0, Decor.P])
	for z in [0.0, 12.0, 16.0, Decor.P]:
		var trous := []
		for cle in Decor.PORTES:
			var haut: bool = Decor.PLAN[cle].position.y == 0.0
			if (z == 12.0 and haut) or (z == 16.0 and not haut):
				trous.append([Decor.PORTES[cle][0] - Decor.PORTES[cle][1] / 2, Decor.PORTES[cle][0] + Decor.PORTES[cle][1] / 2])
		if z == 16.0:                  # l'accueil est ouvert des deux côtés de l'enseigne
			trous.append([22.0, 24.2])
			trous.append([31.8, 34.0])
		if z == Decor.P:
			trous.append([Decor.ENTREE[0] - Decor.ENTREE[1] / 2, Decor.ENTREE[0] + Decor.ENTREE[1] / 2])
		trous.sort_custom(func(a, b): return a[0] < b[0])
		var x := 0.0
		for t in trous:
			murs.append(["z", z, x, t[0]])
			x = t[1]
		murs.append(["z", z, x, Decor.L])


## Le mur traversé entre deux points, ou "".
func _traverse(a: Vector3, b: Vector3) -> String:
	for m in murs:
		var u := a.x if m[0] == "x" else a.z
		var v := b.x if m[0] == "x" else b.z
		if (u - m[1]) * (v - m[1]) < 0.0:
			var t: float = (m[1] - u) / (v - u)
			var q := a.lerp(b, t)
			var w := q.z if m[0] == "x" else q.x
			if w > m[2] and w < m[3]:
				return "mur %s=%s à %.1f" % [m[0], m[1], w]
	return ""


func _niveau(niv: int) -> void:
	Partie.nouvelle_partie(3)
	Partie.set_process(false)
	for s in Donnees.SALLES:
		Partie.d.niveaux[s] = niv
		if Partie.d.effectifs.has(s):
			Partie.d.effectifs[s] = Partie.places(s)
	var p = load("res://scenes/Principal.tscn").instantiate()
	add_child(p)
	var ui = p.get_node("Interface")
	ui.demarrer_direct()
	var monde: Monde = p.get_node("Monde")
	_murs()
	# 1. De la rue à chaque place, et de chaque place à la sortie
	var rue: Vector3 = monde._maison().p
	var n := 0
	var lieux := {"couloir": monde._batiment.pauses}
	for cle in monde.decors:
		lieux[cle] = monde.decors[cle].postes + monde.decors[cle].pauses
	for cle in lieux:
		for q in lieux[cle]:
			for sens in 2:
				var a: Vector3 = rue if sens == 0 else q.p
				var b: Vector3 = q.p if sens == 0 else rue
				var ch: PackedVector3Array = monde.chemin(a, b)
				n += 1
				if ch.size() < 3:
					erreur("niveau %d, %s : place %s inaccessible" % [niv, cle, q.p])
					continue
				var avant := a
				for pt in ch:
					var m := _traverse(avant, pt)
					if m != "":
						erreur("niveau %d, %s : chemin vers %s traverse le %s" % [niv, cle, q.p, m])
						break
					avant = pt
	# 2. Une journée entière : on suit chaque personne à chaque image
	Partie.set_process(true)
	Partie.vitesse = 4
	Partie.fichier = "user://essai_monde.sav"
	var pas := {}
	var images := 0
	var gens_vus := 0
	while Partie.d.jour == 1 and images < 6000 and Partie.active:
		images += 1
		if ui._voile.visible:
			if ui._voile.visible and Partie.d.jour == 1 and Partie.d.has("minute"):
				ui._ferme_fenetre()
		if images % 200 == 0:
			for e in ["matin", "midi", "soir", "journal"]:
				Partie.remplir(e)
			for j in Partie.d.journalistes:
				if j.etat == "libre" and Partie.d.sujets.size():
					Partie.envoyer(j.id, Partie.d.sujets[0].id)
					break
		if images == 500:
			Partie.reunion("Sport")
		await get_tree().process_frame
		var fin_jt: int = Partie.d.minute - Donnees.DUREE_JT + 2     # vers la fin du JT, la présentatrice est au bureau
		for e in ["matin", "midi", "soir"]:
			if fin_jt == Donnees.EDITIONS[e].heure and Partie.d.jour == 1:
				if monde.gens.presentateur.position.distance_to(monde.decors.studio.postes[0].p) > 0.3:
					erreur("niveau %d : personne à l'antenne au %s" % [niv, Donnees.EDITIONS[e].nom])
		gens_vus = maxi(gens_vus, monde.gens.values().filter(func(g): return not g.dehors).size() + monde.visiteurs.filter(func(v): return not v.dehors).size())
		for g in monde.gens.values() + monde.visiteurs:
			var pos: Vector3 = g.position
			if pas.has(g) and pas[g].distance_to(pos) < 1.5:
				var m := _traverse(pas[g], pos)
				if m != "":
					erreur("niveau %d, %s h : quelqu'un traverse le %s" % [niv, Donnees.heure(Partie.d.minute), m])
			pas[g] = pos
	print("niveau %d : %d chemins, %d images suivies, jusqu'à %d personnes dans l'immeuble" % [niv, n, images, gens_vus])
	if Partie.d.jour == 1:
		erreur("la journée ne se termine pas (%s)" % Donnees.heure(Partie.d.minute))
	p.free()
	Partie.active = false
	Partie.d = {}
	await get_tree().process_frame
