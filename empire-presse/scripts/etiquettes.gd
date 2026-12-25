class_name Etiquettes
extends Control
## Ce qui flotte au-dessus de l'immeuble : noms des salles, barres de travail, pannes, billets.

var monde: Monde
var camera: CameraJeu
var police: Font
var condensee: Font
var _i := {}
var _vides := []
var _vides_de := -9999
var _fond := StyleBoxFlat.new()


func _ready() -> void:
	for n in ["cle", "equipe"]:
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
		var assis: bool = p.clip in ["tape", "assis", "patiente", "parle_assis", "boit_assis", "console", "presente", "ecoute", "applaudit"]
		var q := camera.unproject_position(p.position + Vector3(0, 1.85 if assis else 2.45, 0))
		if ecran.has_point(q):
			_barre(q, p.barre, ech, Color("ffc93c") if p.etat == "pause" else Color("4cd964"))
	if pp < 0.13 and not Partie.guide_bloque():
		var vides := _postes_vides()
		for id in vides + Partie.d.pannes.keys():          # postes sans personne, et pannes
			var panne: bool = Partie.d.pannes.has(id)
			var q := camera.unproject_position(monde.lieu(id)[0] + Vector3(0, 2.2, 0))
			if ecran.has_point(q):
				_rond(q + Vector2(0, sin(t * 4.0) * 2.0), "cle" if panne else "equipe", Color("d7263d") if panne else Color("ff7a1a"), clampf(ech, 0.7, 1.2))
	_salles(pp, ecran)
	for k in monde.en_direct:
		var etat := Partie.etat_studio(k)
		if etat == "":
			continue
		var z: Rect2 = Donnees.SALLES[k].zone
		var q := camera.unproject_position(Vector3(z.get_center().x, 3.3, z.position.y + 0.4))
		var n := int(clampf(15 * ech, 10, 18))
		if etat == "direct":
			_pastille(q, "EN DIRECT", n, Color("e0243a") if fmod(t, 1.0) < 0.65 else Color("8f1524"), Color.WHITE)
		elif etat == "attente" and Partie.d.antenne.get("retard", 0) <= Donnees.PREPARATION.tolere:
			var m: String = Partie.d.antenne.get("motif", "")
			_pastille(q, m.left(1).to_upper() + m.substr(1), n, Color(0.07, 0.12, 0.24, 0.82), Color.WHITE)
		elif etat == "attente":
			_pastille(q, "EN RETARD : %s" % Partie.d.antenne.get("motif", ""), n, Color("d9622f") if fmod(t, 1.0) < 0.65 else Color("9c3f16"), Color.WHITE)
		elif pp < 0.06:
			_pastille(q, "Le public arrive" if Partie.a_venir(k, Partie.d.minute).debut - Partie.d.minute > Public.PORTES else "On s'installe", n, Color(0.07, 0.12, 0.24, 0.82), Color.WHITE)
	for b in monde.billets:
		var q := camera.unproject_position(b.p) - Vector2(0, b.t * 34.0 * ech)
		var a := clampf(2.2 - b.t, 0.0, 1.0)
		var n := int(18 * clampf(ech, 0.75, 1.3))
		var l := police.get_string_size(b.texte, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x
		draw_string_outline(police, q - Vector2(l / 2, 0), b.texte, HORIZONTAL_ALIGNMENT_LEFT, -1, n, 7, Color(0.03, 0.12, 0.10, a))
		draw_string(police, q - Vector2(l / 2, 0), b.texte, HORIZONTAL_ALIGNMENT_LEFT, -1, n, Color(b.couleur, a))


## Postes où personne ne travaille (recalculé une fois par seconde).
func _postes_vides() -> Array:
	var t := Time.get_ticks_msec()
	if t - _vides_de > 1000:
		_vides_de = t
		_vides = Partie.d.meubles.keys().filter(func(id): return Partie.metier_de(id) != "" and Partie.rendement(id) <= 0.0 and not Partie.d.pannes.has(id))
	return _vides


## Nom des salles quand on regarde de loin.
func _salles(pp: float, ecran: Rect2) -> void:
	for cle in Donnees.SALLES:
		var i: Dictionary = Donnees.SALLES[cle]
		if pp < 0.085 and not (Partie.guide_bloque() and pp > 0.05) or cle == camera.salle:
			continue
		var c: Vector2 = i.zone.get_center()
		var q := camera.unproject_position(Vector3(c.x, 1.6, c.y))
		if not ecran.has_point(q):
			continue
		var n := int(clampf(1.35 / pp, 11, 17))
		var l := condensee.get_string_size(i.nom, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x / 2.0 + n * 0.5 + 5.0
		q.x = clampf(q.x, l, size.x - l)          # le nom reste entier au bord de l'écran
		_pastille(q, i.nom, n, Color(0.07, 0.12, 0.24, 0.82), Color.WHITE)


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
