class_name EcranRetour
extends Control
## « Heureux de vous revoir ! » : la une du journal raconte ce que la chaîne a fait pendant l'absence du joueur.

const PAGE := Color("f7f5ef")
const FILET := Color("16213a")
const RESULTATS := [["jt", "studio", "Journaux TV", "d7263d"], ["emissions", "editions", "Émissions", "7340a8"], ["journaux", "imprimerie", "Journaux vendus", "a23b72"],
	["reportages", "journalistes", "Reportages", "0f9a66"], ["visites", "accueil", "Visiteurs", "e9a800"], ["abonnes", "abonnes", "Abonnés", "16809c"]]

var ui: Interface
var a := {}
var _page: Control
var _corps: VBoxContainer
var _dessous := []
var _image: TextureRect
var _badge: Control
var _solde: Label
var _courbe: Courbe
var _ouvert := 0.0


func _init(interface: Interface, absence: Dictionary) -> void:
	ui = interface
	a = absence
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_page = Control.new()
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page)
	for q in [["cfd3da", -1.6], ["e3e2dc", 1.1], ["", 0.0]]:          # les journaux empilés, puis la une
		var p := Panel.new()
		var s := StyleBoxFlat.new()
		s.bg_color = PAGE if q[0] == "" else Color(q[0])
		s.set_corner_radius_all(4)
		s.shadow_color = Color(0.03, 0.06, 0.14, 0.35)
		s.shadow_size = 7
		p.add_theme_stylebox_override("panel", s)
		p.rotation_degrees = q[1]
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_page.add_child(p)
		_dessous.append(p)
	_image = TextureRect.new()
	_image.texture = load("res://assets/images/retour.webp")
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(_image)
	_corps = ui._colonne(8)
	_page.add_child(_corps)
	_ecrire()
	_badge = _carte_de_presse()
	_page.add_child(_badge)
	_page.modulate.a = 0.0
	_compter(0.0)
	for i in 3:                      # les textes sur plusieurs lignes trouvent leur hauteur
		disposer()
		await get_tree().process_frame
	disposer()
	_page.modulate.a = 1.0
	var y := _page.position.y
	_page.position.y = get_viewport().get_visible_rect().size.y
	var t := create_tween().set_parallel()
	t.tween_property(_page, "position:y", y, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_method(_compter, 0.0, 1.0, 1.0).set_delay(0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Le solde monte et la courbe se dessine.
func _compter(k: float) -> void:
	_solde.text = ui._signe(roundf(a.solde * k))
	_courbe.part = k
	_courbe.queue_redraw()


func disposer() -> void:
	var t := get_viewport().get_visible_rect().size
	var l := minf(t.x - 16.0, 460.0)
	_corps.size = Vector2(l - 28.0, 0)
	var h := _corps.get_combined_minimum_size().y + 26.0
	var libre := t.y - ui._marge_haut - ui._marge_bas - 40.0
	var k := minf(1.0, libre / h)          # sur un petit écran, la page rapetisse pour tenir en entier
	_page.scale = Vector2(k, k)
	_page.size = Vector2(l, h)
	_page.position = Vector2((t.x - l * k) / 2.0, ui._marge_haut + 34.0 + maxf(0.0, (libre - h * k) * 0.5))
	for p in _dessous:
		p.size = Vector2(l, h)
		p.pivot_offset = p.size / 2.0
	_corps.position = Vector2(14, 12)
	_corps.size = Vector2(l - 28.0, h - 26.0)
	_image.size = Vector2(262, 178)
	_image.position = Vector2(l - 244.0, h - 146.0)
	_badge.position = Vector2(l - 100.0, -34.0)


func _filet(ep := 2) -> void:
	var r := ColorRect.new()
	r.color = FILET
	r.custom_minimum_size.y = ep
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_corps.add_child(r)


func _ecrire() -> void:
	var d: Dictionary = Partie.d
	# Le titre du journal
	var tete := ui._colonne(-7)
	tete.add_child(ui._texte("EMPIRE PRESSE", 35, Interface.NUIT, ui.titre))
	tete.add_child(ui._texte("Jour %d · %s · édition spéciale" % [d.jour, Donnees.heure(d.minute)], 14, Color("5b6377"), ui.gras))
	_corps.add_child(tete)
	_filet(3)
	var une := ui._colonne(-3)
	une.add_child(ui._texte("Heureux de vous revoir !", 30, FILET, ui.titre))
	var bien: bool = a.solde >= 0.0
	une.add_child(ui._texte("Ta chaîne a tourné sans toi, et elle a gagné de l'argent." if bien else "Ta chaîne a tourné sans toi, mais elle a dépensé plus que ses recettes.", 15, Color("3f485e"), ui.normal, true))
	_corps.add_child(une)
	# La grande image : le solde, sur la courbe de la caisse
	var g := PanelContainer.new()
	g.add_theme_stylebox_override("panel", ui._style(Interface.NUIT, 8, 0))
	g.clip_contents = true
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_corps.add_child(g)
	_courbe = Courbe.new()
	_courbe.valeurs = a.courbe
	_courbe.couleur = Color("2fae62") if bien else Color("d9541e")
	_courbe.custom_minimum_size.y = 172
	_courbe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.add_child(_courbe)
	var m := MarginContainer.new()
	for c in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + c, 11)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.add_child(m)
	var v := ui._colonne(0)
	m.add_child(v)
	v.add_child(ui._texte("Solde", 15, Color("b9c8e6"), ui.gras))
	_solde = ui._coupe("", 40, Color("7befa6") if bien else Color("ffb08a"), ui.titre)
	v.add_child(_solde)
	var air := Control.new()
	air.size_flags_vertical = Control.SIZE_EXPAND_FILL
	air.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(air)
	var h := ui._ligne(8)
	v.add_child(h)
	for q in [["Recettes", "+" + Donnees.francs(a.recettes), Color("7befa6"), "hausse"], ["Dépenses", ui._moins(a.depenses), Color("ffb08a"), "baisse"]]:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", ui._style(Color("0b1737e6"), 7, 7))
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(p)
		var lp := ui._ligne(7)
		p.add_child(lp)
		lp.add_child(ui._icone(q[3], 15, q[2]))
		var vp := ui._colonne(-4)
		vp.add_child(ui._texte(q[0], 13, Color("b9c8e6"), ui.gras))
		vp.add_child(ui._coupe(q[1], 19, Color.WHITE, ui.titre))
		lp.add_child(vp)
	# En bref : six résultats
	var grille := GridContainer.new()
	grille.columns = 3
	grille.add_theme_constant_override("h_separation", 6)
	grille.add_theme_constant_override("v_separation", 6)
	grille.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_corps.add_child(grille)
	for q in RESULTATS:
		var n: float = a.abonnes if q[0] == "abonnes" else a.actions.get(q[0], 0.0) + (a.actions.get("quiz", 0.0) if q[0] == "emissions" else 0.0)
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", ui._style(Color.WHITE, 7, 6, Color("d9d6cc"), 1))
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grille.add_child(p)
		var vp := ui._colonne(-2)
		p.add_child(vp)
		var hp := ui._ligne(6)
		vp.add_child(hp)
		hp.add_child(ui._tuile(q[1], Color(q[3]), 25))
		hp.add_child(ui._coupe(Donnees.court(maxf(0.0, n)), 20, FILET, ui.titre))
		vp.add_child(ui._coupe(q[2], 13, Color("5b6377"), ui.gras))
	# Le temps d'absence
	var ha := ui._ligne(10)
	_corps.add_child(ha)
	var ho := Horloge.new()
	ho.part = clampf(a.compte / float(Donnees.ABSENCE_MAX), 0.0, 1.0)
	ho.police = ui.titre
	ho.custom_minimum_size = Vector2(46, 46)
	ho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ha.add_child(ho)
	var va := ui._colonne(-3)
	va.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	va.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	va.custom_minimum_size.x = 176
	ha.add_child(va)
	va.add_child(ui._texte("Absent " + _duree(a.duree), 17, FILET, ui.titre))
	va.add_child(ui._texte("L'équipe travaille seule 2 heures, pas plus." if a.duree > a.compte + 60 else "Tout le temps a été compté.", 13, Color("5b6377"), ui.normal, true))
	# Continuer, avec de la place pour les objets posés à droite
	var hb := ui._ligne(0)
	hb.custom_minimum_size.y = 84
	_corps.add_child(hb)
	var b := ui._bouton("Continuer", ui._fermer_fenetre, Interface.ORANGE, true, 21)
	b.custom_minimum_size = Vector2(158, 60)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	hb.add_child(b)


static func _duree(s: int) -> String:
	var m := int(s / 60.0)
	if m >= 1440:
		return "%d jour%s" % [int(m / 1440.0), "s" if m >= 2880 else ""]
	return "%d h %02d" % [int(m / 60.0), m % 60] if m >= 60 else "%d minutes" % m


## La carte de presse, accrochée en haut de la page.
func _carte_de_presse() -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.rotation_degrees = 5.0
	var cordon := ColorRect.new()
	cordon.color = Interface.ORANGE
	cordon.position = Vector2(30, -90)
	cordon.size = Vector2(16, 104)
	cordon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(cordon)
	var p := PanelContainer.new()
	var s := ui._style(Color.WHITE, 8, 5, Interface.MARINE, 3)
	s.shadow_color = Color(0.03, 0.06, 0.14, 0.35)
	s.shadow_size = 5
	p.add_theme_stylebox_override("panel", s)
	p.position = Vector2(0, 10)
	p.size = Vector2(76, 0)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(p)
	var v := ui._colonne(1)
	p.add_child(v)
	var h := CenterContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(ui.portraits.cadre(Interface.AWA, 56, Color("ffe2c7")))
	v.add_child(h)
	var t := ui._texte("PRESSE", 17, Interface.MARINE, ui.titre)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	return c


## La caisse pendant l'absence, dessinée en fond.
class Courbe extends Control:
	var valeurs := []
	var couleur := Color.GREEN
	var part := 1.0

	func _draw() -> void:
		if valeurs.size() < 2 or size.x < 2.0:
			return
		var haut := -1e18
		var bas := 1e18
		for v in valeurs:
			haut = maxf(haut, v)
			bas = minf(bas, v)
		var n := valeurs.size() - 1
		var l := PackedVector2Array()
		for i in n + 1:
			l.append(Vector2(size.x * i / n, size.y - 4.0 - (size.y * 0.12 + size.y * 0.42 * (float(valeurs[i]) - bas) / maxf(1.0, haut - bas)) * part))
		for i in n:
			var c := Color(couleur, 0.34 + 0.40 * i / n)
			draw_colored_polygon(PackedVector2Array([l[i], l[i + 1], Vector2(l[i + 1].x, size.y), Vector2(l[i].x, size.y)]), c)
		draw_polyline(l, couleur.lightened(0.25), 3.0, true)


## La part des 2 heures déjà utilisée.
class Horloge extends Control:
	var part := 0.5
	var police: Font

	func _draw() -> void:
		var c := size / 2.0
		draw_circle(c, 23.0, Color("0f1d45"))
		draw_arc(c, 18.5, 0.0, TAU, 48, Color("2a3f7d"), 5.0, true)
		draw_arc(c, 18.5, -PI / 2.0, -PI / 2.0 + TAU * maxf(part, 0.02), 48, Color("ffa31a"), 5.0, true)
		var l := police.get_string_size("2 h", HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		draw_string(police, c + Vector2(-l / 2.0, 6), "2 h", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)
