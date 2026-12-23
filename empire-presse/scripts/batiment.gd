class_name Batiment
extends Node3D
## L'immeuble : sols, murs, portes qui s'ouvrent, toits des salles fermées, et la carte des obstacles.

const L := 47                   # largeur et profondeur de l'immeuble, en mètres
const P := 45
const HAUT := 1.5               # hauteur des murs
const MURS := {"accueil": "f1e2c4", "redaction": "f3ead8", "studio": "3f5688", "regie": "46506a", "technique": "cdd6e2", "montage": "566c99", "reunion": "e9d6bd", "pause": "f6d9b4", "archives": "e6e0cf", "stockage": "d6d3c9", "imprimerie": "dcd8cc", "couloir": "f4ecdb", "": "efe0c2"}
# Portes en plus de celle de chaque salle : [x, z, sens du mur, largeur, genre]
const PORTES := [[14.5, 45.0, "z", 2.9, "vitree"], [43.5, 31.0, "z", 1.5, "bois"]]

var obstacles: Array[Rect2] = []     # murs
var portes := []                     # {n: [battants], p: position, sens, ouvert}
var toits := {}                      # salle fermée -> noeud
var matieres := {}                   # salle -> matière du sol
var _cases := {}


## Nom de la salle à cet endroit ("couloir" ou "" pour dehors)
static func salle_en(x: float, z: float) -> String:
	for cle in Donnees.SALLES:
		if (Donnees.SALLES[cle].zone as Rect2).has_point(Vector2(x, z)):
			return cle
	if x >= 0 and z >= 0 and ((x < L and z < 31) or (x < 33 and z < P)):
		return "couloir"
	return ""


static func dedans(x: float, z: float) -> bool:
	return x >= 0 and z >= 0 and ((x < L and z < 31) or (x < 33 and z < P + 0.15))


func construire() -> void:
	_sols()
	_murs()
	_portes()
	_decor()


func _sol(cle: String, zone: Rect2, dessin: String, y := 0.0) -> void:
	var m := Maquette.new()
	var t: float = Objets.TAILLE_SOL[dessin]
	m.sol(zone, y, t)
	if not matieres.has(cle):
		matieres[cle] = []
	var mat := Objets.matiere_sol(dessin)
	matieres[cle].append(mat)
	m.poser(self, mat, false)


func _sols() -> void:
	for cle in Donnees.SALLES:
		if cle != "parking":
			_sol(cle, Donnees.SALLES[cle].zone, Donnees.SALLES[cle].sol)
	for z in [Rect2(0, 9, 33, 3), Rect2(30, 12, 3, 12), Rect2(0, 24, 33, 3), Rect2(13, 27, 3, 18)]:
		_sol("couloir", z, "couloir")


func _murs() -> void:
	var trous := []
	for cle in Donnees.SALLES:
		if Donnees.SALLES[cle].porte.size() > 0:
			trous.append(Donnees.SALLES[cle].porte)
	trous.append_array(PORTES)
	var m := Maquette.new()
	var ombre := Maquette.new()
	# On parcourt le plan mètre par mètre : un mur sépare deux endroits différents
	for sens in ["x", "z"]:
		for a in (L if sens == "x" else P) + 1:
			var debut := -1
			var paire := []
			var n := (P if sens == "x" else L)
			for b in n + 1:
				var q := ["", ""]
				if b < n:
					q = [_lieu(a - 0.5, b + 0.5), _lieu(a + 0.5, b + 0.5)] if sens == "x" else [_lieu(b + 0.5, a - 0.5), _lieu(b + 0.5, a + 0.5)]
				if debut >= 0 and q != paire:
					_mur(m, ombre, sens, a, debut, b, paire, trous)
					debut = -1
				if debut < 0 and q[0] != q[1]:
					debut = b
					paire = q
	var mat := Objets.matiere()
	matieres.couloir.append(mat)
	m.poser(self, mat)
	ombre.poser(self, Maquette.matiere(Maquette.CODE_VOILE), false)


func _lieu(x: float, z: float) -> String:
	var s := salle_en(x, z)
	return "" if s == "parking" else s


func _mur(m: Maquette, ombre: Maquette, sens: String, a: float, b0: float, b1: float, cotes: Array, trous: Array) -> void:
	var morceaux := [[b0, b1]]
	for t in trous:
		if t[2] != sens or absf((t[0] if sens == "x" else t[1]) - a) > 0.1:
			continue
		var c: float = t[1] if sens == "x" else t[0]
		if c < b0 or c > b1:
			continue
		var suite := []
		for q in morceaux:
			if c > q[0] and c < q[1]:
				suite.append([q[0], c - t[3] / 2.0])
				suite.append([c + t[3] / 2.0, q[1]])
			else:
				suite.append(q)
		morceaux = suite
	for q in morceaux:
		var g: float = q[0] - (0.1 if q[0] == b0 else 0.0)
		var d: float = q[1] + (0.1 if q[1] == b1 else 0.0)
		var milieu := Vector3(a, HAUT / 2.0, (g + d) / 2.0) if sens == "x" else Vector3((g + d) / 2.0, HAUT / 2.0, a)
		m.boite(milieu, Vector3(0.2, HAUT, d - g) if sens == "x" else Vector3(d - g, HAUT, 0.2), Color("fffaf0"), 0.0, 1.0)
		obstacles.append(Rect2(a - 0.1, g, 0.2, d - g) if sens == "x" else Rect2(g, a - 0.1, d - g, 0.2))
		for k in 2:
			var s := -1.0 if k == 0 else 1.0
			var col := Color(MURS[cotes[k]])
			var y1 := HAUT - 0.06
			var u := func(b: float, y: float, e: float) -> Vector3: return Vector3(a + s * e, y, b) if sens == "x" else Vector3(b, y, a + s * e)
			m.panneau([u.call(g, 0.0, 0.105), u.call(d, 0.0, 0.105), u.call(d, y1, 0.105), u.call(g, y1, 0.105)], col.darkened(0.14), col, u.call(0, 0, 1.0) - u.call(0, 0, 0.0))
			var plinthe := Color("2b3a5a") if cotes[k] != "" else Color("d98b3f")
			m.panneau([u.call(g, 0.0, 0.112), u.call(d, 0.0, 0.112), u.call(d, 0.14 if cotes[k] != "" else 0.34, 0.112), u.call(g, 0.14 if cotes[k] != "" else 0.34, 0.112)], plinthe, plinthe, u.call(0, 0, 1.0) - u.call(0, 0, 0.0))
			if cotes[k] == "":     # dehors : des fenêtres
				var b: float = g + 0.9
				while b + 1.5 < d - 0.5:
					m.panneau([u.call(b, 0.62, 0.112), u.call(b + 1.5, 0.62, 0.112), u.call(b + 1.5, 1.24, 0.112), u.call(b, 1.24, 0.112)], Color("5e93bd"), Color("9cc9e8"), u.call(0, 0, 1.0) - u.call(0, 0, 0.0))
					b += 2.3
			else:                  # dedans : une ombre douce au pied du mur
				var noir := Color(0.06, 0.05, 0.14, 0.30)
				ombre.degrade([u.call(g, 0.012, 0.1), u.call(d, 0.012, 0.1), u.call(d, 0.012, 0.75), u.call(g, 0.012, 0.75)], noir, Color(noir, 0.0))


func _portes() -> void:
	var l := []
	for cle in Donnees.SALLES:
		var p: Array = Donnees.SALLES[cle].porte
		if p.size() > 0 and p[3] < 3.0:
			l.append(p + ["bois", cle])
	for p in PORTES:
		l.append(p + [""])
	var mat := Objets.matiere()
	matieres.couloir.append(mat)
	var m := Maquette.new()
	for p in l:
		var n := Node3D.new()
		n.position = Vector3(p[0], 0, p[1])
		n.rotation.y = PI / 2 if p[2] == "x" else 0.0
		add_child(n)
		var w: float = p[3]
		var deux := w > 1.55
		var battants := []
		for k in ([-1, 1] if deux else [-1]):
			var b := Node3D.new()
			b.position = Vector3(k * w / 2.0, 0, 0)
			n.add_child(b)
			var large := w / 2.0 if deux else w
			var o := Objets.poser("fixe_porte_vitree" if p[4] == "vitree" else "fixe_porte", b, mat, Vector3(-k * large / 2.0, 0, 0))
			o.scale = Vector3((large - 0.05) / (1.45 if p[4] == "vitree" else 1.0) * (1.0 if k < 0 else -1.0), 0.955, 1.0) if k < 0 else Vector3((large - 0.05) / (1.45 if p[4] == "vitree" else 1.0), 0.955, 1.0)
			battants.append([b, float(k)])
		portes.append({"b": battants, "p": Vector3(p[0], 0, p[1]), "ouvert": 0.0, "salle": p[5]})
		# Encadrement
		for k in [-1, 1]:
			m.boite(Vector3(p[0], HAUT / 2.0, p[1] + k * (w / 2.0 + 0.04)) if p[2] == "x" else Vector3(p[0] + k * (w / 2.0 + 0.04), HAUT / 2.0, p[1]), Vector3(0.26, HAUT + 0.04, 0.1) if p[2] == "x" else Vector3(0.1, HAUT + 0.04, 0.26), Color("2b3a5a"), 0.0, 1.0)
	m.poser(self, mat)


## Tapis, cadres, horloges : ce qui rend les pièces vivantes (rien à acheter, rien à contourner).
func _decor() -> void:
	var m := Maquette.new()
	for t in [["accueil", 9.3, 4.5, 5.4, 4.0, "c9d7ee", "8ea6d0"], ["redaction", 3.7, 5.0, 4.0, 4.4, "8fa3c8", "6f86b3"], ["redaction", 9.0, 5.0, 4.0, 4.4, "8fa3c8", "6f86b3"], ["redaction", 3.7, 10.6, 4.0, 4.4, "8fa3c8", "6f86b3"], ["redaction", 9.0, 10.6, 4.0, 4.4, "8fa3c8", "6f86b3"],
			["redaction", 9.6, 17.0, 5.0, 4.0, "b5583a", "8d3f28"], ["pause", 9.45, 1.6, 4.2, 2.6, "2f8f86", "23706a"], ["reunion", 6.6, 3.8, 8.2, 4.6, "3a5488", "2a3f6b"], ["archives", 3.7, 4.5, 6.0, 3.0, "d98b5f", "b86a40"], ["studio", 16.4, 1.7, 5.2, 3.0, "4a5f92", "ff7a1a"]]:
		var z: Rect2 = Donnees.SALLES[t[0]].zone
		m.boite(Vector3(z.position.x + t[1], 0.006, z.position.y + t[2]), Vector3(t[3], 0.008, t[4]), Color(t[6]), 0.0, 1.0)
		m.boite(Vector3(z.position.x + t[1], 0.012, z.position.y + t[2]), Vector3(t[3] - 0.3, 0.008, t[4] - 0.3), Color(t[5]), 0.0, 1.0)
	# Cadres sur les murs de gauche : [salle, distance depuis le fond, largeur, couleurs]
	var c := [["accueil", 1.6, 1.5, "ff7a1a", "ffd9b8"], ["accueil", 3.6, 1.1, "2563c9", "cfe0ff"], ["accueil", 5.4, 1.5, "0f8a5f", "c8efd9"], ["pause", 2.0, 1.2, "d7352f", "ffd6c9"], ["pause", 4.0, 1.2, "e9a800", "fff0c2"], ["montage", 2.2, 1.6, "7b4fa3", "e6d8f5"], ["montage", 5.4, 1.2, "d7263d", "ffd3d9"],
		["reunion", 2.4, 2.0, "16809c", "d3eef5"], ["reunion", 5.2, 1.3, "e0641c", "ffe0cc"], ["archives", 1.5, 1.2, "8a5a34", "f0dcc6"], ["imprimerie", 1.8, 1.4, "26324a", "f4f2ea"], ["imprimerie", 3.8, 1.4, "26324a", "f4f2ea"], ["technique", 3.0, 1.6, "2f6f9c", "d5e7f4"], ["regie", 3.0, 1.8, "ff7a1a", "2a3350"]]
	for q in c:
		var z: Rect2 = Donnees.SALLES[q[0]].zone
		var o := Vector3(z.position.x + 0.13, 0.92, z.position.y + q[1])
		m.boite(o, Vector3(0.05, 0.86, q[2]), Color(q[3]), 0.0, 1.0)
		m.boite(o + Vector3(0.02, 0, 0), Vector3(0.05, 0.72, q[2] - 0.14), Color(q[4]), 0.0, 1.0)
		m.boite(o + Vector3(0.035, 0.14, 0), Vector3(0.04, 0.26, q[2] - 0.5), Color(q[3]).lerp(Color(q[4]), 0.25), 0.0, 1.0)
		for k in 2:
			m.boite(o + Vector3(0.035, -0.10 - k * 0.12, -0.08 * k), Vector3(0.04, 0.05, q[2] - 0.5 - 0.16 * k), Color(q[3]).lerp(Color(q[4]), 0.5), 0.0, 1.0)
	# Couloir du haut : les plus belles unes
	for x in [2.6, 5.4, 8.2, 11.0, 18.6, 21.4, 24.2]:
		m.boite(Vector3(x, 0.92, 9.13), Vector3(0.95, 0.9, 0.05), Color("2b3a5a"), 0.0, 1.0)
		m.boite(Vector3(x, 0.92, 9.15), Vector3(0.83, 0.78, 0.05), Color("f6f3ea"), 0.0, 1.0)
		m.boite(Vector3(x, 1.18, 9.17), Vector3(0.65, 0.14, 0.04), Color("d7263d"), 0.0, 1.0)
		m.boite(Vector3(x - 0.15, 0.92, 9.17), Vector3(0.35, 0.28, 0.04), Color("5e93bd"), 0.0, 1.0)
		m.boite(Vector3(x + 0.2, 0.92, 9.17), Vector3(0.22, 0.28, 0.04), Color("b9bec9"), 0.0, 1.0)
		m.boite(Vector3(x, 0.66, 9.17), Vector3(0.65, 0.1, 0.04), Color("b9bec9"), 0.0, 1.0)
	# Rédaction : trois horloges, l'heure de trois villes
	var couche := Basis(Vector3.FORWARD, PI / 2)
	for i in 3:
		var o := Vector3(33.1, 0.95, 13.4 + i * 1.5)
		m.cylindre(o, 0.42, 0.42, 0.07, Color("1f3a6d"), 22, couche)
		m.cylindre(o + Vector3(0.02, 0, 0), 0.35, 0.35, 0.07, Color("fbfaf6"), 22, couche)
		for a in [[0.24, 0.05, i * 1.3 + 0.4], [0.16, 0.06, i * 2.1 + 2.0]]:
			var d: Vector3 = Vector3(0, cos(a[2]), sin(a[2])) * a[0] / 2.0
			var w: Vector3 = Vector3(0, -sin(a[2]), cos(a[2])) * a[1] / 2.0
			var p := o + Vector3(0.095, 0, 0)
			m.panneau([p - w, p + w, p + w + d * 2.0, p - w + d * 2.0], Color("26324a"), Color("26324a"), Vector3.RIGHT)
	var mat := Objets.matiere()
	matieres.couloir.append(mat)
	m.poser(self, mat, false)
	# Le nom de la chaîne dans le studio
	var l := Quartier.texte("EMPIRE PRESSE", 150, Color("ff9a4d"), 0.0068)
	l.position = Vector3(0.14, 0.85, 19.4)
	l.rotation.y = PI / 2
	add_child(l)


## Ouvre les portes devant les gens.
func animer(gens: Array, delta: float) -> void:
	for p in portes:
		var veut := 0.0
		for g in gens:
			if not g.dehors and absf(g.position.x - p.p.x) < 1.5 and absf(g.position.z - p.p.z) < 1.5 and g.occupe():
				veut = 1.0
				break
		if absf(p.ouvert - veut) < 0.002:
			continue
		p.ouvert = lerpf(p.ouvert, veut, 1.0 - exp(-delta * 7.0))
		for b in p.b:
			b[0].rotation.y = -b[1] * p.ouvert * deg_to_rad(96.0)


## Une salle pas encore achetée est couverte d'un toit plat avec un cadenas.
func fermer(cle: String) -> void:
	if toits.has(cle) or cle == "parking":
		return
	var z: Rect2 = Donnees.SALLES[cle].zone
	var n := Node3D.new()
	n.position = Vector3(z.get_center().x, HAUT, z.get_center().y)
	add_child(n)
	var m := Maquette.new()
	m.boite(Vector3(0, 0.05, 0), Vector3(z.size.x - 0.02, 0.1, z.size.y - 0.02), Color("93a3bf"), 0.0, 0.8)
	for i in int(z.size.x / 2.0):
		m.boite(Vector3(-z.size.x / 2.0 + 1.0 + i * 2.0, 0.105, 0), Vector3(0.07, 0.02, z.size.y - 0.5), Color("8292b0"))
	for s in [-1, 1]:
		m.boite(Vector3(0, 0.12, s * (z.size.y / 2.0 - 0.12)), Vector3(z.size.x, 0.14, 0.22), Color("b3c0d6"))
		m.boite(Vector3(s * (z.size.x / 2.0 - 0.12), 0.12, 0), Vector3(0.22, 0.14, z.size.y), Color("b3c0d6"))
	var mat := Objets.matiere()
	m.poser(n, mat)
	Objets.poser("fixe_cadenas", n, mat, Vector3(0, 0.1, 0), 45.0, true, 1.5)
	Objets.poser("fixe_climatiseur", n, mat, Vector3(-z.size.x * 0.32, 0.1, -z.size.y * 0.28), 0.0)
	toits[cle] = n


func ouvrir(cle: String, vite := false) -> void:
	if not toits.has(cle):
		return
	var n: Node3D = toits[cle]
	toits.erase(cle)
	if vite:
		n.queue_free()
		return
	var t := create_tween()
	t.tween_property(n, "position:y", HAUT + 5.0, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(n, "scale", Vector3.ONE * 0.05, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_callback(n.queue_free)
