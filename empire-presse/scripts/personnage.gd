class_name Personnage
extends Node3D
## Une personne : son corps, sa tenue et ses déplacements.
## Les corps et les mouvements viennent de assets/3d/gens.bin (fabriqué par outils/gens.py).
## C'est la carte graphique qui anime tout le monde, avec une seule horloge : quelqu'un d'immobile ne coûte aucun calcul au téléphone.

signal arrive

const VITESSE := 2.8
const PEAUX := ["8a5638", "5b3a29", "6b4230", "a86d48", "7a4b32", "c98f6b", "96603f", "4a2e21", "7a4b32", "d9a47c", "8a5638"]
const IRIS := ["6a3b1e", "4a2a16", "7a4a22", "5a3318", "3f6b4a"]
const CHEVEUX := ["1d130e", "17110f", "2c1a12", "3a2216", "101014", "241813", "5a3420"]
const TISSUS := ["2e86ab", "e9ecf2", "3d5a80", "c94f4f", "4f8f6f", "f2b134", "7a6fb8", "e07a4f", "5b7fa6", "d9dde4", "2f9c95", "9a4f72", "4a5364"]
const BAS := ["26324a", "3b3f4a", "4a5578", "2a2f3d", "6b6156", "35507a"]
# Tenue de chaque métier. h, f : habit homme, habits femme · a : accessoires · t : objets que les mains tiennent parfois · c, cf : couleurs (et pour les femmes)
const TENUES := {
	"journaliste": {"h": "costume", "f": ["tailleur"], "a": ["cravate"], "t": ["micro", "dossier"], "c": {"haut": "22345f", "hautF": "182747", "bas": "22345f", "cravate": "c0272d"}, "cf": {"haut": "c0394f", "hautF": "962a3d", "bas": "2a2f3d"}},
	"reporter": {"h": "chemise", "f": ["chemise"], "a": ["badge"], "t": ["micro", "carnet", "dossier"], "c": {"haut": "f4f6fa", "hautF": "dfe5ee", "bas": "26324a", "chaussures": "5a3a26"}},
	"cameraman": {"h": "gilet", "f": ["gilet"], "a": ["casquette", "badge_v"], "t": [], "c": {"haut": "33415f", "hautF": "26324a", "bas": "3b3f4a", "gilet": "ff7a1a", "giletF": "e8620a", "casquette": "1f2f52"}},      # gilet orange
	"technicien": {"h": "gilet", "f": ["gilet"], "a": ["casque", "outils"], "t": ["outil"], "c": {"haut": "3a4a5c", "hautF": "2d3a49", "bas": "4a5568", "gilet": "f7e02a", "giletF": "d9c210"}},      # gilet jaune
	"hote": {"h": "costume", "f": ["hotesse"], "a": ["cravate", "badge"], "t": ["telephone"], "c": {"haut": "2b4a86", "hautF": "203868", "bas": "26324a", "cravate": "ff7a1a"}, "cf": {"haut": "22345f", "hautF": "182747", "bas": "22345f"}},
	"redacteur": {"h": "chemise", "f": ["tailleur"], "a": ["cravate", "lunettes"], "t": ["dossier", "carnet"], "c": {"haut": "dbe7f5", "hautF": "c3d3e6", "bas": "3b3f4a", "cravate": "2b4a86"}, "cf": {"haut": "3d6f7a", "hautF": "2d545d", "bas": "2a2f3d"}},
	"realisateur": {"h": "pull", "f": ["pull"], "a": ["casque"], "t": ["cassette"], "c": {"haut": "2a2f3d", "hautF": "1f2430", "bas": "35507a"}},
	"monteur": {"h": "polo", "f": ["polo"], "a": ["casque"], "t": ["cassette"], "c": {"haut": "6a5fc0", "hautF": "5148a0", "bas": "26324a"}},
	"commercial": {"h": "costume", "f": ["tailleur"], "a": ["cravate"], "t": ["telephone", "dossier"], "c": {"haut": "5a6577", "hautF": "464f5f", "bas": "5a6577", "cravate": "1f7a6b"}, "cf": {"haut": "e0a13c", "hautF": "bd822a", "bas": "2a2f3d"}},
	"comptable": {"h": "chemise", "f": ["jupe"], "a": ["lunettes"], "t": ["dossier"], "c": {"haut": "b9d3ee", "hautF": "9dbcdc", "bas": "3b3f4a"}, "cf": {"haut": "f4f6fa", "hautF": "dfe5ee", "bas": "4a5578"}},
	"cm": {"h": "pull", "f": ["jupe", "polo"], "a": ["badge"], "t": ["telephone"], "c": {"haut": "f2b134", "hautF": "d99a20", "bas": "35507a"}},
	"meteo": {"h": "costume", "f": ["robe"], "a": ["cravate"], "t": [], "c": {"haut": "2f7f95", "hautF": "236273", "bas": "26324a", "cravate": "ffc93c"}, "cf": {"haut": "2f9fc4", "accent": "22345f"}},
	"maquilleur": {"h": "polo", "f": ["polo"], "a": ["tablier"], "t": ["pinceau"], "c": {"haut": "e58fa8", "hautF": "c96f8b", "bas": "3b3f4a"}},
	"archiviste": {"h": "chemise", "f": ["chemise"], "a": ["lunettes", "badge"], "t": ["cassette"], "c": {"haut": "a9c9b4", "hautF": "8bb098", "bas": "4a4438"}},
	"agent": {"h": "nettoyage", "f": ["nettoyage"], "a": ["badge"], "t": ["balai"], "c": {"haut": "35b3a6", "hautF": "26958a", "bas": "2b6f74", "gants": "ffd23f"}},
	"imprimeur": {"h": "salopette", "f": ["salopette"], "a": ["casquette"], "t": ["dossier"], "c": {"haut": "dfe5ee", "hautF": "c6cfdb", "gilet": "2f5fa8", "giletF": "244c8a", "casquette": "2f5fa8"}},
	"chauffeur": {"h": "blouson", "f": ["blouson"], "a": ["casquette"], "t": [], "c": {"haut": "3a4a5c", "hautF": "26323f", "bas": "4a5568", "casquette": "ff7a1a"}},
	"invite": {"h": "costume", "f": ["tailleur"], "a": ["cravate"], "t": [], "c": {"haut": "1b2030", "hautF": "12151f", "bas": "1b2030", "cravate": "8a1f2b"}, "cf": {"haut": "2d4f8f", "hautF": "213c70", "bas": "1b2030"}},
}
const PUBLIC_H := ["chemise", "polo", "pull", "blouson", "chemise", "pull"]
const PUBLIC_F := ["robe", "jupe", "chemise", "pull", "robe", "polo"]
const COIFFES_H := ["houppe", "court", "degrade", "ras", "boucles", "barbe", "court", "afro", "mi_long", "degrade", "chauve"]
const COIFFES_F := ["long", "queue", "chignon", "tresses", "carre", "boucles_f", "frange", "queue", "long", "tresses", "afro"]
const COUVRE_H := ["court", "ras", "degrade", "barbe", "court"]          # sous une casquette ou un casque
const COUVRE_F := ["queue", "long", "tresses", "carre", "queue"]

const CODE := """shader_type spatial;
render_mode specular_disabled;
global uniform float horloge;
uniform sampler2D os : filter_nearest, repeat_disable;
uniform vec4 clip = vec4(0.0, 1.0, 0.0, 0.0);
uniform float fige = 0.0;
uniform float depuis = -10.0;
uniform vec3 couleurs[27];
uniform vec3 lueur = vec3(0.0);
uniform float noir = 0.0;
varying vec3 teinte;
vec4 ligne(int o, int r, int a, int b, float m) { return mix(texelFetch(os, ivec2(o * 3 + r, a), 0), texelFetch(os, ivec2(o * 3 + r, b), 0), m); }
void vertex() {
	int code = int(UV.x + 0.5);
	int a = code % 32;
	int b = int(UV.y + 0.5);
	float t = fract(horloge * clip.z + clip.w) * clip.y;
	int ia = int(clip.x + 0.5) + int(t);
	int ib = int(clip.x + 0.5) + (int(t) + 1) % int(clip.y + 0.5);
	float m = fract(t);
	float d = (horloge - depuis) * 4.5;
	if (d >= 0.0 && d < 1.0) { ib = ia; ia = int(fige + 0.5); m = smoothstep(0.0, 1.0, d); }
	float k = UV2.x;
	vec4 l0 = mix(ligne(b, 0, ia, ib, m), ligne(a, 0, ia, ib, m), k);
	vec4 l1 = mix(ligne(b, 1, ia, ib, m), ligne(a, 1, ia, ib, m), k);
	vec4 l2 = mix(ligne(b, 2, ia, ib, m), ligne(a, 2, ia, ib, m), k);
	vec4 p = vec4(VERTEX, 1.0);
	NORMAL = normalize(vec3(dot(l0.xyz, NORMAL), dot(l1.xyz, NORMAL), dot(l2.xyz, NORMAL)) + vec3(0.0, 0.0001, 0.0));
	VERTEX = vec3(dot(l0, p), dot(l1, p), dot(l2, p));
	teinte = couleurs[code / 32] * UV2.y;
}
void fragment() {
	vec3 c = (OUTPUT_IS_SRGB ? teinte : pow(teinte, vec3(2.2)));
	ALBEDO = c * (1.0 - noir);
	EMISSION = c * lueur;
	ROUGHNESS = 1.0;
}"""

static var horloge := 0.0      # avancée par Monde ; la même pour tous
static var _f := []
static var _corps_faits := {}
static var _os: ImageTexture

var monde
var poste := {}                # là où il est installé
var etat := ""                 # libre pour les scénarios de Monde
var infos := {}                # employé de Partie (vide pour un visiteur)
var role := {}                 # ce que vient faire un visiteur (géré par Public)
var dehors := false            # caché : parti à la maison ou en reportage
var barre := -1.0              # barre de travail au-dessus de la tête (0 à 1, ou -1)
var clip := "debout"
var reste := 0.0               # secondes à passer ici avant de faire autre chose
var devie := false             # vient de s'écarter de quelqu'un
var paquet: MeshInstance3D     # le paquet de journaux dans les bras
var _mat: ShaderMaterial
var _corps: MeshInstance3D
var _chemin := PackedVector3Array()
var _but := {}
var _regard := 0.0
var _clip := Vector4(0, 1, 0, 0)
var _marche := "marche"
var _attend := false
var _verifie := 0.0
var _lueur := Vector3(-1, 0, 0)
var _noir := 0.0
var _monte := 0.0              # longueur du dernier bout de chemin, pour monter les marches d'une tribune


static func _ouvrir() -> void:
	_f = Objets.ouvrir("gens")
	var i: Array = _f[0].images
	var im := Image.create_from_data(int(i[0]), int(i[1]), false, Image.FORMAT_RGBAH, _f[1].slice(int(i[2]), int(i[2]) + int(i[0] * i[1]) * 8))
	_os = ImageTexture.create_from_image(im)


## Assemble tête + coiffure + habit + accessoires en un seul objet (gardé pour les suivants qui ont les mêmes).
## "foule" : les spectateurs assis, très légers ; leur matière est rangée dans UV.x.
static func assembler(noms: Array, foule := false) -> ArrayMesh:
	if _f.is_empty():
		_ouvrir()
	var cle := ",".join(noms)
	if _corps_faits.has(cle):
		return _corps_faits[cle]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var u := PackedVector2Array()
	var u2 := PackedVector2Array()
	var ids := PackedInt32Array()
	var regions: Array = _f[0].regions
	for nom in noms:
		for p in _f[0].modeles[nom]:
			var nv := int(p[1])
			var d := int(p[3])
			var base := v.size()
			v.append_array(Objets.tableau(_f[1], d, nv, TYPE_PACKED_VECTOR3_ARRAY))
			n.append_array(Objets.tableau(_f[1], d + nv * 12, nv, TYPE_PACKED_VECTOR3_ARRAY))
			var q: PackedVector2Array = Objets.tableau(_f[1], d + nv * 24, nv, TYPE_PACKED_VECTOR2_ARRAY)
			u.append_array(q if foule else Transform2D(0.0, Vector2(regions.find(p[0]) * 32, 0)) * q)
			u2.append_array(Objets.tableau(_f[1], d + nv * 32, nv, TYPE_PACKED_VECTOR2_ARRAY))
			var i: PackedInt32Array = Objets.tableau(_f[1], d + nv * 40, int(p[2]), TYPE_PACKED_INT32_ARRAY)
			if base > 0:
				for k in i.size():
					i[k] += base
			ids.append_array(i)
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = v
	t[Mesh.ARRAY_NORMAL] = n
	t[Mesh.ARRAY_TEX_UV] = u
	t[Mesh.ARRAY_TEX_UV2] = u2
	t[Mesh.ARRAY_INDEX] = ids
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
	if not foule:
		m.custom_aabb = AABB(Vector3(-0.8, -0.1, -0.8), Vector3(1.6, 2.6, 1.6))
	_corps_faits[cle] = m
	return m


## Morceaux du corps et couleurs d'une personne. o : look (un nombre), femme, metier ("" pour un visiteur)
static func apparence(o: Dictionary) -> Array:
	if _f.is_empty():
		_ouvrir()
	var g: int = o.get("look", 0)
	var femme: bool = o.get("femme", false)
	var metier: String = o.get("metier", "")
	var peau := Color(PEAUX[g % PEAUX.size()])
	var c := {"peau": peau, "blanc": "ffffff", "iris": IRIS[int(g / 5.0) % IRIS.size()], "noir": "17181d", "levre": peau.lerp(Color("9a3a38"), 0.55), "cheveux": CHEVEUX[int(g / 4.0) % CHEVEUX.size()],
		"joue": Color(minf(1.0, peau.r * 1.10 + 0.04), peau.g * 0.86, peau.b * 0.84), "gorge": "4a1418", "accent": "ff7a1a", "haut": TISSUS[int(g / 7.0) % TISSUS.size()], "ceinture": "6b4226", "dore": "d9b04a", "clair": "f7f7f4",
		"bas": BAS[int(g / 3.0) % BAS.size()], "chaussures": ["1c1c22", "5a3a26", "e6e2d8", "2a2f3d"][int(g / 11.0) % 4], "cravate": ["c0272d", "2b4a86", "1f7a6b"][int(g / 13.0) % 3], "gilet": "ff7a1a", "giletF": "e8620a", "reflet": "e6ebf0",
		"gants": "ffd23f", "cordon": "2f6fd6", "casquette": "1f2f52", "acier": "b9c2cc", "papier": "e2c48a", "bois": "9a6a3c", "ecran": "9fd0ff"}
	var coiffes: Array = COIFFES_F if femme else COIFFES_H
	var habit := ""
	var acc := []
	if TENUES.has(metier):
		var t: Dictionary = TENUES[metier]
		habit = t.f[int(g / 2.0) % t.f.size()] if femme else t.h
		acc = t.a.duplicate()
		acc.append_array(t.t)
		c.merge(t.c, true)
		if femme:
			c.merge(t.get("cf", {}), true)
			if habit != "chemise" and habit != "hotesse":
				acc.erase("cravate")
		if metier == "invite":            # chaque ministre a son costume
			c.haut = ["1b2030", "2a2f3d", "26324a", "4a4f5c"][g % 4] if not femme else ["2d4f8f", "8a2f4a", "2f6f63", "5a3f7a"][g % 4]
			c.erase("hautF")
			c.bas = c.haut if not femme else "1b2030"
	else:
		habit = (PUBLIC_F if femme else PUBLIC_H)[int(g / 2.0) % 6]
		acc = ["telephone"]
		if g % 5 == 0:
			acc.append("lunettes")
		if habit == "robe":
			c.accent = "26324a"
	if not c.has("hautF"):
		c.hautF = Color(c.haut).darkened(0.20)
	if acc.has("casquette") or acc.has("casque"):
		coiffes = COUVRE_F if femme else COUVRE_H
	var s := "F" if femme else "H"
	var noms := ["tete" + s, "c_" + coiffes[int(g / 3.0) % coiffes.size()], "h_" + habit + s]
	if metier != "":
		acc.append_array(["tasse", "pancarte"])
	for a in acc:
		noms.append("a_" + a + (s if _f[0].modeles.has("a_" + a + s) else ""))
	return [noms, c]


func creer(m, o: Dictionary) -> Personnage:
	monde = m
	var g: int = o.get("look", 0)
	var femme: bool = o.get("femme", false)
	var q := apparence(o)
	var c: Dictionary = q[1]
	_corps = MeshInstance3D.new()
	_corps.mesh = assembler(q[0])
	_corps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = Maquette.matiere(CODE)
	_mat.set_shader_parameter("os", _os)
	var pal := PackedVector3Array()
	for r in _f[0].regions:
		var k := Color(c[r])
		pal.append(Vector3(k.r, k.g, k.b))
	_mat.set_shader_parameter("couleurs", pal)
	_corps.material_override = _mat
	_corps.scale = Vector3.ONE * Monde.K * (1.01 + 0.012 * (g % 5) if not femme else 0.97 + 0.012 * (g % 5))
	add_child(_corps)
	_animer("debout", (g % 97) / 97.0)
	set_process(false)
	return self


func corps() -> MeshInstance3D:
	return _corps


## Image du mouvement affichée en ce moment.
func _image() -> int:
	return int(_clip.x) + int(fposmod(horloge * _clip.z + _clip.w, 1.0) * _clip.y)


func _animer(nom: String, phase := -1.0) -> void:
	var c: Array = _f[0].clips[nom]
	var pas: float = VITESSE / (float(_f[0].foulee) * _corps.scale.x) if nom in ["marche", "porte", "porte_cassette", "porte_outil"] else 1.0 / float(c[2])
	_mat.set_shader_parameter("fige", float(_image()))
	_mat.set_shader_parameter("depuis", horloge if phase < 0.0 else -10.0)
	clip = nom
	_clip = Vector4(c[0], c[1], pas, fposmod((randf() if phase < 0.0 else phase) - horloge * pas, 1.0))
	_mat.set_shader_parameter("clip", _clip)


func jouer(nom: String) -> void:
	if nom != clip and _f[0].clips.has(nom):
		_animer(nom)


## Lumière reçue ; noir : la salle est dans l'ombre (hors des projecteurs).
func eclairer(l: Vector3, noir := 0.0) -> void:
	if absf(l.x - _lueur.x) + absf(l.z - _lueur.z) + absf(noir - _noir) > 0.012:
		_lueur = l
		_noir = noir
		_mat.set_shader_parameter("lueur", l)
		_mat.set_shader_parameter("noir", noir)


func porter_paquet(oui: bool) -> void:
	if paquet:
		paquet.queue_free()
		paquet = null
	if oui:
		paquet = Objets.poser("fixe_paquet", self, monde._matieres.imprimerie, Vector3(0, 0.98, 0.40), 0.0, false, 1.25)


## Est-il en train de marcher ?
func occupe() -> bool:
	return _chemin.size() > 0


## but : {p, regard (angle), clip, marche (façon de marcher : "porte", "porte_cassette", "porte_outil"), dehors (disparaît à l'arrivée)}
func aller(but: Dictionary) -> void:
	suivre(monde.chemin(position, but.p), but)


## Suit exactement ces points, sans chercher de chemin.
func suivre(points: PackedVector3Array, but: Dictionary) -> void:
	dehors = false
	visible = true
	_marche = but.get("marche", "marche")
	_monte = 0.0
	_but = but
	poste = {}
	_chemin = points
	_attend = false
	_animer(_marche)
	set_process(true)


func placer(but: Dictionary) -> void:
	_chemin = PackedVector3Array()
	_but = but
	_poser()
	rotation.y = _regard


func _poser() -> void:
	poste = _but
	position = _but.p
	dehors = _but.get("dehors", false)
	visible = not dehors
	if _but.has("regard"):
		_regard = _but.regard
	jouer(_but.get("clip", "debout"))
	set_process(true)          # le temps de se tourner
	arrive.emit()


## Se tourne vers cet angle, sur place.
func tourner(a: float) -> void:
	if absf(angle_difference_(a, _regard)) > 0.02:
		_regard = a
		set_process(true)


static func angle_difference_(a: float, b: float) -> float:
	return wrapf(a - b, -PI, PI)


func _process(delta: float) -> void:
	var a: float = monde.allure
	if _chemin.size() > 0 and monde.doit_attendre(self):
		_attend = true
		jouer("debout")                        # un véhicule passe : on attend sur le trottoir
	elif _chemin.size() > 0:
		if _attend:
			_attend = false
			jouer(_marche)
		var pas := VITESSE * delta * a
		while pas > 0.0 and _chemin.size() > 0:
			var v := _chemin[0] - position
			v.y = 0.0
			var l := v.length()
			if l > 0.01:
				_regard = atan2(v.x, v.z)
			if l <= pas:
				position = Vector3(_chemin[0].x, position.y, _chemin[0].z)
				pas -= l
				_chemin.remove_at(0)
			else:
				position += v / l * pas
				pas = 0.0
		var vers := Vector2(_chemin[0].x - position.x, _chemin[0].z - position.z).length() if _chemin.size() > 0 else 0.0
		if _chemin.size() > 1 or vers > 1.1:      # tout près de sa place, il ne s'écarte plus
			monde.ecarter(self, delta)
			_verifie -= delta
			if devie and _chemin.size() > 1 and vers < 0.9 and monde._ligne_libre(position, _chemin[1]):
				_chemin.remove_at(0)           # à plusieurs dans un passage : inutile de passer tous au même point
			if devie and _verifie <= 0.0:      # après un écart, on vérifie qu'aucun meuble n'est sur la route
				_verifie = 0.25
				devie = false
				if _chemin.size() > 0 and not _but.is_empty() and not monde._ligne_libre(position, _chemin[0]) and monde.libre(monde._case(position)):
					_chemin = monde.chemin(position, _but.p)
		var y: float = monde.hauteur(position.x, position.z)
		if _chemin.size() == 1 and _but.has("p") and _but.p.y > 0.05:      # les derniers pas montent vers son siège
			var l := Vector2(_but.p.x - position.x, _but.p.z - position.z).length()
			_monte = maxf(_monte, minf(l, 2.4))
			y = _but.p.y * clampf(1.0 - l / maxf(_monte, 0.1), 0.0, 1.0)
		position.y = lerpf(position.y, y, 0.3)
		if _chemin.is_empty() and not _but.is_empty():
			if position.distance_to(_but.p) < 3.0:
				_poser()
			else:
				jouer("debout")
	rotation.y = lerp_angle(rotation.y, _regard, 1.0 - exp(-delta * 9.0 * maxf(a, 0.3)))
	if _chemin.is_empty() and absf(angle_difference_(rotation.y, _regard)) < 0.01:
		rotation.y = _regard
		set_process(false)


## Pose fixe, pour la photo d'identité.
func figer() -> void:
	set_process(false)
	_mat.set_shader_parameter("clip", Vector4(float(_f[0].clips.debout[0]) + 6.0, 1, 0, 0))
	_mat.set_shader_parameter("depuis", -10.0)
	_mat.set_shader_parameter("lueur", Vector3.ONE * 0.25)
