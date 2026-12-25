class_name Ecrans
extends Node3D
## Tout ce qui défile : les écrans des studios, de la régie et de la météo, le papier dans les machines, les cassettes rangées.

# Où sont les images dans assets/3d/images.bin (4 colonnes x 7 rangées) : [première, combien, saut d'une image à l'autre]
const IMAGES := {"jt": [0, 12, 5], "debat": [12, 4, 1], "interview": [16, 2, 1], "quiz": [20, 6, 1], "education": [18, 1, 1], "culture": [10, 1, 1], "sport": [3, 1, 1], "economie": [11, 1, 1], "grand": [4, 6, 1], "variete": [19, 1, 1], "logo": [27, 1, 1], "regie": [0, 20, 7]}

const CODE := """shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D images : source_color, filter_linear_mipmap;
uniform vec2 cases = vec2(1.0, 1.0);
uniform float rapport = 1.78;
uniform float graine = 0.0;
uniform vec3 serie = vec3(0.0, 12.0, 5.0);
uniform float duree = 5.0;
uniform float force = 1.0;
uniform vec4 geant = vec4(0.0);        // la grande image au milieu du mur : [colonne, rangée, largeur, hauteur]
vec3 photo(float n, vec2 u) {
	n = serie.x + mod(n * serie.z + graine, serie.y);
	vec2 c = vec2(mod(n, 4.0), floor(n / 4.0));
	return texture(images, (c + clamp(u, vec2(0.004), vec2(0.996))) / vec2(4.0, 7.0)).rgb;
}
void fragment() {
	vec2 q = UV * cases;
	vec2 i = floor(q);
	vec2 u = fract(q);
	vec2 dedans = step(geant.xy, q) * step(q, geant.xy + geant.zw);
	float grand = geant.z > 0.0 ? dedans.x * dedans.y : 0.0;
	if (grand > 0.5) { u = (q - geant.xy) / geant.zw; i = vec2(0.0); }
	float r = rapport * cases.y / cases.x / 1.7778;
	if (grand > 0.5) { r *= geant.z / geant.w; }
	vec2 u0 = u;
	if (r < 1.0) { u.x = (u.x - 0.5) * r + 0.5; } else { u.y = (u.y - 0.5) / r + 0.5 + 0.5 * (1.0 - 1.0 / r); }
	float t = TIME / duree + (i.x + i.y * 2.0) * 0.37;
	float n = floor(t) + i.x * 3.0 + i.y * 7.0;
	float f = fract(t);
	bool bandeau = serie.x < 20.0;
	vec2 v = u;
	if (bandeau && u.y < 0.846) { v = vec2((u.x - 0.5) * (1.0 - 0.09 * f) + 0.5, (u.y - 0.423) * (1.0 - 0.09 * f) + 0.423); }
	vec3 c = photo(n, v);
	if (serie.y > 1.5) { c = mix(photo(n - 1.0, v), c, step(u.x, smoothstep(0.0, 0.10, f) * 1.02)); }
	vec2 e = grand > 0.5 ? vec2(0.012) / geant.zw : vec2(0.012);
	vec2 b = step(e, u0) * step(u0, vec2(1.0) - e);
	float bord = cases.x > 1.5 ? b.x * b.y : 1.0;
	ALBEDO = c * bord * force;
}"""
## La carte du temps : les nuages passent, le soleil tourne, la pluie tombe, les éclairs brillent.
const CODE_METEO := """shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D images : source_color, filter_linear_mipmap;
uniform float rapport = 1.78;
uniform vec4 ciel = vec4(1.0, 0.4, 0.0, 0.0);
uniform float force = 1.0;
float nuage(vec2 p, float r) {
	float d = length(p) - r;
	d = min(d, length(p - vec2(r * 1.1, r * 0.25)) - r * 0.72);
	d = min(d, length(p + vec2(r * 1.1, -r * 0.30)) - r * 0.66);
	d = min(d, max(abs(p.x) - r * 1.2, abs(p.y - r * 0.62) - r * 0.36));
	return smoothstep(0.010, 0.0, d);
}
void fragment() {
	vec2 p = vec2((UV.x - 0.5) * rapport, UV.y - 0.5);
	vec2 u = UV;
	float a = rapport / 1.7778;
	if (a < 1.0) { u.x = (u.x - 0.5) * a + 0.5; } else { u.y = (u.y - 0.5) / a + 0.5; }
	vec3 c = texture(images, (vec2(2.0, 6.0) + clamp(u, vec2(0.004), vec2(0.996))) / vec2(4.0, 7.0)).rgb;
	vec2 s = p - vec2(-0.30, -0.26);
	float rayon = 0.5 + 0.5 * sin(atan(s.y, s.x) * 10.0 + TIME * 1.2);
	float soleil = smoothstep(0.105, 0.095, length(s)) + rayon * smoothstep(0.20, 0.185, length(s)) * step(0.125, length(s));
	c = mix(c, vec3(1.0, 0.80, 0.10), clamp(soleil, 0.0, 1.0) * ciel.x);
	for (int i = 0; i < 6; i++) {
		float k = float(i);
		if (k * 0.17 > ciel.y) { break; }
		vec2 q = vec2(mod(k * 0.53 + TIME * (0.045 + 0.10 * ciel.w) * (1.0 + 0.2 * mod(k, 3.0)), rapport + 0.6) - rapport * 0.5 - 0.3, -0.30 + mod(k * 0.37, 0.62));
		float r = 0.062 + 0.018 * mod(k, 2.0);
		vec2 d = p - q;
		if (ciel.z > 0.0 && abs(d.x) < r * 1.7 && d.y > r * 0.7 && d.y < r * 3.4) {
			float g = step(0.90, sin((d.x + d.y * 0.28) * 190.0)) * step(0.42, fract(d.y * 9.0 - TIME * 3.4 + k));
			c = mix(c, vec3(0.80, 0.92, 1.0), g * ciel.z);
		}
		c = mix(c, vec3(0.16, 0.30, 0.48), nuage(d - vec2(0.014, 0.022), r) * 0.35);
		c = mix(c, mix(vec3(1.0), vec3(0.62, 0.68, 0.78), ciel.z * 0.8), nuage(d, r));
	}
	if (ciel.w > 0.5) {
		float v = sin(p.y * 42.0 + sin(p.x * 7.0 - TIME * 3.0) * 1.2);
		c = mix(c, vec3(1.0), smoothstep(0.985, 1.0, v) * smoothstep(0.1, 0.5, sin(p.x * 5.0 - TIME * 4.0 + floor(p.y * 7.0) * 2.0)) * 0.8);
	}
	if (ciel.z > 1.2) { c += vec3(0.5) * step(0.965, sin(TIME * 2.1) * sin(TIME * 7.7)); }
	ALBEDO = c * force;
}"""
## Le papier qui file dans les rotatives. UV2.x : 0 papier imprimé, 1 rouleau d'acier, 2 bobine de papier, 3 rouleau d'encre, 4 tapis roulant.
const CODE_PAPIER := """shader_type spatial;
render_mode specular_disabled, cull_disabled;
uniform float avance = 0.0;
uniform vec3 lueur = vec3(0.0);
void fragment() {
	float g = UV2.x;
	vec3 c = COLOR.rgb;
	if (g < 0.5) {
		float y = UV.y - avance;
		float page = floor(y / 0.52);
		vec2 u = vec2(UV.x * 2.0, fract(y / 0.52));
		float moitie = floor(u.x);
		u.x = fract(u.x);
		float h = fract(sin((page * 3.0 + moitie) * 12.9898) * 43758.5);
		c = vec3(0.95, 0.94, 0.90);
		vec3 encre = vec3(0.16, 0.18, 0.24);
		vec3 couleur = h < 0.34 ? vec3(0.86, 0.20, 0.16) : (h < 0.67 ? vec3(0.12, 0.38, 0.78) : vec3(0.95, 0.60, 0.14));
		float m = step(0.08, u.x) * step(u.x, 0.92);
		if (u.y > 0.05 && u.y < 0.15) { c = mix(c, couleur, m); }
		else if (u.y > 0.21 && u.y < 0.52 && u.x < 0.58) { c = mix(c, mix(couleur * 0.55, vec3(0.45, 0.62, 0.72), u.y * 1.6), m); }
		else if (u.y > 0.19 && u.y < 0.94) { c = mix(c, encre, m * step(0.45, fract(u.y * 21.0)) * 0.62); }
		c *= 1.0 - 0.25 * step(0.985, fract(UV.x * 2.0 + 0.0075));
	} else if (g < 1.5) {
		c = mix(vec3(0.50, 0.54, 0.60), vec3(0.86, 0.89, 0.93), smoothstep(0.35, 0.65, abs(fract((UV.y - avance) * 9.0) - 0.5) * 2.0));
	} else if (g < 2.5) {
		c = mix(vec3(0.93, 0.92, 0.87), vec3(0.80, 0.79, 0.74), step(0.90, fract((UV.y - avance) * 1.52)));
	} else if (g < 3.5) {
		c *= mix(0.72, 1.12, smoothstep(0.30, 0.70, abs(fract((UV.y - avance) * 6.0) - 0.5) * 2.0));
	} else {
		c = mix(vec3(0.15, 0.17, 0.21), vec3(0.27, 0.30, 0.36), step(0.5, fract((UV.y - avance) * 7.0)));
	}
	c = (OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2)));
	ALBEDO = c;
	EMISSION = c * lueur;
	ROUGHNESS = 1.0;
}"""
## Les journaux terminés, sur les tapis roulants.
const CODE_JOURNAUX := """shader_type spatial;
render_mode specular_disabled;
uniform float avance = 0.0;
uniform vec3 lueur = vec3(0.0);
void vertex() { VERTEX.x += INSTANCE_CUSTOM.y * fract(INSTANCE_CUSTOM.x + avance * 0.8 / INSTANCE_CUSTOM.y); }
void fragment() {
	vec3 c = (OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2)));
	ALBEDO = c;
	EMISSION = c * lueur;
	ROUGHNESS = 1.0;
}"""
const ENCRES := ["22a7dd", "e0327c", "f7c71e", "23262f"]
## Les petits meubles où attendent les cassettes : dans la régie puis au montage. [x, z, angle] depuis le coin de la salle.
const CASIERS := {"regie": [0.45, 4.6, 90.0], "montage": [9.3, 0.5, 0.0]}

var monde: Monde
var _ecrans := {}              # place -> {n, mat, genre, etat}
var _presses: ShaderMaterial   # les rotatives (la nuit)
var _numeriques: ShaderMaterial      # les imprimantes et le pliage (dès qu'un imprimeur est là)
var _journaux := []            # deux matières, comme ci-dessus
var _machines := {}            # place -> ce qui bouge dessus
var _bandes := []              # MultiMesh des journaux
var _cassettes := []           # une foule de cassettes par couleur
var _casiers := {}
var _avance := [0.0, 0.0]


func _init(m: Monde) -> void:
	monde = m
	_presses = Maquette.matiere(CODE_PAPIER)
	_numeriques = Maquette.matiere(CODE_PAPIER)
	for i in 2:
		_journaux.append(Maquette.matiere(CODE_JOURNAUX))
		var n := MultiMeshInstance3D.new()
		n.material_override = _journaux[i]
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		_bandes.append(n)
	for i in 6:
		var n := MultiMeshInstance3D.new()
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		_cassettes.append(n)


func vider() -> void:
	for id in _machines:
		_machines[id].queue_free()
	_machines = {}
	for k in _casiers:
		_casiers[k].queue_free()
	_casiers = {}
	_ecrans = {}


# ---------------------------------------------------------------- Les écrans

func poser(id: String, o: MeshInstance3D) -> void:
	_ecrans.erase(id)
	var nom := Monde.objet(id, Partie.niveau(id))
	for q in Objets.reperes(nom, "e"):
		var e := MeshInstance3D.new()
		var c := QuadMesh.new()
		c.size = Vector2(q[1], q[2])
		e.mesh = c
		e.position = Vector3(q[3], q[4], q[5] + 0.004)
		e.rotation.y = deg_to_rad(q[6])
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := Maquette.matiere(CODE_METEO if q[0] == "meteo" else CODE)
		mat.set_shader_parameter("images", Objets.images())
		mat.set_shader_parameter("rapport", q[1] / q[2])
		if q[0] != "meteo":
			mat.set_shader_parameter("cases", Vector2(q[7], q[8]))
			if q[0] == "regie" and q[8] > 1:        # au milieu du mur, l'image qui part à l'antenne
				mat.set_shader_parameter("geant", {4: Vector4(1, 0, 2, 2), 6: Vector4(2, 0, 2, 3)}.get(int(q[7]), Vector4(2, 0, 4, 4)))
			mat.set_shader_parameter("graine", float(absi(id.hash()) % 7) if q[0] == "tele" else 0.0)
			mat.set_shader_parameter("duree", 6.0 if q[0] == "quiz" else (3.6 if q[0] == "regie" else 5.0))
		e.material_override = mat
		e.visible = false
		o.add_child(e)
		if not _ecrans.has(id):
			_ecrans[id] = []
		_ecrans[id].append({"n": e, "mat": mat, "genre": q[0], "etat": ""})
	_machine(id, o, nom)


## Choisit ce que montre chaque écran. "ambiance" : salle -> est-elle éclairée ?
func regler(allumees: Dictionary) -> void:
	var antenne: String = "logo"
	var p := Partie.programme(Partie.d.minute)
	var direct := Partie.en_direct()
	var moment := Partie.moment_jt()
	if direct != "":
		antenne = serie_de(p) if direct != "studio" else ("jt" if moment == "meteo" else moment)
	elif p.genre == "emission" and p.cle != "rediffusion":
		antenne = serie_de(p)
	for id in _ecrans:
		var cle: String = id.get_slice(":", 0)
		for e in _ecrans[id]:
			var veut := ""
			if allumees.get(cle, false) and not Partie.d.pannes.has(id):
				match e.genre:
					"tele", "tele_a": veut = antenne
					"regie": veut = "regie"
					"jt": veut = "jt" if cle != "studio" else (moment if moment == "interview" else ("jt" if direct == "studio" else "logo"))
					"interview": veut = "interview" if moment == "interview" else "logo"
					"meteo": veut = "meteo"
					"debat": veut = serie_de(p) if direct == "emissions" else "logo"
					"quiz": veut = "quiz" if direct == "quiz" else "logo"
			if veut != e.etat:
				e.etat = veut
				e.n.visible = veut != ""
				if veut != "" and veut != "meteo":
					var s: Array = IMAGES[veut]
					e.mat.set_shader_parameter("serie", Vector3(s[0], s[1], s[2]))
			if e.genre == "meteo" and e.etat != "":
				e.mat.set_shader_parameter("ciel", {"soleil": Vector4(1, 0.2, 0, 0), "nuages": Vector4(1, 0.95, 0, 0), "pluie": Vector4(0, 0.95, 1, 0), "orage": Vector4(0, 1, 1.5, 0), "vent": Vector4(1, 0.5, 0, 1)}.get(Partie.d.temps_qu_il_fait, Vector4(1, 0.4, 0, 0)))


## Les images qui vont avec une émission.
static func serie_de(p: Dictionary) -> String:
	if p.genre == "jt":
		return "jt"
	if p.salle == "quiz":
		return "quiz"
	return p.cle if IMAGES.has(p.cle) else ("debat" if p.cle == "debat" else "logo")


# ---------------------------------------------------------------- Le papier et les rouleaux

func _machine(id: String, o: MeshInstance3D, nom: String) -> void:
	if _machines.has(id) and is_instance_valid(_machines[id]):
		_machines[id].queue_free()
	_machines.erase(id)
	var bandes := Objets.reperes(nom, "b")
	var rouleaux := Objets.reperes(nom, "r")
	var tapis := Objets.reperes(nom, "t")
	if bandes.is_empty() and rouleaux.is_empty() and tapis.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quad := func(p: Array, n: Array, u: Array, genre: float, col: Color) -> void:
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_uv(u[i])
			st.set_uv2(Vector2(genre, 0))
			st.set_color(col)
			st.set_normal(n[i])
			st.add_vertex(p[i])
	for b in bandes:
		var w := Vector3(b[1][0], b[1][1], b[1][2])
		var y := 0.0
		for i in b[0].size() - 1:
			var p := Vector3(b[0][i][0], b[0][i][1], b[0][i][2])
			var q := Vector3(b[0][i + 1][0], b[0][i + 1][1], b[0][i + 1][2])
			var n := (q - p).cross(w).normalized()
			if n.y < 0.0:
				n = -n
			var l := p.distance_to(q)
			quad.call([p - w, p + w, q + w, q - w], [n, n, n, n], [Vector2(0, y), Vector2(1, y), Vector2(1, y + l), Vector2(0, y + l)], 0.0, Color.WHITE)
			y += l
	var encre := 0
	for r in rouleaux:
		var genre: float = {0: 1.0, 1: 2.0, 2: 3.0}[int(r[5])]
		var col := Color.WHITE
		if genre == 3.0:
			col = Color(ENCRES[encre % 4])
			encre += 1
		var k := 10 if r[4] < 0.2 else 20
		var rayon: float = r[4] + 0.004
		for i in k:
			var a := TAU * i / k
			var b := TAU * (i + 1) / k
			var na := Vector3(cos(a), sin(a), 0)
			var nb := Vector3(cos(b), sin(b), 0)
			var c := Vector3(r[0], r[1], 0)
			quad.call([c + na * rayon + Vector3(0, 0, r[2]), c + na * rayon + Vector3(0, 0, r[3]), c + nb * rayon + Vector3(0, 0, r[3]), c + nb * rayon + Vector3(0, 0, r[2])], [na, na, nb, nb],
				[Vector2(0, -a * rayon), Vector2(1, -a * rayon), Vector2(1, -b * rayon), Vector2(0, -b * rayon)], genre, col)
	for t in tapis:
		quad.call([Vector3(t[0], t[2] + 0.004, t[3] - 0.24), Vector3(t[0], t[2] + 0.004, t[3] + 0.24), Vector3(t[1], t[2] + 0.004, t[3] + 0.24), Vector3(t[1], t[2] + 0.004, t[3] - 0.24)], [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP],
			[Vector2(0, t[0]), Vector2(1, t[0]), Vector2(1, t[1]), Vector2(0, t[1])], 4.0, Color.WHITE)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = _presses if Partie.place(id)[0] == "presse" else _numeriques
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.transform = o.transform
	m.transform.basis = Basis(Vector3.UP, deg_to_rad(Monde.lieu(id)[1])).scaled(Vector3.ONE * Monde.K)
	add_child(m)
	_machines[id] = m


## Range les journaux sur les tapis roulants (après chaque achat).
func refaire_bandes() -> void:
	for i in 2:
		var l := []
		for id in _machines:
			if (Partie.place(id)[0] == "presse") != (i == 0):
				continue
			for t in Objets.reperes(Monde.objet(id, Partie.niveau(id)), "t"):
				var long: float = t[1] - t[0]
				var n := maxi(2, int(long / 0.27))
				for k in n:
					l.append([_machines[id].transform * Transform3D(Basis(), Vector3(t[0], t[2] + 0.006, t[3])), Color(float(k) / n, long, 0, 0)])
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = Objets.maille("fixe_journal")
		mm.instance_count = l.size()
		for k in l.size():
			mm.set_instance_transform(k, l[k][0])
			mm.set_instance_color(k, Color.WHITE)
			mm.set_instance_custom_data(k, l[k][1])
		mm.visible_instance_count = l.size()
		_bandes[i].multimesh = mm
		_bandes[i].visible = l.size() > 0


## Le papier avance dans les machines qui travaillent.
func tourner(delta: float) -> void:
	var marche := [Partie.presses_en_marche(), Partie.presses_en_marche() or monde.imprimeur_present]
	for i in 2:
		if marche[i]:
			_avance[i] = fmod(_avance[i] + delta * [1.5, 0.55][i], 520.0)
			(_presses if i == 0 else _numeriques).set_shader_parameter("avance", _avance[i])
			_journaux[i].set_shader_parameter("avance", _avance[i])


func eclairer(l: Vector3) -> void:
	for m in [_presses, _numeriques] + _journaux:
		m.set_shader_parameter("lueur", l)


# ---------------------------------------------------------------- Les cassettes : casier de la régie, casier du montage, armoires d'archives

static func casier(cle: String) -> Transform3D:
	var z: Vector2 = Donnees.SALLES[cle].zone.position
	var c: Array = CASIERS[cle]
	return Transform3D(Basis(Vector3.UP, deg_to_rad(c[2])).scaled(Vector3.ONE * Monde.K), Vector3(z.x + c[0], 0, z.y + c[1]))


## Chaque cassette est vraiment posée à sa place : les armoires se remplissent une par une.
func ranger() -> void:
	var l := [[], [], [], [], [], []]
	var remplir := func(t: Transform3D, cases: Array, couleurs: Array) -> void:
		for i in mini(couleurs.size(), cases.size()):
			var c: Array = cases[i]
			var b := Basis(Vector3.UP, deg_to_rad(c[3])) * Basis(Vector3.RIGHT, deg_to_rad(-4.0)).scaled(Vector3(c[4] * 0.92, c[5] * (0.86 + 0.03 * (int(couleurs[i]) % 4)), 0.9))
			l[int(couleurs[i]) % 6].append(t * Transform3D(b, Vector3(c[0], c[1] + 0.005, c[2])))
	for cle in CASIERS:
		if not _casiers.has(cle):
			var o := Objets.poser("fixe_casier", self, monde._matieres[cle])
			o.transform = casier(cle)
			_casiers[cle] = o
		remplir.call(casier(cle), Objets.reperes("fixe_casier", "c"), Partie.d.cassettes.filter(func(c): return c.ou == cle).map(func(c): return c.c))
	for id in Partie.d.armoires:
		if Partie.niveau(id) > 0:
			var p := Monde.lieu(id)
			remplir.call(Transform3D(Basis(Vector3.UP, deg_to_rad(p[1])).scaled(Vector3.ONE * Monde.K), p[0]), Objets.reperes(Monde.objet(id, Partie.niveau(id)), "c"), Partie.d.armoires[id])
	for i in 6:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Objets.maille("fixe_cassette%d" % i)
		mm.instance_count = l[i].size()
		for k in l[i].size():
			mm.set_instance_transform(k, l[i][k])
		_cassettes[i].multimesh = mm
		_cassettes[i].material_override = monde._matieres.archives
		_cassettes[i].visible = l[i].size() > 0
