class_name Batiment
extends Node3D
## L'immeuble : sols, murs, portes qui s'ouvrent, et la carte des obstacles.

const L := 65                   # largeur et profondeur de l'immeuble, en mètres
const P := 45
const HAUT := 2.1               # hauteur des murs
const PORTE := 1.74             # hauteur des portes
# Couleur des murs de chaque salle ("couloir" : beige, bande grise et liseré orange, comme dehors)
const MURS := {"accueil": "f6e6c8", "redaction": "f4e4c9", "studio": "a59cbb", "emissions": "9d92b8", "quiz": "93a3bd", "regie": "6d7894", "technique": "c3cbd8", "montage": "8d9cc0", "reunion": "d3b295", "pause": "fbecd6", "archives": "e6cfad", "stockage": "d9d3c4", "imprimerie": "e2dcc9", "couloir": "f5e3c0", "": "e9d2bb"}
const PANNEAUX := ["studio", "emissions", "quiz", "regie"]      # murs faits de grands panneaux
const BANDE := {"couloir": "a5b2c4", "": "c9a08a"}
const LISERE := Color("d9622f")
# Portes en plus de celle de chaque salle : [x, z, sens du mur, largeur, genre]. La dernière donne sur le quai des camions.
const PORTES := [[14.5, 45.0, "z", 2.9, "vitree"], [43.5, 31.0, "z", 1.5, "bois"], [33.0, 38.9, "x", 1.9, "bois"]]

var obstacles: Array[Rect2] = []     # murs
var portes := []                     # {n: [battants], p: position, sens, ouvert}
var matieres := {}                   # salle -> matière du sol
var _cases := {}


## Nom de la salle à cet endroit ("couloir" ou "" pour dehors)
static func salle_en(x: float, z: float) -> String:
	for cle in Donnees.SALLES:
		if (Donnees.SALLES[cle].zone as Rect2).has_point(Vector2(x, z)):
			return cle
	return "couloir" if dedans(x, z) and z < P else ""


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
	for z in [Rect2(0, 9, 33, 3), Rect2(30, 12, 3, 12), Rect2(0, 24, 33, 3), Rect2(13, 27, 3, 18), Rect2(33, 11, 32, 3)]:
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
		_pan(m, sens, a, g, d, 0.0, cotes)
		obstacles.append(Rect2(a - 0.1, g, 0.2, d - g) if sens == "x" else Rect2(g, a - 0.1, d - g, 0.2))
		for k in 2:
			if cotes[k] != "":     # dedans : une ombre douce au pied du mur
				var s := -1.0 if k == 0 else 1.0
				var u := func(b: float, y: float, e: float) -> Vector3: return Vector3(a + s * e, y, b) if sens == "x" else Vector3(b, y, a + s * e)
				var noir := Color(0.06, 0.05, 0.14, 0.32)
				ombre.degrade([u.call(g, 0.02, 0.1), u.call(d, 0.02, 0.1), u.call(d, 0.02, 0.85), u.call(g, 0.02, 0.85)], noir, Color(noir, 0.0))
	for t in trous:                # au-dessus des portes, le mur continue
		var c: float = t[1] if sens == "x" else t[0]
		if t[2] == sens and absf((t[0] if sens == "x" else t[1]) - a) < 0.1 and c > b0 and c < b1 and t[3] < 3.0:
			_pan(m, sens, a, c - t[3] / 2.0, c + t[3] / 2.0, PORTE + 0.02, cotes)


## Un pan de mur, de "g" à "d", avec ses deux côtés peints et son dessus blanc.
func _pan(m: Maquette, sens: String, a: float, g: float, d: float, y0: float, cotes: Array) -> void:
	var c := (g + d) / 2.0
	var h := HAUT - y0
	var boite := func(y: float, ep: float, haut: float, col: Color) -> void:
		m.boite(Vector3(a, y, c) if sens == "x" else Vector3(c, y, a), Vector3(ep, haut, d - g) if sens == "x" else Vector3(d - g, haut, ep), col, 0.0, 1.0)
	boite.call(y0 + h / 2.0, 0.2, h, Color("fffaf0"))
	boite.call(HAUT - 0.03, 0.30, 0.09, Color("fffdf8"))
	for k in 2:
		var s := -1.0 if k == 0 else 1.0
		var n := Vector3(s, 0, 0) if sens == "x" else Vector3(0, 0, s)
		var u := func(b: float, y: float, e: float) -> Vector3: return Vector3(a + s * e, y, b) if sens == "x" else Vector3(b, y, a + s * e)
		var plat := func(b0: float, b1: float, ya: float, yb: float, e: float, bas: Color, haut: Color) -> void:
			m.panneau([u.call(b0, ya, e), u.call(b1, ya, e), u.call(b1, yb, e), u.call(b0, yb, e)], bas, haut, n)
		var lieu: String = cotes[k]
		var col := Color(MURS[lieu])
		plat.call(g, d, y0, HAUT - 0.07, 0.105, col.darkened(0.13), col.lightened(0.05))
		if lieu in PANNEAUX:
			var joint := col.darkened(0.22)
			for y in [0.70, 1.40]:
				if y > y0:
					plat.call(g, d, y - 0.014, y + 0.014, 0.110, joint, joint)
			for r in 3:
				var b: float = ceilf((g + 0.1 - r * 0.8) / 1.6) * 1.6 + r * 0.8
				while b < d - 0.08 and r * 0.7 >= y0 - 0.01:
					plat.call(b - 0.014, b + 0.014, r * 0.7, minf(r * 0.7 + 0.7, HAUT - 0.07), 0.110, joint, joint)
					b += 1.6
		if y0 > 0.0:
			continue
		if BANDE.has(lieu):        # couloirs et façades : une bande de couleur, soulignée d'orange
			var bande := Color(BANDE[lieu])
			plat.call(g, d, 0.0, 0.66, 0.112, bande.darkened(0.12), bande)
			plat.call(g, d, 0.0, 0.10, 0.118, LISERE, LISERE)
			if s > 0.0:
				_mur_habille(m, lieu, u, plat, g, d)
		else:
			var plinthe := Color("5b5470") if lieu in PANNEAUX else col.darkened(0.42)
			plat.call(g, d, 0.0, 0.13, 0.112, plinthe, plinthe)
			if s > 0.0 and d - g > 2.4:
				_grille(plat, g + 0.62, 1.68)


## Une grille d'aération.
func _grille(plat: Callable, b: float, y: float) -> void:
	plat.call(b - 0.34, b + 0.34, y - 0.13, y + 0.13, 0.116, Color("8f98a6"), Color("c3cad4"))
	for i in 4:
		plat.call(b - 0.29, b + 0.29, y - 0.095 + i * 0.052, y - 0.07 + i * 0.052, 0.120, Color("4c5564"), Color("4c5564"))


## Ce qu'on voit sur les murs des couloirs et des façades : unes, extincteurs, sorties, fenêtres.
func _mur_habille(m: Maquette, lieu: String, u: Callable, plat: Callable, g: float, d: float) -> void:
	var b: float = g + 0.95
	if lieu == "":
		while b + 1.5 < d - 0.4:
			plat.call(b - 0.07, b + 1.57, 0.86, 1.70, 0.116, Color("8b98a7"), Color("a9b4c2"))
			plat.call(b, b + 1.5, 0.93, 1.63, 0.120, Color("2f5a60"), Color("5f9298"))
			plat.call(b + 0.12, b + 0.5, 0.93, 1.63, 0.123, Color("3f6d73"), Color("7fb0b5"))
			b += 2.6
		return
	var i := int(g * 7.0) % 5
	while b + 0.4 < d - 0.2:
		match i % 5:
			0, 2, 3:               # les plus belles unes, encadrées
				var c := Color(["d7263d", "ff7a1a", "2563c9", "0f8a5f"][int(b * 3.0) % 4])
				plat.call(b - 0.42, b + 0.42, 0.78, 1.80, 0.125, Color("26324a"), Color("2f3d5a"))
				plat.call(b - 0.36, b + 0.36, 0.84, 1.74, 0.128, Color("e9e4d5"), Color("fbf8ee"))
				plat.call(b - 0.30, b + 0.30, 1.54, 1.68, 0.131, c, c)
				plat.call(b - 0.30, b + 0.08, 1.12, 1.48, 0.131, Color("35506f"), Color("7fa8c9"))
				plat.call(b + 0.12, b + 0.30, 1.12, 1.48, 0.131, Color("b9bec9"), Color("c9cdd6"))
				for k in 2:
					plat.call(b - 0.30, b + 0.30 - 0.14 * k, 1.00 - k * 0.09, 1.05 - k * 0.09, 0.131, Color("a9afbb"), Color("a9afbb"))
			1:                     # extincteur et son panneau
				plat.call(b - 0.13, b + 0.13, 1.42, 1.70, 0.122, Color("d7263d"), Color("e4384c"))
				plat.call(b - 0.04, b + 0.05, 1.47, 1.65, 0.126, Color.WHITE, Color.WHITE)
				var p: Vector3 = u.call(b, 0.55, 0.22)
				m.cylindre(p, 0.085, 0.085, 0.42, Color("d7263d"), 10)
				m.cylindre(p + Vector3(0, 0.42, 0), 0.085, 0.03, 0.07, Color("b81f33"), 10)
				m.cylindre(p + Vector3(0, 0.49, 0), 0.03, 0.03, 0.06, Color("26324a"), 8)
				m.cylindre(p + Vector3(0, 0.14, 0), 0.088, 0.088, 0.12, Color("f3f0e6"), 10)
			4:                     # aération et panneau de sortie
				_grille(plat, b, 1.62)
				plat.call(b - 0.24, b + 0.24, 1.14, 1.36, 0.124, Color("0f8a5f"), Color("18a673"))
				plat.call(b - 0.17, b + 0.04, 1.225, 1.275, 0.127, Color.WHITE, Color.WHITE)
				plat.call(b + 0.05, b + 0.16, 1.185, 1.315, 0.127, Color.WHITE, Color.WHITE)
		i += 1
		b += 2.3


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
			o.scale = Vector3((large - 0.05) / (1.45 if p[4] == "vitree" else 1.0) * (1.0 if k < 0 else -1.0), PORTE / 1.525, 1.0) if k < 0 else Vector3((large - 0.05) / (1.45 if p[4] == "vitree" else 1.0), PORTE / 1.525, 1.0)
			battants.append([b, float(k)])
		portes.append({"b": battants, "p": Vector3(p[0], 0, p[1]), "ouvert": 0.0, "salle": p[5]})
		# Encadrement
		var cadre := Color("4d5f73")
		for k in [-1, 1]:
			var e: float = k * (w / 2.0 + 0.04)
			m.boite(Vector3(p[0], PORTE / 2.0 + 0.03, p[1] + e) if p[2] == "x" else Vector3(p[0] + e, PORTE / 2.0 + 0.03, p[1]), Vector3(0.26, PORTE + 0.06, 0.1) if p[2] == "x" else Vector3(0.1, PORTE + 0.06, 0.26), cadre, 0.0, 1.0)
		m.boite(Vector3(p[0], PORTE + 0.05, p[1]), Vector3(0.26, 0.09, w + 0.18) if p[2] == "x" else Vector3(w + 0.18, 0.09, 0.26), cadre, 0.0, 1.0)
	m.poser(self, mat)


## Ce qui ne s'achète pas : les horloges de la rédaction et le nom de la chaîne dans les studios.
func _decor() -> void:
	var m := Maquette.new()
	var couche := Basis(Vector3.FORWARD, PI / 2)
	for i in 3:                    # l'heure de trois villes
		var o := Vector3(33.1, 1.30, 20.5 + i * 1.4)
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
	for q in [["EMPIRE PRESSE", Color("ff8a2b"), Vector3(0.14, 1.32, 19.0)], ["LES ÉMISSIONS", Color("ffe08a"), Vector3(47.14, 1.32, 6.4)], ["LE GRAND QUIZ", Color("ffd23f"), Vector3(47.14, 1.32, 18.6)]]:
		var l := Quartier.texte(q[0], 150, q[1], 0.0060)
		l.outline_size = 26
		l.outline_modulate = Color("1b2f6b")
		l.position = q[2]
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
