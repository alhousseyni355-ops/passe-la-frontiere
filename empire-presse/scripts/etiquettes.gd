class_name Etiquettes
extends Control
## Ce qui flotte au-dessus des gens : barres de travail, signal « ! », billets qui s'envolent.

var monde: Monde
var camera: Camera3D
var police: Font


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if Partie.d.is_empty() or not Partie.active:
		return
	var pp: float = camera.par_pixel
	var ech := clampf(0.024 / pp, 0.45, 1.5)       # plus petit quand on voit tout l'immeuble
	var ecran := Rect2(Vector2(-40, -40), size + Vector2(80, 80))
	for k in monde.gens:
		var p: Personnage = monde.gens[k]
		if p.dehors or not p.visible:
			continue
		var q := camera.unproject_position(p.position + Vector3(0, 1.62 if p.poste.get("assis", false) else 2.05, 0))
		if not ecran.has_point(q):
			continue
		if p.barre >= 0.0:
			_barre(q, p.barre, ech)
		elif typeof(k) == TYPE_INT and p.etat == "" and not p.occupe():
			var j = Partie.journaliste(k)
			if j and j.etat == "libre" and Partie.d.sujets.size() > 0:
				_attend(q, ech)
	for b in monde.billets:
		var q := camera.unproject_position(b.p) - Vector2(0, b.t * 34.0 * ech)
		var a := clampf(2.2 - b.t, 0.0, 1.0)
		var t := int(17 * clampf(ech, 0.8, 1.3))
		var l := police.get_string_size(b.texte, HORIZONTAL_ALIGNMENT_LEFT, -1, t).x
		draw_string_outline(police, q - Vector2(l / 2, 0), b.texte, HORIZONTAL_ALIGNMENT_LEFT, -1, t, 6, Color(0.05, 0.2, 0.1, a))
		draw_string(police, q - Vector2(l / 2, 0), b.texte, HORIZONTAL_ALIGNMENT_LEFT, -1, t, Color(0.55, 1.0, 0.6, a))


func _barre(q: Vector2, v: float, e: float) -> void:
	var t := Vector2(38, 9) * e
	var r := Rect2(q - Vector2(t.x / 2, t.y), t)
	draw_rect(r, Color("111826"))
	draw_rect(Rect2(r.position + Vector2(1.6, 1.6) * e, Vector2((t.x - 3.2 * e) * clampf(v, 0.03, 1.0), t.y - 3.2 * e)), Color("4cd964") if v > 0.25 else Color("ffc93c"))


## Un journaliste sans mission lève la main.
func _attend(q: Vector2, e: float) -> void:
	var saut := absf(sin(Time.get_ticks_msec() / 260.0)) * 4.0 * e
	var c := q - Vector2(0, 11 * e + saut)
	draw_circle(c, 9.5 * e, Color("111826"))
	draw_circle(c, 8.0 * e, Color("ffc93c"))
	draw_rect(Rect2(c + Vector2(-1.3, -5.2) * e, Vector2(2.6, 6.4) * e), Color("111826"))
	draw_rect(Rect2(c + Vector2(-1.3, 2.6) * e, Vector2(2.6, 2.6) * e), Color("111826"))
