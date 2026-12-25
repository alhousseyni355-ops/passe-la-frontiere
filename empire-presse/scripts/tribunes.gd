class_name Tribunes
extends Node3D
## Le public assis dans les tribunes : des dizaines de spectateurs dessinés d'un seul coup. Ils respirent, bougent la tête et applaudissent.

const CODE := """shader_type spatial;
render_mode specular_disabled;
global uniform float horloge;
uniform float bravo = 0.0;
uniform vec3 lueur = vec3(0.0);
uniform float noir = 0.0;
varying vec3 c;
void vertex() {
	float g = UV.x;
	float ph = INSTANCE_CUSTOM.b * 6.28;
	vec3 peau = mix(vec3(0.22, 0.13, 0.08), vec3(0.74, 0.50, 0.36), INSTANCE_CUSTOM.r);
	if (g < 0.5) { c = peau; }
	else if (g < 1.5) { c = mix(vec3(0.06, 0.05, 0.05), vec3(0.30, 0.17, 0.09), INSTANCE_CUSTOM.g * INSTANCE_CUSTOM.g); }
	else if (g < 2.5) { c = COLOR.rgb; }
	else if (g < 3.5) { c = mix(vec3(0.13, 0.17, 0.26), vec3(0.36, 0.36, 0.42), INSTANCE_CUSTOM.a); }
	else if (g < 4.5) { c = vec3(0.97); }
	else { c = vec3(0.09, 0.09, 0.12); }
	c *= UV2.y;
	float haut = smoothstep(0.55, 1.0, VERTEX.y);
	VERTEX.x += haut * 0.014 * sin(horloge * 0.9 + ph);
	VERTEX.z += haut * 0.010 * sin(horloge * 1.3 + ph * 1.7);
	if (VERTEX.y > 0.97) {
		float a = 0.22 * sin(horloge * 0.45 + ph * 2.0);
		VERTEX.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xz;
	}
	float main_ = UV2.x;
	if (abs(main_) > 0.5) {
		float t = abs(sin(horloge * 9.0 + ph));
		vec3 clap = vec3(main_ * (0.075 * t - 0.045), 0.05 + 0.03 * t, 0.0);
		vec3 repos = vec3(main_ * 0.03, -0.155, 0.01);
		VERTEX += mix(repos, clap, bravo);
	}
}
void fragment() {
	vec3 k = (OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2)));
	ALBEDO = k * (1.0 - noir);
	EMISSION = k * lueur * (1.0 - noir);
	ROUGHNESS = 1.0;
}"""

var places := {}               # studio -> [{p, a (angle), pris, qui}]
var mat := {}
var _foules := {}              # studio -> [hommes, femmes]
var _a_ranger := {}            # studios dont le public a changé


func _init() -> void:
	for cle in ["studio", "emissions", "quiz"]:
		mat[cle] = Maquette.matiere(CODE)
		_foules[cle] = []
		for k in 2:
			var n := MultiMeshInstance3D.new()
			n.material_override = mat[cle]
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(n)
			_foules[cle].append(n)


## Relève les sièges de toutes les tribunes (au début, puis après chaque achat). Ceux qui étaient assis le restent.
func relever() -> void:
	for cle in _foules:
		var l := []
		for id in Partie.d.meubles:
			if Donnees.SALLES.has(cle) and id.begins_with(cle + ":") and Donnees.modele(Partie.place(id)[0]) == "gradin":
				for q in Monde.sieges(id):
					l.append({"p": q.p, "a": q.regard, "pris": false, "qui": -1})
		l.sort_custom(func(a, b): return a.p.z + absf(a.p.x) * 0.001 < b.p.z + absf(b.p.x) * 0.001)      # les premiers rangs d'abord
		var avant: Array = places.get(cle, []).filter(func(q): return q.pris)
		places[cle] = l
		for k in 2:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.use_custom_data = true
			mm.mesh = Personnage.assembler(["foule_f" if k else "foule_h"], true)
			mm.instance_count = l.size()
			mm.visible_instance_count = 0
			_foules[cle][k].multimesh = mm
			_foules[cle][k].visible = false
			var z: Rect2 = Donnees.SALLES[cle].zone          # hors de l'écran, tout le public est laissé de côté
			_foules[cle][k].custom_aabb = AABB(Vector3(z.position.x, 0, z.position.y), Vector3(z.size.x, 4.0, z.size.y))
		for i in mini(avant.size(), l.size()):
			prendre(cle, i, avant[i].qui)


func assis(cle: String) -> int:
	var n := 0
	for q in places.get(cle, []):
		if q.pris:
			n += 1
	return n


## Quelqu'un s'assoit (ou se lève). qui : numéro du visiteur, pour garder ses vêtements et sa peau.
func prendre(cle: String, i: int, qui := 0, oui := true) -> void:
	if i >= places[cle].size():
		return
	var q: Dictionary = places[cle][i]
	q.pris = oui
	q.qui = qui
	if not _a_ranger.has(cle):
		_a_ranger[cle] = true
		_ranger.call_deferred(cle)


## Seuls les sièges occupés sont dessinés.
func _ranger(cle: String) -> void:
	_a_ranger.erase(cle)
	var n := [0, 0]
	for i in places[cle].size():
		var q: Dictionary = places[cle][i]
		if q.pris:
			var k := 1 if q.qui % 2 == 0 else 0
			_habiller(_foules[cle][k].multimesh, n[k], q, i)
			n[k] += 1
	for k in 2:
		_foules[cle][k].multimesh.visible_instance_count = n[k]
		_foules[cle][k].visible = n[k] > 0


func _habiller(mm: MultiMesh, j: int, q: Dictionary, i: int) -> void:
	var look: int = q.qui * 37 + 5                  # la même tenue que dans Public
	var peau := Color(Personnage.PEAUX[look % Personnage.PEAUX.size()])
	mm.set_instance_transform(j, Transform3D(Basis(Vector3.UP, q.a).scaled(Vector3.ONE * Monde.K * (0.97 + 0.015 * (look % 5))), q.p))
	mm.set_instance_color(j, Color(Personnage.TISSUS[int(look / 7.0) % Personnage.TISSUS.size()]))
	mm.set_instance_custom_data(j, Color(clampf((peau.r - 0.22) / 0.52, 0.0, 1.0), float(int(look / 4.0) % 7) / 6.0, fmod(look * 0.137 + i * 0.29, 1.0), float(int(look / 3.0) % 6) / 5.0))


func vider() -> void:
	for cle in places:
		for i in places[cle].size():
			prendre(cle, i, -1, false)
