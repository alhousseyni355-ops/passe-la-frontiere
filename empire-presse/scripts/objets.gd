class_name Objets
extends RefCounted
## Ouvre les fichiers 3D du jeu (assets/3d/*.bin, fabriqués par les programmes du dossier "outils")
## et donne les objets, les corps des personnages, les textures des sols et les vignettes.

## Matière des objets : couleur des sommets, écrans lumineux (alpha 0), "lueur" (lumière des salles, réglée par Monde),
## "spot" (projecteurs du direct : x, z, rayon, force) et ombres déjà calculées pour ce qui est posé au sol (les tapis).
const CODE := """shader_type spatial;
render_mode specular_disabled;
uniform vec3 lueur = vec3(0.0);
uniform float blanc = 0.0;
uniform vec4 spot = vec4(0.0, 0.0, 1.0, 0.0);
uniform sampler2D ombres : filter_linear, hint_default_black, repeat_disable;
uniform vec4 zone = vec4(0.0, 0.0, 1.0, 1.0);
varying vec3 m;
void vertex() { m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = (OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2)));
	float e = 1.0 - COLOR.a;
	if (m.y < 0.075) { vec2 o = texture(ombres, (m.xz - zone.xy) / zone.zw).rg; c *= 1.0 - 0.34 * o.r - 0.30 * o.g; }
	float s = spot.w * (1.0 - smoothstep(spot.z * 0.80, spot.z, distance(m.xz, spot.xy)));
	float n = 1.0 - 0.52 * spot.w * (1.0 - s);
	ALBEDO = mix(c * (1.0 - e) * n, vec3(0.0), blanc);
	EMISSION = mix(c * (lueur * n + vec3(0.62, 0.56, 0.44) * s) * (1.0 - e) + c * e, vec3(1.0), blanc);
	ROUGHNESS = 1.0;
}"""
## Aperçu vert d'un meuble pas encore construit.
const CODE_FANTOME := """shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back;
uniform float force = 0.5;
void fragment() {
	float b = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = mix(vec3(0.10, 0.80, 0.36), vec3(0.75, 1.0, 0.80), b);
	ALPHA = clamp(force * (0.55 + 0.6 * b), 0.0, 1.0);
}"""
const CODE_SOL := """shader_type spatial;
render_mode specular_disabled;
uniform sampler2D dessin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 lueur = vec3(0.0);
uniform vec4 spot = vec4(0.0, 0.0, 1.0, 0.0);
uniform sampler2D ombres : filter_linear, hint_default_black, repeat_disable;
uniform vec4 zone = vec4(0.0, 0.0, 1.0, 1.0);
varying vec3 m;
void vertex() { m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 o = texture(ombres, (m.xz - zone.xy) / zone.zw).rg;
	vec3 c = texture(dessin, UV).rgb * (OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2))) * (1.0 - 0.34 * o.r - 0.30 * o.g);
	float s = spot.w * (1.0 - smoothstep(spot.z * 0.80, spot.z, distance(m.xz, spot.xy)));
	float n = 1.0 - 0.52 * spot.w * (1.0 - s);
	ALBEDO = c * n;
	EMISSION = c * (lueur * n + vec3(0.62, 0.56, 0.44) * s);
	ROUGHNESS = 1.0;
}"""
# Taille réelle (en mètres) d'un carreau de chaque dessin de sol
const TAILLE_SOL := {"parquet": 2.4, "loges": 2.4, "parquet_clair": 2.4, "technique": 2.4, "accueil": 4.0, "pause": 4.0, "bureaux": 4.0, "regie": 4.0, "montage": 4.0, "studio": 4.0, "studio_e": 4.0, "studio_q": 4.0, "beton": 5.0, "couloir": 4.8,
	"goudron": 6.0, "trottoir": 3.2, "paves": 4.2, "gazon": 7.0}

static var _o := []
static var _mailles := {}
static var _sols := {}
static var _atlas: ImageTexture
static var _images: ImageTexture
static var _t_atlas := {}


## [table des matières, données]
static func ouvrir(nom: String, compresse := true) -> Array:
	var b := FileAccess.get_file_as_bytes("res://assets/3d/%s.bin" % nom)
	if compresse:
		b = b.slice(4).decompress(b.decode_u32(0), FileAccess.COMPRESSION_DEFLATE)
	var n := b.decode_u32(0)
	return [JSON.parse_string(b.slice(4, 4 + n).get_string_from_utf8()), b.slice(4 + n)]


## Transforme un morceau de fichier en tableau de Godot, sans boucle (très rapide).
static func tableau(b: PackedByteArray, debut: int, nb: int, genre: int) -> Variant:
	var pas: int = {TYPE_PACKED_VECTOR3_ARRAY: 12, TYPE_PACKED_COLOR_ARRAY: 16, TYPE_PACKED_INT32_ARRAY: 4, TYPE_PACKED_VECTOR2_ARRAY: 8}[genre]
	var t := PackedByteArray()
	t.resize(8)
	t.encode_u32(0, genre)
	t.encode_u32(4, nb)
	t.append_array(b.slice(debut, debut + nb * pas))
	return bytes_to_var(t)


static func existe(nom: String) -> bool:
	if _o.is_empty():
		_o = ouvrir("objets")
	return _o[0].has(nom)


static func maille(nom: String) -> ArrayMesh:
	if _mailles.has(nom):
		return _mailles[nom]
	if not existe(nom):
		push_error("Objet 3D inconnu : " + nom)
		return null
	var i: Array = _o[0][nom]
	var nv := int(i[0])
	var d := int(i[2])
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = tableau(_o[1], d, nv, TYPE_PACKED_VECTOR3_ARRAY)
	t[Mesh.ARRAY_NORMAL] = tableau(_o[1], d + nv * 12, nv, TYPE_PACKED_VECTOR3_ARRAY)
	t[Mesh.ARRAY_COLOR] = tableau(_o[1], d + nv * 24, nv, TYPE_PACKED_COLOR_ARRAY)
	t[Mesh.ARRAY_INDEX] = tableau(_o[1], d + nv * 40, int(i[1]), TYPE_PACKED_INT32_ARRAY)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
	_mailles[nom] = m
	return m


## Les repères d'un objet (faits par outils/reperes.py) : p sièges · w postes de travail · s place au sol · e écrans · c casiers · l lampes…
static func reperes(nom: String, quoi: String) -> Array:
	return _o[0][nom][4].get(quoi, []) if existe(nom) and _o[0][nom].size() > 4 else []


## Boîte qui entoure l'objet.
static func boite(nom: String) -> AABB:
	if not existe(nom):
		return AABB()
	var c: Array = _o[0][nom][3]
	return AABB(Vector3(c[0], c[1], c[2]), Vector3(c[3] - c[0], c[4] - c[1], c[5] - c[2]))


static func poser(nom: String, parent: Node3D, mat: Material, p := Vector3.ZERO, angle := 0.0, _ombre := true, k := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = maille(nom)
	mi.material_override = mat
	mi.position = p
	mi.rotation.y = deg_to_rad(angle)
	mi.scale = Vector3.ONE * k
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func matiere() -> ShaderMaterial:
	return Maquette.matiere(CODE)


static func matiere_sol(nom: String) -> ShaderMaterial:
	if _sols.is_empty():
		var f := ouvrir("sols", false)
		for k in f[0]:
			var im := Image.new()
			im.load_png_from_buffer(f[1].slice(int(f[0][k][0]), int(f[0][k][0] + f[0][k][1])))
			im.generate_mipmaps()
			_sols[k] = ImageTexture.create_from_image(im)
	var m := Maquette.matiere(CODE_SOL)
	m.set_shader_parameter("dessin", _sols[nom])
	return m


## La grande image des reportages (4 x 7 petites images) qui passent sur les écrans.
static func images() -> ImageTexture:
	if _images == null:
		var f := ouvrir("images", false)
		var im := Image.new()
		im.load_jpg_from_buffer(f[1])
		im.generate_mipmaps()
		_images = ImageTexture.create_from_image(im)
	return _images


## Petite image d'un meuble pour les menus.
static func vignette(nom: String) -> AtlasTexture:
	if _atlas == null:
		var f := ouvrir("vignettes", false)
		var im := Image.new()
		im.load_png_from_buffer(f[1])
		im.generate_mipmaps()
		_atlas = ImageTexture.create_from_image(im)
		for i in f[0].noms.size():
			_t_atlas[f[0].noms[i]] = Rect2(Vector2(i % int(f[0].col), int(i / f[0].col)) * f[0].taille, Vector2.ONE * f[0].taille)
	var t := AtlasTexture.new()
	t.atlas = _atlas
	t.region = _t_atlas.get(nom, Rect2(0, 0, 1, 1))
	return t
