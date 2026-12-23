class_name Monde
extends Node3D
## Le monde en 3D : l'immeuble, les meubles et les gens. Il ne décide de rien :
## il regarde Partie (les règles) et le montre. Le quartier autour est dans quartier.gd.

const K := 1.2                                     # gens et meubles un peu agrandis, pour bien les voir sur un téléphone
const PAS := 0.25                                  # taille d'une case pour trouver les chemins
const REGION := Rect2i(-48, -14, 348, 212)         # zone où l'on peut marcher (en cases)
const MARGE_MUR := 0.30                            # espace gardé autour des murs et des meubles
const MARGE_MEUBLE := 0.24
const PASSANTS := 8
const VISITEURS := 10
const PUBLIC := 10
const RUE := -0.1                                  # hauteur du sol dehors
const PILE := Vector3(31.6, 0, 37.5)               # la palette des journaux, près du quai

var gens := {}                 # id d'employé -> Personnage
var visiteurs: Array[Personnage] = []
var invite: Personnage
var passants: Array[Personnage] = []
var allure := 1.0              # toujours 1 dans le jeu (plus vite seulement pour les essais)
var billets := []              # argent qui s'envole : {p, texte, t, couleur}
var en_direct := {"studio": false, "emissions": false, "quiz": false}      # une émission est en train d'être filmée ici
var batiment: Batiment
var quartier: Quartier
var camera: CameraJeu
var apercu := ""               # salle dont on montre les places vides
var choisi := ""               # place choisie dans le menu
var _meubles := {}             # id de place -> MeshInstance3D
var _matieres := {}            # salle -> matière des meubles
var _lueurs := {}
var _grille: AStarGrid2D
var _prises := {}              # siège -> personnage
var _file := {}                # comptoir -> visiteur
var _fantomes := {}
var _mat_fantome: ShaderMaterial
var _mat_choisi: ShaderMaterial
var _cadre: MeshInstance3D
var _prochain := 1.0
var _flanerie := 3.0
var _temps := 0.0
var _fines := 0.0
var _vans := {}                # place de parking -> tween en cours
var _soleil: DirectionalLight3D
var _ombres: bool = Engine.get_version_info().minor >= 2 and RenderingServer.get_rendering_device() == null
var _env: Environment
var _projecteurs := {}         # studio -> lumières du direct
var _ecrans := {}              # décor ou mur d'écrans -> image animée posée dessus
var _repas := {}               # table -> [petit déjeuner, repas de midi et du soir]
var _fondus := {}              # salle -> tous ses meubles réunis en un seul objet (bien plus léger à dessiner)
var _apparait := {}            # meubles qui viennent d'être achetés, encore dessinés à part
var _passages := {}            # véhicule -> x : il traverse le trottoir, les piétons attendent
var _pile: MeshInstance3D      # les paquets de journaux imprimés cette nuit
var _pile_n := -1
var _allumees := {}            # salles où quelqu'un travaille la nuit
var _foule: Array[Personnage] = []

## Les images des reportages défilent sur les écrans pendant tout l'enregistrement.
const CODE_ECRAN := """shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D images : source_color, filter_linear_mipmap;
uniform vec2 cases = vec2(1.0, 1.0);
uniform float rapport = 1.78;
uniform float graine = 0.0;
vec3 photo(float n, vec2 u) {
	n = mod(n * 5.0 + graine, 12.0);
	vec2 c = vec2(mod(n, 4.0), floor(n / 4.0));
	return texture(images, (c + clamp(u, vec2(0.004), vec2(0.996))) / vec2(4.0, 3.0)).rgb;
}
void fragment() {
	vec2 q = UV * cases;
	vec2 i = floor(q);
	vec2 u = fract(q);
	float r = rapport * cases.y / cases.x / 1.7778;
	if (r < 1.0) { u.x = (u.x - 0.5) * r + 0.5; } else { u.y = (u.y - 0.5) / r + 0.5 + 0.5 * (1.0 - 1.0 / r); }
	float t = TIME / 5.0 + (i.x + i.y * 2.0) * 0.37;
	float k = floor(t);
	float f = fract(t);
	float n = k + i.x * 3.0 + i.y * 7.0;
	vec2 z = vec2(u.x - 0.5, u.y < 0.846 ? (u.y - 0.423) * (1.0 - 0.09 * f) + 0.423 : u.y);
	vec2 v = vec2(u.y < 0.846 ? z.x * (1.0 - 0.09 * f) + 0.5 : u.x, z.y);
	vec3 c = photo(n, v);
	float e = smoothstep(0.0, 0.10, f);
	c = mix(photo(n - 1.0, v), c, step(u.x, e * 1.02));
	vec2 b = step(vec2(0.006), fract(q)) * step(fract(q), vec2(0.994));
	ALBEDO = c * b.x * b.y * 1.05;
}"""


func _ready() -> void:
	_lumiere()
	for cle in Donnees.SALLES:
		_matieres[cle] = Objets.matiere()
		_lueurs[cle] = Vector3.ONE * 0.2
	_lueurs["couloir"] = Vector3.ONE * 0.2
	_lueurs[""] = Vector3.ONE * 0.03
	batiment = Batiment.new()
	add_child(batiment)
	batiment.construire()
	quartier = Quartier.new()
	add_child(quartier)
	quartier.construire()
	_pile = Objets.poser("fixe_pile0", self, _matieres.imprimerie, PILE, 0.0, false, K)
	_mat_fantome = Maquette.matiere(Objets.CODE_FANTOME)
	_mat_choisi = Maquette.matiere(Objets.CODE_FANTOME)
	for cle in _faisceaux_en():
		_faisceaux(cle)
	Partie.evenement.connect(_sur_evenement)


# ---------------------------------------------------------------- Places et meubles

static func lieu(id: String) -> Array:       # [position, angle en degrés]
	var p := Partie.place(id)
	var z: Rect2 = Donnees.SALLES[id.get_slice(":", 0)].zone
	return [Vector3(z.position.x + p[1], RUE if id.begins_with("parking") else 0.0, z.position.y + p[2]), float(p[3])]


static func objet(id: String, niveau: int) -> String:
	return "%s_%d" % [Donnees.modele(Partie.place(id)[0]), niveau]


## Point mesuré depuis un meuble -> point de la carte.
static func point(id: String, v: Vector3, angle := 0.0) -> Dictionary:
	var l := lieu(id)
	return {"p": l[0] + Basis(Vector3.UP, deg_to_rad(l[1])) * v * K, "regard": deg_to_rad(l[1] + angle)}


func _poser(id: String) -> MeshInstance3D:
	if _meubles.has(id):
		_meubles[id].queue_free()
	var l := lieu(id)
	var cle := id.get_slice(":", 0)
	var o := Objets.poser(objet(id, Partie.niveau(id)), self, _matieres[cle], l[0], l[1], true, K)
	_meubles[id] = o
	_poser_ecran(id, o)
	return o


## Ce meuble ne bouge jamais : on peut le dessiner avec les autres.
static func _immobile(id: String) -> bool:
	return Donnees.modele(Partie.place(id)[0]) not in ["camera", "camionnette", "camion"]


## Réunit les meubles d'une salle en un seul objet.
func _fondre(cle: String) -> void:
	if _fondus.has(cle):
		_fondus[cle].queue_free()
		_fondus.erase(cle)
	var st := SurfaceTool.new()
	var n := 0
	for id in _meubles:
		if id.get_slice(":", 0) == cle and _immobile(id) and not _apparait.has(id):
			var o: MeshInstance3D = _meubles[id]
			var l := lieu(id)
			st.append_from(o.mesh, 0, Transform3D(Basis(Vector3.UP, deg_to_rad(l[1])).scaled(Vector3.ONE * K), l[0]))
			o.layers = 0                       # il n'est plus dessiné seul (mais ses écrans le restent)
			o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n += 1
	if n > 0:
		var tout := MeshInstance3D.new()
		tout.mesh = st.commit()
		tout.material_override = _matieres[cle]
		add_child(tout)
		_fondus[cle] = tout


## L'image animée devant l'écran d'un décor de studio, ou du mur de la régie.
func _poser_ecran(id: String, o: MeshInstance3D) -> void:
	_ecrans.erase(id)
	var m := Donnees.modele(Partie.place(id)[0])
	var n := Partie.niveau(id)
	var q := []           # largeur, hauteur, milieu, colonnes, rangs
	var cadres := 0.0
	if m == "tele":
		var t: Array = [[0.74, 0.46, 1.00, 0.253], [1.04, 0.60, 0.92, 0.223], [1.34, 0.77, 0.84, 0.223], [1.62, 0.92, 0.76, 0.223]][n - 1]
		q = [t[0] - 0.07, t[1] - 0.07, Vector3(0, t[2] + t[1] / 2.0, t[3]), 1, 1]
		cadres = float(id.hash() % 7)
	elif m == "quiz":
		q = [[2.74, 1.22, Vector3(0, 1.54, -2.255), 1, 1], [3.6, 1.55, Vector3(0, 1.595, -2.245), 1, 1], [3.9, 1.85, Vector3(0, 1.525, -2.245), 1, 1], [4.1, 1.95, Vector3(0, 1.515, -2.245), 1, 1]][n - 1]
		cadres = 8.0
	elif m in ["plateau", "debat"]:
		var z := -1.62 if m == "plateau" else -2.35
		q = [[2.74, 1.22, Vector3(0, 1.54, z + 0.095), 1, 1], [4.2, 1.55, Vector3(0, 1.625, z + 0.115), 2, 1], [5.9, 2.0, Vector3(0, 1.52, z + 0.125), 2, 1], [6.05, 2.0, Vector3(0, 1.52, z + 0.125), 2, 1]][n - 1]
	elif m == "mur":
		var l := [[2, 1, 0.95, 0.70], [3, 1, 0.95, 0.62], [3, 2, 0.98, 0.62], [4, 2, 0.98, 0.62]]
		var w: Array = l[n - 1]
		q = [w[0] * w[2] - 0.04, w[1] * 0.58 - 0.04, Vector3(0, w[3] + w[1] * 0.29 + (0.0 if n == 1 else 0.02), 0.085), w[0], w[1]]
	if q.is_empty():
		return
	var e := MeshInstance3D.new()
	var c := QuadMesh.new()
	c.size = Vector2(q[0], q[1])
	e.mesh = c
	e.position = q[2]
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := Maquette.matiere(CODE_ECRAN)
	mat.set_shader_parameter("images", Objets.images())
	mat.set_shader_parameter("cases", Vector2(q[3], q[4]))
	mat.set_shader_parameter("rapport", q[0] / q[1])
	mat.set_shader_parameter("graine", 5.0 if m == "debat" else cadres)
	e.material_override = mat
	e.visible = false
	o.add_child(e)
	_ecrans[id] = e


## Les pupitres du quiz : x, z, angle (les mêmes que dans outils/decor.py).
const CANDIDATS := [[0.10, 0.35, -6.0], [1.30, 0.15, -14.0], [2.45, -0.20, -24.0]]


## Les places assises d'un meuble (visiteurs, pause, réunion, public).
static func sieges(id: String) -> Array:
	var n := Partie.niveau(id)
	var r := []
	if n == 0:
		return r
	var s := func(x: float, z: float, a: float, y := 0.0) -> void:
		var q := point(id, Vector3(x, y, z), a)
		q.clip = "assis"
		r.append(q)
	match Donnees.modele(Partie.place(id)[0]):
		"sieges":
			for x in ([-0.72, 0.0, 0.72] if n < 4 else [-0.68, 0.68]):
				s.call(x, 0.04, 0.0)
		"canape":
			var l: float = [1.5, 1.9, 2.2, 2.4][n - 1] - 0.22
			var m := 2 if n < 3 else 3
			for i in m:
				s.call(-l / 2.0 + l / m * (i + 0.5), 0.06, 0.0)
		"tablecafe":
			var k: int = [2, 3, 4, 4][n - 1]
			var d: float = [0.78, 0.86, 0.93, 1.0][n - 1]
			for i in k:
				var a := 45.0 + i * 360.0 / k
				s.call(cos(deg_to_rad(a)) * d, sin(deg_to_rad(a)) * d, -a - 90.0)
		"gradin":
			var k: int = [3, 4, 5, 5][n - 1]
			for g in [1, 2, 2, 3][n - 1]:
				for i in k:
					s.call(-1.7 + 3.4 / k * (i + 0.5), 0.55 - g * 0.8, 0.0, 0.0 if n < 3 else 0.07 + g * 0.28)
		"table":
			var l: float = [1.9, 2.7, 3.5, 4.3][n - 1]
			var m := n + 1
			for i in m:
				for c in [1, -1]:
					s.call(-l / 2.0 + l / m * (i + 0.5), c * 0.9, 180.0 if c > 0 else 0.0)
		"debat":                     # les invités, de chaque côté de l'animateur
			for a in ([200.0, 340.0] if n < 3 else [222.0, 318.0, 180.0, 0.0]):
				var l := 1.62 if n == 1 else 2.05
				s.call(cos(deg_to_rad(a)) * l, 0.45 + sin(deg_to_rad(a)) * l, -a - 90.0, 0.0 if n == 1 else 0.1)
		"quiz":                      # les candidats, debout derrière leur pupitre
			for c in CANDIDATS:
				var d := Basis(Vector3.UP, deg_to_rad(c[2])) * Vector3(0, 0, -0.62)
				s.call(c[0] + d.x, c[1] + d.z, c[2], 0.0 if n == 1 else 0.1)
				r[-1].clip = "debout"
	return r


## Où travaille cet employé ? (siège du bureau, derrière la caméra, sur le plateau…)
static func poste_de(e: Dictionary) -> Dictionary:
	var n := Partie.niveau(e.poste)
	var v := {"bureau": [Vector3(-0.10, 0, 0.66), 180.0, "tape"], "bureauchef": [Vector3(0, 0, 0.78), 180.0, "tape"], "comptoir": [Vector3(-0.15, 0, 0.82), 180.0, "tape"], "console": [Vector3(0, 0, 0.78), 180.0, "console"],
		"montage": [Vector3(-0.05, 0, 0.68), 180.0, "console"], "atelier": [Vector3(0.05, 0, 0.72), 180.0, "tape"], "camera": [Vector3(0, 0, 0.62), 180.0, "filme"], "presse": [Vector3(0.4, 0, 1.45), 180.0, "charge"], "pliage": [Vector3(-0.2, 0, 0.95), 180.0, "charge"],
		"menage": [Vector3(0.95, 0, 0.2), 0.0, "debout"], "plateau": [Vector3(0.0 if n < 2 else (-0.52 if e.rang == 0 else 0.52), 0.0 if n < 2 else 0.1, -0.42), 0.0, "tape"],
		"debat": [Vector3(0, 0.0 if n < 2 else 0.1, 0.45 - (1.62 if n < 2 else 2.05)), 0.0, "ecoute"], "imprimante": [Vector3(-0.35, 0, 0.95), 180.0, "charge"],
		"quiz": [Vector3(-1.95, 0.0 if n < 2 else 0.1, 0.15) + Basis(Vector3.UP, deg_to_rad(28.0)) * Vector3(0, 0, -0.62), 28.0, "debout"]}
	var q: Array = v[Donnees.modele(Partie.place(e.poste)[0])]
	var r := point(e.poste, q[0], q[1])
	r.clip = q[2]
	return r


## Place prise au sol par un meuble, pour que les gens le contournent.
static func emprise(id: String) -> Array:
	var n := maxi(Partie.niveau(id), 1)
	var m := Donnees.modele(Partie.place(id)[0])
	var l := []
	match m:
		"bureau": l = [Rect2(-0.9, -0.38, 1.8, 0.76), Rect2(-0.42, 0.3, 0.64, 0.68)]          # le meuble, puis sa chaise
		"bureauchef", "console": l = [Rect2(-1.05, -0.45, 2.1, 0.9), Rect2(-0.36, 0.4, 0.72, 0.72)]
		"comptoir": l = [Rect2(-1.05, -0.45, 2.1, 0.9), Rect2(-0.5, 0.4, 0.7, 0.75)]
		"montage", "atelier": l = [Rect2(-0.95, -0.4, 1.9, 0.8), Rect2(-0.36, 0.35, 0.72, 0.68)]
		"table":
			var w: float = [1.9, 2.7, 3.5, 4.3][n - 1]
			l = [Rect2(-w / 2.0, -1.25, w, 2.5)]
		"tablecafe":
			var w: float = [1.1, 1.18, 1.25, 1.32][n - 1]
			l = [Rect2(-w, -w * 0.72, w * 2.0, w * 1.44), Rect2(-w * 0.72, -w, w * 1.44, w * 2.0)]
		"canape": l = [Rect2(-1.2, -0.45, 2.4, 0.9)]
		"sieges": l = [Rect2(-1.1, -0.35, 2.2, 0.7)]
		"camera": l = [Rect2(-0.4, -0.4, 0.8, 0.8)]
		"menage": l = [Rect2(-0.5, -0.3, 1.0, 0.6)]
		"plateau": l = [Rect2(-3.1, -1.75, 6.2, 0.3), Rect2(-1.2, 0.2, 2.4, 0.8), Rect2(-0.36, -0.76, 0.72, 0.7) if n == 1 else Rect2(-0.9, -0.76, 1.8, 0.7)]
		"debat":
			l = [Rect2(-3.1, -2.45, 6.2, 0.3), Rect2(-1.15, -0.7, 2.3, 2.3) if n == 1 else Rect2(-1.62, -1.17, 3.24, 1.96)]
			for a in ([270.0, 200.0, 340.0] if n < 3 else [270.0, 222.0, 318.0, 180.0, 0.0]):
				var w := 1.62 if n == 1 else 2.05
				l.append(Rect2(cos(deg_to_rad(a)) * w - 0.34, 0.45 + sin(deg_to_rad(a)) * w - 0.34, 0.68, 0.68))
		"quiz":
			l = [Rect2(-3.1, -2.45, 6.2, 0.3), Rect2(-2.55, -0.35, 1.2, 1.0)]
			for c in CANDIDATS:
				l.append(Rect2(c[0] - 0.46, c[1] - 0.32, 0.92, 0.64))
		"art": l = [Rect2(-0.95, 0.1, 1.9, 0.3)]
		"tele": l = [Rect2(-0.8, 0.1, 1.6, 0.3)]
		"lumiere": l = [Rect2(-0.4, -0.3, 0.8, 0.6)] if n < 3 else [Rect2(-1.6, -0.3, 0.5, 0.6), Rect2(1.1, -0.3, 0.5, 0.6)]
		"presse": l = [Rect2(-0.9, -0.4, 1.8, 0.8)] if n == 1 else ([Rect2(-1.7, -0.4, 3.2, 0.8)] if n == 2 else [Rect2(-2.3, -0.75, 4.6, 1.5)])
		_:
			var b := Objets.boite(objet(id, n))
			l = [Rect2(b.position.x, b.position.z, b.size.x, b.size.z)]
	var r := []
	var o := lieu(id)
	var a := deg_to_rad(o[1])
	for q in l:
		var c: Vector3 = o[0] + Basis(Vector3.UP, a) * Vector3(q.get_center().x, 0, q.get_center().y) * K
		var t := Vector2(absf(cos(a)) * q.size.x + absf(sin(a)) * q.size.y, absf(sin(a)) * q.size.x + absf(cos(a)) * q.size.y) * K
		r.append(Rect2(Vector2(c.x, c.z) - t / 2.0, t))
	return r


# ---------------------------------------------------------------- Chemins

func _case(p: Vector3) -> Vector2i:
	return Vector2i(int(floor(p.x / PAS)), int(floor(p.z / PAS)))


func refaire_grille() -> void:
	_grille = AStarGrid2D.new()
	_grille.region = REGION
	_grille.cell_size = Vector2(PAS, PAS)
	_grille.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grille.update()
	var tous: Array = batiment.obstacles.duplicate()
	tous.append_array(quartier.obstacles)
	tous.append(Rect2(PILE.x - 0.66, PILE.z - 0.58, 1.32, 1.16))
	for id in Partie.d.get("meubles", {}):
		if Donnees.modele(Partie.place(id)[0]) not in ["tapis", "art", "tele"]:
			tous.append_array(emprise(id))
	for r in tous:
		# Les murs sont fins : on garde un peu plus d'espace autour pour ne jamais les traverser
		var mx := MARGE_MUR if r.size.x < 0.35 else MARGE_MEUBLE
		var mz := MARGE_MUR if r.size.y < 0.35 else MARGE_MEUBLE
		for x in range(int(ceil((r.position.x - mx) / PAS - 0.5)), int(floor((r.end.x + mx) / PAS - 0.5)) + 1):
			for z in range(int(ceil((r.position.y - mz) / PAS - 0.5)), int(floor((r.end.y + mz) / PAS - 0.5)) + 1):
				if _grille.is_in_boundsv(Vector2i(x, z)):
					_grille.set_point_solid(Vector2i(x, z), true)


func libre(c: Vector2i) -> bool:
	return _grille.is_in_boundsv(c) and not _grille.is_point_solid(c)


func _case_libre(p: Vector3, vers: Vector3) -> Vector2i:
	var c := _case(p)
	if libre(c):
		return c
	var ici := Batiment.salle_en(p.x, p.z)
	for r in [9, 18]:           # la case libre la plus proche, en restant dans la même pièce
		var mieux := c
		var note := 1e9
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var q := c + Vector2i(dx, dz)
				var w := Vector3((q.x + 0.5) * PAS, 0, (q.y + 0.5) * PAS)
				if libre(q) and Batiment.salle_en(w.x, w.z) == ici:
					var n := Vector2(dx, dz).length() + 0.02 * w.distance_to(vers)
					if n < note:
						note = n
						mieux = q
		if mieux != c:
			return mieux
	return c


## Un recoin d'où l'on ne peut pas sortir : personne n'ira plus. Renvoie faux si c'est un vrai passage.
func _boucher(c: Vector2i) -> bool:
	if not libre(c):
		return false
	var vus := {c: true}
	var l := [c]
	while l.size() > 0:
		var q: Vector2i = l.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var w: Vector2i = q + d
			if libre(w) and not vus.has(w):
				vus[w] = true
				l.append(w)
		if vus.size() > 600:
			return false
	for q in vus:
		_grille.set_point_solid(q, true)
	return true


## Liste des points à suivre pour aller de "a" à "b" sans traverser les murs ni les meubles.
func chemin(a: Vector3, b: Vector3) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var ids := _grille.get_id_path(_case_libre(a, b), _case_libre(b, a))
	for i in 8:                  # pas de route : l'une des deux cases est dans un recoin fermé, entre un meuble et un mur
		if ids.size() > 0 or not (_boucher(_case_libre(b, a)) or _boucher(_case_libre(a, b))):
			break
		ids = _grille.get_id_path(_case_libre(a, b), _case_libre(b, a))
	if ids.size() > 0:
		var i := 0
		while i < ids.size() - 1:
			var j := mini(i + 48, ids.size() - 1)
			while j > i + 1 and not _vue_libre(ids[i], ids[j]):
				j -= 1
			i = j
			pts.append(Vector3((ids[i].x + 0.5) * PAS, 0, (ids[i].y + 0.5) * PAS))
		if pts.size() > 0 and not _ligne_libre(a, pts[0]):     # on sort d'abord de derrière le meuble
			pts.insert(0, Vector3((ids[0].x + 0.5) * PAS, 0, (ids[0].y + 0.5) * PAS))
	pts.append(b)
	return pts


func _ligne_libre(a: Vector3, b: Vector3) -> bool:
	var n := int(a.distance_to(b) / 0.2) + 1
	for i in n + 1:
		if not libre(_case(a.lerp(b, float(i) / n))):
			return false
	return true


func _vue_libre(a: Vector2i, b: Vector2i) -> bool:
	var n := maxi(absi(b.x - a.x), absi(b.y - a.y)) * 5
	for i in range(1, n):
		var q := Vector2(a) + Vector2(0.5, 0.5) + Vector2(b - a) * float(i) / n
		if _grille.is_point_solid(Vector2i(int(floor(q.x)), int(floor(q.y)))):
			return false
	return true


func hauteur(x: float, z: float) -> float:
	return 0.0 if Batiment.dedans(x, z) else RUE + Quartier.marches(x, z)


## Deux personnes ne se traversent pas : celle qui marche s'écarte un peu sur sa droite.
func ecarter(p: Personnage, delta: float) -> void:
	var sens := Vector3(sin(p._regard), 0, cos(p._regard))
	var d := Vector3.ZERO
	for o in _foule:
		if o == p or not is_instance_valid(o) or not o.visible:
			continue
		var v := p.position - o.position
		v.y = 0.0
		var l := v.length()
		if l > 0.85 or l < 0.001:
			continue
		if v.dot(sens) < 0.15:           # il est devant, ou à côté
			d += Vector3(-sens.z, 0, sens.x) * (0.85 - l) * 1.5
		d += v / l * (0.85 - l)
	if d == Vector3.ZERO:
		return
	d = d.limit_length(0.9) * delta * allure * 3.2
	for e in [d, Vector3(d.x, 0, 0), Vector3(0, 0, d.z)]:
		if libre(_case(p.position + e)):
			p.position += e
			p.devie = true
			return


func lueur_en(p: Vector3) -> Vector3:
	var cle := Batiment.salle_en(p.x, p.z)
	if en_direct.has(cle):                     # les projecteurs éclairent d'abord les visages
		return _lueurs[cle] + Vector3(0.95, 0.90, 0.80) * (0.62 if en_direct[cle] and p.z < {"studio": 18.5, "emissions": 7.0, "quiz": 21.0}[cle] else 0.25)
	return _lueurs[cle]


# ---------------------------------------------------------------- Installation

## Appelé quand une partie commence, se charge ou reprend : tout est remis en place d'un coup.
func installer() -> void:
	for k in gens:
		gens[k].queue_free()
	gens = {}
	for id in _meubles:
		_meubles[id].queue_free()
	_meubles = {}
	_prises = {}
	_file = {}
	billets = []
	_vans = {}
	quartier.vider()
	_ecrans = {}
	_repas = {}
	_apparait = {}
	_passages = {}
	for id in Partie.d.meubles:
		_poser(id)
	for cle in Donnees.SALLES:
		_fondre(cle)
	for id in Partie.d.camions:            # les camions déjà en ville
		if _meubles.has(id):
			_meubles[id].hide()
	refaire_grille()
	for e in Partie.d.equipe:
		var p := _ajouter(e)
		p.placer(poste_de(e) if e.etat in ["poste", "ecrit"] else _maison())
		if e.etat == "pause":
			p.placer(_place_pause(p))
			p.etat = "pause"
		elif e.etat == "livre":
			p.placer(_chez_imprimeur(p, Partie.imprimante()))
			p.etat = "livre"
		elif e.etat == "terrain" and _meubles.has(e.van):
			_meubles[e.van].hide()
		elif e.etat == "charge":
			p.placer(_au_stock())
			p.etat = "charge"
		elif e.etat == "menage" and e.get("tache", "") != "":
			p.placer(_debout(e.tache))
			p.etat = "menage"
		elif e.etat == "entretien" and e.get("tache", "") != "":
			p.placer(_pres_de(e.tache))
			p.etat = "entretien"
	if visiteurs.is_empty():
		for i in VISITEURS + PUBLIC:
			var v := Personnage.new().creer(self, {"look": i * 37 + 5, "femme": i % 2 == 0})
			add_child(v)
			visiteurs.append(v)
		invite = Personnage.new().creer(self, {"look": 45, "femme": false})
		add_child(invite)
		for i in PASSANTS:
			var v := Personnage.new().creer(self, {"look": i * 53 + 11, "femme": i % 2 == 1})
			add_child(v)
			passants.append(v)
	invite.placer(_maison())
	for i in visiteurs.size():
		visiteurs[i].placer(_maison())
		visiteurs[i].etat = "dehors"
	for i in passants.size():
		passants[i].placer({"p": Vector3(-30.0 + i * 14.0, RUE, 58.4 + 0.35 * (i % 3))})
	var pr := Partie.programme(Partie.d.minute)
	for k in en_direct:
		en_direct[k] = pr.salle == k
	if pr.salle in ["emissions", "quiz"]:
		_remplir_studio(pr.salle, true)
	if Partie.est_ouvert() and Partie.d.minute < 1230:
		for i in 3:
			_visiteur_arrive(visiteurs[i], true)
	montrer_places("", "")


func _ajouter(e: Dictionary) -> Personnage:
	var p := Personnage.new().creer(self, e)
	p.infos = e
	add_child(p)
	gens[e.id] = p
	return p


func _maison() -> Dictionary:
	var q: Array = Quartier.METROS[0 if randf() < 0.6 else 1]      # chacun repart en métro
	return {"p": Vector3(q[0] - 1.6 * q[1], RUE, 47.0 + randf_range(-0.4, 0.4)), "dehors": true}


func _sortie(cote := -1) -> Vector3:       # en haut des marches d'une bouche de métro
	var q: Array = Quartier.METROS[cote if cote >= 0 else (0 if randf() < 0.6 else 1)]
	return Vector3(q[0] - 1.4 * q[1], RUE - 2.2, 47.0 + randf_range(-0.4, 0.4))


# ---------------------------------------------------------------- Sièges et déplacements

func _liberer(p: Personnage) -> void:
	for k in _prises.keys():
		if _prises[k] == p:
			_prises.erase(k)


## Réserve un siège libre parmi ces meubles. {} s'il n'y en a pas.
func _siege(p: Personnage, noms: Array, salle := "") -> Dictionary:
	_liberer(p)
	var l := []
	for id in Partie.d.meubles:
		if Partie.place(id)[0] in noms and (salle == "" or id.begins_with(salle + ":")):
			for q in sieges(id):
				if not _prises.has(q.p):
					l.append(q)
	if l.is_empty():
		return {}
	var q: Dictionary = l[randi() % l.size()]
	_prises[q.p] = p
	return q


func _debout(cle: String) -> Dictionary:
	var z: Rect2 = Donnees.SALLES[cle].zone.grow(-1.6)
	for i in 12:
		var p := Vector3(randf_range(z.position.x, z.end.x), 0, randf_range(z.position.y, z.end.y))
		if libre(_case(p)):
			return {"p": p, "regard": randf() * TAU, "clip": "debout"}
	return {"p": Vector3(z.get_center().x, 0, z.get_center().y), "regard": 0.0, "clip": "debout"}


func _place_pause(p: Personnage) -> Dictionary:
	var nuit: bool = p.infos.get("metier", "") == "imprimeur"      # les imprimeurs ont leur table de repos
	var q := _siege(p, ["tablerepos"] if nuit else ["tablecafe"])
	if q.is_empty() and not nuit:
		q = _siege(p, ["canape"], "pause")
	if q.is_empty():
		q = _debout("imprimerie" if nuit else "pause")
		q.clip = "boit"
	if q.clip == "assis":
		q.clip = "boit_assis"
	return q


## Devant la machine à qui le reporter donne son travail.
func _chez_imprimeur(p: Personnage, vers: String) -> Dictionary:
	if vers == "":
		return _debout("imprimerie")
	var q := point(vers, Vector3(0.75, 0, 1.25), 180.0)
	if not libre(_case(q.p)):
		q = point(vers, Vector3(-1.3, 0, 1.25), 180.0)
	q.clip = "donne"
	return q


## Devant la palette de journaux, pour y prendre un paquet.
func _au_stock() -> Dictionary:
	return {"p": PILE + Vector3(randf_range(-0.35, 0.35), 0, 1.0), "regard": PI, "clip": "charge"}


## Derrière le camion que l'on charge.
func _au_camion(rang: int) -> Dictionary:
	var l: Array = _meubles.keys().filter(func(k): return k.begins_with("parking:") and Partie.place(k)[0] == "camion" and _meubles[k].visible)
	if l.is_empty():
		return _au_stock()
	var id: String = l[rang % l.size()]
	var arriere: float = Objets.boite(objet(id, Partie.niveau(id))).position.x
	var q := point(id, Vector3(arriere - 0.45, 0, 0.25 - 0.5 * (rang % 2)), 90.0)
	q.clip = "donne"
	return q


## À côté d'une caméra ou d'un projecteur, pour l'entretenir.
func _pres_de(id: String) -> Dictionary:
	for v in [[Vector3(0, 0, 0.95), 180.0], [Vector3(0.95, 0, 0), -90.0], [Vector3(-0.95, 0, 0), 90.0], [Vector3(0, 0, -0.95), 0.0], [Vector3(0, 0, 1.3), 180.0]]:
		var q := point(id, v[0], v[1])
		if libre(_case(q.p)):
			q.clip = "charge"
			return q
	var q := point(id, Vector3(0, 0, 1.2), 180.0)
	q.clip = "charge"
	return q


func _envoyer(id: int, but: Dictionary, etat := "") -> void:
	if gens.has(id):
		var p: Personnage = gens[id]
		if etat not in ["flane", "pause"]:
			_liberer(p)
		if etat != "charge":
			p.porter_paquet(false)
		p.etat = etat
		p.aller(but)


func _au_poste(id: int, porte := false) -> void:
	var e = Partie.employe(id)
	if e != null and gens.has(id):
		var q := poste_de(e)
		q.porte = porte
		_envoyer(id, q)


func _plus_tard(s: float, f: Callable) -> void:
	var t := create_tween()
	t.tween_interval(s / maxf(allure, 0.5))
	t.tween_callback(f)


# ---------------------------------------------------------------- Ce qui se passe dans la partie

func _sur_evenement(nom: String, i: Dictionary) -> void:
	match nom:
		"matin":
			var n := 0
			for e in Partie.d.equipe:
				if e.etat in ["poste", "pause"] and gens.has(e.id) and gens[e.id].dehors:
					_plus_tard(0.8 * n, _arriver.bind(e.id))
					n += 1
		"soir":
			for k in en_direct:
				en_direct[k] = false
			var n := 0
			for id in gens:
				var e = Partie.employe(id)
				if not gens[id].dehors and (e == null or e.etat == "maison"):      # l'imprimerie et le ménage restent
					_plus_tard(0.4 * n, _envoyer.bind(id, _maison(), "part"))
					n += 1
			for v in visiteurs:
				_faire_partir(v)
			if not invite.dehors:
				invite.aller(_maison())
			for id in _meubles:          # aucun véhicule ne reste dehors
				if Partie.place(id)[0] == "camionnette" and not _meubles[id].visible:
					_van_rentre(id, func(): pass)
		"poste", "pause": _arriver(i.id)
		"charge":                        # 5h30 : on porte les paquets au camion
			if gens.has(i.id):
				_envoyer(i.id, _au_stock(), "charge")
		"menage":                        # à la descente, le ménage va de salle en salle
			if gens.has(i.id):
				if gens[i.id].dehors:
					gens[i.id].position = _sortie()
				var q := _debout(i.vers)
				q.clip = "menage"
				gens[i.id].set_meta("reste", randf_range(3.5, 5.5))
				_envoyer(i.id, q, "menage")
		"entretien":
			if gens.has(i.id):
				_envoyer(i.id, _pres_de(i.vers), "entretien")
		"camion_part":
			if _meubles.has(i.id):
				_van_part(i.id)
		"camion_rentre":                 # il revient avec l'argent des journaux
			if _meubles.has(i.id):
				_van_rentre(i.id, func(): argent(lieu(i.id)[0] + Vector3(0, 3.4, 0), i.gain))
		"envoi":                         # le reporter arrive, prend un véhicule et s'en va
			if gens.has(i.id):
				var p: Personnage = gens[i.id]
				p.position = _sortie(1)
				if i.van != "" and _meubles.has(i.van):
					_envoyer(i.id, {"p": point(i.van, Vector3(-0.4, 0, 1.6)).p, "dehors": true}, "van:" + i.van.get_slice(":", 1))
				else:
					var q := _maison()
					q.p = Vector3(Quartier.METROS[0][0] - 1.6, RUE, 47.0)
					_envoyer(i.id, q, "part")
		"retour":
			if gens.has(i.id):
				if i.van != "" and _meubles.has(i.van):
					_van_rentre(i.van, _descend.bind(i.id, i.van))
				else:
					gens[i.id].position = _sortie()
					_au_poste(i.id, true)
		"livre":                         # il porte ses feuilles à l'imprimerie
			if gens.has(i.id):
				var p: Personnage = gens[i.id]
				if p.dehors:
					p.position = _sortie()
				var q := _chez_imprimeur(p, i.vers)
				q.porte = true
				_envoyer(i.id, q, "livre")
				_imprimeur_accueille(i.vers)
		"fini":
			if gens.has(i.id) and not gens[i.id].dehors:
				_envoyer(i.id, _maison(), "part")
		"embauche":
			var e = Partie.employe(i.id)
			_ajouter(e).placer(_maison())
			if e.etat in ["poste", "pause"]:
				_arriver(i.id)
		"depart":
			if gens.has(i.id):
				var p: Personnage = gens[i.id]
				_liberer(p)
				gens.erase(i.id)
				if p.dehors:
					p.queue_free()
				else:
					p.aller(_maison())
					p.arrive.connect(p.queue_free)
		"meuble": _apparition(i.id)
		"rang":
			_confettis(Vector3(14.5, 0, 46), Vector2(14, 6))
		"conference": _reunion()
		"jt_debut":
			en_direct.studio = true
			if i.invite != "":
				invite.position = Vector3(14.5, 0, 43)
				var q := {}
				for id in Partie.d.meubles:
					if Partie.place(id)[0] == "salon":
						q = sieges(id)[0]
				if q.is_empty():
					q = {"p": Vector3(11.6, 0, 16.0), "regard": -0.6}
				q.clip = "parle_assis" if q.has("clip") else "parle"
				invite.aller(q)
		"emission":
			for k in ["emissions", "quiz"]:
				en_direct[k] = i.salle == k
			if i.salle in ["emissions", "quiz"]:
				_remplir_studio(i.salle)
		"emission_fin":
			en_direct.emissions = false
			en_direct.quiz = false
			_vider_studio()
			if i.salle != "":
				_annonce(i.salle + ":0", i.audience)
		"jt_fin":
			en_direct.studio = false
			if not invite.dehors:
				invite.aller(_maison())
			_annonce("studio:0", i.audience)
		"client": _client_servi()
		"heure":                         # l'argent de l'heure sort des salles qui l'ont gagné
			var ou := {"Publicité": "studio:0", "Petites annonces": "accueil:0", "Distributeurs": "pause:0", "Site et abonnés": "archives:3", "Sponsors": "studio:1"}
			for k in i.detail:
				if ou.has(k) and i.detail[k] >= 50.0:
					argent(lieu(ou[k])[0] + Vector3(0, 2.4, 0), i.detail[k])
		"marche_paye":
			argent(lieu("redaction:0")[0] + Vector3(0, 2.4, 0), i.montant)


## Il sort du métro et rejoint sa place : en salle de pause (petit déjeuner) ou à son poste.
func _arriver(id: int) -> void:
	var e = Partie.employe(id)
	if e == null or not gens.has(id) or e.etat not in ["poste", "pause"]:
		return
	if gens[id].dehors:
		gens[id].position = _sortie()
	if e.etat == "pause":
		_en_pause(id)
	else:
		_au_poste(id)


## Un imprimeur au repos se lève pour prendre les feuilles du reporter, puis retourne s'asseoir.
func _imprimeur_accueille(vers: String) -> void:
	for tour in 2:                     # d'abord celui de cette machine, sinon un collègue
		for e in Partie.d.equipe:
			if e.metier == "imprimeur" and e.etat == "pause" and gens.has(e.id) and gens[e.id].etat == "pause" and (tour == 1 or e.poste == vers):
				gens[e.id].set_meta("reste", 9.0)
				var q := poste_de(e)
				if vers != "" and e.poste != vers:
					q = point(vers, Vector3(-0.35, 0, 1.0), 180.0)
					q.clip = "charge"
				_envoyer(e.id, q, "flane")
				return


func _en_pause(id: int) -> void:
	if gens.has(id):
		_envoyer(id, _place_pause(gens[id]), "pause")


func _annonce(id: String, audience: float) -> void:
	billets.append({"p": lieu(id)[0] + Vector3(0, 2.6, 0), "texte": "%s téléspectateurs" % Donnees.nombre(audience), "t": 0.0, "couleur": Color("ffd75e")})


func argent(p: Vector3, montant: float) -> void:
	billets.append({"p": p, "texte": "+" + Donnees.francs(roundf(montant)), "t": 0.0, "couleur": Color("8dff9d")})


## Conférence de rédaction de 8h30 : tout le monde autour de la table.
func _reunion() -> void:
	if not Partie.d.meubles.has("reunion:0"):
		return
	for e in Partie.d.equipe:
		if e.metier in ["redacteur", "commercial", "realisateur", "comptable", "cm"] and e.etat == "poste" and gens.has(e.id) and gens[e.id].etat == "":
			var q := _siege(gens[e.id], ["table"])
			if q.is_empty():
				return
			q = q.duplicate()
			q.clip = ["parle_assis", "assis", "tape"][randi() % 3]
			gens[e.id].set_meta("reste", 11.0)
			_envoyer(e.id, q, "flane")


# ---------------------------------------------------------------- Construire : aperçu vert, puis apparition

## Montre les places vides d'une salle ouverte, et le meuble choisi en vert vif.
func montrer_places(cle: String, id: String) -> void:
	for k in _fantomes:
		_fantomes[k].queue_free()
	_fantomes = {}
	if _cadre:
		_cadre.queue_free()
		_cadre = null
	apercu = cle
	choisi = id
	if cle == "":
		return
	for i in Donnees.SALLES[cle].places.size():
		var q := "%s:%d" % [cle, i]
		if Partie.niveau(q) == 0:
			var l := lieu(q)
			_fantomes[q] = Objets.poser(objet(q, 1), self, _mat_choisi if q == id else _mat_fantome, l[0], l[1], false, K)
	if id != "":            # un cadre lumineux au sol autour de la place choisie
		var m := Maquette.new()
		var r: Rect2 = emprise(id)[0]
		for k in emprise(id):
			r = r.merge(k)
		r = r.grow(0.32)
		var y: float = lieu(id)[0].y + 0.03
		for c in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			var s := Vector2(1 if c.x == r.position.x else -1, 1 if c.y == r.position.y else -1)
			var t := minf(0.7, minf(r.size.x, r.size.y) * 0.4)
			m.boite(Vector3(c.x + s.x * t / 2.0, y, c.y), Vector3(t, 0.03, 0.09), Color("35e07a"), 0.0, 1.0)
			m.boite(Vector3(c.x, y, c.y + s.y * t / 2.0), Vector3(0.09, 0.03, t), Color("35e07a"), 0.0, 1.0)
		_cadre = m.poser(self, Maquette.matiere(Maquette.CODE_BRILLE), false)


## Le meuble acheté apparaît : éclair blanc, petit rebond, nuage de poussière.
func _apparition(id: String) -> void:
	if _fantomes.has(id):
		_fantomes[id].queue_free()
		_fantomes.erase(id)
	var o := _poser(id)
	var cle := id.get_slice(":", 0)
	_apparait[id] = true
	_fondre(cle)
	var mat := Objets.matiere()
	mat.set_shader_parameter("lueur", _lueurs[cle])
	mat.set_shader_parameter("blanc", 1.0)
	o.material_override = mat
	o.scale = Vector3.ONE * K * 0.55
	var t := create_tween()
	t.tween_property(o, "scale", Vector3.ONE * K * 1.12, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(o, "scale", Vector3.ONE * K, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_method(func(v): mat.set_shader_parameter("blanc", v), 1.0, 0.0, 0.5)
	t.tween_callback(func():
		if is_instance_valid(o) and _meubles.get(id) == o:
			o.material_override = _matieres[cle]
			_apparait.erase(id)
			_fondre(cle))
	var b := Objets.boite(objet(id, Partie.niveau(id)))
	_poussiere(lieu(id)[0], maxf(b.size.x, b.size.z) * 0.5 * K)
	_repas.erase(id)
	refaire_grille()
	for e in Partie.d.equipe:      # le siège a pu bouger un peu
		if e.poste == id and gens.has(e.id) and not gens[e.id].occupe() and gens[e.id].etat == "" and gens[e.id].visible:
			gens[e.id].placer(poste_de(e))


func _poussiere(p: Vector3, r: float) -> void:
	var c := CPUParticles3D.new()
	c.position = p + Vector3(0, 0.25, 0)
	c.one_shot = true
	c.amount = 22
	c.lifetime = 0.75
	c.explosiveness = 0.95
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	c.emission_sphere_radius = r * 0.7
	c.direction = Vector3.UP
	c.spread = 85.0
	c.initial_velocity_min = 0.8
	c.initial_velocity_max = 2.0
	c.gravity = Vector3(0, 0.6, 0)
	c.damping_min = 1.5
	c.damping_max = 2.5
	c.scale_amount_min = 0.6
	c.scale_amount_max = 1.3
	var k := Curve.new()
	k.add_point(Vector2(0, 0.35))
	k.add_point(Vector2(0.25, 1.0))
	k.add_point(Vector2(1, 0.0))
	c.scale_amount_curve = k
	var s := SphereMesh.new()
	s.radius = 0.26
	s.height = 0.52
	s.radial_segments = 10
	s.rings = 5
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("f6f3ec")
	s.material = mat
	c.mesh = s
	c.emitting = true
	add_child(c)
	get_tree().create_timer(1.4).timeout.connect(c.queue_free)


func _confettis(c: Vector3, t: Vector2) -> void:
	var p := CPUParticles3D.new()
	p.position = c + Vector3(0, 4.5, 0)
	p.one_shot = true
	p.amount = 90
	p.lifetime = 2.2
	p.explosiveness = 0.9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(t.x * 0.4, 0.4, t.y * 0.4)
	p.gravity = Vector3(0, -2.6, 0)
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.8
	var q := BoxMesh.new()
	q.size = Vector3(0.2, 0.2, 0.03)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	q.material = mat
	p.mesh = q
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.33, 0.66, 1.0])
	g.colors = PackedColorArray([Color("ff7a1a"), Color("ffc93c"), Color("2f6fd6"), Color("3cc46a")])
	p.color_initial_ramp = g
	p.emitting = true
	add_child(p)
	get_tree().create_timer(2.8).timeout.connect(p.queue_free)


# ---------------------------------------------------------------- Visiteurs et public

func _faire_partir(v: Personnage) -> void:
	if v.etat in ["dehors", "part"]:
		return
	_liberer(v)
	for k in _file.keys():
		if _file[k] == v:
			_file.erase(k)
	v.etat = "part"
	v.aller(_maison())


func _visiteur_arrive(v: Personnage, vite := false) -> void:
	var q := _siege(v, ["sieges"])
	if q.is_empty():
		q = _debout("accueil")
	v.etat = "attend"
	if vite:
		v.placer(q)
	else:
		v.position = _sortie()
		v.aller(q)


func _client_servi() -> void:
	for k in _file:
		var v: Personnage = _file[k]
		if not v.occupe():
			_faire_partir(v)
			return


func _vie_accueil(delta: float) -> void:
	for v in visiteurs:
		if v.etat == "part" and v.dehors:
			v.etat = "dehors"
	var m: int = Partie.d.minute
	if m < 440 or m > 1235:
		if m > 1235:
			for v in visiteurs:
				if v.etat in ["attend", "guichet"]:
					_faire_partir(v)
		return
	for e in Partie.d.equipe:       # un guichet libre appelle quelqu'un
		if e.metier == "hote" and not _file.has(e.poste) and gens.has(e.id) and not gens[e.id].occupe() and gens[e.id].etat == "":
			for v in visiteurs:
				if v.etat == "attend" and not v.occupe():
					_liberer(v)
					_file[e.poste] = v
					v.etat = "guichet"
					var q := point(e.poste, Vector3(0.1, 0, -1.05), 0.0)
					q.clip = "parle"
					v.aller(q)
					break
	_prochain -= delta * allure
	if _prochain <= 0.0:
		_prochain = randf_range(7.0, 14.0)
		var n := 0
		for v in visiteurs:
			if v.etat in ["attend", "guichet"]:
				n += 1
		if n < mini(2 + int(Partie.d.rep / 14.0), VISITEURS):
			for i in VISITEURS:
				if visiteurs[i].etat == "dehors":
					_visiteur_arrive(visiteurs[i])
					break


## Les invités s'assoient à la table des débats (ou derrière leur pupitre), le public dans les gradins.
func _remplir_studio(salle: String, vite := false) -> void:
	for i in range(VISITEURS, visiteurs.size()):
		var v := visiteurs[i]
		if v.etat == "dehors":
			var invites := i < VISITEURS + 4
			var q := _siege(v, [{"emissions": "debat", "quiz": "quiz"}[salle] if invites else {"emissions": "gradin", "quiz": "gradin_q"}[salle]])
			if q.is_empty():
				if invites:
					continue
				return
			v.etat = "invite" if invites else "public"
			if vite:
				v.placer(q)
			else:
				v.position = Vector3(randf_range(14, 15), 0, randf_range(30, 44))
				v.aller(q)


func _vider_studio() -> void:
	for v in visiteurs:
		if v.etat in ["public", "invite"]:
			_faire_partir(v)


# ---------------------------------------------------------------- La vie de bureau

func _vie_de_bureau(delta: float) -> void:
	_flanerie -= delta * allure
	var balade := 0
	for id in gens:
		var p: Personnage = gens[id]
		if p.etat == "flane":
			balade += 1
			if not p.occupe():
				p.set_meta("reste", p.get_meta("reste", 0.0) - delta * allure)
				if p.get_meta("reste") <= 0.0:
					if p.infos.etat == "pause":
						_en_pause(id)
					else:
						_au_poste(id, randf() < 0.3)
		elif p.etat in ["charge", "menage", "entretien"]:
			_nuit(id, p, delta)
		elif p.etat in ["", "pause"] and not p.occupe() and p.visible:
			_geste(p)
	for v in visiteurs:
		if v.occupe():
			continue
		if v.etat == "invite" and en_direct.quiz:      # le candidat répond, les autres réfléchissent ou applaudissent
			var tour := int(_temps / 7.0) % 4
			v.jouer("parle" if tour == visiteurs.find(v) % 4 else ("applaudit" if tour == 3 and fmod(_temps, 7.0) < 3.0 else "debout"))
		elif v.etat == "invite":              # au débat, chacun parle à son tour
			v.jouer("parle_assis" if int(_temps / 9.0) % 4 == visiteurs.find(v) % 4 else "ecoute")
		elif v.etat == "public":
			v.jouer("applaudit" if fmod(_temps, 26.0) < 3.2 else "assis")
	if not Partie.est_ouvert() or _flanerie > 0.0 or gens.is_empty() or balade > 2 + gens.size() / 6.0:
		return
	_flanerie = randf_range(3.0, 8.0)
	var id = gens.keys()[randi() % gens.size()]
	var p: Personnage = gens[id]
	var e: Dictionary = p.infos
	if p.occupe() or not p.visible:
		return
	if e.etat == "pause" and p.etat == "pause":      # il va se servir à la cuisine ou au distributeur
		var l: Array = Partie.d.meubles.keys().filter(func(k): return k.begins_with("pause:") and Donnees.modele(Partie.place(k)[0]) in ["cuisine", "distrib"])
		if l.size() > 0 and e.metier in Partie.STUDIO:
			var b := point(l[randi() % l.size()], Vector3(randf_range(-0.5, 0.5), 0, 0.95), 180.0)
			if libre(_case(b.p)):
				b.clip = "boit"
				p.set_meta("reste", randf_range(5.0, 9.0))
				_envoyer(id, b, "flane")
		return
	if p.etat != "" or e.etat != "poste" or e.metier in Partie.STUDIO:
		return
	if e.metier == "realisateur" and (_en_direct() or Partie.programme(Partie.d.minute + 20).salle != ""):
		return
	var q := {}
	if e.metier == "agent":            # une ronde de ménage
		var l: Array = Donnees.SALLES.keys().filter(func(s): return s != "parking" and not en_direct.get(s, false))
		q = _debout(l[randi() % l.size()])
		q.clip = "menage"
		p.set_meta("reste", 7.0)
	elif e.metier == "hote":
		return
	else:
		var choix := []
		for k in Partie.d.meubles:
			var m: String = Donnees.modele(Partie.place(k)[0])
			if m in ["cuisine", "distrib"]:
				choix.append([k, Vector3(randf_range(-0.5, 0.5), 0, 0.95), "boit"])
			elif m in ["etagere", "tableau"]:
				choix.append([k, Vector3(randf_range(-0.6, 0.6), 0, 0.95), "lit"])
			elif m in ["bureau", "montage", "console"] and k != e.poste:
				choix.append([k, Vector3(1.0, 0, 1.0), "parle"])
			elif m == "serveur" and e.metier == "technicien":
				choix.append([k, Vector3(0, 0, 0.9), "lit"])
				choix.append([k, Vector3(0, 0, 0.9), "lit"])
		if choix.is_empty():
			return
		var c: Array = choix[randi() % choix.size()]
		q = point(c[0], c[1], 180.0)
		if not libre(_case(q.p)):
			return
		q.clip = c[2]
		p.set_meta("reste", randf_range(4.0, 8.0))
	q.porte = e.metier != "agent" and randf() < 0.35
	_envoyer(id, q, "flane")


func _en_direct() -> bool:
	return en_direct.studio or en_direct.emissions or en_direct.quiz


## Le travail du soir et de la nuit : porter les paquets, passer le balai, régler les caméras.
func _nuit(id: int, p: Personnage, delta: float) -> void:
	if p.occupe():
		return
	p.set_meta("reste", p.get_meta("reste", 0.0) - delta * allure)
	if p.get_meta("reste") > 0.0:
		return
	var e: Dictionary = p.infos
	match p.etat:
		"charge":
			if e.etat != "charge":
				return
			if p.paquet:                   # le paquet est dans le camion, on retourne à la palette
				p.porter_paquet(false)
				p.set_meta("reste", 0.8)
				_envoyer(id, _au_stock(), "charge")
			else:
				p.porter_paquet(true)
				p.set_meta("reste", 0.8)
				var q := _au_camion(id)
				q.porte = true
				_envoyer(id, q, "charge")
		"menage":
			var q := _debout(e.get("tache", "accueil") if e.get("tache", "") != "" else "accueil")
			q.clip = "menage"
			p.set_meta("reste", randf_range(3.5, 5.5))
			_envoyer(id, q, "menage")
		"entretien":
			p.set_meta("reste", 3.0)
			p.jouer("lit" if p.clip == "charge" else "charge")


## Le geste de chacun à son poste, selon ce qui se passe.
func _geste(p: Personnage) -> void:
	var e: Dictionary = p.infos
	if p.etat == "pause":
		if p.clip in ["boit_assis", "parle_assis", "assis"]:
			p.jouer(["boit_assis", "parle_assis", "boit_assis", "assis"][int(_temps / 11.0 + e.id * 1.7) % 4])
		return
	var direct: bool = en_direct.get(e.poste.get_slice(":", 0), false)
	match e.metier:
		"journaliste":            # à deux, ils parlent chacun leur tour
			var voisins: Array = Partie.d.equipe.filter(func(x): return x.poste == e.poste and x.etat == "poste")
			var parle: bool = int(_temps / 13.0) % maxi(1, voisins.size()) == voisins.find(e)
			if e.poste.begins_with("quiz"):
				p.jouer("parle" if direct and fmod(_temps, 7.0) < 4.5 else "debout")
			else:
				p.jouer(("presente" if parle else "ecoute") if direct else "tape")
		"cameraman": p.jouer("filme" if direct else "debout")
		"hote": p.jouer("parle_assis" if _file.has(e.poste) and not _file[e.poste].occupe() else "tape")
		"reporter":
			if e.etat == "ecrit":
				p.jouer("tape")
		"redacteur", "commercial": p.jouer("parle_assis" if fmod(_temps + e.id * 5.1, 14.0) < 7.0 else "tape")


## Pendant le direct, chaque caméra pivote doucement, et son caméraman tourne avec elle.
func _panoramique() -> void:
	for e in Partie.d.equipe:
		if e.metier != "cameraman" or not gens.has(e.id) or not _meubles.has(e.poste):
			continue
		var p: Personnage = gens[e.id]
		var a := 0.0
		if en_direct.get(e.poste.get_slice(":", 0), false) and p.etat == "" and not p.occupe() and p.visible and e.etat == "poste":
			a = 8.0 * sin(_temps * 0.5 + e.id * 2.1)
			var q := poste_de(e)
			var o: Vector3 = lieu(e.poste)[0]
			p.position = o + Basis(Vector3.UP, deg_to_rad(a)) * (q.p - o)
			p._regard = q.regard + deg_to_rad(a)
		var c: MeshInstance3D = _meubles[e.poste]
		c.rotation.y = lerp_angle(c.rotation.y, deg_to_rad(lieu(e.poste)[1] + a), 0.12)


## Les tables des repas sont toujours là, et servies aux bonnes heures : petit déjeuner jusqu'à 10h30, midi, puis le soir.
func _servir() -> void:
	var m: int = Partie.d.minute
	var quoi := 0 if m >= Donnees.OUVERTURE and m < 630 else (1 if (m >= 720 and m < 840) or (m >= 1140 and m < 1260) else -1)
	for id in _meubles:
		if Partie.place(id)[0] in ["tablecafe", "tablerepos"]:
			if not _repas.has(id) or not is_instance_valid(_repas[id][0]):
				var mat: ShaderMaterial = _matieres[id.get_slice(":", 0)]
				_repas[id] = [Objets.poser("fixe_dejeuner", _meubles[id], mat, Vector3(0, 0.748, 0), 30.0, false), Objets.poser("fixe_repas", _meubles[id], mat, Vector3(0, 0.748, 0), 10.0, false)]
			for k in 2:
				_repas[id][k].visible = quoi == k and (k == 1 or id.begins_with("pause:"))


## Les paquets de journaux s'entassent pendant la nuit, puis partent dans le camion.
func _empiler() -> void:
	var m: int = Partie.d.minute
	var n := 0
	if Partie.d.tirage > 0:
		n = clampi(ceili(5.0 * Partie.d.imprimes / float(Partie.d.tirage)), 0, 5)
		if m >= Donnees.IMPRIMEURS.chargement and m < Donnees.IMPRIMEURS.depart:
			n = clampi(ceili(5.0 * (Donnees.IMPRIMEURS.depart - m) / float(Donnees.IMPRIMEURS.depart - Donnees.IMPRIMEURS.chargement)), 0, 5)
	if n != _pile_n:
		_pile_n = n
		_pile.mesh = Objets.maille("fixe_pile%d" % n)
	_allumees = {}
	for e in Partie.d.equipe:              # la lumière reste allumée là où l'on travaille
		if e.etat in ["menage", "entretien"] and e.get("tache", "") != "":
			_allumees[e.tache.get_slice(":", 0)] = true
		elif e.metier == "imprimeur" and e.etat != "maison":
			_allumees["imprimerie"] = true


## Barres au-dessus des têtes : le vrai avancement quand il existe, sinon le travail en cours.
func _barres() -> void:
	var t := Partie.temps() + Partie._reste
	for id in gens:
		var p: Personnage = gens[id]
		var e: Dictionary = p.infos
		p.barre = -1.0
		if p.dehors or p.occupe() or p.etat not in ["", "livre", "menage", "entretien"]:
			continue
		if p.etat in ["menage", "entretien"]:
			var duree := float(Donnees.DUREE_MENAGE if p.etat == "menage" else Donnees.DUREE_ENTRETIEN)
			p.barre = clampf(1.0 - (e.fin - t) / duree, 0.02, 1.0)
			continue
		if e.metier == "reporter":
			if e.etat in ["ecrit", "livre"]:
				p.barre = clampf((t - e.debut) / maxf(1.0, e.fin - e.debut), 0.02, 1.0)
		elif e.metier in ["journaliste", "cameraman", "realisateur"]:
			var pr := Partie.programme(Partie.d.minute)
			if pr.fin > 0 and _en_direct():
				p.barre = clampf((Partie.d.minute + Partie._reste - pr.debut) / (pr.fin - pr.debut), 0.0, 1.0)
		elif e.metier == "hote":
			if _file.has(e.poste) and not _file[e.poste].occupe():
				p.barre = fposmod(Partie.d.clients, 1.0)
		elif e.metier != "agent":
			p.barre = fposmod(_temps / 9.0 + id * 0.17, 1.0)


# ---------------------------------------------------------------- Véhicules de reportage

func _van_tween(id: String) -> Tween:
	if _vans.has(id) and _vans[id]:
		_vans[id].kill()
	_vans[id] = create_tween()
	return _vans[id]


## Personne sur le trottoir, devant la sortie du parking ?
func _trottoir_libre(x: float) -> bool:
	for p in _foule + passants:
		if is_instance_valid(p) and absf(p.position.x - x) < 2.3 and p.position.z > 44.0 and p.position.z < 50.5:
			return false
	return true


## Un piéton s'arrête devant un véhicule qui traverse le trottoir.
func doit_attendre(p: Personnage) -> bool:
	if _passages.is_empty() or p.position.z < 44.0 or p.position.z > 50.5:
		return false
	for k in _passages:
		var d: float = _passages[k] - p.position.x
		if absf(d) > 1.9 and absf(d) < 3.6 and d * sin(p._regard) > 0.0:
			return true
	return false


## Il attend à sa place que la rue et le trottoir soient libres, puis part d'un seul mouvement : il ne bloque personne.
func _van_part(id: String) -> void:
	var o: Node3D = _meubles[id]
	var p: Vector3 = lieu(id)[0]
	_van_tween(id).kill()
	o.position = p
	o.show()
	quartier.engager(o, p.x, func():
		_passages[id] = p.x
		o.position.x = p.x
		var t := _van_tween(id)
		t.tween_method(_sortir.bind(o, p), 0.0, 1.0, 1.9 / maxf(allure, 0.5)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_callback(func(): _passages.erase(id)), o.hide, INF, _trottoir_libre.bind(p.x), 1.9)


## De la place de parking (k = 0) à la rue (k = 1) : tout droit, puis un virage à gauche.
func _sortir(k: float, o: Node3D, p: Vector3) -> void:
	if not is_instance_valid(o):
		return
	var droit := 48.0 - p.z
	var d := k * (droit + 5.0)
	if d < droit:
		o.position = Vector3(p.x, p.y, p.z + d)
		o.rotation.y = -PI / 2
	else:
		var a := (d - droit) / 5.0 * PI / 2
		o.position = Vector3(p.x + 3.2 * (1.0 - cos(a)), p.y, 48.0 + 3.2 * sin(a))
		o.rotation.y = -PI / 2 + a


## Il arrive par la rue, se gare en marche arrière, et le reporter descend.
func _van_rentre(id: String, descend: Callable) -> void:
	var o: Node3D = _meubles[id]
	var p: Vector3 = lieu(id)[0]
	_van_tween(id).kill()
	o.hide()
	o.rotation.y = 0.0
	o.position = Vector3(p.x - 38.0, p.y, 51.2)
	var numero := o.get_instance_id()
	quartier.engager(o, p.x - 38.0, func(): pass, func():
		var garee := instance_from_id(numero) as Node3D
		if garee == null:                           # remplacé par un neuf pendant le trajet
			_passages.erase(id)
			descend.call()
			return
		var t := _van_tween(id)
		var vite := maxf(allure, 0.5)
		t.tween_method(_sortir.bind(garee, p), 1.0, 0.62, 0.75 / vite)
		t.tween_callback(quartier.quitter.bind(garee))
		t.tween_method(_sortir.bind(garee, p), 0.62, 0.0, 1.0 / vite).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_callback(func():
			_passages.erase(id)
			descend.call()), p.x + 3.2)
	quartier.approche(o, func(): _passages[id] = p.x)


func _descend(id: int, van: String) -> void:
	if not gens.has(id) or not Partie.est_ouvert() or not gens[id].dehors:
		return
	gens[id].position = point(van, Vector3(-0.4, 0, 1.6)).p
	if Partie.employe(id).etat in ["terrain", "maison"]:
		return
	if Partie.employe(id).etat == "livre" and Partie.employe(id).mission == 0:
		_sur_evenement("livre", {"id": id, "vers": Partie.imprimante()})
	else:
		_au_poste(id, true)


# ---------------------------------------------------------------- Chaque image

func _process(delta: float) -> void:
	if Partie.d.is_empty():
		_ambiance(10.0, delta)
		return
	allure = Partie.acceleration
	_ambiance((Partie.d.minute + Partie._reste) / 60.0, delta)
	for k in _projecteurs:
		_projecteurs[k].visible = en_direct[k]
	for id in _ecrans:
		var cle: String = id.get_slice(":", 0)
		if Donnees.modele(Partie.place(id)[0]) == "tele":      # les télévisions montrent la chaîne tant qu'il y a du monde
			_ecrans[id].visible = Partie.est_ouvert() or _allumees.has(cle)
		else:
			_ecrans[id].visible = en_direct.get(cle, cle == "regie" and _en_direct())
	var puls := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 260.0)
	_mat_fantome.set_shader_parameter("force", 0.16 + 0.05 * puls)
	_mat_choisi.set_shader_parameter("force", 0.62 + 0.30 * puls)
	for b in billets:
		b.t += delta
	while billets.size() > 0 and billets[0].t > 2.4:
		billets.pop_front()
	quartier.rouler(delta * allure)
	_temps += delta * allure
	_foule.clear()
	for l in [gens.values(), visiteurs, [invite]]:
		for p in l:
			if is_instance_valid(p) and not p.dehors:
				_foule.append(p)
	_fines -= delta
	if _fines < 0.0:
		_fines = 0.4
		_ombres_fines()
	_vie_accueil(delta)
	_vie_de_bureau(delta)
	_barres()
	_panoramique()
	_servir()
	_empiler()
	for p in passants:            # des gens se promènent sur le quai
		if not p.occupe():
			p.position.y = RUE
			p._chemin = PackedVector3Array([Vector3(110.0 if p.position.x < 30.0 else -50.0, RUE, p.position.z)])
			p.jouer("marche")
	var tous: Array = gens.values()
	tous.append_array(visiteurs)
	batiment.animer(tous, delta * maxf(1.0, allure))
	for id in gens:      # un reporter arrivé à son véhicule : il démarre
		var p: Personnage = gens[id]
		if p.etat.begins_with("van:") and p.dehors:
			_van_part("parking:" + p.etat.get_slice(":", 1))
			p.etat = "parti"


# ---------------------------------------------------------------- Lumière et temps qui passe

func _lumiere() -> void:
	_soleil = DirectionalLight3D.new()
	_soleil.basis = Basis.looking_at(Vector3(0.62, -1.0, -0.42).normalized())
	_soleil.shadow_enabled = true
	_soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_soleil.directional_shadow_max_distance = 130.0
	_soleil.shadow_bias = 0.08
	_soleil.shadow_blur = 1.2
	_soleil.shadow_opacity = 0.6
	add_child(_soleil)
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)


## Cônes de lumière au-dessus du plateau, pendant le direct.
func _faisceaux_en() -> Dictionary:
	return {"studio": [Vector3(7.6, 0, 13.6), Color.WHITE], "emissions": [Vector3(55.6, 0, 2.4), Color("dcc4ff")], "quiz": [Vector3(56.2, 0, 16.4), Color("c6fff4")]}


func _faisceaux(cle: String) -> void:
	var c: Vector3 = _faisceaux_en()[cle][0]
	var m := Maquette.new()
	for x in [-3.0, 0.0, 3.0]:
		var haut := c + Vector3(x * 0.75, 5.2, 2.2)
		for i in 14:
			var a := TAU * i / 14.0
			var b := TAU * (i + 1) / 14.0
			m._tri(haut, c + Vector3(x + cos(b) * 1.5, 0.1, 1.2 + sin(b) * 1.5), c + Vector3(x + cos(a) * 1.5, 0.1, 1.2 + sin(a) * 1.5), Vector3.UP, Vector3.UP, Vector3.UP, _faisceaux_en()[cle][1], Color.BLACK, Color.BLACK)
	var mat := Maquette.matiere(Quartier.CODE_HALO)
	mat.set_shader_parameter("force", 0.32)
	_projecteurs[cle] = m.poser(self, mat, false)
	_projecteurs[cle].visible = false


## La caméra dit jusqu'où les ombres sont utiles.
func portee_ombres(m: float) -> void:
	if absf(_soleil.directional_shadow_max_distance - m) > 1.0:
		_soleil.directional_shadow_max_distance = m


## Vus de loin, les gens et les meubles n'ont plus d'ombre : on ne la verrait pas, et l'image se dessine plus vite.
func _ombres_fines() -> void:
	var oui := camera == null or camera.par_pixel < 0.135
	var v := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if oui else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for o in _fondus.values() + _meubles.values().filter(func(q): return q.layers > 0) + (_foule + passants).map(func(p): return p.corps()):
		if o.cast_shadow != v:
			o.cast_shadow = v


## Sans ombres, le jeu est plus léger pour un vieux téléphone.
func regler_ombres(oui: bool) -> void:
	_soleil.shadow_enabled = oui
	_ombres = oui and Engine.get_version_info().minor >= 2 and RenderingServer.get_rendering_device() == null


func _ambiance(h: float, delta: float) -> void:
	# heure, couleur du soleil, force du soleil, couleur d'ambiance, force d'ambiance
	var clefs := [[0.0, Color("8fa2ff"), 0.10, Color("6f7fd0"), 0.42], [5.2, Color("93a0ff"), 0.12, Color("7a86cf"), 0.44], [6.6, Color("ffc48e"), 0.60, Color("c9b8cf"), 0.52],
		[8.5, Color("fff0d2"), 0.95, Color("e2e9ff"), 0.54], [13.0, Color("fff8ea"), 1.05, Color("e8edff"), 0.56], [17.0, Color("ffe0ae"), 0.95, Color("ecdfe8"), 0.54],
		[18.6, Color("ffa066"), 0.6, Color("c0a4c4"), 0.48], [20.0, Color("8f9cff"), 0.14, Color("7a80c8"), 0.44], [24.0, Color("8fa2ff"), 0.10, Color("6f7fd0"), 0.42]]
	var a: Array = clefs[0]
	var b: Array = clefs[1]
	for i in clefs.size() - 1:
		if h >= clefs[i][0] and h <= clefs[i + 1][0]:
			a = clefs[i]
			b = clefs[i + 1]
	var t: float = (h - a[0]) / maxf(b[0] - a[0], 0.001)
	_soleil.light_color = a[1].lerp(b[1], t)
	_env.ambient_light_color = a[3].lerp(b[3], t)
	var nuit := clampf(maxf((6.6 - h) / 1.4, (h - 18.0) / 1.6), 0.0, 1.0)
	var soleil := lerpf(a[2], b[2], t)
	var ciel := lerpf(a[4], b[4], t)
	var cs := _soleil.light_color.srgb_to_linear() * soleil
	var cc := _env.ambient_light_color.srgb_to_linear() * ciel
	if _ombres:
		# Avec les ombres (Godot 4.2 et plus), le soleil est dessiné dans une deuxième passe :
		# on répartit la même lumière totale entre les deux passes.
		var total := pow(ciel + soleil * 0.79, 0.4545)
		var part := lerpf(0.58, 0.82, nuit)
		ciel = pow(total * part, 2.2)
		soleil = pow(total * (1.0 - part), 2.2) / 0.79
	_soleil.light_energy = soleil
	_env.ambient_light_energy = ciel
	_env.background_color = Color("a7a49b").lerp(Color("1d2745"), nuit)
	var ouvert := h >= 5.9 and h < 22.6
	var chaud := Vector3(1.0, 0.92, 0.78)
	var froid := Vector3(0.78, 0.88, 1.0)
	var k := 1.0 - exp(-delta * 4.0)
	for cle in _lueurs:
		if cle == "" or cle == "parking":
			_lueurs[cle] = Vector3.ONE * lerpf(0.0, 0.06, nuit)
		else:
			var f := lerpf(0.06, 0.85, nuit) if ouvert else 0.05
			if cle == "accueil" or cle == "couloir":
				f = lerpf(0.06, 0.75, nuit) if ouvert else 0.18
			if not ouvert and _allumees.has(cle):
				f = lerpf(0.06, 0.80, nuit)
			if en_direct.has(cle):
				f = maxf(f * 0.95, 0.34) + (0.42 if en_direct[cle] else 0.0)
			_lueurs[cle] = _lueurs[cle].lerp((Vector3(0.94, 0.96, 1.0) if en_direct.has(cle) else froid if cle in ["technique", "regie", "montage"] else chaud) * f, k)
		if _matieres.has(cle):
			_matieres[cle].set_shader_parameter("lueur", _lueurs[cle])
		for m in batiment.matieres.get(cle, []):
			m.set_shader_parameter("lueur", _lueurs[cle])
	quartier.nuit(nuit, _soleil.basis.z, Vector3(cs.r, cs.g, cs.b), Vector3(cc.r, cc.g, cc.b))


# ---------------------------------------------------------------- Ce que touche le doigt

func _au_sol(cam: Camera3D, ecran: Vector2, y: float) -> Vector3:
	var a := cam.project_ray_origin(ecran)
	var v := cam.project_ray_normal(ecran)
	return a + v * ((y - a.y) / v.y) if absf(v.y) > 0.001 else a


## Quelle salle se trouve sous ce point de l'écran ? "" si aucune.
func salle_sous(cam: Camera3D, ecran: Vector2) -> String:
	var p := _au_sol(cam, ecran, 0.4)
	var s := Batiment.salle_en(p.x, p.z)
	return s if Donnees.SALLES.has(s) else ""


## Quel meuble (ou place vide, si le menu de la salle est ouvert) est sous le doigt ?
func place_sous(cam: Camera3D, ecran: Vector2, cle: String) -> String:
	var p := _au_sol(cam, ecran, 0.5)
	var mieux := ""
	var note := 0.9
	for i in Donnees.SALLES[cle].places.size():
		var id := "%s:%d" % [cle, i]
		for r in emprise(id):
			var q := Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.z, r.position.y, r.end.y))
			var d := q.distance_to(Vector2(p.x, p.z)) + (0.1 if Donnees.modele(Partie.place(id)[0]) in ["plateau", "debat", "quiz"] else (0.25 if Donnees.modele(Partie.place(id)[0]) == "tapis" else 0.0))
			if d < note:
				note = d
				mieux = id
	return mieux
