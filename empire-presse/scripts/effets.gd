class_name Effets
extends RefCounted
## Petits effets : poussière, confettis, fumée d'une machine en panne, étincelles du technicien, ronds d'ombre.

const CODE_OMBRE := """shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
void fragment() {
	vec2 u = abs(UV - 0.5) * 2.0;
	float d = COLOR.r > 0.5 ? length(u) : length(max(u - 0.72, 0.0)) / 0.28;
	ALBEDO = vec3(0.03, 0.03, 0.08);
	ALPHA = (1.0 - smoothstep(0.25, 1.0, d)) * 0.34;
}"""


static func _particules(parent: Node3D, p: Vector3, n: int, vie: float) -> CPUParticles3D:
	var c := CPUParticles3D.new()
	c.position = p
	c.amount = n
	c.lifetime = vie
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(c)
	return c


static func _boule(col: Color, r := 0.26) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 10
	s.rings = 5
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	s.material = mat
	return s


static func _gonfle(debut: float) -> Curve:
	var k := Curve.new()
	k.add_point(Vector2(0, debut))
	k.add_point(Vector2(0.25, 1.0))
	k.add_point(Vector2(1, 0.0))
	return k


static func poussiere(parent: Node3D, p: Vector3, r: float) -> void:
	var c := _particules(parent, p + Vector3(0, 0.25, 0), 22, 0.75)
	c.one_shot = true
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
	c.scale_amount_curve = _gonfle(0.35)
	c.mesh = _boule(Color("f6f3ec"))
	c.emitting = true
	parent.get_tree().create_timer(1.4).timeout.connect(c.queue_free)


static func confettis(parent: Node3D, p: Vector3, t: Vector2) -> void:
	var c := _particules(parent, p + Vector3(0, 4.5, 0), 90, 2.2)
	c.one_shot = true
	c.explosiveness = 0.9
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	c.emission_box_extents = Vector3(t.x * 0.4, 0.4, t.y * 0.4)
	c.gravity = Vector3(0, -2.6, 0)
	c.initial_velocity_min = 0.5
	c.initial_velocity_max = 1.8
	var q := BoxMesh.new()
	q.size = Vector3(0.2, 0.2, 0.03)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	q.material = mat
	c.mesh = q
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.33, 0.66, 1.0])
	g.colors = PackedColorArray([Color("ff7a1a"), Color("ffc93c"), Color("2f6fd6"), Color("3cc46a")])
	c.color_initial_ramp = g
	c.emitting = true
	parent.get_tree().create_timer(2.8).timeout.connect(c.queue_free)


## Une machine en panne fume tant qu'elle n'est pas réparée.
static func fumee(parent: Node3D, p: Vector3) -> CPUParticles3D:
	var c := _particules(parent, p, 9, 1.8)
	c.direction = Vector3.UP
	c.spread = 14.0
	c.initial_velocity_min = 0.5
	c.initial_velocity_max = 0.8
	c.gravity = Vector3(0, 0.3, 0)
	c.scale_amount_min = 0.5
	c.scale_amount_max = 0.95
	c.scale_amount_curve = _gonfle(0.3)
	c.mesh = _boule(Color("5a5f6b"), 0.17)
	c.emitting = true
	return c


## Les étincelles du technicien au travail.
static func etincelles(parent: Node3D, p: Vector3) -> CPUParticles3D:
	var c := _particules(parent, p, 12, 0.45)
	c.explosiveness = 0.7
	c.direction = Vector3.UP
	c.spread = 70.0
	c.initial_velocity_min = 1.2
	c.initial_velocity_max = 2.4
	c.gravity = Vector3(0, -6.0, 0)
	c.scale_amount_min = 0.5
	c.mesh = _boule(Color("ffd23f"), 0.035)
	c.emitting = true
	return c


## Ombre douce sous un véhicule : l x p en mètres.
static func ombre(parent: Node3D, l: float, p: float) -> void:
	var n := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(l, p)
	n.mesh = q
	n.material_override = Maquette.matiere(CODE_OMBRE.replace("COLOR.r > 0.5 ? length(u) : ", ""))
	n.position.y = 0.02
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
