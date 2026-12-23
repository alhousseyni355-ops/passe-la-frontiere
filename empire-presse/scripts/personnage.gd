class_name Personnage
extends Node3D
## Une personne : son corps (animé par la carte graphique) et ses déplacements.
## Les corps et les mouvements viennent de assets/3d/gens.bin (fabriqué par outils/gens.py).

signal arrive

const VITESSE := 2.5
const FOULEE := 1.75
const PEAUX := ["5b3a29", "6b4230", "7a4b32", "8a5638", "96603f", "4a2e21", "7a4b32", "5b3a29", "c98f6b"]
const TISSUS := ["e4572e", "2e86ab", "f2b134", "3f8f5a", "a23b72", "e9e4d8", "3d5a80", "ee8b60", "2f9c95", "7b4fa3", "c0392b", "1f9e89", "d95f9b"]
const BAS := ["26324a", "3c3c46", "6b5236", "1f2a30", "4a5d78", "2f3b2f"]
const REGIONS := ["peau", "blanc", "noir", "levre", "cheveux", "haut", "hautF", "bas", "clair", "chaussures", "accent", "gilet", "giletF", "tissu", "papier", "bois"]
# Tenue de chaque métier : habit homme, habit femme, accessoires, couleurs
const TENUES := {
	"hote": ["costumeH", "costumeF", ["badge"], {"haut": "2f6fd6", "hautF": "2558ad", "bas": "26324a"}],
	"reporter": ["chemiseH", "chemiseF", ["badge"], {"haut": "6fb1df", "bas": "a98a5e"}],
	"redacteur": ["chemiseH", "chemiseF", ["lunettes"], {"haut": "f0ede4", "bas": "3c3c46"}],
	"journaliste": ["costumeH", "costumeF", [], {"haut": "1d2f5c", "hautF": "15244a", "bas": "1d2f5c"}],
	"cameraman": ["reporterH", "reporterF", ["casquette"], {"haut": "f0ede4", "gilet": "ff7a1a", "giletF": "d95f0a", "bas": "33415f"}],      # gilet orange
	"realisateur": ["poloH", "poloF", ["casque"], {"haut": "b3202c", "bas": "2a2f3d"}],
	"technicien": ["travailH", "travailF", ["casque"], {"haut": "2f9c95", "bas": "23766f"}],
	"monteur": ["poloH", "poloF", ["casque"], {"haut": "7b4fa3", "bas": "26324a"}],
	"commercial": ["costumeH", "costumeF", [], {"haut": "4a5364", "hautF": "3a4252", "bas": "4a5364"}],
	"comptable": ["chemiseH", "chemiseF", ["lunettes"], {"haut": "9fc3e8", "bas": "3c3c46"}],
	"cm": ["poloH", "poloF", ["badge"], {"haut": "ffc42e", "bas": "3d5a80"}],
	"agent": ["travailH", "travailF", ["tablier"], {"haut": "3f8f5a", "bas": "2f6f45"}],
	"imprimeur": ["travailH", "travailF", ["casquette"], {"haut": "3d5a80", "bas": "33456a"}],
}
const CHEVEUX_H := ["court", "ras", "degrade", "barbe", "court", "afro", "chauve", "bonnet"]
const CHEVEUX_F := ["chignon", "tresses", "carre", "queue", "foulard", "voile", "afro", "tresses", "foulard"]

const CODE := """shader_type spatial;
render_mode specular_disabled;
uniform sampler2D os : filter_nearest, repeat_disable;
uniform int image_a = 0;
uniform int image_b = 0;
uniform float melange = 0.0;
uniform vec3 couleurs[16];
uniform vec3 lueur = vec3(0.0);
varying vec3 teinte;
vec4 ligne(int o, int r) { return mix(texelFetch(os, ivec2(o * 3 + r, image_a), 0), texelFetch(os, ivec2(o * 3 + r, image_b), 0), melange); }
void vertex() {
	int code = int(UV.x + 0.5);
	int a = code % 32;
	int b = int(UV.y + 0.5);
	float k = UV2.x;
	vec4 l0 = mix(ligne(b, 0), ligne(a, 0), k);
	vec4 l1 = mix(ligne(b, 1), ligne(a, 1), k);
	vec4 l2 = mix(ligne(b, 2), ligne(a, 2), k);
	vec4 p = vec4(VERTEX, 1.0);
	NORMAL = normalize(vec3(dot(l0.xyz, NORMAL), dot(l1.xyz, NORMAL), dot(l2.xyz, NORMAL)) + vec3(0.0, 0.0001, 0.0));
	VERTEX = vec3(dot(l0, p), dot(l1, p), dot(l2, p));
	teinte = couleurs[code / 32] * UV2.y;
}
void fragment() {
	vec3 c = (OUTPUT_IS_SRGB ? teinte : pow(teinte, vec3(2.2)));
	ALBEDO = c;
	EMISSION = c * lueur;
	ROUGHNESS = 1.0;
}"""

static var _f := []
static var _corps_faits := {}
static var _os: ImageTexture

var monde
var poste := {}                # là où il est installé
var etat := ""                 # libre pour les scénarios de Monde
var infos := {}                # employé de Partie (vide pour un visiteur)
var dehors := false            # caché : parti à la maison ou en reportage
var barre := -1.0              # barre de travail au-dessus de la tête (0 à 1, ou -1)
var clip := "debout"
var _mat: ShaderMaterial
var _corps: MeshInstance3D
var _chemin := PackedVector3Array()
var _but := {}
var _temps := 0.0
var _regard := 0.0
var _fige := 0
var _fondu := 1.0
var _image := 0
var _porte := false
var devie := false              # vient de s'écarter de quelqu'un
var _verifie := 0.0
var paquet: MeshInstance3D     # le paquet de journaux dans les bras


static func _ouvrir() -> void:
	_f = Objets.ouvrir("gens")
	var i: Array = _f[0].images
	var im := Image.create_from_data(int(i[0]), int(i[1]), false, Image.FORMAT_RGBAH, _f[1].slice(int(i[2]), int(i[2]) + int(i[0] * i[1]) * 8))
	_os = ImageTexture.create_from_image(im)


## Assemble tête + coiffure + habit + accessoires en un seul objet (gardé pour les suivants qui ont les mêmes).
static func _assembler(noms: Array) -> ArrayMesh:
	var cle := ",".join(noms)
	if _corps_faits.has(cle):
		return _corps_faits[cle]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var u := PackedVector2Array()
	var u2 := PackedVector2Array()
	var ids := PackedInt32Array()
	for nom in noms:
		for p in _f[0].modeles[nom]:
			var nv := int(p[1])
			var d := int(p[3])
			var base := v.size()
			var o := ids.size()
			v.append_array(Objets.tableau(_f[1], d, nv, TYPE_PACKED_VECTOR3_ARRAY))
			n.append_array(Objets.tableau(_f[1], d + nv * 12, nv, TYPE_PACKED_VECTOR3_ARRAY))
			var q: PackedVector2Array = Objets.tableau(_f[1], d + nv * 24, nv, TYPE_PACKED_VECTOR2_ARRAY)
			var r := Vector2(REGIONS.find(p[0]) * 32, 0)
			for i in nv:
				q[i] += r
			u.append_array(q)
			u2.append_array(Objets.tableau(_f[1], d + nv * 32, nv, TYPE_PACKED_VECTOR2_ARRAY))
			ids.append_array(Objets.tableau(_f[1], d + nv * 40, int(p[2]), TYPE_PACKED_INT32_ARRAY))
			if base > 0:
				for i in range(o, ids.size()):
					ids[i] += base
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = v
	t[Mesh.ARRAY_NORMAL] = n
	t[Mesh.ARRAY_TEX_UV] = u
	t[Mesh.ARRAY_TEX_UV2] = u2
	t[Mesh.ARRAY_INDEX] = ids
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
	m.custom_aabb = AABB(Vector3(-0.8, -0.1, -0.8), Vector3(1.6, 2.1, 1.6))
	_corps_faits[cle] = m
	return m


## Morceaux du corps et couleurs d'une personne. o : look (un nombre), femme, metier ("" pour un visiteur)
static func apparence(o: Dictionary) -> Array:
	var g: int = o.get("look", 0)
	var femme: bool = o.get("femme", false)
	var metier: String = o.get("metier", "")
	var c := {"peau": PEAUX[g % PEAUX.size()], "blanc": "ffffff", "noir": "17181d", "levre": "7f3b34", "cheveux": ["17110f", "241813", "2c1a12", "101014"][g % 4], "haut": TISSUS[int(g / 7.0) % TISSUS.size()], "bas": BAS[int(g / 3.0) % BAS.size()],
		"clair": "f4f2ea", "chaussures": ["1c1c22", "3a2a20", "e6e2d8"][int(g / 11.0) % 3], "accent": "ff7a1a", "gilet": "1f3a6d", "giletF": "16294e", "tissu": TISSUS[int(g / 5.0) % TISSUS.size()], "papier": "e2c48a", "bois": "8a5a34"}
	var cheveux: String = CHEVEUX_F[int(g / 2.0) % CHEVEUX_F.size()] if femme else CHEVEUX_H[int(g / 2.0) % CHEVEUX_H.size()]
	var habit := ""
	var acc := []
	if TENUES.has(metier):
		var t: Array = TENUES[metier]
		habit = t[1] if femme else t[0]
		acc = t[2].duplicate()
		c.merge(t[3], true)
		if metier == "journaliste" and femme:
			c.merge({"haut": "c0273a", "hautF": "8d1823", "bas": "26324a"}, true)
	else:
		habit = (["robeF", "pagneF", "chemiseF", "poloF", "pagneF"] if femme else ["chemiseH", "poloH", "boubouH", "poloH", "costumeH"])[g % 5]
		if habit == "boubouH":
			c.haut = ["eef0ee", "9fc3e8", "d9c08a", "7fb7a5"][g % 4]
			c.bas = c.haut
	if not c.has("hautF"):
		c.hautF = Color(c.haut).darkened(0.22).to_html(false)
	if acc.has("casquette") or acc.has("casque"):
		cheveux = "queue" if femme and cheveux in ["foulard", "voile", "afro", "chignon"] else ("court" if cheveux in ["afro", "bonnet"] else cheveux)
	var noms := ["teteF" if femme else "teteH", "c_" + cheveux, "h_" + habit]
	for a in acc:
		noms.append("a_" + a)
	for a in ["dossier", "tasse"] + ({"reporter": ["micro"], "agent": ["balai"]}.get(metier, [])):
		noms.append("a_" + a)
	return [noms, c]


func creer(m, o: Dictionary) -> Personnage:
	monde = m
	if _f.is_empty():
		_ouvrir()
	var g: int = o.get("look", 0)
	var femme: bool = o.get("femme", false)
	var q := apparence(o)
	var c: Dictionary = q[1]
	_corps = MeshInstance3D.new()
	_corps.mesh = _assembler(q[0])
	_mat = Maquette.matiere(CODE)
	_mat.set_shader_parameter("os", _os)
	var pal := PackedVector3Array()
	for r in REGIONS:
		var k := Color(c[r])
		pal.append(Vector3(k.r, k.g, k.b))
	_mat.set_shader_parameter("couleurs", pal)
	_corps.material_override = _mat
	_corps.scale = Vector3.ONE * Monde.K * (1.03 + 0.012 * (g % 5) if not femme else 0.99 + 0.012 * (g % 5))
	add_child(_corps)
	_temps = (g % 97) * 0.37
	_image = _numero()
	_fondu = 1.0
	return self


func corps() -> MeshInstance3D:
	return _corps


func jouer(nom: String) -> void:
	if nom == clip or not _f[0].clips.has(nom):
		return
	_fige = _image
	_fondu = 0.0
	clip = nom


func porter_paquet(oui: bool) -> void:
	if paquet:
		paquet.queue_free()
		paquet = null
	if oui:
		paquet = Objets.poser("fixe_paquet", self, monde._matieres.imprimerie, Vector3(0, 0.98, 0.40), 0.0, false, 1.25)


func occupe() -> bool:
	return _chemin.size() > 0


## but : {p, regard (angle), clip, porte (dossier en main), dehors (disparaît à l'arrivée)}
func aller(but: Dictionary) -> void:
	if dehors:
		dehors = false
		visible = true
	_porte = but.get("porte", false)
	_but = but
	poste = {}
	_chemin = monde.chemin(position, but.p)
	jouer("porte" if _porte else "marche")


func placer(but: Dictionary) -> void:
	_chemin = PackedVector3Array()
	_but = but
	position = but.p
	_poser()


func _poser() -> void:
	poste = _but
	position = _but.p
	dehors = _but.get("dehors", false)
	visible = not dehors
	if _but.has("regard"):
		_regard = _but.regard
	jouer(_but.get("clip", "debout"))
	arrive.emit()


func _numero() -> int:
	var c: Array = _f[0].clips[clip]
	return int(c[0]) + int(fposmod(_temps / c[2], 1.0) * c[1]) % int(c[1])


func _process(delta: float) -> void:
	var a: float = monde.allure
	if _chemin.size() > 0 and not infos.has("fixe") and monde.doit_attendre(self):
		jouer("debout")                        # un véhicule passe : on attend sur le trottoir
		_temps += delta
	elif _chemin.size() > 0:
		if clip == "debout":
			jouer("porte" if _porte else "marche")
		var reste := VITESSE * delta * a
		while reste > 0.0 and _chemin.size() > 0:
			var v := _chemin[0] - position
			v.y = 0.0
			var l := v.length()
			if l > 0.01:
				_regard = atan2(v.x, v.z)
			if l <= reste:
				position = Vector3(_chemin[0].x, position.y, _chemin[0].z)
				reste -= l
				_chemin.remove_at(0)
			else:
				position += v / l * reste
				reste = 0.0
		if _chemin.size() > 0 and not infos.has("fixe"):
			monde.ecarter(self, delta)
			_verifie -= delta
			if devie and _verifie <= 0.0:      # après un écart, on vérifie qu'aucun meuble n'est sur la route
				_verifie = 0.25
				devie = false
				if _chemin.size() > 0 and not monde._ligne_libre(position, _chemin[0]) and monde.libre(monde._case(position)):
					_chemin = monde.chemin(position, _but.p)
		position.y = lerpf(position.y, monde.hauteur(position.x, position.z), 0.3)
		_temps += delta * a * VITESSE / FOULEE * float(_f[0].clips[clip][2])
		if _chemin.is_empty() and not _but.is_empty() and position.distance_to(_but.p) < 3.0:
			_poser()
	elif a > 0.0:
		_temps += delta * minf(a, 1.5)
	if not visible:
		return
	rotation.y = lerp_angle(rotation.y, _regard, 1.0 - exp(-delta * 9.0 * maxf(a, 0.3)))
	var c: Array = _f[0].clips[clip]
	var t := fposmod(_temps / c[2], 1.0) * float(c[1])
	_image = int(c[0]) + int(t) % int(c[1])
	if _fondu < 1.0:
		_fondu = minf(1.0, _fondu + delta * 4.5)
		_mat.set_shader_parameter("image_a", _fige)
		_mat.set_shader_parameter("image_b", _image)
		_mat.set_shader_parameter("melange", smoothstep(0.0, 1.0, _fondu))
	else:
		_mat.set_shader_parameter("image_a", _image)
		_mat.set_shader_parameter("image_b", int(c[0]) + (int(t) + 1) % int(c[1]))
		_mat.set_shader_parameter("melange", fposmod(t, 1.0))
	_mat.set_shader_parameter("lueur", monde.lueur_en(position))


## Pose fixe, pour la photo d'identité.
func figer() -> void:
	set_process(false)
	for k in ["image_a", "image_b"]:
		_mat.set_shader_parameter(k, int(_f[0].clips.debout[0]) + 6)
	_mat.set_shader_parameter("lueur", Vector3.ONE * 0.25)
