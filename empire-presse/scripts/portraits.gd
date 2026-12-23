class_name Portraits
extends Node
## Photo d'identité de chaque employé : le vrai personnage 3D est photographié une fois, puis l'image est gardée.

var _photos := {}
var _attente := []
var _vue: SubViewport
var _occupe := false


func _ready() -> void:
	_vue = SubViewport.new()
	_vue.size = Vector2i(144, 144)
	_vue.transparent_bg = true
	_vue.own_world_3d = true
	_vue.msaa_3d = Viewport.MSAA_4X
	_vue.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vue)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.0
	cam.basis = Basis.looking_at(Vector3(-0.28, -0.06, -1.0).normalized())
	cam.position = Vector3(0, 1.88, 0) + cam.basis.z * 5.0
	_vue.add_child(cam)
	var s := DirectionalLight3D.new()
	s.basis = Basis.looking_at(Vector3(-0.6, -0.7, -0.8))
	s.light_energy = 0.55
	_vue.add_child(s)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.WHITE
	e.ambient_light_energy = 0.6
	var w := WorldEnvironment.new()
	w.environment = e
	_vue.add_child(w)


## Cadre avec la photo de cette personne ("o" : un employé ou un candidat).
func cadre(o: Dictionary, taille: int, fond := Color("dbe6f7")) -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = fond
	s.set_corner_radius_all(int(taille / 5.0))
	p.add_theme_stylebox_override("panel", s)
	p.custom_minimum_size = Vector2(taille, taille)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(t)
	var cle := "%d,%s,%s" % [o.look, o.femme, o.metier]
	if _photos.has(cle):
		t.texture = _photos[cle]
	else:
		_attente.append([cle, {"look": o.look, "femme": o.femme, "metier": o.metier}, t])
		_suivant()
	return p


func _suivant() -> void:
	if _occupe or DisplayServer.get_name() == "headless":
		return
	_occupe = true
	while _attente.size() > 0:
		var q: Array = _attente.pop_front()
		if not _photos.has(q[0]):
			var g := Personnage.new().creer(null, q[1])
			g.set_process(false)
			_vue.add_child(g)
			g.figer()
			_vue.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			var im := _vue.get_texture().get_image()
			if im:
				_photos[q[0]] = ImageTexture.create_from_image(im)
			g.queue_free()
			await get_tree().process_frame
		if is_instance_valid(q[2]) and _photos.has(q[0]):
			q[2].texture = _photos[q[0]]
	_occupe = false
