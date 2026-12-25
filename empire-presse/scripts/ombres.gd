class_name Ombres
extends Node
## Les ombres au sol, photographiées UNE SEULE FOIS (et refaites quand on achète un meuble) : le téléphone ne les recalcule jamais.
## On aplatit tous les objets sur le sol, vus d'en haut : rouge = l'ombre du soleil, vert = l'ombre douce sous les meubles.

const PENTE := Vector2(0.55, -0.38)      # direction du soleil : décalage de l'ombre par mètre de hauteur
const CODE := """shader_type spatial;
render_mode unshaded, shadows_disabled, depth_test_disabled, depth_draw_never, blend_add, cull_disabled;
uniform vec2 pente = vec2(0.0);
uniform vec3 canal = vec3(1.0, 0.0, 0.0);
uniform float sol = 0.0;
varying float h;
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	h = p.y - sol;
	p.xz += pente * max(h, 0.0);
	p.y = 0.0;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() {
	if (h < 0.09) { discard; }
	ALBEDO = canal;
	ALPHA = 1.0;
}"""
const FLOU := """shader_type canvas_item;
uniform sampler2D photo : filter_linear, repeat_disable;
uniform vec2 pas = vec2(0.001);
uniform vec2 rayons = vec2(0.09, 0.42);
void fragment() {
	float r = 0.0;
	float g = 0.0;
	for (int i = 0; i < 40; i++) {
		float k = sqrt((float(i) + 0.5) / 40.0);
		vec2 d = vec2(cos(float(i) * 2.39996), sin(float(i) * 2.39996)) * k * pas;
		r += min(texture(photo, UV + d * rayons.x).r, 1.0);
		g += min(texture(photo, UV + d * rayons.y).g, 1.0);
	}
	COLOR = vec4(r / 40.0, g / 40.0, 0.0, 1.0);
}"""

var zone := Rect2(0, 0, 1, 1)
var _photo: SubViewport
var _flou: SubViewport
var _camera: Camera3D
var _taille := Vector2i(2, 2)
var _occupe := false
var _encore := []


## zone : le sol à photographier, en mètres ; px : pixels par mètre.
func preparer(z: Rect2, px: float, rayons := Vector2(0.09, 0.42)) -> void:
	zone = z
	_taille = Vector2i(z.size * px)
	_photo = _vue()
	_photo.own_world_3d = true
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = z.size.y
	_camera.near = 0.5
	_camera.far = 100.0
	_camera.basis = Basis(Vector3.RIGHT, -PI / 2)
	_camera.position = Vector3(z.get_center().x, 50.0, z.get_center().y)
	_photo.add_child(_camera)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	var w := WorldEnvironment.new()
	w.environment = e
	_photo.add_child(w)
	_flou = _vue()
	_flou.disable_3d = true
	_flou.size = _taille
	var c := ColorRect.new()
	c.size = Vector2(_taille)
	var s := Shader.new()
	s.code = FLOU
	var m := ShaderMaterial.new()
	m.shader = s
	m.set_shader_parameter("photo", _photo.get_texture())
	m.set_shader_parameter("pas", Vector2.ONE / z.size)
	m.set_shader_parameter("rayons", rayons)
	c.material = m
	_flou.add_child(c)


func _vue() -> SubViewport:
	var v := SubViewport.new()
	v.size = Vector2i(2, 2)
	v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	v.gui_disable_input = true
	add_child(v)
	return v


func donner(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("ombres", _flou.get_texture())
	mat.set_shader_parameter("zone", Vector4(zone.position.x, zone.position.y, zone.size.x, zone.size.y))


## Photographie les ombres de ces objets : [[Mesh ou MultiMesh, Transform3D], …]
func cuire(objets: Array, sol := 0.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _occupe:
		_encore = [objets, sol]
		return
	_occupe = true
	var l := []
	for k in 2:
		var mat := Maquette.matiere(CODE)
		mat.set_shader_parameter("pente", PENTE if k == 0 else Vector2.ZERO)
		mat.set_shader_parameter("canal", Vector3(1, 0, 0) if k == 0 else Vector3(0, 1, 0))
		mat.set_shader_parameter("sol", sol)
		for o in objets:
			var n: GeometryInstance3D
			if o[0] is MultiMesh:
				n = MultiMeshInstance3D.new()
				n.multimesh = o[0]
			else:
				n = MeshInstance3D.new()
				n.mesh = o[0]
			n.transform = o[1]
			n.material_override = mat
			_photo.add_child(n)
			l.append(n)
	_photo.size = _taille
	_photo.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	_flou.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	for n in l:
		n.queue_free()
	_photo.size = Vector2i(2, 2)             # la grande photo ne sert plus : on rend la mémoire
	_occupe = false
	if _encore.size() > 0:
		var e := _encore
		_encore = []
		cuire(e[0], e[1])
