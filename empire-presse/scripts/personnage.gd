class_name Personnage
extends Node3D
## Une personne : son corps (un seul objet 3D, animé par la carte graphique) et ses déplacements.

signal arrive

const VITESSE := 3.4
const PEAUX := [Color("5b3a29"), Color("7a4b32"), Color("96603f"), Color("4a2e21"), Color("c98f6b"), Color("e6b894")]
const HABITS := [Color("e4572e"), Color("2e86ab"), Color("f2b134"), Color("5d9c59"), Color("a23b72"), Color("f1efe8"), Color("3d5a80"), Color("ee8b60"),
	Color("2f9c95"), Color("7b4fa3"), Color("c0392b"), Color("8d99ae")]
const PANTALONS := [Color("26324a"), Color("3c3c46"), Color("6b5236"), Color("1f2a30"), Color("4a5d78")]

# Squelette : chaque sommet connaît son membre (UV.x). 1-2 cuisses, 3-4 tibias, 5-6 bras, 7-8 avant-bras, 10 tête, 11 objet porté.
const CODE := """shader_type spatial;
render_mode specular_disabled;
uniform float pas = 0.0;
uniform float temps = 0.0;
uniform float marche = 0.0;
uniform float assis = 0.0;
uniform float tape = 0.0;
uniform float porte = 0.0;
uniform float parle = 0.0;
uniform vec3 lueur = vec3(0.0);
vec3 rx(vec3 p, float a, vec2 o) {
	float c = cos(a); float s = sin(a);
	vec2 q = vec2(p.y - o.x, p.z - o.y);
	return vec3(p.x, o.x + q.x * c - q.y * s, o.y + q.x * s + q.y * c);
}
vec3 ry(vec3 p, float a) { float c = cos(a); float s = sin(a); return vec3(p.x * c + p.z * s, p.y, p.z * c - p.x * s); }
void vertex() {
	int id = int(UV.x + 0.5);
	float gauche = (id == 1 || id == 3 || id == 5 || id == 7) ? 0.0 : 3.14159;
	vec3 p = VERTEX;
	vec3 n = NORMAL;
	vec2 z = vec2(0.0);
	if (id >= 1 && id <= 4) {
		float cuisse = mix(-sin(pas + gauche) * 0.52 * marche, -1.5, assis);
		float genou = mix((0.12 + 0.75 * max(0.0, cos(pas + gauche))) * marche, 1.45, assis);
		if (id >= 3) { p = rx(p, genou, vec2(0.50, 0.0)); n = rx(n, genou, z); }
		p = rx(p, cuisse, vec2(0.93, 0.0)); n = rx(n, cuisse, z);
	} else if (id >= 5 && id <= 8) {
		float bras = sin(pas + gauche) * 0.48 * marche - 0.04;
		float coude = -0.22 - 0.35 * marche;
		float frappe = sin(temps * 11.0 + gauche * 1.3) * 0.07;
		bras = mix(bras, -0.42, max(tape, porte)); coude = mix(coude, -1.12 + frappe * tape, max(tape, porte));
		bras = mix(bras, -0.35, assis * (1.0 - tape)); coude = mix(coude, -0.75, assis * (1.0 - tape));
		if (id == 6 || id == 8) { bras = mix(bras, -0.55, parle); coude = mix(coude, -1.35 + sin(temps * 4.0) * 0.45, parle); }
		if (id >= 7) { p = rx(p, coude, vec2(1.16, 0.0)); n = rx(n, coude, z); }
		p = rx(p, bras, vec2(1.42, 0.0)); n = rx(n, bras, z);
	} else if (id == 10) {
		float a = sin(temps * 0.8) * 0.28 * (1.0 - marche) * (1.0 - tape);
		p = ry(p, a); n = ry(n, a);
	} else if (id == 11) {
		p = mix(vec3(0.0, 1.1, 0.1), p, step(0.5, porte));
	}
	p.y += abs(cos(pas)) * 0.035 * marche - 0.44 * assis + sin(temps * 1.9) * 0.005 * step(1.0, p.y);
	VERTEX = p;
	NORMAL = n;
}
void fragment() {
	vec3 c = (OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2)));
	ALBEDO = c;
	EMISSION = c * lueur;
	ROUGHNESS = 1.0;
}"""

var monde: Monde
var poste := {}                # là où il est installé
var etat := ""                 # libre pour les scénarios de Monde
var barre := -1.0              # barre de travail au-dessus de la tête (0 à 1, ou -1)
var marche := false
var dehors := false
var _mat: ShaderMaterial
var _corps: MeshInstance3D
var _chemin := PackedVector3Array()
var _but := {}
var _pas := 0.0
var _temps := 0.0
var _regard := 0.0
var _valeurs := {"marche": 0.0, "assis": 0.0, "tape": 0.0, "porte": 0.0, "parle": 0.0}
var _voulu := {"marche": 0.0, "assis": 0.0, "tape": 0.0, "porte": 0.0, "parle": 0.0}


## options : look (nombre), femme, peau, habit, pantalon, coiffure, accessoire
func creer(m0: Monde, o: Dictionary) -> Personnage:
	monde = m0
	var g: int = o.get("look", 0)
	var peau: Color = o.get("peau", PEAUX[g % PEAUX.size()])
	var habit: Color = o.get("habit", HABITS[int(g / 7.0) % HABITS.size()])
	var bas: Color = o.get("pantalon", PANTALONS[int(g / 3.0) % PANTALONS.size()])
	var femme: bool = o.get("femme", false)
	var acc: String = o.get("accessoire", "")
	var robe: bool = femme and g % 3 == 0 and acc == ""
	var plat := Basis().scaled(Vector3(1, 1, 0.62))
	var chaussure := Color("1c1c22") if g % 3 else Color("e9e6df")
	var m := Maquette.new()
	# Bassin et buste
	m.cylindre(Vector3(0, 0.86, 0), 0.155, 0.17, 0.16, bas, 10, plat)
	if femme:
		m.cylindre(Vector3(0, 1.0, 0), 0.165, 0.15, 0.14, habit, 10, plat)
		m.cylindre(Vector3(0, 1.14, 0), 0.15, 0.2, 0.28, habit, 10, plat)
	else:
		m.cylindre(Vector3(0, 0.98, 0), 0.175, 0.225, 0.42, habit, 10, plat)
	m.boule(Vector3(0, 1.42, 0), Vector3(0.21 if femme else 0.235, 0.075, 0.125), habit, 10, 6)
	if robe:
		m.cylindre(Vector3(0, 0.62, 0), 0.25, 0.165, 0.4, habit, 12, Basis().scaled(Vector3(1, 1, 0.8)))
	m.cylindre(Vector3(0, 1.44, 0), 0.055, 0.05, 0.12, peau, 8)
	match acc:
		"gilet":
			m.cylindre(Vector3(0, 1.0, 0), 0.19, 0.24, 0.38, Color("2b3550"), 10, plat)
			m.boite(Vector3(0, 1.3, -0.152), Vector3(0.28, 0.085, 0.02), Color("ffffff"))
			m.boite(Vector3(0, 1.3, 0.152), Vector3(0.24, 0.07, 0.02), Color("ffffff"))
			m.boite(Vector3(0, 1.3, -0.165), Vector3(0.22, 0.03, 0.01), Color("d7263d"))
		"costume":
			m.boite(Vector3(0, 1.28, 0.135), Vector3(0.1, 0.26, 0.03), Color("ffffff"))
			m.boite(Vector3(0, 1.26, 0.152), Vector3(0.035, 0.24, 0.015), Color("d7263d"))
		"tablier":
			m.boite(Vector3(0, 1.02, 0.12), Vector3(0.27, 0.5, 0.05), Color("f4f6f8"))
		"badge":
			m.boite(Vector3(0.08, 1.2, 0.142), Vector3(0.07, 0.1, 0.02), Color("ffffff"))
	# Tête
	m.membre = 10
	var t := Vector3(0, 1.645, 0)
	m.boule(t, Vector3(0.112, 0.142, 0.124), peau, 12, 9)
	m.boule(t + Vector3(0, -0.015, 0.122), Vector3(0.02, 0.025, 0.022), peau.darkened(0.08), 6, 4)
	for c in [-1, 1]:
		m.boite(t + Vector3(0.043 * c, 0.022, 0.113), Vector3(0.032, 0.022, 0.012), Color("ffffff"))
		m.boite(t + Vector3(0.043 * c, 0.022, 0.119), Vector3(0.016, 0.022, 0.01), Color("14141a"))
		m.boite(t + Vector3(0.043 * c, 0.052, 0.112), Vector3(0.044, 0.01, 0.014), Color("1d1512"))
	m.boite(t + Vector3(0, -0.068, 0.108), Vector3(0.05, 0.012, 0.014), Color("9c3d3d") if femme else peau.darkened(0.35))
	_coiffure(m, t, femme, o.get("coiffure", g % 6), g)
	if acc == "casquette":
		m.boule(t + Vector3(0, 0.03, 0), Vector3(0.125, 0.13, 0.135), habit.darkened(0.3), 12, 5, 0.0, 0.48)
		m.boite(t + Vector3(0, 0.045, 0.15), Vector3(0.14, 0.015, 0.11), habit.darkened(0.4))
	if acc == "casque" or acc == "casquette":
		for c in [-1, 1]:
			m.boule(t + Vector3(0.12 * c, 0, 0), Vector3(0.028, 0.045, 0.045), Color("22252b"), 8, 5)
	# Jambes et bras
	for c in [-1, 1]:
		var k := 0.0 if c < 0 else 1.0
		var tissu: Color = peau if robe else bas
		m.membre = 1.0 + k
		m.cylindre(Vector3(0.085 * c, 0.49, 0), 0.062, 0.085, 0.45, tissu, 8)
		m.membre = 3.0 + k
		m.cylindre(Vector3(0.085 * c, 0.05, 0), 0.043, 0.062, 0.45, tissu, 8)
		m.boite(Vector3(0.085 * c, 0.04, 0.045), Vector3(0.09, 0.08, 0.24), chaussure)
		m.membre = 5.0 + k
		var x: float = (0.215 if femme else 0.245) * c
		m.cylindre(Vector3(x, 1.15, 0), 0.045, 0.056, 0.27, habit, 8)
		m.membre = 7.0 + k
		m.cylindre(Vector3(x, 0.9, 0), 0.034, 0.045, 0.26, peau if g % 2 == 0 or robe else habit, 8)
		m.boule(Vector3(x, 0.87, 0), Vector3(0.036, 0.05, 0.036), peau, 7, 5)
	# Dossiers portés
	m.membre = 11
	m.boite(Vector3(0, 1.1, 0.32), Vector3(0.36, 0.1, 0.27), [Color("f2e2b8"), Color("dfe6ee"), Color("b98252")][g % 3])
	m.boite(Vector3(0, 1.17, 0.32), Vector3(0.32, 0.05, 0.25), Color("ffffff"))
	_mat = Maquette.matiere(CODE)
	_corps = m.poser(self, _mat)
	_corps.custom_aabb = AABB(Vector3(-0.6, -0.1, -0.6), Vector3(1.2, 2.1, 1.2))
	_corps.scale = Vector3.ONE * (1.1 if not femme else 1.05)
	var o1 := Maquette.new()
	for i in 12:
		var a := TAU * i / 12.0
		var b := TAU * (i + 1) / 12.0
		o1.quad(Vector3(0, 0.05, 0), Vector3(cos(b) * 0.3, 0.05, sin(b) * 0.3), Vector3(cos(a) * 0.3, 0.05, sin(a) * 0.3), Vector3(0, 0.05, 0), Color(0.05, 0.05, 0.12, 0.26))
	o1.poser(self, Maquette.matiere(Maquette.CODE_VOILE), false)
	_temps = g * 1.7
	return self


func _coiffure(m: Maquette, t: Vector3, femme: bool, style: int, g: int) -> void:
	var noir: Color = [Color("17110f"), Color("241813"), Color("3a2418"), Color("101014"), Color("5a3a22")][g % 5]
	var arr := Basis(Vector3.RIGHT, -0.42)
	if femme:
		match style % 6:
			0:  # chignon
				m.boule(t + Vector3(0, 0.012, -0.006), Vector3(0.122, 0.15, 0.134), noir, 12, 6, 0.0, 0.54, arr)
				m.boule(t + Vector3(0, 0.14, -0.07), Vector3(0.06, 0.055, 0.06), noir, 8, 6)
			1:  # afro
				m.boule(t + Vector3(0, 0.05, -0.03), Vector3(0.175, 0.17, 0.165), noir, 12, 7, 0.0, 0.66, arr)
			2:  # foulard
				var f: Color = [Color("e4572e"), Color("2f9c95"), Color("7b4fa3"), Color("f2b134")][g % 4]
				m.boule(t + Vector3(0, 0.012, -0.008), Vector3(0.126, 0.158, 0.14), f, 12, 7, 0.0, 0.62, arr)
				m.cylindre(t + Vector3(0, -0.27, -0.03), 0.16, 0.1, 0.18, f, 10)
			3:  # tresses longues
				m.boule(t + Vector3(0, 0.012, -0.006), Vector3(0.123, 0.152, 0.136), noir, 12, 6, 0.0, 0.58, arr)
				for k in 4:
					var a := lerpf(-1.0, 1.0, k / 3.0)
					m.cylindre(t + Vector3(sin(a) * 0.1, -0.3, -cos(a) * 0.09 - 0.03), 0.014, 0.026, 0.32, noir, 6)
			4:  # carré
				m.boule(t + Vector3(0, 0.0, -0.016), Vector3(0.132, 0.16, 0.138), noir, 12, 7, 0.0, 0.7, arr)
			5:  # queue de cheval
				m.boule(t + Vector3(0, 0.012, -0.006), Vector3(0.12, 0.148, 0.132), noir, 12, 6, 0.0, 0.54, arr)
				m.cylindre(t + Vector3(0, -0.2, -0.15), 0.02, 0.045, 0.28, noir, 7)
	else:
		match style % 6:
			0, 3:
				m.boule(t + Vector3(0, 0.012, -0.007), Vector3(0.118, 0.145, 0.13), noir, 12, 6, 0.0, 0.48, arr)
			1:
				m.boule(t + Vector3(0, 0.012, -0.007), Vector3(0.118, 0.145, 0.13), noir, 12, 6, 0.0, 0.48, arr)
				m.cylindre(t + Vector3(0, 0.08, -0.01), 0.098, 0.095, 0.09, noir, 10)
			2:  # barbe
				m.boule(t + Vector3(0, -0.05, 0.01), Vector3(0.106, 0.105, 0.116), noir, 12, 4, 0.62, 1.0)
				m.boule(t + Vector3(0, 0.012, -0.007), Vector3(0.116, 0.143, 0.128), noir, 12, 5, 0.0, 0.44, arr)
			4:
				m.boule(t + Vector3(0, 0.03, -0.015), Vector3(0.14, 0.15, 0.142), noir, 12, 6, 0.0, 0.55, arr)
			5:  # cheveux gris
				m.boule(t + Vector3(0, 0.012, -0.007), Vector3(0.118, 0.145, 0.13), Color("a9a6a0"), 12, 6, 0.0, 0.5, arr)


# ---------------------------------------------------------------- Déplacements

## Va à un poste en contournant les meubles. poste : {p, regard, assis, pose ("tape", "parle"), porte, dehors}
func aller(but: Dictionary, porter := false) -> void:
	visible = true
	dehors = false
	poste = {}
	_but = but
	_chemin = monde.chemin(position, but.p)
	for k in ["assis", "tape", "parle"]:
		_voulu[k] = 0.0
	_voulu.porte = 1.0 if porter else 0.0


## Se place tout de suite, sans marcher (chargement d'une partie).
func placer(but: Dictionary) -> void:
	_chemin = PackedVector3Array()
	position = but.p
	_installer(but)
	for k in _valeurs:
		_valeurs[k] = _voulu[k]
		_mat.set_shader_parameter(k, _valeurs[k])
	_regard = but.get("regard", 0.0)
	rotation.y = _regard


func _installer(but: Dictionary) -> void:
	poste = but
	_but = {}
	_voulu.assis = 1.0 if but.get("assis", false) else 0.0
	_voulu.tape = 1.0 if but.get("pose", "") == "tape" else 0.0
	_voulu.parle = 1.0 if but.get("pose", "") == "parle" else 0.0
	_voulu.porte = 0.0
	_regard = but.get("regard", _regard)
	dehors = but.get("dehors", false)
	visible = not dehors
	arrive.emit()


func occupe() -> bool:
	return not _but.is_empty()


func _process(delta: float) -> void:
	if not visible and _but.is_empty():
		return
	var v := monde.allure
	_temps += delta * minf(v, 1.0)
	var pas := VITESSE * v * delta
	marche = not _but.is_empty()
	while pas > 0.0 and not _but.is_empty():
		if _chemin.is_empty():
			position = _but.p
			_installer(_but)
			break
		var c := _chemin[0]
		var ecart := Vector3(c.x - position.x, 0, c.z - position.z)
		var dist := ecart.length()
		if dist > 0.02:
			_regard = atan2(ecart.x, ecart.z)
		if dist <= pas:
			position = Vector3(c.x, position.y, c.z)
			pas -= dist
			_chemin.remove_at(0)
		else:
			position += ecart / dist * pas
			pas = 0.0
	if marche:
		position.y = monde.hauteur(position.x, position.z)
		_pas += delta * v * 9.5
	_voulu.marche = 1.0 if marche and v > 0.0 else 0.0
	rotation.y = lerp_angle(rotation.y, _regard, minf(1.0, delta * 10.0))
	var k := minf(1.0, delta * 9.0)
	for n in _valeurs:
		if absf(_valeurs[n] - _voulu[n]) > 0.004:
			_valeurs[n] = lerpf(_valeurs[n], _voulu[n], k)
			_mat.set_shader_parameter(n, _valeurs[n])
	_mat.set_shader_parameter("pas", _pas)
	_mat.set_shader_parameter("temps", _temps)
	_mat.set_shader_parameter("lueur", monde.lueur_en(position))
