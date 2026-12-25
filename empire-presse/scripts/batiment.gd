class_name Batiment
extends Node3D
## L'immeuble : sols, murs, portes qui s'ouvrent, et la carte des obstacles.

const HAUT := 2.34              # hauteur des murs
const PORTE := 2.02             # hauteur des portes
# Couleur des murs de chaque salle, selon le niveau de sa décoration (0 à 4). "couloir" : bande grise et liseré orange, comme dehors.
const MURS := {"accueil": ["e6e1d8", "f3e9d8", "e9eef2", "dfe8ef", "f4efe7"], "redaction": ["e3e4e6", "eaf0f6", "dfe9f3", "d3e2ef", "e8edf3"], "studio": ["8d90a3", "8f94b4", "848cb4", "7680b0", "646fa3"], "emissions": ["93909c", "a08fae", "9c82ae", "9275ad", "80629f"],
	"quiz": ["8c979f", "85a3b2", "74a0b4", "5f9ab3", "4c86a6"], "loges": ["cfc6c6", "d8b9bd", "d3a9b2", "c795a5", "b98497"], "regie": ["6b7386", "616c88", "54618a", "455382", "374573"], "technique": ["c2c7cd", "c3cbd8", "b7c5d6", "a9bcd3", "9db3ce"], "montage": ["9499a6", "8d97bd", "8089b8", "717aae", "5f689f"],
	"reunion": ["d9d6d1", "e4dace", "dccdbb", "d3bfa7", "e6ddd1"], "pause": ["e4e0d8", "f7ead7", "f9e6cc", "e6efe2", "f6f0e4"], "archives": ["ded9d0", "ece0cd", "e6d5bb", "dfcaa8", "e9dfcf"], "stockage": ["d3d3d0", "dcdad3", "dad9d2", "d5d9dc", "d0d8df"], "imprimerie": ["d6d7d6", "dfe2e4", "d8e0e6", "cfdbe5", "c5d5e2"], "couloir": ["f5e7cb"], "": ["e9d9c8"]}
const PANNEAUX := ["studio", "emissions", "quiz", "regie", "montage"]      # murs faits de grands panneaux
const BANDE := {"couloir": "9fb0c4", "": "b7a08c"}
const LISERE := Color("d9622f")

var obstacles: Array[Rect2] = []     # murs
var portes := []                     # {n: [battants], p: position, sens, ouvert}
var matieres := {}                   # salle -> matière du sol
var ferme := ""                      # studio en direct : sa porte reste fermée
var voyants := {}                    # studio -> la lampe rouge au-dessus de sa porte
var _murs_n: MeshInstance3D
var _mat_murs: ShaderMaterial
var _sols_n := {}
static var _carte := {}              # mètre carré -> salle
static var _carte_de := -1


## Nom de la salle à cet endroit ("couloir" ou "" pour dehors)
static func salle_en(x: float, z: float) -> String:
	if _carte_de != Donnees.numero_plan:
		_carte_de = Donnees.numero_plan
		_carte = {}
		for cle in Donnees.SALLES:
			var r: Rect2 = Donnees.SALLES[cle].zone
			for a in int(r.size.x):
				for b in int(r.size.y):
					_carte[Vector2i(int(r.position.x) + a, int(r.position.y) + b)] = cle
	var q: String = _carte.get(Vector2i(int(floor(x)), int(floor(z))), "")
	if q != "":
		return q
	return "couloir" if dedans(x, z) and z < Donnees.plan.p else ""


static func dedans(x: float, z: float) -> bool:
	var c: Array = Donnees.plan.coin
	return x >= 0 and z >= 0 and ((x < Donnees.plan.l and z < c[1]) or (x < c[0] and z < Donnees.plan.p + 0.15))


## Niveau de la décoration d'une salle : elle change les murs et le sol.
static func decoration(cle: String) -> int:
	if Partie.d.is_empty() or not Donnees.SALLES.has(cle):
		return 0
	var l: Array = Donnees.SALLES[cle].places
	for i in l.size():
		if l[i][0] == "deco":
			return Partie.niveau("%s:%d" % [cle, i])
	return 0


static func couleur(lieu: String) -> Color:
	var l: Array = Donnees.plan.get("murs", {}).get(lieu, MURS[lieu])
	return Color(l[mini(decoration(lieu), l.size() - 1)])


func construire() -> void:
	_sols()
	_murs(true)
	_portes()
	_decor()


## La décoration d'une salle a changé : on repeint.
func repeindre() -> void:
	_murs(false)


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
	for z in Donnees.plan.couloirs:
		_sol("couloir", z, "couloir")


func _murs(neuf: bool) -> void:
	if not neuf:
		_murs_n.queue_free()
	obstacles.clear()
	var trous := []
	for cle in Donnees.SALLES:
		if Donnees.SALLES[cle].porte.size() > 0:
			trous.append(Donnees.SALLES[cle].porte)
	trous.append_array(Donnees.plan.portes)
	var m := Maquette.new()
	var ombre := Maquette.new()
	# On parcourt le plan mètre par mètre : un mur sépare deux endroits différents
	for sens in ["x", "z"]:
		for a in (Donnees.plan.l if sens == "x" else Donnees.plan.p) + 1:
			var debut := -1
			var paire := []
			var n: int = (Donnees.plan.p if sens == "x" else Donnees.plan.l)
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
	var e: float = Donnees.plan.entree          # le grand mur du logo, derrière le comptoir de l'accueil
	obstacles.append(Rect2(e - 3.9, 32.55, 7.8, 0.3))
	if neuf:
		_mat_murs = Objets.matiere()
		matieres.couloir.append(_mat_murs)
		ombre.poser(self, Maquette.matiere(Maquette.CODE_VOILE), false)
	_murs_n = m.poser(self, _mat_murs)


func murs() -> MeshInstance3D:
	return _murs_n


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
		if q[1] - q[0] < 0.2:
			continue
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
		var col := couleur(lieu)
		plat.call(g, d, y0, HAUT - 0.07, 0.105, col.darkened(0.13), col.lightened(0.05))
		if lieu in PANNEAUX:
			var joint := col.darkened(0.22)
			for y in [0.78, 1.56]:
				if y > y0:
					plat.call(g, d, y - 0.014, y + 0.014, 0.110, joint, joint)
			for r in 3:
				var b: float = ceilf((g + 0.1 - r * 0.8) / 1.6) * 1.6 + r * 0.8
				while b < d - 0.08 and r * 0.78 >= y0 - 0.01:
					plat.call(b - 0.014, b + 0.014, r * 0.78, minf(r * 0.78 + 0.78, HAUT - 0.07), 0.110, joint, joint)
					b += 1.6
		if y0 > 0.0:
			continue
		if BANDE.has(lieu):        # couloirs et façades : une bande de couleur, soulignée d'orange
			var bande := Color(Donnees.plan.get("bande", BANDE)[lieu])
			var lisere: Color = Donnees.plan.get("lisere", LISERE)
			plat.call(g, d, 0.0, 0.66, 0.112, bande.darkened(0.12), bande)
			plat.call(g, d, 0.0, 0.10, 0.118, lisere, lisere)
			if s > 0.0:
				_mur_habille(m, lieu, u, plat, g, d)
		else:
			var plinthe := Color("5b5470") if lieu in PANNEAUX else col.darkened(0.42)
			plat.call(g, d, 0.0, 0.13, 0.112, plinthe, plinthe)
			if s > 0.0 and d - g > 2.4:
				_grille(plat, g + 0.62, 2.02)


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
			plat.call(b - 0.07, b + 1.57, 0.92, 1.98, 0.116, Color("8b98a7"), Color("a9b4c2"))
			plat.call(b, b + 1.5, 0.99, 1.91, 0.120, Color("2f5a60"), Color("5f9298"))
			plat.call(b + 0.12, b + 0.5, 0.99, 1.91, 0.123, Color("3f6d73"), Color("7fb0b5"))
			b += 2.6
		return
	var i := int(g * 7.0) % 5
	while b + 0.4 < d - 0.2:
		match i % 5:
			0, 2, 3:               # les plus belles unes, encadrées
				var c := Color(["d7263d", "ff7a1a", "2563c9", "0f8a5f"][int(b * 3.0) % 4])
				plat.call(b - 0.42, b + 0.42, 0.92, 1.96, 0.125, Color("26324a"), Color("2f3d5a"))
				plat.call(b - 0.36, b + 0.36, 0.98, 1.90, 0.128, Color("e9e4d5"), Color("fbf8ee"))
				plat.call(b - 0.30, b + 0.30, 1.70, 1.84, 0.131, c, c)
				plat.call(b - 0.30, b + 0.08, 1.28, 1.64, 0.131, Color("35506f"), Color("7fa8c9"))
				plat.call(b + 0.12, b + 0.30, 1.28, 1.64, 0.131, Color("b9bec9"), Color("c9cdd6"))
				for k in 2:
					plat.call(b - 0.30, b + 0.30 - 0.14 * k, 1.14 - k * 0.09, 1.19 - k * 0.09, 0.131, Color("a9afbb"), Color("a9afbb"))
			1:                     # extincteur et son panneau
				plat.call(b - 0.13, b + 0.13, 1.52, 1.80, 0.122, Color("d7263d"), Color("e4384c"))
				plat.call(b - 0.04, b + 0.05, 1.57, 1.75, 0.126, Color.WHITE, Color.WHITE)
				var p: Vector3 = u.call(b, 0.55, 0.22)
				m.cylindre(p, 0.085, 0.085, 0.42, Color("d7263d"), 10)
				m.cylindre(p + Vector3(0, 0.42, 0), 0.085, 0.03, 0.07, Color("b81f33"), 10)
				m.cylindre(p + Vector3(0, 0.49, 0), 0.03, 0.03, 0.06, Color("26324a"), 8)
				m.cylindre(p + Vector3(0, 0.14, 0), 0.088, 0.088, 0.12, Color("f3f0e6"), 10)
			4:                     # aération et panneau de sortie
				_grille(plat, b, 2.02)
				plat.call(b - 0.24, b + 0.24, 1.44, 1.66, 0.124, Color("0f8a5f"), Color("18a673"))
				plat.call(b - 0.17, b + 0.04, 1.525, 1.575, 0.127, Color.WHITE, Color.WHITE)
				plat.call(b + 0.05, b + 0.16, 1.485, 1.615, 0.127, Color.WHITE, Color.WHITE)
		i += 1
		b += 2.3


func _portes() -> void:
	var l := []
	for cle in Donnees.SALLES:
		var p: Array = Donnees.SALLES[cle].porte
		if p.size() > 0 and p[3] < 3.0:
			l.append(p + ["bois", cle])
	for p in Donnees.plan.portes:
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
		if p[4] == "quai":           # la grande porte du quai des camions, qui s'enroule vers le haut
			var v := Maquette.new()
			for i in 8:
				v.boite(Vector3(0, -PORTE / 16.0 - i * PORTE / 8.0, 0), Vector3(w - 0.05, PORTE / 8.0 - 0.02, 0.07), Color("c9d1da") if i % 2 else Color("b9c3ce"), 0.0, 0.95)
			var volet := v.poser(n, mat)
			volet.position.y = PORTE
			battants.append([volet, 0.0])
		for k in ([-1, 1] if deux else [-1]) if p[4] != "quai" else []:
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


## Ce qui ne s'achète pas : le mur du logo, les horloges, le nom des studios et leurs lampes « en direct ».
func _decor() -> void:
	var m := Maquette.new()
	var couche := Basis(Vector3.FORWARD, PI / 2)
	var z0: Vector2 = Donnees.SALLES.redaction.zone.position
	for i in 3:                    # l'heure de trois villes
		var o := Vector3(z0.x + 0.1, 1.55, z0.y + 6.2 + i * 1.0)
		m.cylindre(o, 0.36, 0.36, 0.07, Color("1f3a6d"), 22, couche)
		m.cylindre(o + Vector3(0.02, 0, 0), 0.30, 0.30, 0.07, Color("fbfaf6"), 22, couche)
		for a in [[0.21, 0.045, i * 1.3 + 0.4], [0.14, 0.055, i * 2.1 + 2.0]]:
			var d: Vector3 = Vector3(0, cos(a[2]), sin(a[2])) * a[0] / 2.0
			var w: Vector3 = Vector3(0, -sin(a[2]), cos(a[2])) * a[1] / 2.0
			var p := o + Vector3(0.095, 0, 0)
			m.panneau([p - w, p + w, p + w + d * 2.0, p - w + d * 2.0], Color("26324a"), Color("26324a"), Vector3.RIGHT)
	# Le mur du logo : bois clair, bandeau bleu, petites lampes
	var e: float = Donnees.plan.entree
	var z := 32.7
	m.boite(Vector3(e, HAUT / 2.0, z), Vector3(7.6, HAUT, 0.24), Color("1f3a6d"), 0.0, 0.8)
	m.boite(Vector3(e, HAUT + 0.02, z), Vector3(7.8, 0.08, 0.36), Color("fffdf8"), 0.0, 1.0)
	for i in 5:
		for s in [-1, 1]:
			m.boite(Vector3(e + s * (2.35 + i * 0.30), HAUT / 2.0, z + 0.14), Vector3(0.17, HAUT - 0.04, 0.06), Color("d3a870") if i % 2 else Color("c99a62"), 0.0, 0.86)
	m.boite(Vector3(e, 0.07, z + 0.14), Vector3(7.6, 0.14, 0.08), Color("ff7a1a"), 0.0, 1.0)
	var mat := Objets.matiere()
	matieres.couloir.append(mat)
	m.poser(self, mat, false)
	var l := Maquette.new()
	for i in 4:
		l.boite(Vector3(e - 2.4 + i * 1.6, HAUT - 0.10, z + 0.30), Vector3(0.34, 0.06, 0.10), Color("fff1c8"), 0.0, 1.0)
		l.panneau([Vector3(e - 2.85 + i * 1.6, 1.2, z + 0.125), Vector3(e - 1.95 + i * 1.6, 1.2, z + 0.125), Vector3(e - 2.22 + i * 1.6, HAUT - 0.12, z + 0.125), Vector3(e - 2.58 + i * 1.6, HAUT - 0.12, z + 0.125)], Color("1f3a6d"), Color("5f86c9"), Vector3.BACK)
	l.poser(self, Maquette.matiere(Maquette.CODE_BRILLE), false)
	for q in [["EMPIRE", Color.WHITE, 1.50, 176], ["PRESSE", Color("ff8a2b"), 0.86, 176]]:
		var t := Quartier.texte(q[0], q[3], q[1], 0.0052)
		t.position = Vector3(e, q[2], z + 0.19)
		add_child(t)
	for q in [["studio", "LE JOURNAL", Color("ff8a2b"), 8.0], ["emissions", "LES ÉMISSIONS", Color("ffe08a"), 7.6], ["quiz", "LE GRAND QUIZ", Color("ffd23f"), 7.6]]:
		var c: Vector2 = Donnees.SALLES[q[0]].zone.position
		var t := Quartier.texte(q[1], 150, q[2], 0.0058)
		t.outline_size = 26
		t.outline_modulate = Color("1b2f6b")
		t.position = Vector3(c.x + 0.36, 1.72, c.y + q[3])
		t.rotation.y = PI / 2
		add_child(t)
		var p: Array = Donnees.SALLES[q[0]].porte      # la lampe rouge s'allume pendant l'émission
		var v := Node3D.new()
		v.position = Vector3(p[0], HAUT - 0.20, p[1] + 0.20)
		add_child(v)
		var b := Maquette.new()
		b.boite(Vector3.ZERO, Vector3(1.10, 0.28, 0.14), Color.WHITE, 0.0, 1.0)
		var o := b.poser(v, Maquette.matiere(CODE_VOYANT), false)
		var d := Quartier.texte("EN DIRECT", 60, Color.WHITE, 0.0032)
		d.position.z = 0.08
		v.add_child(d)
		voyants[q[0]] = o.material_override


const CODE_VOYANT := """shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform float force = 0.0;
void fragment() { ALBEDO = mix(vec3(0.16, 0.03, 0.04), vec3(0.95, 0.06, 0.08), force); }"""


## Ouvre les portes devant les gens.
func animer(gens: Array, delta: float) -> void:
	for p in portes:
		var veut := 0.0
		for g in gens if p.salle == "" or p.salle != ferme else []:
			if not g.dehors and absf(g.position.x - p.p.x) < 1.5 and absf(g.position.z - p.p.z) < 1.5 and g.occupe():
				veut = 1.0
				break
		if absf(p.ouvert - veut) < 0.002:
			continue
		p.ouvert = lerpf(p.ouvert, veut, 1.0 - exp(-delta * 7.0))
		for b in p.b:
			if b[1] == 0.0:
				b[0].scale.y = 1.0 - 0.86 * p.ouvert
			else:
				b[0].rotation.y = -b[1] * p.ouvert * deg_to_rad(96.0)
