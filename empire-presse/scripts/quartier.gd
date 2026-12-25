class_name Quartier
extends Node3D
## La ville autour de l'immeuble, dans l'esprit de Paris : immeubles en pierre, toits de zinc, quais, métro ;
## et au loin, la Tour de l'Afrique de Bamako.
## Les immeubles hauts sont derrière et à gauche, ou de l'autre côté du fleuve : ils ne cachent jamais la chaîne.

const RUE := -0.1
const OMBRE := Color(0.05, 0.05, 0.12, 0.24)
const CODE_HALO := """shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, blend_add, cull_disabled;
uniform float force = 0.0;
void fragment() { ALBEDO = vec3(1.0, 0.80, 0.46) * COLOR.r * COLOR.r * force * 0.55; }"""
## Fenêtres : reflets du ciel le jour ; la nuit, une partie des appartements s'allume.
const CODE_FENETRE := """shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform float nuit = 0.0;
void fragment() {
	float h = COLOR.r;
	vec3 jour = mix(vec3(0.055, 0.10, 0.17), vec3(0.20, 0.34, 0.46), h);
	vec3 soir = h > 0.42 ? mix(vec3(0.75, 0.38, 0.10), vec3(1.0, 0.66, 0.26), h) : vec3(0.035, 0.05, 0.11);
	ALBEDO = mix(jour, soir, nuit);
}"""
## Matière de la ville : même lumière que le reste, mais calculée en une seule passe (bien plus léger sur un téléphone).
const CODE_VILLE := """shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 vers_soleil = vec3(0.0, 1.0, 0.0);
uniform vec3 soleil = vec3(1.0);
uniform vec3 ciel = vec3(0.5);
uniform vec3 teinte = vec3(1.0);        // chaque ville a sa couleur
varying vec3 n;
void vertex() { n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec3 c = (OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2)));
	vec3 l = teinte * (ciel + soleil * max(dot(normalize(n), vers_soleil), 0.0));
	ALBEDO = mix(c, OUTPUT_IS_SRGB ? c * pow(l, vec3(0.4545)) : c * l, COLOR.a);
}"""
const CODE_EAU := """shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform float nuit = 0.0;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	float a = sin(p.x * 0.55 + TIME * 0.7 + sin(p.z * 0.8 + TIME * 0.5) * 1.3);
	float b = sin(p.z * 2.3 - TIME * 0.9 + sin(p.x * 0.9) * 1.6);
	float c = sin(p.x * 1.9 - p.z * 1.1 + TIME * 1.1);
	float e = smoothstep(1.1, 2.6, a + b + 0.7 * c);
	vec3 jour = mix(vec3(0.085, 0.225, 0.28), vec3(0.12, 0.30, 0.35), 0.5 + 0.22 * (a + b)) + e * vec3(0.17, 0.22, 0.22);
	vec3 soir = vec3(0.016, 0.028, 0.075) + e * vec3(0.26, 0.17, 0.07);
	ALBEDO = mix(jour, soir, nuit);
}"""
# Bouches de métro : là où les gens arrivent et repartent. [milieu, sens de l'entrée]
const METROS := [[-2.75, 1.0], [66.8, -1.0]]
const FLEUVE := -3.7

static var _police: Font

var obstacles: Array[Rect2] = []
var _mat: ShaderMaterial
var _sols: Array[ShaderMaterial] = []
var _halos: ShaderMaterial
var _fenetres: ShaderMaterial
var _voitures := []
var _attente := []             # véhicules de reportage qui attendent un trou dans la circulation
var _bateaux := []
var _eau: ShaderMaterial
var _portent := []             # objets qui font de l'ombre au sol


static func texte(s: String, taille: int, col: Color, px := 0.01) -> Label3D:
	if _police == null:
		_police = load("res://assets/polices/Nunito-Black.woff2")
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
func _semer(nom: String, points: Array, ombre := true, obstacle := 0.0, mat: ShaderMaterial = null) -> void:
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
	n.material_override = mat if mat else _mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ombre else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	if ombre:
		_portent.append([mm, Transform3D()])


func matieres_sol() -> Array:
	return _sols


## Ce qui fait de l'ombre dans la ville : [[objet, position], …]
func ombres() -> Array:
	return _portent


func construire() -> void:
	_mat = Maquette.matiere(CODE_VILLE)
	var teinte: Color = Donnees.plan.get("teinte", Color.WHITE)
	_mat.set_shader_parameter("teinte", Vector3(teinte.r, teinte.g, teinte.b))
	_halos = Maquette.matiere(CODE_HALO)
	_fenetres = Maquette.matiere(CODE_FENETRE)
	_eau = Maquette.matiere(CODE_EAU)
	# Sols : pavés partout, puis trottoirs, rues et jardins
	_sol([Rect2(-190, -140, 460, 202), Rect2(-190, 88, 460, 110)], "paves", RUE - 0.06)
	_sol([Rect2(-170, 45, 420, 4), Rect2(-170, 57, 420, 5), Rect2(-6, -4, 6, 49), Rect2(0, -4, 69, 4), Rect2(65, 0, 4, 45), Rect2(42, 29, 23, 2), Rect2(42, 31, 1, 14),
		Rect2(-14.5, -4, 2.5, 49), Rect2(-14.5, -13, 260, 3), Rect2(79, -4, 4, 49), Rect2(-170, 88, 420, 4)], "trottoir", RUE - 0.03)
	_sol([Rect2(-170, 49, 420, 8), Rect2(-12, -120, 6, 165), Rect2(-12, -10, 262, 6), Rect2(69, -120, 10, 165), Rect2(70, 57, 8, 5), Rect2(-170, 103.5, 420, 7)], "goudron", RUE - 0.04)
	_sol([Rect2(-12, 45, 6, 4), Rect2(69, 45, 10, 4), Rect2(70, 57, 8, 5), Rect2(70, 88, 8, 4)], "goudron", RUE - 0.02)
	_sol([Rect2(-61, -61, 46, 55)], "gazon", RUE - 0.02)
	_sol([Rect2(-33, -61, 6, 55)], "trottoir", RUE - 0.015)
	_sol([Rect2(43, 31, 22, 14)], "goudron", RUE, self, Color(1.12, 1.12, 1.16))
	var e := Maquette.new()
	e.sol(Rect2(-170, 62.3, 420, 25.7), FLEUVE, 1.0)
	e.poser(self, _eau, false)
	var m := Maquette.new()
	var pierre := Color("ddd0b4")
	for q in [Rect2(-170, 48.85, 420, 0.2), Rect2(-170, 56.95, 420, 0.2), Rect2(-6.1, -4, 0.2, 49), Rect2(68.9, -4, 0.2, 49), Rect2(-6, -4.1, 75, 0.2)]:      # bordures
		m.boite(Vector3(q.get_center().x, RUE - 0.03, q.get_center().y), Vector3(q.size.x, 0.12, q.size.y), Color("e9e1cf"), 0.0, 1.0)
	for i in 92:
		if absf(-118 + i * 4.0 - 18.0) > 2.5:
			m.boite(Vector3(-118 + i * 4.0, RUE - 0.024, 53.0), Vector3(2.0, 0.012, 0.14), Color("f6f3ea"))
	for x in [18.0, 66.5]:                 # passages piétons
		for i in 7:
			m.boite(Vector3(x, RUE - 0.02, 49.7 + i * 1.1), Vector3(3.0, 0.014, 0.6), Color("f6f3ea"))
	# Quais : murs de pierre et parapet, interrompus par le pont
	for z in [[62.15, 0.5], [88.0, 0.5]]:
		m.boite(Vector3(40, RUE - 1.9, z[0]), Vector3(420, 3.8, z[1]), pierre, 0.0, 0.8)
		for t in [[-170.0, 69.6], [78.4, 250.0]]:
			var c: float = (t[0] + t[1]) / 2.0
			m.boite(Vector3(c, RUE + 0.36, z[0]), Vector3(t[1] - t[0], 0.72, 0.36), pierre, 0.0, 0.9)
			m.boite(Vector3(c, RUE + 0.76, z[0]), Vector3(t[1] - t[0], 0.12, 0.52), pierre.lightened(0.3), 0.0, 1.0)
	for i in 11:                           # chaînage du mur du quai
		m.boite(Vector3(-20 + i * 9.0, RUE - 1.9, 62.44), Vector3(0.7, 3.7, 0.12), pierre.lightened(0.18), 0.0, 0.8)
	m.boite(Vector3(40, FLEUVE + 0.25, 62.7), Vector3(420, 0.5, 0.7), pierre.darkened(0.15), 0.0, 1.0)
	# Tapis rouge et marche de l'entrée
	var e2: float = Donnees.plan.entree
	m.boite(Vector3(e2, RUE + 0.05, 45.7), Vector3(5.0, 0.1, 1.4), Color("e9dfc9"), 0.0, 1.0)
	m.boite(Vector3(e2, 0.012, 43.7), Vector3(2.6, 0.02, 2.2), Color("2c3a55"), 0.0, 1.0)
	m.boite(Vector3(e2, RUE + 0.105, 45.7), Vector3(2.6, 0.015, 1.4), Color("2c3a55"), 0.0, 1.0)
	for k in [-1, 1]:                      # la marquise de l'entrée
		m.boite(Vector3(e2 + k * 2.2, 1.18, 46.1), Vector3(0.12, 2.5, 0.12), Color("4d5f73"), 0.0, 1.0)
	m.boite(Vector3(e2, 2.46, 45.75), Vector3(4.9, 0.12, 1.1), Color("1f3a6d"), 0.0, 1.0)
	m.boite(Vector3(e2, 2.46, 46.32), Vector3(4.9, 0.20, 0.05), Color("ff7a1a"), 0.0, 1.0)
	# Totem de la chaîne
	m.boite(Vector3(8.0, RUE + 0.15, 46.6), Vector3(4.6, 0.3, 0.9), Color("e9dfc9"), 0.0, 1.0)
	m.boite(Vector3(8.0, RUE + 1.0, 46.6), Vector3(4.2, 1.5, 0.36), Color("1f3a6d"), 0.0, 0.9)
	m.boite(Vector3(8.0, RUE + 1.83, 46.6), Vector3(4.3, 0.16, 0.44), Color("ff7a1a"), 0.0, 1.0)
	obstacles.append(Rect2(5.7, 46.1, 4.6, 1.0))
	for q in [["EMPIRE PRESSE", 130, Color.WHITE, 1.16], ["TÉLÉ · JOURNAL · WEB", 62, Color("ffb067"), 0.62]]:
		var l := texte(q[0], q[1], q[2], 0.0056)
		l.position = Vector3(8.0, RUE + q[3], 46.79)
		add_child(l)
	# Places de parking : deux camions, quatre véhicules de reportage, deux antennes
	var pk: Vector2 = Donnees.SALLES.parking.zone.position
	for x in [0.35, 4.4, 8.7, 12.05, 15.35, 18.65, 21.85]:
		m.boite(Vector3(pk.x + x, RUE + 0.012, pk.y + 8.6), Vector3(0.12, 0.012, 8.0), Color("f6f3ea"), 0.0, 1.0)
	for i in 6:                            # le quai des camions, en hachures jaunes
		m.boite(Vector3(pk.x + 1.0 + i * 1.3, RUE + 0.012, pk.y + 3.3), Vector3(0.16, 0.012, 1.3), Color("ffc93c"), 0.6, 1.0)
	for x in [12.0, 17.6]:
		for q in [[0, -1.9, 3.8, 0.1], [0, 1.9, 3.8, 0.1], [-1.9, 0, 0.1, 3.8], [1.9, 0, 0.1, 3.8]]:
			m.boite(Vector3(pk.x + x + q[0], RUE + 0.012, pk.y + 2.15 + q[1]), Vector3(q[2], 0.012, q[3]), Color("ffd257"), 0.0, 1.0)
	m.poser(self, Objets.matiere())
	_immeubles()
	var monument: String = Donnees.plan.monument
	var tour := Objets.poser("fixe_" + monument, self, _mat, Vector3(-30, RUE, -35), 0.0, true)
	_portent.append([tour.mesh, tour.transform])
	Objets.poser("fixe_pont", self, _mat, Vector3(74, RUE, 75.1), 0.0, false)
	for i in METROS.size():
		var x: float = METROS[i][0]
		Objets.poser("fixe_metro", self, _mat, Vector3(x, RUE, 47.0), -90.0 * METROS[i][1], true, 1.2)
		obstacles.append_array([Rect2(x - 2.2, 45.52, 4.4, 0.2), Rect2(x - 2.2, 48.28, 4.4, 0.2), Rect2(x - 2.25 * METROS[i][1] - 0.1, 45.6, 0.2, 2.8)])
	for q in [[10.0, 75.0, 2.4], [130.0, 84.0, -2.1]]:
		_bateaux.append([Objets.poser("fixe_bateau", self, _mat, Vector3(q[0], FLEUVE - 0.35, q[1]), 0.0 if q[2] > 0 else 180.0, false), q[2]])
	# Arbres et objets de la rue : les grands arbres sont du côté du fleuve, jamais devant la chaîne
	var platanes := []
	for i in 19:
		var x := -66.0 + i * 10.0
		if absf(x - 74.0) > 6.0:
			platanes.append([x, 60.0, i * 47.0, 1.0 + 0.06 * (i % 3)])
	_semer("fixe_platane", platanes, true, 0.35)
	_semer("fixe_platane", [[-4.6, 38.0, 30], [-4.6, 27.0, 110, 1.05], [-4.6, 16.0, 200], [-4.6, 5.0, 290, 1.05], [8.0, -2.8, 0], [20.0, -2.8, 80, 1.05], [32.0, -2.8, 160], [44.0, -2.8, 240, 1.05]], true, 0.35)
	_semer("fixe_arbre", [[-20, -10, 0, 1.3], [-20, -20, 60, 1.4], [-20, -48, 120, 1.3], [-40, -14, 200, 1.4], [-46, -24, 20, 1.3], [-40, -52, 80, 1.4], [-50, -10, 30, 1.3], [-50, -34, 150, 1.4], [-20, -58, 10, 1.4]], false)
	_semer("fixe_fleurs", [[1.2, 45.7, 0], [3.0, 45.7, 180], [12.0, 45.7, 0], [14.6, 45.7, 180], [22.5, 45.7, 0], [25.0, 45.7, 180], [32.4, 45.7, 0], [35.4, 45.7, 180], [38.6, 45.7, 0]], false)
	_semer("fixe_buisson", [[-0.9, 40.0, 90], [-0.9, 33.0, 90], [-0.9, 26.0, 90], [-0.9, 19.0, 90], [-0.9, 12.0, 90], [-0.9, 5.0, 90]], false)
	var lampes := [[-1.0, 57.7], [13.0, 57.7], [27.0, 57.7], [41.0, 57.7], [55.0, 57.7], [-21.0, 57.7], [23.0, 48.4], [42.5, 48.4], [64.6, 48.4], [67.9, 8.0], [67.9, 26.0], [-5.4, 32.0], [-5.4, 10.0], [2.0, -3.4], [38.0, -3.4], [-34.4, -20.0], [-25.6, -20.0]]
	_semer("fixe_reverbere", lampes, true, 0.25)
	_semer("fixe_banc", [[27.6, 46.0, 0], [66.2, 16.0, 90], [66.2, 20.0, 90], [4.0, 60.8, 180], [34.0, 60.8, 180], [57.0, 60.8, 180]], true, 0.6)
	_semer("fixe_poubelle", [[29.4, 46.0], [66.2, 18.0], [37.0, 60.8]], true, 0.3)
	_semer("fixe_kiosque", [[34.0, 47.0, 0]], true)
	obstacles.append(Rect2(32.6, 46.0, 2.8, 2.0))
	_semer("fixe_colonne", [[-3.6, 43.6, 0, 1.1], [45.5, 59.0, 40, 1.1], [67.2, 38.0, 90, 1.1]], true, 0.9)
	_semer("fixe_terrasse", [[-13.3, 39.0, 90, 1.1], [-13.3, 15.0, 90, 1.1], [15.0, -11.6, 0, 1.1], [51.0, -11.6, 0, 1.1]], false)
	_semer("fixe_bouquiniste", range(9).map(func(i): return [-14.5 + i * 10.0, 61.5, 0, 1.15]) + range(9).map(func(i): return [-11.9 + i * 10.0, 61.5, 0, 1.15]), false)
	# Halos des lampes, ombre au pied des murs
	var h := Maquette.new()
	for p in lampes:
		_halo(h, Vector3(p[0], RUE + 0.05, p[1]), 4.2)
	_halo(h, Vector3(Donnees.plan.entree, RUE + 0.12, 46.6), 5.0)
	h.poser(self, _halos, false)
	var o := Maquette.new()
	for q in [[Vector2(0, 45), Vector2(42, 45), Vector2(0, 1)], [Vector2(42, 45), Vector2(42, 29), Vector2(1, 0)], [Vector2(42, 29), Vector2(65, 29), Vector2(0, 1)], [Vector2(65, 0), Vector2(65, 29), Vector2(1, 0)]]:
		var a := Vector3(q[0].x, RUE + 0.02, q[0].y)
		var b := Vector3(q[1].x, RUE + 0.02, q[1].y)
		var d := Vector3(q[2].x, 0, q[2].y) * 1.1
		o.degrade([a, b, b + d, a + d], OMBRE, Color(OMBRE, 0.0))
	o.poser(self, Maquette.matiere(Maquette.CODE_VOILE), false)
	_circulation()


## Les immeubles : [modèle, x, z, angle, ombre portée]
func _immeubles() -> void:
	var l := []
	for i in 6:                     # rue du nord, en face
		l.append([0 if i == 5 else 2 + i % 3, 3.0 + i * 12.0, -18.5, 0, false])
	for i in 4:                     # rue de gauche ; le dernier tourne au coin
		l.append([1 if i == 3 else 2 + (i + 2) % 3, -20.0, 3.0 + i * 12.0, 90, true])
	for i in 5:                     # le long du quai, à gauche
		l.append([2 + i % 3, -31.5 - i * 12.0, 39.5, 0, false])
	for i in 4:                     # à droite de l'avenue
		l.append([0 if i == 3 else 2 + i % 3, 89.0 + i * 12.0, 39.5, 0, false])
	for i in 15:                    # l'autre rive
		if i != 11:
			l.append([0 if i in [10, 14] else 2 + i % 3, -57.0 + i * 12.0 - (1.0 if i < 11 else -1.0), 97.5, 0, true])
	var neuf: String = Donnees.plan.get("style", "")      # "moderne" : verre et béton clair ; les tours derrière la chaîne, jamais devant
	if neuf != "":
		for q in l:
			q[0] = [3, 4, 2][posmod(int(q[1] / 12.0) + int(q[2] / 12.0), 3)] if q[2] < 0.0 or q[1] < -15.0 and q[2] < 38.0 else posmod(int(q[1] / 12.0), 3)
	var bati := "fixe_" + (neuf if neuf != "" else "immeuble")
	var verre := "fixe_vitres" + ("_" + neuf if neuf != "" else "")
	var fond := "_" + neuf if neuf != "" else ""
	var ombres := Maquette.new()      # des boîtes simples, invisibles, font les ombres des façades : c'est bien plus léger
	for q in l:
		var p := Vector3(q[1], RUE, q[2])
		Objets.poser(bati + str(q[0]), self, _mat, p, q[3], false)
		if q[4]:
			var h: float = Objets.boite(bati + str(q[0])).end.y
			var c := Vector3(11, 0, 12) if q[3] != 0 else Vector3(12, 0, 11)
			ombres.boite(p + Vector3(0, (h - 4.0) / 2.0, 0), Vector3(c.x, h - 4.0, c.z), Color.WHITE)
			ombres.boite(p + Vector3(0, h - 2.8, 0), Vector3(c.x - 2.4, 2.4, c.z - 2.4), Color.WHITE)
		Objets.poser(verre + str(q[0]), self, _fenetres, p, q[3], false)
		var t := Vector2(12, 11) if q[3] == 0 else Vector2(11, 12)
		obstacles.append(Rect2(Vector2(q[1], q[2]) - t / 2.0, t))
	for i in 9:                     # les étals des bouquinistes
		for x in [-14.5, -11.9]:
			ombres.boite(Vector3(x + i * 10.0, RUE + 0.75, 61.5), Vector3(2.3, 1.5, 0.8), Color.WHITE)
	var boites := ombres.poser(self, Maquette.matiere(Maquette.CODE))
	boites.hide()
	_portent.append([boites.mesh, Transform3D()])
	# Les rues du fond : des immeubles plus simples, dessinés tous ensemble
	var points := [[], [], []]
	var n := 0
	for rang in [[-42.0, 3.0, 63.0], [-64.0, 3.0, 63.0], [-86.0, -120.0, 63.0], [-108.0, -120.0, 63.0], [117.0, -117.0, 63.0], [139.0, -117.0, 63.0], [161.0, -117.0, 63.0], [97.5, -141.0, -69.0], [97.5, 124.0, 172.0], [117.0, 87.0, 183.0], [139.0, 87.0, 183.0], [161.0, 87.0, 183.0],
			[16.0, 89.0, 185.0], [-18.5, 89.0, 185.0], [-42.0, 89.0, 185.0], [-64.0, 89.0, 185.0], [-86.0, 89.0, 185.0], [39.5, 137.0, 185.0], [39.5, -139.5, -91.5], [16.0, -127.5, -67.5], [-6.0, -127.5, -67.5], [-28.0, -127.5, -67.5], [-50.0, -127.5, -67.5], [-72.0, -127.5, -22.0], [16.0, -51.5, -39.5]]:
		var x: float = rang[1]
		while x <= rang[2] + 0.1:
			points[n % 3].append([x, rang[0], 0.0])
			x += 12.0
			n += 1
	for i in 3:
		_semer(("fixe%s_loin%d" % [fond, i]), points[i], false)
		_semer(("fixe_vitres%s_loin%d" % [fond, i]), points[i], false, 0.0, _fenetres)


func _halo(m: Maquette, p: Vector3, r: float) -> void:
	for i in 20:
		var a := TAU * i / 20.0
		var b := TAU * (i + 1) / 20.0
		m._tri(p, p + Vector3(cos(b) * r, 0, sin(b) * r), p + Vector3(cos(a) * r, 0, sin(a) * r), Vector3.UP, Vector3.UP, Vector3.UP, Color.WHITE, Color.BLACK, Color.BLACK)


func _circulation() -> void:
	for q in [["taxi", -44.0, 6.4], ["voiture_rouge", 4.0, 6.0], ["taxi", 40.0, 6.4], ["bus", 80.0, 5.8], ["voiture_verte", 22.0, 6.4], ["voiture_bleue", 104.0, 6.4],
			["taxi", 96.0, -5.6], ["voiture_verte", 34.0, -5.4], ["taxi", 2.0, -5.8], ["voiture_bleue", -34.0, -5.6], ["voiture_rouge", -66.0, -5.6]]:
		var n := Objets.poser("fixe_" + q[0], self, _mat, Vector3(q[1], RUE, 55.0 if q[2] < 0 else 51.2), 0.0 if q[2] > 0 else 180.0)
		_voitures.append({"n": n, "v": q[2], "long": 9.5 if q[0] == "bus" else 6.6})


## Un véhicule de reportage entre dans la rue dès qu'il y a la place.
## debut : appelé quand il s'engage ; arret : où il s'arrête (sinon il quitte la ville) ; fin : appelé à l'arrivée.
## voie : dit si le trottoir est libre (le véhicule attend à sa place de parking) ; virage : temps pour rejoindre la rue.
func engager(n: Node3D, x: float, debut: Callable, fin: Callable, arret := INF, voie := Callable(), virage := 0.0) -> void:
	quitter(n)
	_attente.append({"n": n, "x": x, "v": 10.0, "long": 7.4 if arret == INF else 10.6, "debut": debut, "fin": fin, "arret": arret, "pause": virage, "voie": voie})


## Appelé quand le véhicule n'est plus loin de son arrêt.
func approche(n: Node3D, f: Callable) -> void:
	for a in _attente:
		if a.n == n:
			a.approche = f


func quitter(n: Node3D) -> void:
	_attente = _attente.filter(func(a): return is_instance_valid(a.n) and a.n != n)
	_voitures = _voitures.filter(func(a): return is_instance_valid(a.n) and a.n != n)


## Nouvelle partie : plus aucun véhicule de reportage sur la route.
func vider() -> void:
	_attente.clear()
	_voitures = _voitures.filter(func(a): return not a.has("fin"))


## Personne ne passe ici, ni n'arrive de derrière.
func _place_libre(x: float, virage := 0.0) -> bool:
	for a in _voitures:
		if a.v > 0.0 and a.n.visible:
			var d: float = a.n.position.x - x
			if d > -9.5 - a.v * virage and d < 9.5:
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
		if _place_libre(x, w.pause) and (not w.voie.is_valid() or w.voie.call()):
			_attente.erase(w)
			w.n.position.x = x
			w.n.visible = true
			_voitures.append(w)
			w.debut.call()


func rouler(delta: float) -> void:
	for b in _bateaux:
		b[0].position.x += b[1] * delta
		if absf(b[0].position.x - 25.0) > 125.0:
			b[0].position.x = 25.0 - signf(b[1]) * 125.0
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
			if v.has("approche") and v.arret - v.n.position.x < 13.0:
				v.approche.call()
				v.erase("approche")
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
		x += sens * minf(pas, _libre(v, x, sens))
		if absf(x - 23.0) > 100.0:
			var entree := 23.0 - sens * 100.0
			if _libre(v, entree, sens) < 1.0:   # quelqu'un est déjà là : on attend hors de la ville
				x = 23.0 + sens * 100.1
			else:
				x = entree
				v.n.visible = Partie.d.is_empty() or Partie.est_ouvert() or randf() < 0.4
		v.n.position.x = x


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


func nuit(n: float, vers: Vector3, soleil: Vector3, ciel: Vector3) -> void:
	_mat.set_shader_parameter("vers_soleil", vers)
	_mat.set_shader_parameter("soleil", soleil)
	_mat.set_shader_parameter("ciel", ciel)
	_halos.set_shader_parameter("force", n)
	_fenetres.set_shader_parameter("nuit", n)
	_eau.set_shader_parameter("nuit", n)


## Les marches du métro : on s'enfonce peu à peu sous le trottoir.
static func marches(x: float, z: float) -> float:
	if absf(z - 47.0) < 1.4:
		for q in METROS:
			var d: float = (q[0] + 2.0 * q[1] - x) * q[1]
			if d > 0.0 and d < 4.2:
				return -minf(2.6, d * 0.8)
	return 0.0
