class_name Maquette
extends RefCounted
## Petit atelier : on y pose des boîtes, cylindres et boules colorés,
## puis on récupère UN SEUL objet 3D (très léger, même sur un vieux PC).

static var _matiere: StandardMaterial3D
static var _lumineuse: StandardMaterial3D

var _s := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()


static func matiere() -> StandardMaterial3D:
	if _matiere == null:
		_matiere = StandardMaterial3D.new()
		_matiere.vertex_color_use_as_albedo = true
		_matiere.vertex_color_is_srgb = true
		_matiere.roughness = 0.85
		_matiere.metallic_specular = 0.25
	return _matiere


static func lumineuse() -> StandardMaterial3D:
	if _lumineuse == null:
		_lumineuse = StandardMaterial3D.new()
		_lumineuse.vertex_color_use_as_albedo = true
		_lumineuse.vertex_color_is_srgb = true
		_lumineuse.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _lumineuse


func _tri(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	# Godot affiche les faces dans le sens des aiguilles d'une montre
	if (b - a).cross(c - a).dot(na + nb + nc) > 0.0:
		_s.append_array([a, c, b]); _n.append_array([na, nc, nb]); _c.append_array([ca, cc, cb])
	else:
		_s.append_array([a, b, c]); _n.append_array([na, nb, nc]); _c.append_array([ca, cb, cc])


## Boîte centrée en "p". Le bas est un peu plus sombre ("ombre") pour donner du relief.
func boite(p: Vector3, t: Vector3, col: Color, ry := 0.0, ombre := 0.84) -> Maquette:
	var b := Basis(Vector3.UP, ry)
	var h := t * 0.5
	var bas := Color(col.r * ombre, col.g * ombre, col.b * ombre, col.a)
	for f in [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.BACK], [Vector3.UP, Vector3.RIGHT, Vector3.BACK],
			[Vector3.DOWN, Vector3.RIGHT, Vector3.BACK], [Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.RIGHT, Vector3.UP]]:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var q := []
		for k in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
			q.append((n + u * k[0] + v * k[1]) * h)
		var cs := []
		for x in q:
			cs.append(col if x.y > 0.0 else bas)
		var nn := b * n
		_tri(p + b * q[0], p + b * q[1], p + b * q[2], nn, nn, nn, cs[0], cs[1], cs[2])
		_tri(p + b * q[0], p + b * q[2], p + b * q[3], nn, nn, nn, cs[0], cs[2], cs[3])
	return self


## Cylindre ou cône posé sur "p" (p = centre du bas). "axe" permet de le coucher.
func cylindre(p: Vector3, r1: float, r2: float, h: float, col: Color, cotes := 14, axe := Basis()) -> Maquette:
	var bas := col.darkened(0.14)
	for i in cotes:
		var a := TAU * i / cotes
		var b := TAU * (i + 1) / cotes
		var da := Vector3(cos(a), 0, sin(a))
		var db := Vector3(cos(b), 0, sin(b))
		var s1 := p + axe * (da * r1)
		var s2 := p + axe * (db * r1)
		var s3 := p + axe * (db * r2 + Vector3(0, h, 0))
		var s4 := p + axe * (da * r2 + Vector3(0, h, 0))
		var na := axe * da
		var nb := axe * db
		if r1 > 0.0:
			_tri(s1, s2, s3, na, nb, nb, bas, bas, col)
			_tri(p, s1, s2, axe * Vector3.DOWN, axe * Vector3.DOWN, axe * Vector3.DOWN, bas, bas, bas)
		if r2 > 0.0:
			_tri(s1, s3, s4, na, nb, na, bas, col, col)
			_tri(p + axe * Vector3(0, h, 0), s3, s4, axe * Vector3.UP, axe * Vector3.UP, axe * Vector3.UP, col, col, col)
	return self


## Boule étirée. "debut" et "fin" (0 à 1) permettent de n'en garder qu'une partie (cheveux, dômes).
func boule(p: Vector3, r: Vector3, col: Color, seg := 14, rangs := 9, debut := 0.0, fin := 1.0, inclinaison := Basis()) -> Maquette:
	for i in rangs:
		var t1 := PI * lerpf(debut, fin, float(i) / rangs)
		var t2 := PI * lerpf(debut, fin, float(i + 1) / rangs)
		for k in seg:
			var a := TAU * k / seg
			var b := TAU * (k + 1) / seg
			var pts := []
			for q in [[t1, a], [t1, b], [t2, b], [t2, a]]:
				pts.append(inclinaison * Vector3(sin(q[0]) * cos(q[1]), cos(q[0]), sin(q[0]) * sin(q[1])))
			var cs := []
			for x in pts:
				cs.append(col.darkened(clampf(0.10 - x.y * 0.10, 0.0, 0.2)))
			if i > 0 or debut > 0.0:
				_tri(p + pts[0] * r, p + pts[1] * r, p + pts[2] * r, pts[0], pts[1], pts[2], cs[0], cs[1], cs[2])
			_tri(p + pts[0] * r, p + pts[2] * r, p + pts[3] * r, pts[0], pts[2], pts[3], cs[0], cs[2], cs[3])
	return self


## Transforme la maquette en objet 3D et l'attache à "parent".
func poser(parent: Node3D, brille := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if _s.size() > 0:
		var t := []
		t.resize(Mesh.ARRAY_MAX)
		t[Mesh.ARRAY_VERTEX] = _s
		t[Mesh.ARRAY_NORMAL] = _n
		t[Mesh.ARRAY_COLOR] = _c
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
		mi.mesh = m
		mi.material_override = lumineuse() if brille else matiere()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if brille else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi
