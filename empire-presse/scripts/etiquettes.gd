class_name Etiquettes
extends Control
## Ce qui flotte au-dessus de l'immeuble : noms des salles, barres de travail, pannes, billets, flèche du guide.

var monde: Monde
var camera: CameraJeu
var police: Font
var condensee: Font
var guide := ""                # salle ou place montrée par la flèche
var _i := {}
var _fond := StyleBoxFlat.new()


func _ready() -> void:
	for n in ["cadenas", "cle", "equipe", "argent"]:
		_i[n] = load("res://assets/icones/%s.svg" % n)
	_fond.set_corner_radius_all(8)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if Partie.d.is_empty() or not Partie.active:
		return
	var pp: float = camera.par_pixel
	var ech := clampf(0.030 / pp, 0.42, 1.5)       # plus petit quand on voit tout l'immeuble
	var ecran := Rect2(Vector2(-40, -40), size + Vector2(80, 80))
	var t := Time.get_ticks_msec() / 1000.0
	for k in monde.gens:
		var p: Personnage = monde.gens[k]
		if p.dehors or not p.visible or p.barre < 0.0:
			continue
		var assis: bool = p.clip in ["tape", "assis", "parle_assis", "boit_assis", "console"]
		var q := camera.unproject_position(p.position + Vector3(0, 1.85 if assis else 2.45, 0))
		if ecran.has_point(q):
			_barre(q, p.barre, ech, Color("ffc93c") if p.etat == "pause" else Color("4cd964"))
	if pp < 0.13:
		for id in Partie.d.meubles:          # postes sans personne, et pannes
			var panne: bool = Partie.d.pannes.has(id)
			if not panne and (Partie.metier_de(id) == "" or Partie.rendement(id) > 0.0):
				continue
			var q := camera.unproject_position(monde.lieu(id)[0] + Vector3(0, 2.2, 0))
			if ecran.has_point(q):
				_rond(q + Vector2(0, sin(t * 4.0) * 2.0), "cle" if panne else "equipe", Color("d7263d") if panne else Color("ff7a1a"), clampf(ech, 0.7, 1.2))
	_salles(pp, ecran)
	if monde.en_direct:
		var q := camera.unproject_position(monde.lieu("studio:0")[0] + Vector3(0, 3.6, -0.6))
		var allume := fmod(t, 1.0) < 0.65
		_pastille(q, "EN DIRECT", int(clampf(15 * ech, 10, 18)), Color("e0243a") if allume else Color("8f1524"), Color.WHITE)
	if guide != "":
		_fleche(t)
	for b in monde.billets:
		var q := camera.unproject_position(b.p) - Vector2(0, b.t * 34.0 * ech)
		var a := clampf(2.2 - b.t, 0.0, 1.0)
		var n := int(18 * clampf(ech, 0.75, 1.3))
		var l := police.get_string_size(b.texte, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x
		draw_string_outline(police, q - Vector2(l / 2, 0), b.texte, HORIZONTAL_ALIGNMENT_LEFT, -1, n, 7, Color(0.03, 0.12, 0.10, a))
		draw_string(police, q - Vector2(l / 2, 0), b.texte, HORIZONTAL_ALIGNMENT_LEFT, -1, n, Color(b.couleur, a))


## Nom des salles quand on regarde de loin ; prix des salles fermées.
func _salles(pp: float, ecran: Rect2) -> void:
	for cle in Donnees.SALLES:
		var i: Dictionary = Donnees.SALLES[cle]
		var ouverte := Partie.ouverte(cle)
		if ouverte and pp < 0.085 or cle == camera.salle:
			continue
		var c: Vector2 = i.zone.get_center()
		var q := camera.unproject_position(Vector3(c.x, 1.6, c.y))
		if not ecran.has_point(q):
			continue
		var n := int(clampf(1.35 / pp, 11, 17))
		if ouverte:
			_pastille(q, i.nom, n, Color(0.07, 0.12, 0.24, 0.82), Color.WHITE)
		else:
			var bloquee: bool = Partie.rang() < i.rang
			q.y += 26.0 * clampf(0.07 / pp, 0.5, 1.5)
			if bloquee:
				_pastille(q, i.nom, n, Color("5a6377e0"), Color("e6ebf5"))
			else:
				_pastille(q, i.nom, n, Color.WHITE, Color("1f3a6d"))
				_pastille(q + Vector2(0, n * 1.55), Donnees.court(i.prix) + " F", n, Color("1f9d55") if Partie.peut(i.prix) else Color("5a6377"), Color.WHITE)


func _pastille(c: Vector2, texte: String, n: int, fond: Color, encre: Color) -> void:
	var l := condensee.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, n)
	_fond.bg_color = fond
	_fond.set_corner_radius_all(int(n * 0.42))
	draw_style_box(_fond, Rect2(c - Vector2(l.x / 2.0 + n * 0.5, n * 0.72), Vector2(l.x + n, n * 1.44)))
	draw_string(condensee, c + Vector2(-l.x / 2.0, n * 0.36), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, n, encre)


func _barre(q: Vector2, v: float, e: float, col: Color) -> void:
	var t := Vector2(38, 9) * e
	var r := Rect2(q - Vector2(t.x / 2, t.y), t)
	_fond.bg_color = Color("111826")
	_fond.set_corner_radius_all(int(4 * e))
	draw_style_box(_fond, r)
	_fond.bg_color = col
	_fond.set_corner_radius_all(int(2.5 * e))
	draw_style_box(_fond, Rect2(r.position + Vector2(1.7, 1.7) * e, Vector2(maxf((t.x - 3.4 * e) * clampf(v, 0.0, 1.0), 5.0 * e), t.y - 3.4 * e)))


func _rond(q: Vector2, icone: String, col: Color, e: float) -> void:
	draw_circle(q, 13.0 * e, Color("111826"))
	draw_circle(q, 11.2 * e, col)
	draw_texture_rect(_i[icone], Rect2(q - Vector2(7.5, 7.5) * e, Vector2(15, 15) * e), false)


## Grosse flèche orange qui rebondit au-dessus de ce qu'il faut toucher.
func _fleche(t: float) -> void:
	var p := Vector3.ZERO
	if ":" in guide:
		p = monde.lieu(guide)[0] + Vector3(0, 2.6, 0)
	elif Donnees.SALLES.has(guide):
		var c: Vector2 = Donnees.SALLES[guide].zone.get_center()
		p = Vector3(c.x, 1.8, c.y)
	var q := camera.unproject_position(p) + Vector2(0, -8.0)
	var libre := Rect2(camera.zone.position * size, camera.zone.size * size)      # jamais hors de la partie visible
	q = q.clamp(libre.position + Vector2(26, 100), libre.end - Vector2(26, 84)) + Vector2(0, -9.0 * absf(sin(t * 3.4)))
	var s := PackedVector2Array([Vector2(0, 0), Vector2(-17, -20), Vector2(-7, -20), Vector2(-7, -42), Vector2(7, -42), Vector2(7, -20), Vector2(17, -20)])
	var gros := PackedVector2Array()
	var petit := PackedVector2Array()
	for v in s:
		petit.append(q + v)
	gros = Geometry2D.offset_polygon(petit, 3.5, Geometry2D.JOIN_ROUND)[0]
	draw_colored_polygon(gros, Color.WHITE)
	draw_colored_polygon(petit, Color("ff7a1a"))
