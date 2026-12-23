class_name Quartier
extends Node3D
## La ville autour de l'immeuble : rue, taxis, palmiers, marché, maisons basses, et le parking.

const RUE := -0.1
const OMBRE := Color(0.05, 0.05, 0.12, 0.24)
const CODE_HALO := """shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, blend_add, cull_disabled;
uniform float force = 0.0;
void fragment() { ALBEDO = vec3(1.0, 0.80, 0.46) * COLOR.r * COLOR.r * force * 0.55; }"""
const CODE_TEINTE := """shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec4 teinte : source_color = vec4(1.0);
void fragment() { ALBEDO = teinte.rgb; }"""

static var _police: Font

var obstacles: Array[Rect2] = []
var _mat: ShaderMaterial
var _sols: Array[ShaderMaterial] = []
var _halos: ShaderMaterial
var _fenetres: ShaderMaterial
var _voitures := []
var _camion: Node3D
var _camion_t := -1.0
var _attente := []             # véhicules de reportage qui attendent un trou dans la circulation
var _terrain: Node3D
var _parking: Node3D


static func texte(s: String, taille: int, col: Color, px := 0.01) -> Label3D:
	if _police == null:
		_police = load("res://assets/polices/BarlowCondensed-Bold.woff2")
	var l := Label3D.new()
	l.text = s
	l.font = _police
	l.font_size = taille
	l.outline_size = 0
	l.pixel_size = px
	l.modulate = col
	l.shaded = false
	l.double_sided = false
	return l


func _sol(zones: Array, dessin: String, y: float, parent: Node3D = self, col := Color.WHITE) -> void:
	var m := Maquette.new()
	for z in zones:
		m.sol(z, y, Objets.TAILLE_SOL[dessin], col)
	var mat := Objets.matiere_sol(dessin)
	_sols.append(mat)
	m.poser(parent, mat, false)


## Beaucoup d'exemplaires du même objet, dessinés d'un seul coup.
func _semer(nom: String, points: Array, ombre := true, obstacle := 0.0) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Objets.maille(nom)
	mm.instance_count = points.size()
	for i in points.size():
		var p: Array = points[i]
		var k: float = p[3] if p.size() > 3 else 1.0
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, deg_to_rad(p[2] if p.size() > 2 else 0.0)).scaled(Vector3.ONE * k), Vector3(p[0], RUE, p[1])))
		if obstacle > 0.0:
			obstacles.append(Rect2(p[0] - obstacle, p[1] - obstacle, obstacle * 2.0, obstacle * 2.0))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = _mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ombre else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


func construire() -> void:
	_mat = Objets.matiere()
	_halos = Maquette.matiere(CODE_HALO)
	_fenetres = Maquette.matiere(CODE_TEINTE)
	var r := RandomNumberGenerator.new()
	r.seed = 12
	# Sols
	_sol([Rect2(-150, -150, 360, 360)], "herbe", RUE - 0.06)
	_sol([Rect2(-120, 45, 300, 4), Rect2(-3, -3, 3, 48), Rect2(0, -3, 50, 3), Rect2(47, 0, 3, 31), Rect2(33, 31, 30, 2), Rect2(33, 33, 2, 12), Rect2(60, 33, 3, 12), Rect2(-120, 57, 300, 5)], "trottoir", RUE)
	_sol([Rect2(-120, 49, 300, 8)], "goudron", RUE - 0.03)
	_sol([Rect2(-120, 62, 300, 14), Rect2(-22, -30, 14, 75), Rect2(66, -30, 16, 75), Rect2(-60, 76, 180, 4), Rect2(-25, -29, 110, 3)], "terre", RUE - 0.05)
	var m := Maquette.new()
	for q in [Rect2(-120, 48.85, 300, 0.2), Rect2(-120, 56.95, 300, 0.2)]:      # bordures
		m.boite(Vector3(q.get_center().x, RUE - 0.03, q.get_center().y), Vector3(q.size.x, 0.12, q.size.y), Color("efe6d2"), 0.0, 1.0)
	for i in 74:
		m.boite(Vector3(-118 + i * 4.0, RUE - 0.024, 53.0), Vector3(2.0, 0.012, 0.16), Color("ffd257"))
	for i in 7:                 # passage piéton devant l'entrée
		m.boite(Vector3(18.0, RUE - 0.02, 49.7 + i * 1.1), Vector3(3.0, 0.014, 0.6), Color("f6f3ea"))
	# Tapis rouge et marche de l'entrée
	m.boite(Vector3(14.5, RUE + 0.05, 45.6), Vector3(4.0, 0.1, 1.2), Color("e9dfc9"), 0.0, 1.0)
	m.boite(Vector3(14.5, 0.012, 43.9), Vector3(1.9, 0.02, 2.0), Color("c2402f"), 0.0, 1.0)
	m.boite(Vector3(14.5, RUE + 0.105, 45.6), Vector3(1.9, 0.015, 1.2), Color("c2402f"), 0.0, 1.0)
	# Totem de la chaîne
	m.boite(Vector3(8.0, RUE + 0.15, 46.6), Vector3(4.6, 0.3, 0.9), Color("e9dfc9"), 0.0, 1.0)
	m.boite(Vector3(8.0, RUE + 1.0, 46.6), Vector3(4.2, 1.5, 0.36), Color("1f3a6d"), 0.0, 0.9)
	m.boite(Vector3(8.0, RUE + 1.83, 46.6), Vector3(4.3, 0.16, 0.44), Color("ff7a1a"), 0.0, 1.0)
	obstacles.append(Rect2(5.7, 46.1, 4.6, 1.0))
	for q in [["EMPIRE PRESSE", 130, Color.WHITE, 1.16], ["TÉLÉ · JOURNAL · WEB", 62, Color("ffb067"), 0.62]]:
		var l := texte(q[0], q[1], q[2], 0.0056)
		l.position = Vector3(8.0, RUE + q[3], 46.79)
		add_child(l)
	_maisons(m, r)
	m.poser(self, _mat)
	# Plantes et objets de la rue
	_semer("fixe_palmier", [[-4.6, 46.6, 20], [2.4, 47.9, 200, 0.95], [22.0, 47.8, 80], [30.5, 47.8, 300, 1.05], [64.6, 46.5, 40], [-4.4, 30.0, 140, 1.1], [-4.6, 14.0, 10], [-4.4, -4.5, 250, 1.05], [16.0, -5.4, 30, 1.1], [38.0, -5.6, 100], [53.0, -4.0, 330, 1.1], [57.5, 24.0, 60, 1.05], [6.0, 59.8, 90], [44.0, 60.2, 0, 0.95], [-16.0, 59.6, 180], [70.0, 59.8, 270]], true, 0.35)
	_semer("fixe_arbre", [[-5.4, 38.0, 0, 1.0], [-5.2, 22.0, 90, 1.15], [-5.6, 6.0, 200, 1.1], [27.0, -5.8, 40, 1.15], [61.5, 14.0, 20, 1.2], [60.5, 2.0, 120, 1.0], [5.0, -6.0, 300, 1.05], [58.0, 60.0, 60, 0.9]], true, 0.4)
	_semer("fixe_flamboyant", [[54.0, 9.0, 0, 1.15], [55.0, 27.6, 130, 1.0], [47.0, -6.0, 60, 1.05], [-6.0, 52.0, 0, 0.01], [24.0, 60.2, 30, 0.95]], true, 0.4)
	_semer("fixe_fleurs", [[1.2, 45.7, 0], [3.0, 45.7, 180], [10.9, 45.7, 0], [18.4, 45.7, 180], [20.4, 45.7, 0], [24.4, 45.7, 180], [26.4, 45.7, 0], [30.4, 45.7, 180], [48.0, 3.0, 90], [48.0, 9.0, 90], [48.0, 15.0, 90], [48.0, 21.0, 90], [51.5, 18.0, 30], [52.5, 13.5, 200]], false)
	_semer("fixe_buisson", [[-1.0, 40.0, 90], [-1.0, 33.0, 90], [-1.0, 26.0, 90], [-1.0, 19.0, 90], [-1.0, 12.0, 90], [-1.0, 5.0, 90], [57.0, 18.0, 0, 1.3], [51.0, 4.0, 60, 1.2]], false)
	var lampes := [[-2.0, 48.4], [12.0, 48.4], [26.0, 48.4], [40.0, 48.4], [54.0, 48.4], [68.0, 48.4], [49.4, 12.0], [49.4, 26.0], [-2.0, 24.0], [-2.0, 6.0]]
	_semer("fixe_lampadaire", lampes.map(func(p): return [p[0], p[1], 180.0 if p[1] < 30 and p[0] > 0 else (0.0 if p[1] < 30 else 90.0)]), true, 0.25)
	_semer("fixe_banc", [[22.4, 46.0, 0], [52.0, 21.6, -90], [52.6, 12.0, -90]], true, 0.6)
	_semer("fixe_poubelle", [[24.2, 46.0], [50.2, 20.0], [4.2, 48.2]], true, 0.3)
	_semer("fixe_kiosque", [[28.6, 47.0, 0]], true)
	obstacles.append(Rect2(27.2, 46.0, 2.8, 2.0))
	_semer("fixe_etal", [[-9.5, 46.0, 20], [-12.8, 45.4, 10], [31.0, 60.0, 180], [34.0, 60.2, 180], [37.0, 60.0, 180], [12.0, 60.2, 180]], true, 1.0)
	_semer("fixe_moto", [[25.4, 48.1, 80], [32.6, 46.4, 60], [-7.0, 47.6, 20]], true, 0.4)
	# Gens assis au loin, halos des lampes, ombre au pied des murs
	var h := Maquette.new()
	for p in lampes:
		var dv := Vector2(0, 0.8) if p[1] > 30 else Vector2(-0.8 if p[0] > 0 else 0.8, 0)
		_halo(h, Vector3(p[0] + dv.x, RUE + 0.05, p[1] + dv.y), 4.2)
	_halo(h, Vector3(14.5, RUE + 0.12, 46.4), 4.5)
	h.poser(self, _halos, false)
	var o := Maquette.new()
	for q in [[Vector2(0, 45), Vector2(33, 45), Vector2(0, 1)], [Vector2(47, 0), Vector2(47, 31), Vector2(1, 0)], [Vector2(33, 45), Vector2(33, 31), Vector2(1, 0)], [Vector2(33, 31), Vector2(47, 31), Vector2(0, 1)]]:
		var a := Vector3(q[0].x, RUE + 0.02, q[0].y)
		var b := Vector3(q[1].x, RUE + 0.02, q[1].y)
		var d := Vector3(q[2].x, 0, q[2].y) * 1.1
		o.degrade([a, b, b + d, a + d], OMBRE, Color(OMBRE, 0.0))
	o.poser(self, Maquette.matiere(Maquette.CODE_VOILE), false)
	_circulation()
	_terrain = Node3D.new()
	add_child(_terrain)
	_parking = Node3D.new()
	add_child(_parking)
	_sol([Rect2(35, 33, 25, 12)], "terre", RUE + 0.0, _terrain)
	for q in [[36.0, 34.2], [59.0, 34.2], [36.0, 44.0], [59.0, 44.0], [44.0, 44.0], [51.5, 44.0]]:
		Objets.poser("fixe_cone", _terrain, _mat, Vector3(q[0], RUE, q[1]))
	Objets.poser("fixe_cadenas", _terrain, _mat, Vector3(47.5, RUE, 39.0), 45.0, true, 1.8)
	_sol([Rect2(35, 33, 25, 12)], "goudron", RUE + 0.0, _parking, Color(1.12, 1.12, 1.16))
	var l := Maquette.new()
	for i in 5:
		l.boite(Vector3(36.0 + i * 4.0, RUE + 0.012, 38.4), Vector3(0.12, 0.012, 7.4), Color("f6f3ea"), 0.0, 1.0)
	for x in [56.6]:
		for z in [36.2, 40.6]:
			for s in [[0, -2, 4.0, 0.1], [0, 2, 4.0, 0.1], [-2, 0, 0.1, 4.0], [2, 0, 0.1, 4.0]]:
				l.boite(Vector3(x + s[0], RUE + 0.012, z + s[1]), Vector3(s[2], 0.012, s[3]), Color("ffd257"), 0.0, 1.0)
	l.poser(_parking, _mat, false)


func parking(ouvert: bool) -> void:
	_terrain.visible = not ouvert
	_parking.visible = ouvert


## Maisons et petits immeubles colorés du quartier.
func _maisons(m: Maquette, r: RandomNumberGenerator) -> void:
	var f := Maquette.new()
	var tons := ["e3b57c", "d98f5f", "efd3a0", "c97b52", "e9c48d", "9fc1c9", "f0dcc0", "d9a05f"]
	for q in [[-15, 4, 11, 12, 4.2], [-16, 20, 12, 11, 5.6], [-15, 36, 11, 12, 3.6], [-17, -14, 13, 13, 6.5], [0, -17, 13, 12, 4.4], [16, -18, 14, 13, 6.2], [33, -17, 13, 12, 4.8], [49, -18, 14, 13, 7.0], [66, -15, 13, 13, 5.0],
			[73, 4, 13, 13, 4.4], [74, 21, 13, 12, 6.0], [73, 38, 12, 11, 3.6], [-30, 8, 13, 26, 5.0], [-31, 36, 13, 20, 4.0], [-24, 70, 15, 12, 3.0], [-6, 70, 14, 12, 2.4], [11, 70, 15, 12, 3.2], [29, 70, 16, 12, 2.4], [47, 70, 15, 12, 3.0], [65, 70, 15, 12, 2.6], [83, 70, 14, 12, 3.4],
			[-8, -36, 15, 13, 5.2], [12, -37, 15, 14, 4.0], [32, -36, 15, 13, 6.4], [52, -37, 15, 14, 4.6], [72, -35, 14, 13, 5.4], [-34, -14, 14, 14, 4.4], [-50, 12, 14, 24, 5.6], [-49, 38, 14, 18, 3.4], [-42, 70, 15, 12, 3.2], [92, 4, 13, 14, 4.8], [93, 22, 13, 12, 3.8], [92, 39, 13, 11, 4.4],
			[-14, 87, 16, 12, 3.4], [6, 88, 16, 12, 2.6], [26, 87, 16, 12, 3.6], [46, 88, 16, 12, 2.8], [66, 87, 16, 12, 3.2]]:
		var c := Color(tons[r.randi() % tons.size()])
		var x: float = q[0]
		var z: float = q[1]
		var lx: float = q[2]
		var lz: float = q[3]
		var h: float = q[4]
		m.boite(Vector3(x, RUE + h / 2.0, z), Vector3(lx, h, lz), c, 0.0, 0.86)
		m.boite(Vector3(x, RUE + h + 0.03, z), Vector3(lx - 0.6, 0.1, lz - 0.6), c.darkened(0.2), 0.0, 1.0)
		for k in [[0, -1], [0, 1], [-1, 0], [1, 0]]:
			m.boite(Vector3(x + k[0] * (lx / 2.0 - 0.12), RUE + h + 0.2, z + k[1] * (lz / 2.0 - 0.12)), Vector3(lx if k[0] == 0 else 0.24, 0.45, lz if k[1] == 0 else 0.24), c.lightened(0.2), 0.0, 1.0)
		# Sur le toit : citerne, linge, tôles
		m.cylindre(Vector3(x + r.randf_range(-3, 3), RUE + h, z + r.randf_range(-3, 3)), 0.7, 0.7, 1.3, Color(["3c4a63", "2f6f9c", "4a4f58"][r.randi() % 3]), 12)
		if r.randf() < 0.6:
			var tx := x + r.randf_range(-2, 2)
			var tz := z + r.randf_range(-2, 2)
			for i in 6:
				m.boite(Vector3(tx - 1.25 + i * 0.5, RUE + h + 1.0, tz), Vector3(0.5, 0.06, 2.6), Color("b9c2cb") if i % 2 else Color("98a4b0"), 0.0, 1.0)
			for a in [[-1.4, -1.2], [1.4, -1.2], [-1.4, 1.2], [1.4, 1.2]]:
				m.boite(Vector3(tx + a[0], RUE + h + 0.5, tz + a[1]), Vector3(0.08, 1.0, 0.08), Color("7a5a3c"))
		# Portes, volets et stores côté soleil
		var y := 1.35
		while y < h - 0.5:
			for cote in 2:
				var long: float = lx if cote == 0 else lz
				var p := -long / 2.0 + 1.3
				while p < long / 2.0 - 0.8:
					var o := Vector3(x + p, RUE + y, z + lz / 2.0 + 0.02) if cote == 0 else Vector3(x + lx / 2.0 + 0.02, RUE + y, z + p)
					if r.randf() < 0.8:
						f.boite(o, Vector3(0.95, 1.05, 0.05) if cote == 0 else Vector3(0.05, 1.05, 0.95), Color.WHITE)
						if r.randf() < 0.45:
							m.boite(o + (Vector3(0, 0.68, 0.3) if cote == 0 else Vector3(0.3, 0.68, 0)), Vector3(1.4, 0.07, 0.7) if cote == 0 else Vector3(0.7, 0.07, 1.4), Color(["d7352f", "2f6fd6", "f2f2ee", "3f8f5a", "ff7a1a"][r.randi() % 5]), 0.0, 1.0)
					p += 2.1
			y += 2.1
		obstacles.append(Rect2(x - lx / 2.0, z - lz / 2.0, lx, lz))
	f.poser(self, _fenetres, false)


func _halo(m: Maquette, p: Vector3, r: float) -> void:
	for i in 20:
		var a := TAU * i / 20.0
		var b := TAU * (i + 1) / 20.0
		m._tri(p, p + Vector3(cos(b) * r, 0, sin(b) * r), p + Vector3(cos(a) * r, 0, sin(a) * r), Vector3.UP, Vector3.UP, Vector3.UP, Color.WHITE, Color.BLACK, Color.BLACK)


func _circulation() -> void:
	for q in [["taxi", -44.0, 6.4], ["voiture_rouge", 4.0, 6.0], ["taxi", 40.0, 6.4], ["voiture_blanche", 74.0, 6.2], ["moto", 22.0, 7.6], ["voiture_bleue", 104.0, 6.4],
			["taxi", 96.0, -5.6], ["voiture_verte", 34.0, -5.4], ["taxi", 2.0, -5.8], ["voiture_bleue", -34.0, -5.6], ["moto", 55.0, -6.8], ["voiture_rouge", -66.0, -5.6]]:
		var n := Objets.poser("fixe_" + q[0], self, _mat, Vector3(q[1], RUE, 55.0 if q[2] < 0 else 51.2), 0.0 if q[2] > 0 else 180.0)
		_voitures.append({"n": n, "v": q[2], "long": 6.6})
	_camion = Objets.poser("fixe_camion", self, _mat, Vector3(-60, RUE, 51.2))
	for s in [1, -1]:
		var t := texte("LE JOURNAL", 120, Color("1f3a6d"), 0.0085)
		t.position = Vector3(-0.85, 1.75, 1.075 * s)
		t.rotation.y = 0.0 if s > 0 else PI
		_camion.add_child(t)
	_camion.visible = false


## Le camion du journal vient charger devant l'immeuble, puis repart.
func camion() -> void:
	if _camion_t < 0.0:
		_camion_t = 0.0


## Un véhicule de reportage entre dans la rue dès qu'il y a la place.
## debut : appelé quand il s'engage ; arret : où il s'arrête (sinon il quitte la ville) ; fin : appelé à l'arrivée.
func engager(n: Node3D, x: float, debut: Callable, fin: Callable, arret := INF) -> void:
	quitter(n)
	_attente.append({"n": n, "x": x, "v": 10.0, "long": 6.6, "debut": debut, "fin": fin, "arret": arret, "pause": 0.0 if arret < INF else 0.9})


func quitter(n: Node3D) -> void:
	_attente = _attente.filter(func(a): return is_instance_valid(a.n) and a.n != n)
	_voitures = _voitures.filter(func(a): return is_instance_valid(a.n) and a.n != n)


## Nouvelle partie : plus aucun véhicule de reportage sur la route.
func vider() -> void:
	_attente.clear()
	_voitures = _voitures.filter(func(a): return not a.has("fin"))


func _place_libre(x: float) -> bool:
	for a in _voitures:
		if a.v > 0.0 and a.n.visible and absf(a.n.position.x - x) < 9.5:
			return false
	return true


func _entrees() -> void:
	for w in _attente.duplicate():
		if not is_instance_valid(w.n):          # le véhicule vient d'être remplacé par un neuf
			_attente.erase(w)
			if w.arret < INF:
				w.fin.call()
			continue
		var x: float = w.x
		while w.arret < INF and x > -77.0 and not _place_libre(x):
			x -= 3.0                            # il arrive de plus loin, derrière les autres
		if _place_libre(x):
			_attente.erase(w)
			w.n.position.x = x
			w.n.visible = true
			_voitures.append(w)
			w.debut.call()


func rouler(delta: float) -> void:
	if delta > 0.0 and _attente.size() > 0:
		_entrees()
	for v in _voitures.duplicate():
		if not is_instance_valid(v.n):
			_voitures.erase(v)
			if v.has("fin") and v.arret < INF and v.pause < INF:
				v.fin.call()
			continue
		if v.has("fin"):
			if v.pause > 0.0:                   # il finit son virage
				v.pause -= delta
				continue
			v.n.position.x = minf(v.arret, v.n.position.x + minf(v.v * delta, _libre(v, v.n.position.x, 1.0)))
			if v.n.position.x >= minf(v.arret, 123.0):
				v.pause = INF
				if v.arret == INF:
					_voitures.erase(v)
				v.fin.call()
			continue
		var x: float = v.n.position.x
		var sens := signf(v.v)
		var pas: float = absf(v.v) * delta
		if v.n != _camion or _camion_t < 0.0 or _camion_t > 3.5 or x + pas < 24.0:
			x += sens * minf(pas, _libre(v, x, sens))
		else:                                   # arrêté devant l'immeuble, on charge les journaux
			x = 24.0
			_camion_t += delta
		if absf(x - 23.0) > 100.0:
			if v.n == _camion:
				_voitures.erase(v)
				_camion.visible = false
				_camion_t = -1.0
				break
			var entree := 23.0 - sens * 100.0
			if _libre(v, entree, sens) < 1.0:   # quelqu'un est déjà là : on attend hors de la ville
				x = 23.0 + sens * 100.1
			else:
				x = entree
				v.n.visible = Partie.d.is_empty() or Partie.est_ouvert() or randf() < 0.4
		v.n.position.x = x
	if _camion_t == 0.0 and not _camion.visible:
		var c := {"n": _camion, "v": 11.0, "long": 8.2}
		if _libre(c, -77.0, 1.0) > 1.0:
			_camion.position.x = -77.0
			_camion.visible = true
			_voitures.append(c)


## Distance libre devant une voiture, pour ne jamais traverser celle de devant.
func _libre(v: Dictionary, x: float, sens: float) -> float:
	var libre := 1e6
	for a in _voitures:
		if a.n == v.n or signf(a.v) != sens or not a.n.visible:
			continue
		var d: float = (a.n.position.x - x) * sens
		if d > -3.0:
			libre = minf(libre, maxf(0.0, d - maxf(a.long, v.long)))
	return libre


func nuit(n: float) -> void:
	_halos.set_shader_parameter("force", n)
	_fenetres.set_shader_parameter("teinte", Color("7ba5bd").lerp(Color("ffcf74"), n))
