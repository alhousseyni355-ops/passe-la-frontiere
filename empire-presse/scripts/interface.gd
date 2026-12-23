class_name Interface
extends CanvasLayer
## Tous les menus. L'interface est construite par le code et s'adapte au téléphone (vertical) et au PC.

const NUIT := Color("111826")
const NUIT2 := Color("2b3a5a")
const BLEU_NUIT := Color("23478a")
const PAPIER := Color("fbfaf6")
const CARTE := Color("ffffff")
const ENCRE := Color("1b2233")
const DOUX := Color("5a6377")
const TRAIT := Color("dcdfe6")
const ROUGE := Color("d7263d")
const OR := Color("ffc93c")
const VERT := Color("157f4f")
# onglet, nom, couleur du bouton
const ONGLETS := [["sujets", "Sujets", Color("e9a800")], ["editions", "Éditions", Color("d7263d")], ["pub", "Pub", Color("157f4f")],
	["equipe", "Équipe", Color("2563c9")], ["salles", "Gestion", Color("b8551a")], ["bilan", "Bilan", Color("7340a8")]]
const ICONES_SALLES := {"accueil": "accueil", "journalistes": "journalistes", "redaction": "redaction", "studio": "studio",
	"technique": "technique", "reunion": "reunion", "pause": "pause_cafe", "nettoyage": "nettoyage"}
const SALLE_ONGLET := {"sujets": "journalistes", "editions": "redaction", "pub": "accueil", "equipe": "pause"}
const ONGLET_SALLE := {"accueil": "pub", "nettoyage": "salles", "pause": "equipe", "reunion": "reunion", "journalistes": "sujets",
	"redaction": "stock", "studio": "editions", "technique": "salles"}

var normal: Font
var gras: Font
var titre: Font
var une: Font
var racine: Control
var monde: Monde
var camera: CameraJeu
var portrait := false
var ouvert := ""               # panneau ouvert
var vue := {}                  # sous-vue : {type, ...}

var _haut: MarginContainer
var _rang1: HBoxContainer
var _rang2: HBoxContainer
var _bloc_argent: PanelContainer
var _bloc_temps: PanelContainer
var _bloc_rep: PanelContainer
var _bloc_vitesses: HBoxContainer
var _bouton_menu: Button
var _solde: Label
var _solde_i: TextureRect
var _etoiles := []
var _heure: Label
var _jour: Label
var _argent: Label
var _rep: ProgressBar
var _rep_txt: Label
var _vitesses := []
var _objectif: PanelContainer
var _objectif_txt: Label
var _bas: MarginContainer
var _bas_ligne: HBoxContainer
var _boutons := {}
var _fil: PanelContainer
var _fil_txt: Label
var _fil_fond: StyleBoxFlat
var _panneau: PanelContainer
var _p_titre: Label
var _p_retour: Button
var _contenu: VBoxContainer
var _defile: ScrollContainer
var _voile: ColorRect
var _fenetre: PanelContainer
var _f_contenu: VBoxContainer
var _carte: PanelContainer
var _carte_t := 0.0
var _a_refaire := false
var _attente := 0.0
var _vivants: Array[Callable] = []
var _sons := {}
var _lecteurs := []
var muet := false
var _confirme := ""


func _ready() -> void:
	normal = load("res://assets/polices/Barlow-Medium.woff2")
	gras = load("res://assets/polices/Barlow-Bold.woff2")
	titre = load("res://assets/polices/BarlowCondensed-Bold.woff2")
	une = load("res://assets/polices/AbrilFatface.woff2")
	monde = get_node("../Monde")
	camera = get_node("../Camera")
	camera.monde = monde
	camera.salle_touchee.connect(_salle_touchee)
	for n in ["clic", "argent", "bien", "alerte", "jingle", "presse"]:
		_sons[n] = load("res://assets/sons/%s.wav" % n)
	for i in 4:
		var l := AudioStreamPlayer.new()
		l.volume_db = -9.0
		add_child(l)
		_lecteurs.append(l)
	_construire()
	get_window().size_changed.connect(_disposer)
	_disposer()
	Partie.message.connect(_message)
	Partie.changement.connect(func(): _a_refaire = true)
	Partie.edition_diffusee.connect(_resultat)
	Partie.dilemme_ouvert.connect(_dilemme)
	Partie.jour_termine.connect(_fin_de_jour)
	Partie.partie_finie.connect(_fin)
	Partie.evenement.connect(func(n, _i):
		if n == "antenne_debut": son("jingle")
		if n == "bouclage": son("presse"))
	_menu()


func son(n: String) -> void:
	if muet:
		return
	for l in _lecteurs:
		if not l.playing:
			l.stream = _sons[n]
			l.play()
			return


# ---------------------------------------------------------------- Petits outils de dessin

func _style(fond: Color, rayon := 10, marge := 10, bord := Color.TRANSPARENT, ep := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fond
	s.set_corner_radius_all(rayon)
	s.set_content_margin_all(marge)
	if ep > 0:
		s.border_color = bord
		s.set_border_width_all(ep)
	return s


func _texte(t: String, taille := 15, col := ENCRE, police: Font = null, retour := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", police if police else normal)
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if retour:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _bouton(t: String, action: Callable, genre := "plein", actif := true) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(44, 44)
	b.add_theme_font_override("font", gras)
	b.add_theme_font_size_override("font_size", 15)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = not actif
	b.clip_text = false
	var fond := {"plein": NUIT, "rouge": ROUGE, "or": OR, "clair": Color("dfe5ef"), "sombre": NUIT2, "bleu": Color("2563c9")}[genre] as Color
	var col := {"plein": Color.WHITE, "rouge": Color.WHITE, "or": NUIT, "clair": ENCRE, "sombre": Color.WHITE, "bleu": Color.WHITE}[genre] as Color
	for e in ["normal", "hover", "pressed", "disabled"]:
		var s := _style(fond, 9, 8)
		s.content_margin_left = 14
		s.content_margin_right = 14
		b.add_theme_stylebox_override(e, s)
	_teinter(b, fond)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, col)
	b.add_theme_color_override("font_disabled_color", Color("8a92a3"))
	b.pressed.connect(func():
		son("clic")
		action.call())
	return b


## Couleur d'un bouton en relief : le bord du bas est plus foncé, et il s'enfonce quand on appuie.
func _teinter(b: Button, fond: Color) -> void:
	for e in [["normal", fond, 4], ["hover", fond.lightened(0.07), 4], ["pressed", fond.darkened(0.08), 1], ["disabled", Color("e3e6ec"), 4]]:
		var s := b.get_theme_stylebox(e[0]) as StyleBoxFlat
		s.bg_color = e[1]
		s.border_color = (e[1] as Color).darkened(0.28 if e[0] != "disabled" else 0.1)
		s.border_width_bottom = e[2]
		s.content_margin_bottom = 7.0 + e[2]
		s.content_margin_top = 11.0 - e[2]


func _icone(nom: String, taille := 22, col := Color.WHITE) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load("res://assets/icones/%s.svg" % nom)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(taille, taille)
	t.modulate = col
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _bouton_icone(nom: String, action: Callable, fond := NUIT2, col := Color.WHITE, taille := 44) -> Button:
	var b := _bouton("", action)
	b.custom_minimum_size = Vector2(taille, 44)
	for e in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(e, _style(fond, 9, 4))
	_teinter(b, fond)
	var i := _icone(nom, 22, col)
	i.set_anchors_preset(Control.PRESET_CENTER)
	i.offset_left = -11
	i.offset_right = 11
	i.offset_top = -13
	i.offset_bottom = 9
	b.add_child(i)
	return b


func _ligne(sep := 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	h.mouse_filter = Control.MOUSE_FILTER_PASS
	return h


func _colonne(sep := 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_PASS
	return v


func _ajoute_carte(parent: Control, fond := CARTE, bord := TRAIT) -> VBoxContainer:
	var p := PanelContainer.new()
	var s := _style(fond, 10, 12, bord, 1)
	s.border_width_bottom = 3
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := _colonne(8)
	p.add_child(v)
	parent.add_child(p)
	return v


func _etiquette(t: String, fond: Color, col := Color.WHITE) -> PanelContainer:
	var p := PanelContainer.new()
	var s := _style(fond, 6, 2)
	s.content_margin_left = 8
	s.content_margin_right = 8
	p.add_theme_stylebox_override("panel", s)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(_texte(t, 13, col, gras))
	return p


func _jauge(v: float, col: Color, h := 8) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.max_value = 100
	b.value = v
	b.custom_minimum_size = Vector2(40, h)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := int(h / 2.0)
	b.add_theme_stylebox_override("background", _style(Color(0.5, 0.55, 0.65, 0.25), r, 0))
	b.add_theme_stylebox_override("fill", _style(col, r, 0))
	return b


func _couleur_niveau(v: float) -> Color:
	return VERT if v >= 60 else (Color("d98a00") if v >= 30 else ROUGE)


func _titre_section(t: String, parent: Control = null) -> void:
	(parent if parent else _contenu).add_child(_texte(t, 20, ENCRE, titre))


func _vide(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()


# ---------------------------------------------------------------- Construction de l'écran

func _construire() -> void:
	racine = Control.new()
	racine.set_anchors_preset(Control.PRESET_FULL_RECT)
	racine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(racine)
	var et := Etiquettes.new()
	et.monde = monde
	et.camera = camera
	et.police = gras
	et.set_anchors_preset(Control.PRESET_FULL_RECT)
	et.mouse_filter = Control.MOUSE_FILTER_IGNORE
	racine.add_child(et)
	# En haut : argent, heure, réputation, puis vitesse et réglages
	_haut = MarginContainer.new()
	_haut.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in ["margin_left", "margin_right", "margin_top"]:
		_haut.add_theme_constant_override(c, 8)
	racine.add_child(_haut)
	var deux := _colonne(6)
	deux.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_haut.add_child(deux)
	_rang1 = _ligne(6)
	_rang2 = _ligne(6)
	for l in [_rang1, _rang2]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		deux.add_child(l)
	_bloc_argent = _bloc(134)
	var ha := _ligne(7)
	_bloc_argent.add_child(ha)
	var ca := PanelContainer.new()
	ca.add_theme_stylebox_override("panel", _style(Color("1f9d55"), 6, 4))
	ca.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ca.add_child(_icone("argent", 18))
	ha.add_child(ca)
	var va := _colonne(-2)
	_argent = _texte("0 F", 20, OR, titre)
	va.add_child(_argent)
	var hs := _ligne(3)
	_solde_i = _icone("hausse", 11, Color("6fe39a"))
	_solde = _texte("", 14, Color("6fe39a"), gras)
	hs.add_child(_solde_i)
	hs.add_child(_solde)
	va.add_child(hs)
	ha.add_child(va)
	_bloc_temps = _bloc(98)
	(_bloc_temps.get_theme_stylebox("panel") as StyleBoxFlat).set_content_margin_all(0)
	var vt := _colonne(0)
	_bloc_temps.add_child(vt)
	var bandeau := PanelContainer.new()
	var sb := _style(ROUGE, 0, 0)
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	bandeau.add_theme_stylebox_override("panel", sb)
	_jour = _texte("Lundi", 13, Color.WHITE, gras)
	_jour.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bandeau.add_child(_jour)
	vt.add_child(bandeau)
	_heure = _texte("07:00", 24, Color.WHITE, titre)
	_heure.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_heure.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_heure.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vt.add_child(_heure)
	_bloc_rep = _bloc(136)
	var vr := _colonne(4)
	vr.alignment = BoxContainer.ALIGNMENT_CENTER
	_bloc_rep.add_child(vr)
	var hr := _ligne(1)
	vr.add_child(hr)
	for i in 5:
		var et2 := _icone("etoile", 17, OR)
		hr.add_child(et2)
		_etoiles.append(et2)
	_rep_txt = _texte("20", 16, Color.WHITE, gras)
	_rep_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rep_txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hr.add_child(_rep_txt)
	_rep = _jauge(20, OR, 7)
	vr.add_child(_rep)
	_bloc_vitesses = _ligne(5)
	_bloc_vitesses.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for v in [["pause", 0], ["v1", 1], ["v2", 2], ["v4", 4]]:
		var b := _bouton_icone(v[0], _vitesse.bind(v[1]), NUIT2, Color.WHITE, 46)
		_bloc_vitesses.add_child(b)
		_vitesses.append([b, v[1]])
		b.mouse_filter = Control.MOUSE_FILTER_STOP      # le toucher ne doit pas atteindre la salle derrière
	_bouton_menu = _bouton_icone("reglages", _menu, NUIT2, Color.WHITE, 46)
	_bouton_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	# Objectif du moment
	_objectif = PanelContainer.new()
	_objectif.add_theme_stylebox_override("panel", _style(OR, 10, 9))
	_objectif.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_objectif_txt = _texte("", 14, NUIT, gras, true)
	_objectif.add_child(_objectif_txt)
	racine.add_child(_objectif)
	# Fil d'infos
	_fil = PanelContainer.new()
	_fil_fond = _style(NUIT2, 9, 5)
	_fil.add_theme_stylebox_override("panel", _fil_fond)
	_fil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fil_txt = _texte("", 14, Color.WHITE, gras)
	_fil_txt.clip_text = true
	_fil_txt.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_fil_txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fil.add_child(_fil_txt)
	racine.add_child(_fil)
	# Gros boutons du bas
	_bas = MarginContainer.new()
	_bas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in ["margin_left", "margin_right", "margin_bottom"]:
		_bas.add_theme_constant_override(c, 8)
	racine.add_child(_bas)
	_bas_ligne = _ligne(6)
	_bas_ligne.alignment = BoxContainer.ALIGNMENT_CENTER
	_bas_ligne.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bas.add_child(_bas_ligne)
	for o in ONGLETS:
		var b := _bouton("", _onglet.bind(o[0]), "plein")
		_teinter(b, o[2])
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		b.custom_minimum_size = Vector2(56, 60)
		var v := _colonne(0)
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.offset_bottom = -4
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fonce: bool = o[0] == "sujets"
		v.add_child(_icone(o[0], 27, NUIT if fonce else Color.WHITE))
		var l := _texte(o[1], 14, NUIT if fonce else Color.WHITE, gras)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		b.add_child(v)
		_bas_ligne.add_child(b)
		_boutons[o[0]] = b
	# Panneau
	_panneau = PanelContainer.new()
	_panneau.add_theme_stylebox_override("panel", _style(BLEU_NUIT, 14, 8, Color("0f1c3a"), 2))
	_panneau.visible = false
	racine.add_child(_panneau)
	var pv := _colonne(8)
	_panneau.add_child(pv)
	var pt := _ligne(8)
	_p_retour = _bouton_icone("retour", func(): vue = {}; _remplir_panneau(true), Color("3d6bb8"))
	pt.add_child(_p_retour)
	_p_titre = _texte("", 26, Color.WHITE, titre, true)
	_p_titre.uppercase = true
	_p_titre.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_p_titre.autowrap_mode = TextServer.AUTOWRAP_OFF
	var mt := MarginContainer.new()
	mt.add_theme_constant_override("margin_left", 8)
	mt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mt.add_child(_p_titre)
	pt.add_child(mt)
	pt.add_child(_bouton_icone("fermer", fermer, ROUGE))
	pv.add_child(pt)
	_defile = ScrollContainer.new()
	_defile.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_defile.scroll_deadzone = 12
	_defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var feuille := PanelContainer.new()   # la feuille claire posée sur le panneau bleu
	feuille.add_theme_stylebox_override("panel", _style(PAPIER, 10, 9))
	feuille.size_flags_vertical = Control.SIZE_EXPAND_FILL
	feuille.add_child(_defile)
	pv.add_child(feuille)
	var barre := _defile.get_v_scroll_bar()
	barre.custom_minimum_size.x = 6
	barre.add_theme_stylebox_override("scroll", _style(Color("eceef2"), 3, 0))
	for e in ["grabber", "grabber_highlight", "grabber_pressed"]:
		barre.add_theme_stylebox_override(e, _style(Color("b4bccb"), 3, 0))
	_contenu = _colonne(10)
	var mc := MarginContainer.new()
	mc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mc.add_theme_constant_override("margin_right", 6)
	mc.mouse_filter = Control.MOUSE_FILTER_PASS
	mc.add_child(_contenu)
	_defile.add_child(mc)
	# Carte de résultat (JT, journal)
	_carte = PanelContainer.new()
	_carte.visible = false
	_carte.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed: _carte.visible = false)
	racine.add_child(_carte)
	# Fenêtre au centre
	_voile = ColorRect.new()
	_voile.color = Color(0.04, 0.06, 0.12, 0.6)
	_voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	_voile.visible = false
	racine.add_child(_voile)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_voile.add_child(c)
	_fenetre = PanelContainer.new()
	_fenetre.add_theme_stylebox_override("panel", _style(BLEU_NUIT, 18, 9, Color("0f1c3a"), 2))
	c.add_child(_fenetre)
	var interieur := PanelContainer.new()
	interieur.add_theme_stylebox_override("panel", _style(PAPIER, 12, 16))
	_fenetre.add_child(interieur)
	_f_contenu = _colonne(12)
	interieur.add_child(_f_contenu)


## Petit panneau sombre du haut de l'écran.
func _bloc(l: float) -> PanelContainer:
	var p := PanelContainer.new()
	var s := _style(NUIT, 9, 6, Color("33415f"), 1)
	s.border_width_bottom = 3
	p.add_theme_stylebox_override("panel", s)
	p.custom_minimum_size = Vector2(l, 48)
	return p


## Range les blocs du haut : deux lignes sur téléphone, une seule en largeur.
func _ranger_haut() -> void:
	for n in [_bloc_argent, _bloc_temps, _bloc_rep, _bloc_vitesses, _bouton_menu]:
		if n.get_parent():
			n.get_parent().remove_child(n)
	for l in [_rang1, _rang2]:
		_vide(l)
	var vide := func() -> Control:
		var c := Control.new()
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return c
	_bloc_rep.size_flags_horizontal = Control.SIZE_FILL
	_bloc_argent.size_flags_horizontal = Control.SIZE_EXPAND_FILL if portrait else Control.SIZE_FILL
	if portrait:
		for n in [_bloc_argent, _bloc_temps, _bloc_rep]:
			_rang1.add_child(n)
		for n in [_bloc_vitesses, vide.call(), _bouton_menu]:
			_rang2.add_child(n)
	else:
		for n in [_bloc_argent, vide.call(), _bloc_temps, _bloc_vitesses, vide.call(), _bloc_rep, _bouton_menu]:
			_rang1.add_child(n)
	_rang2.visible = portrait
	for b in _boutons.values():
		b.custom_minimum_size.x = 56 if portrait else 92
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL if portrait else Control.SIZE_SHRINK_CENTER


func _disposer() -> void:
	var w := get_window()
	var densite := maxf(DisplayServer.screen_get_scale(), 1.0) if OS.has_feature("web") else 1.0
	var css := Vector2(w.size) / densite
	portrait = css.x < css.y * 0.95
	var base := Vector2(400, 700) if portrait else Vector2(1100, 620)
	var f := clampf(minf(css.x / base.x, css.y / base.y), 0.8, 1.7)
	w.content_scale_size = Vector2i((css / f).round())
	if OS.has_feature("web") and densite >= 2.0:
		get_viewport().scaling_3d_scale = 0.75
	_ranger_haut()
	await get_tree().process_frame
	_placer()


func _placer() -> void:
	var t := racine.size
	_haut.position = Vector2.ZERO
	var h := _haut.get_combined_minimum_size().y
	_haut.size = Vector2(t.x, h)
	var hb := _bas.get_combined_minimum_size().y
	_bas.size = Vector2(t.x, hb)
	_bas.position = Vector2(0, t.y - hb)
	var hf := 30.0
	var lf := minf(t.x - 16.0, 640.0)
	_fil.size = Vector2(lf, hf)
	_fil.position = Vector2((t.x - lf) / 2, t.y - hb - hf - 6)
	var libre_bas := t.y - hb - hf - 12
	var larg_p := t.x - 12 if portrait else clampf(t.x * 0.4, 390, 480)
	if portrait:
		var hp := (libre_bas - h) * 0.66
		_panneau.position = Vector2(6, libre_bas - hp)
		_panneau.size = Vector2(larg_p, hp)
	else:
		_panneau.position = Vector2(t.x - larg_p - 8, h + 6)
		_panneau.size = Vector2(larg_p, libre_bas - h - 6)
	var lo := minf(t.x - 16.0, 470.0)
	if not portrait and _panneau.visible:
		lo = minf(lo, t.x - larg_p - 24)
	_objectif.size = Vector2(lo, 0)
	_objectif.position = Vector2(8, h + 6)
	_fenetre.custom_minimum_size.x = minf(t.x - 28.0, 440.0 if t.y > 560.0 else 660.0)   # écran bas : fenêtre plus large
	_carte.custom_minimum_size.x = minf(t.x - 24.0, 340.0)
	var z := Rect2(0, h / t.y, 1, (libre_bas - h) / t.y)
	if _panneau.visible:
		if portrait:
			z.size.y = (_panneau.position.y - h) / t.y
		else:
			z.size.x = 1.0 - (larg_p + 8) / t.x
	camera.zone = z


# ---------------------------------------------------------------- Vie de l'interface

func _process(delta: float) -> void:
	if absf(_haut.get_combined_minimum_size().y - _haut.size.y) > 0.5:
		_placer()   # la barre du haut est passée d'une à deux lignes, ou l'inverse
	for n in [_haut, _bas]:          # écran-titre : on ne montre que l'immeuble
		n.visible = not Partie.d.is_empty()
	_fil.visible = _haut.visible and _fil_txt.text != ""
	if Partie.d.is_empty():
		_objectif.visible = false
		return
	var d: Dictionary = Partie.d
	_heure.text = Donnees.heure(d.minute)
	_jour.text = "%s, jour %d" % [Donnees.JOURS[(d.jour - 1) % 7], d.jour]
	_argent.text = Donnees.francs(d.argent)
	_argent.add_theme_color_override("font_color", OR if d.argent >= 0 else Color("ff8b8b"))
	var solde: float = Partie._somme(d.recettes) - Partie._somme(d.depenses)
	_solde.text = ("+" if solde >= 0 else "") + Donnees.francs(solde)
	var cs := Color("6fe39a") if solde >= 0 else Color("ff9a9a")
	if _solde_i.modulate != cs:
		_solde.add_theme_color_override("font_color", cs)
		_solde_i.modulate = cs
		_solde_i.texture = load("res://assets/icones/%s.svg" % ("hausse" if solde >= 0 else "baisse"))
	_rep_txt.text = str(int(d.reputation))
	_rep.value = d.reputation
	for i in 5:
		_etoiles[i].modulate = OR if d.reputation >= (i + 1) * 20 - 0.5 else Color(1, 1, 1, 0.22)
	for v in _vitesses:
		var choisi: bool = v[1] == Partie.vitesse
		if not v[0].has_meta("choisi") or v[0].get_meta("choisi") != choisi:
			v[0].set_meta("choisi", choisi)
			_teinter(v[0], ROUGE if choisi else NUIT2)
	var o := Partie.objectif() if Partie.active else ""
	_objectif.visible = o != "" and not _voile.visible and not (portrait and (_carte.visible or _panneau.visible))
	if _objectif_txt.text != o:
		_objectif_txt.text = o
		_objectif.size.y = 0
	_attente += delta
	if _attente > 0.2:
		_attente = 0.0
		for f in _vivants:
			f.call()
		if _a_refaire and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_a_refaire = false
			if ouvert != "":
				_remplir_panneau(false)
	if _carte.visible:
		_carte.size = Vector2(_carte.custom_minimum_size.x, 0)
		_carte_t -= delta
		var cible := Vector2((racine.size.x - _carte.size.x) * 0.5, _haut.size.y + 10)
		if not portrait:
			cible.x = 12
			cible.y += _objectif.size.y + 8 if _objectif.visible else 0.0
		_carte.position = _carte.position.lerp(cible, minf(1.0, delta * 10))
		if _carte_t <= 0.0:
			_carte.visible = false


func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or _voile.visible:
		return
	match e.keycode:
		KEY_SPACE: _vitesse(0 if Partie.vitesse > 0 else 1)
		KEY_1: _vitesse(1)
		KEY_2: _vitesse(2)
		KEY_3: _vitesse(4)
		KEY_ESCAPE: fermer()


func _vitesse(v: int) -> void:
	Partie.vitesse = v


func _message(t: String, genre: String) -> void:
	_fil_txt.text = t
	_fil_fond.bg_color = {"info": NUIT2, "bien": VERT, "alerte": Color("b3202e"), "direct": Color("8a4fc4")}.get(genre, NUIT2)
	if genre == "alerte": son("alerte")
	elif genre == "bien": son("bien")


func _onglet(nom: String) -> void:
	if ouvert == nom and vue.is_empty():
		fermer()
	else:
		ouvrir(nom)


func ouvrir(nom: String, v := {}) -> void:
	if ouvert == "":
		camera.retenir()
	ouvert = nom
	vue = v
	_confirme = ""
	_panneau.visible = true
	_marquer(nom)
	_placer()
	if SALLE_ONGLET.has(nom):
		camera.montrer(SALLE_ONGLET[nom])
	elif nom == "salles" and v.has("salle"):
		camera.montrer(v.salle)
	else:
		camera.vue_generale()
	_remplir_panneau(true)


## Entoure de blanc le bouton du panneau ouvert.
func _marquer(nom: String) -> void:
	for k in _boutons:
		for e in ["normal", "hover"]:
			var s := _boutons[k].get_theme_stylebox(e) as StyleBoxFlat
			var ep := 3 if k == nom else 0
			s.border_width_left = ep
			s.border_width_right = ep
			s.border_width_top = ep
			s.border_width_bottom = 3 if k == nom else 4
			s.border_color = Color.WHITE if k == nom else s.bg_color.darkened(0.28)


func fermer() -> void:
	ouvert = ""
	vue = {}
	_panneau.visible = false
	_marquer("")
	_vivants.clear()
	_placer()
	camera.revenir()


func _salle_touchee(cle: String) -> void:
	if _voile.visible or not Partie.active:
		return
	son("clic")
	monde.visiter(cle)
	match ONGLET_SALLE[cle]:
		"reunion": ouvrir("sujets", {"type": "reunion"})
		"stock": ouvrir("editions", {"type": "stock"})
		"salles": ouvrir("salles", {"salle": cle})
		var o: ouvrir(o)
	camera.montrer(cle)


func _remplir_panneau(remonter: bool) -> void:
	var y := 0 if remonter else _defile.scroll_vertical
	_vivants.clear()
	_vide(_contenu)
	_p_retour.visible = vue.has("type")
	match ouvert:
		"sujets": _p_sujets()
		"editions": _p_editions()
		"pub": _p_pub()
		"equipe": _p_equipe()
		"salles": _p_salles()
		"bilan": _p_bilan()
	await get_tree().process_frame
	_defile.scroll_vertical = y


# ---------------------------------------------------------------- Panneau Sujets

## Cinq petits ronds, pleins ou vides (dessinés : ces signes manquent dans la police).
class Points extends Control:
	var n := 0

	func _init(valeur: int) -> void:
		n = valeur
		custom_minimum_size = Vector2(66, 14)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i in 5:
			draw_circle(Vector2(6 + i * 13, size.y / 2), 5.0, Color("d7263d") if i < n else Color("d3d8e2"))


func _duree(m: float) -> String:
	var n := int(m)
	return "%d h %02d" % [int(n / 60.0), n % 60] if n >= 60 else "%d min" % n


func _entete_sujet(v: VBoxContainer, s: Dictionary) -> void:
	var l := _ligne(6)
	l.add_child(_etiquette(s.theme, Donnees.COULEURS_THEMES[s.theme]))
	if s.has("potentiel") and s.potentiel == 5:
		l.add_child(_etiquette("SCOOP", OR, NUIT))
	if s.has("verifie"):
		l.add_child(_etiquette("Vérifié" if s.verifie else "Non vérifié", VERT if s.verifie else Color("8a5a00")))
	v.add_child(l)
	v.add_child(_texte(s.titre, 17, ENCRE, gras, true))


func _p_sujets() -> void:
	var d: Dictionary = Partie.d
	if vue.get("type", "") == "reunion":
		_p_titre.text = "Réunion du jour"
		if d.reunion_faite:
			var v := _ajoute_carte(_contenu)
			v.add_child(_texte("Priorité du jour : %s" % d.theme, 18, ENCRE, gras, true))
			v.add_child(_texte("Les reportages lancés sur ce thème aujourd'hui sont meilleurs. Prochaine réunion demain matin.", 15, DOUX, null, true))
			return
		_contenu.add_child(_texte("Choisis le thème prioritaire. Les reportages lancés sur ce thème aujourd'hui gagnent +%d de qualité, et l'équipe prend du moral. La réunion dure 30 minutes." % (6 + 4 * d.niveaux.reunion), 15, DOUX, null, true))
		var g := GridContainer.new()
		g.columns = 2
		g.add_theme_constant_override("h_separation", 8)
		g.add_theme_constant_override("v_separation", 8)
		_contenu.add_child(g)
		for t in Donnees.THEMES:
			var n := 0
			for s in d.sujets:
				if s.theme == t: n += 1
			var b := _bouton("%s (%d)" % [t, n], func():
				if Partie.reunion(t):
					vue = {}
					camera.montrer("reunion"))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_teinter(b, Donnees.COULEURS_THEMES[t])
			g.add_child(b)
		_contenu.add_child(_texte("Entre parenthèses : le nombre de sujets disponibles.", 14, DOUX, null, true))
		return
	if vue.get("type", "") == "envoyer":
		var s = Partie.sujet(vue.id)
		if s == null:
			vue = {}
			_p_retour.visible = false
		else:
			_p_titre.text = "Qui envoyer ?"
			_entete_sujet(_ajoute_carte(_contenu), s)
			for j in d.journalistes:
				var v := _ajoute_carte(_contenu)
				var l := _ligne()
				v.add_child(l)
				var c := _colonne(2)
				l.add_child(c)
				c.add_child(_texte(j.nom, 17, ENCRE, gras, true))
				c.add_child(_texte("Talent %d  •  Énergie %d" % [j.talent, j.energie], 14, DOUX, null, true))
				c.add_child(_texte(("Spécialiste de ce thème !" if j.specialite == s.theme else "Spécialité : " + j.specialite) , 14, VERT if j.specialite == s.theme else DOUX, gras if j.specialite == s.theme else null, true))
				if j.etat == "libre":
					l.add_child(_bouton("Envoyer\n%s" % _duree(Partie.duree_mission(j, s)), func():
						if Partie.envoyer(j.id, s.id): vue = {}, "rouge"))
				else:
					l.add_child(_bouton(_etat(j), func(): pass, "clair", false))
			return
	_p_titre.text = "Sujets du jour"
	var r := _bouton("Priorité du jour : %s" % d.theme if d.reunion_faite else "Faire la réunion du jour", func(): ouvrir("sujets", {"type": "reunion"}), "clair" if d.reunion_faite else "or")
	_contenu.add_child(r)
	for j in d.journalistes:
		if j.etat in ["mission", "mission_nuit"]:
			var v := _ajoute_carte(_contenu, Color("eef3fb"), Color("cbd8ec"))
			v.add_child(_texte("%s est sur le terrain" % j.nom, 15, ENCRE, gras, true))
			v.add_child(_texte(j.sujet.titre, 14, DOUX, null, true))
			var b := _jauge(0, Color("3457d5"))
			var t := _texte("", 14, DOUX, gras)
			v.add_child(b)
			v.add_child(t)
			var maj := func():
				if j.etat == "mission":
					b.value = 100.0 * (Partie.temps() - j.debut) / maxf(1.0, j.fin - j.debut)
					t.text = "Retour dans %s" % _duree(maxf(0, j.fin - Partie.temps()))
				else:
					t.text = "Reprend demain à 7h"
			maj.call()
			_vivants.append(maj)
	if d.sujets.is_empty():
		_contenu.add_child(_texte("Aucun sujet pour l'instant. De nouvelles idées arrivent toute la journée, surtout à 7h.", 15, DOUX, null, true))
	for s in d.sujets:
		var v := _ajoute_carte(_contenu)
		_entete_sujet(v, s)
		var li := _ligne(6)
		li.add_child(_texte("Intérêt", 14, DOUX))
		li.add_child(Points.new(s.potentiel))
		li.add_child(_texte("  Risque d'erreur %d %%" % int(s.risque * 100), 14, DOUX, null, true))
		v.add_child(li)
		var l := _ligne()
		v.add_child(l)
		var t := _texte("", 14, DOUX, null, true)
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_child(t)
		var maj := func(): t.text = "Expire dans %s" % _duree(maxf(0, s.expire - Partie.temps()))
		maj.call()
		_vivants.append(maj)
		l.add_child(_bouton("Envoyer quelqu'un", func(): vue = {"type": "envoyer", "id": s.id}; _remplir_panneau(true), "rouge"))


# ---------------------------------------------------------------- Panneau Éditions

func _p_editions() -> void:
	var d: Dictionary = Partie.d
	match vue.get("type", ""):
		"choisir": return _choisir_reportage()
		"pub": return _choisir_pub()
		"stock":
			_p_titre.text = "Rédaction : vérifier"
			_contenu.add_child(_texte("Un reportage non vérifié peut contenir une fausse information : procès et perte de réputation.", 15, DOUX, null, true))
			_stock()
			return
	_p_titre.text = "Éditions"
	# La prochaine édition en premier
	var ordre: Array = Donnees.ORDRE_EDITIONS.duplicate()
	ordre.sort_custom(func(a, b): return posmod(Donnees.EDITIONS[a].heure - d.minute - 1, 1440) < posmod(Donnees.EDITIONS[b].heure - d.minute - 1, 1440))
	for cle in ordre:
		var e: Dictionary = Donnees.EDITIONS[cle]
		var v := _ajoute_carte(_contenu)
		var l := _ligne()
		v.add_child(l)
		l.add_child(_texte(e.nom, 22, ENCRE, titre, true))
		var quand := _etiquette("", NUIT2)
		var ql: Label = quand.get_child(0)
		l.add_child(quand)
		var maj := func():
			var reste: int = e.heure - d.minute
			ql.text = "dans " + _duree(reste) if reste > 0 else "demain, " + Donnees.heure(e.heure)
			(quand.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = ROUGE if reste > 0 and reste <= 60 else NUIT2
		maj.call()
		_vivants.append(maj)
		v.add_child(_texte("Le public aime : " + ", ".join(Partie.themes_aimes(cle)), 14, DOUX, null, true))
		for i in e.places:
			var id: int = d.grille[cle].reportages[i]
			var r = Partie.reportage(id) if id >= 0 else null
			var nom: String = ("Une" if i == 0 else "Page %d" % (i + 1)) if cle == "journal" else ("Ouverture" if i == 0 else "Sujet %d" % (i + 1))
			var b := _bouton("", func(): vue = {"type": "choisir", "edition": cle, "place": i}; _remplir_panneau(true), "clair")
			_ligne_bouton(b, nom, r.titre if r else "Choisir un reportage", "%d" % int(Partie.valeur(r)) if r else "+", Donnees.COULEURS_THEMES[r.theme] if r else Color("9aa3b5"), r != null)
			v.add_child(b)
		if cle == "journal":
			var t := _ligne()
			t.add_child(_texte("Tirage : %s ex.\nCoût %s" % [Donnees.nombre(d.tirage), Donnees.francs(d.tirage * Donnees.COUT_IMPRESSION)], 15, ENCRE, gras, true))
			t.add_child(_bouton_icone("moins", Partie.changer_tirage.bind(-1), Color("e9ecf2"), ENCRE))
			t.add_child(_bouton_icone("plus", Partie.changer_tirage.bind(1), Color("e9ecf2"), ENCRE))
			v.add_child(t)
			var a := Partie.attrait("journal")
			if a > 0.0:
				v.add_child(_texte("Ventes estimées : environ %s ex. à %s" % [Donnees.nombre(snappedf(Partie.demande_journal(a), 100)), Donnees.francs(Donnees.PRIX_JOURNAL)], 14, VERT, gras, true))
		else:
			var c = Partie.contrat(d.grille[cle].pub)
			var prevue := Partie.audience_prevue(cle)
			var b := _bouton("", func(): vue = {"type": "pub", "edition": cle}; _remplir_panneau(true), "clair")
			_ligne_bouton(b, "Pub", "%s : %s" % [c.marque, Donnees.francs(c.prix)] if c else "Choisir une publicité", "" if c else "+", Color("d98a00") if c else Color("9aa3b5"), c != null)
			v.add_child(b)
			if Partie.attrait(cle) > 0.0:
				var ok: bool = c == null or prevue >= c.minimum
				v.add_child(_texte("Audience prévue : %s%s" % [Donnees.nombre(snappedf(prevue, 1000)), "" if ok else "  (la pub en demande %s)" % Donnees.nombre(c.minimum)], 14, VERT if ok else ROUGE, gras, true))
		v.add_child(_bouton("Remplir automatiquement", Partie.remplir.bind(cle), "plein"))
	_titre_section("Reportages en stock (%d)" % d.reportages.size())
	_stock()


func _ligne_bouton(b: Button, gauche: String, milieu: String, droite: String, col: Color, plein: bool) -> void:
	b.custom_minimum_size.y = 48
	var h := _ligne(8)
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 10
	h.offset_right = -10
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var g := _texte(gauche, 13, DOUX, gras)
	g.custom_minimum_size.x = 66
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(g)
	var m := _texte(milieu, 15, ENCRE if plein else DOUX, gras if plein else normal)
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	m.clip_text = true
	m.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	h.add_child(m)
	if droite != "":
		h.add_child(_etiquette(droite, col))
	b.add_child(h)


func _stock() -> void:
	var d: Dictionary = Partie.d
	if d.reportages.is_empty():
		_contenu.add_child(_texte("Le stock est vide. Envoie un journaliste sur un sujet.", 15, DOUX, null, true))
	for r in d.reportages:
		var v := _ajoute_carte(_contenu)
		_entete_sujet(v, r)
		v.add_child(_texte("Qualité %d  •  Fraîcheur %d %%%s" % [r.qualite, Partie.fraicheur(r) * 100, "  •  déjà passé %d fois" % r.passages if r.passages > 0 else ""], 14, DOUX, null, true))
		if not r.verifie:
			if not d.verif.is_empty() and d.verif.id == r.id:
				var b := _jauge(0, VERT)
				v.add_child(b)
				var maj := func(): b.value = 100.0 * (Partie.temps() - d.verif.debut) / maxf(1, d.verif.fin - d.verif.debut) if not d.verif.is_empty() else 100.0
				maj.call()
				_vivants.append(maj)
			else:
				v.add_child(_bouton("Vérifier (%d min)  •  risque %d %%" % [Partie.duree_verification(), int(r.risque * 100)], Partie.verifier.bind(r.id), "or", d.verif.is_empty()))


func _choisir_reportage() -> void:
	var d: Dictionary = Partie.d
	var e: Dictionary = Donnees.EDITIONS[vue.edition]
	_p_titre.text = "%s : place %d" % [e.nom, vue.place + 1]
	_contenu.add_child(_texte("Le public aime : " + ", ".join(Partie.themes_aimes(vue.edition)), 15, DOUX, null, true))
	if d.grille[vue.edition].reportages[vue.place] >= 0:
		_contenu.add_child(_bouton("Retirer ce reportage", func(): Partie.placer(vue.edition, vue.place, -1); vue = {}, "clair"))
	var liste: Array = d.reportages.duplicate()
	liste.sort_custom(func(a, b): return Partie.note_pour(a, vue.edition) > Partie.note_pour(b, vue.edition))
	if liste.is_empty():
		_contenu.add_child(_texte("Aucun reportage en stock. Envoie d'abord un journaliste sur un sujet.", 15, DOUX, null, true))
	for r in liste:
		var v := _ajoute_carte(_contenu)
		_entete_sujet(v, r)
		var l := _ligne()
		v.add_child(l)
		l.add_child(_texte("Note pour ce public : %d\nQualité %d  •  Fraîcheur %d %%" % [Partie.note_pour(r, vue.edition), r.qualite, Partie.fraicheur(r) * 100], 14, DOUX, null, true))
		l.add_child(_bouton("Choisir", func(): Partie.placer(vue.edition, vue.place, r.id); vue = {}, "rouge"))


func _choisir_pub() -> void:
	var d: Dictionary = Partie.d
	_p_titre.text = "Pub du " + Donnees.EDITIONS[vue.edition].nom
	var prevue := Partie.audience_prevue(vue.edition)
	_contenu.add_child(_texte("Audience prévue : %s. L'annonceur paie seulement si son minimum est atteint." % Donnees.nombre(snappedf(prevue, 1000)), 15, DOUX, null, true))
	if d.grille[vue.edition].pub >= 0:
		_contenu.add_child(_bouton("Retirer la pub", func(): Partie.placer_pub(vue.edition, -1); vue = {}, "clair"))
	if d.contrats.is_empty():
		_contenu.add_child(_texte("Tu n'as aucun contrat signé.", 15, DOUX, null, true))
		_contenu.add_child(_bouton("Voir les annonceurs", func(): ouvrir("pub"), "rouge"))
	for c in d.contrats:
		var v := _ajoute_carte(_contenu)
		var l := _ligne()
		v.add_child(l)
		var ok: bool = prevue >= c.minimum
		var t := _colonne(2)
		l.add_child(t)
		t.add_child(_texte("%s : %s" % [c.marque, Donnees.francs(c.prix)], 17, ENCRE, gras, true))
		t.add_child(_texte("Minimum %s téléspectateurs" % Donnees.nombre(c.minimum), 14, VERT if ok else ROUGE, gras, true))
		l.add_child(_bouton("Choisir", func(): Partie.placer_pub(vue.edition, c.id); vue = {}, "rouge"))


# ---------------------------------------------------------------- Panneau Pub

func _p_pub() -> void:
	var d: Dictionary = Partie.d
	_p_titre.text = "Publicité"
	_contenu.add_child(_texte("Signe un contrat, puis place-le dans un JT. Il est payé à chaque passage si l'audience minimum est atteinte.", 15, DOUX, null, true))
	_titre_section("Mes contrats (%d / 5)" % d.contrats.size())
	if d.contrats.is_empty():
		_contenu.add_child(_texte("Aucun contrat pour l'instant.", 15, DOUX, null, true))
	for c in d.contrats:
		var v := _ajoute_carte(_contenu, Color("fff8e3"), Color("f0dca0"))
		_ligne_contrat(v, c, _bouton("Rompre", Partie.rompre.bind(c.id), "clair"))
	_titre_section("Propositions du jour")
	if d.offres.is_empty():
		_contenu.add_child(_texte("Plus d'offre aujourd'hui. Les annonceurs rappellent demain à 7h.", 15, DOUX, null, true))
	for o in d.offres:
		_ligne_contrat(_ajoute_carte(_contenu), o, _bouton("Signer", Partie.signer.bind(o.id), "rouge"))


func _ligne_contrat(v: VBoxContainer, c: Dictionary, b: Button) -> void:
	var l := _ligne()
	v.add_child(l)
	var t := _colonne(2)
	l.add_child(t)
	t.add_child(_texte(c.marque, 17, ENCRE, gras, true))
	t.add_child(_texte("%s par passage, %d passage%s" % [Donnees.francs(c.prix), c.reste, "s" if c.reste > 1 else ""], 15, VERT, gras, true))
	t.add_child(_texte("Audience minimum : %s" % Donnees.nombre(c.minimum), 14, DOUX, null, true))
	l.add_child(b)


# ---------------------------------------------------------------- Panneau Équipe

func _etat(j: Dictionary) -> String:
	return {"libre": "Disponible", "mission": "En mission", "mission_nuit": "En mission", "pause": "En pause", "reunion": "En réunion", "maison": "À la maison"}[j.etat]


func _jauge_nommee(parent: Control, nom: String, v: float) -> void:
	var l := _ligne(8)
	var t := _texte(nom, 14, DOUX)
	t.custom_minimum_size.x = 58
	l.add_child(t)
	l.add_child(_jauge(v, _couleur_niveau(v)))
	var n := _texte(str(int(v)), 14, ENCRE, gras)
	n.custom_minimum_size.x = 26
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.add_child(n)
	parent.add_child(l)


func _p_equipe() -> void:
	var d: Dictionary = Partie.d
	_p_titre.text = "Équipe"
	_titre_section("Journalistes (%d / %d)" % [d.journalistes.size(), Partie.places_journalistes()])
	for j in d.journalistes:
		var v := _ajoute_carte(_contenu)
		var l := _ligne()
		v.add_child(l)
		l.add_child(_texte(j.nom, 17, ENCRE, gras, true))
		l.add_child(_etiquette(_etat(j), VERT if j.etat == "libre" else NUIT2))
		v.add_child(_texte("Spécialité %s  •  %s par jour" % [j.specialite, Donnees.francs(j.salaire)], 14, DOUX, null, true))
		_jauge_nommee(v, "Talent", j.talent)
		_jauge_nommee(v, "Énergie", j.energie)
		_jauge_nommee(v, "Moral", j.moral)
		var b := HFlowContainer.new()
		b.add_theme_constant_override("h_separation", 6)
		b.add_theme_constant_override("v_separation", 6)
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		v.add_child(b)
		b.add_child(_bouton("Pause", Partie.mettre_en_pause.bind(j.id), "clair", j.etat == "libre" and j.energie < 85))
		b.add_child(_bouton("Prime %s" % Donnees.francs(Donnees.COUT_PRIME), Partie.prime.bind(j.id), "clair"))
		var cle: String = "renvoi%d" % j.id
		b.add_child(_bouton("Sûr ? Renvoyer" if _confirme == cle else "Renvoyer", func():
			if _confirme == cle:
				_confirme = ""
				Partie.licencier(j.id)
			else:
				_confirme = cle
				_remplir_panneau(false), "rouge" if _confirme == cle else "clair"))
	_titre_section("Candidats du jour")
	if d.candidats.is_empty():
		_contenu.add_child(_texte("Plus de candidat aujourd'hui. Reviens demain.", 15, DOUX, null, true))
	for c in d.candidats:
		var v := _ajoute_carte(_contenu)
		var l := _ligne()
		v.add_child(l)
		var t := _colonne(2)
		l.add_child(t)
		t.add_child(_texte(c.nom, 17, ENCRE, gras, true))
		t.add_child(_texte("Talent %d  •  %s" % [c.talent, c.specialite], 15, ENCRE, null, true))
		t.add_child(_texte("%s par jour (2 jours d'avance)" % Donnees.francs(c.salaire), 14, DOUX, null, true))
		l.add_child(_bouton("Recruter", Partie.recruter.bind(c.id), "rouge"))
	_titre_section("Personnel de la maison")
	var v := _ajoute_carte(_contenu)
	for k in Donnees.PERSONNEL:
		var p: Dictionary = Donnees.PERSONNEL[k]
		v.add_child(_texte("%s, %s : %s par jour" % [p.nom, p.role.to_lower(), Donnees.francs(p.salaire)], 15, ENCRE, null, true))


# ---------------------------------------------------------------- Panneau Gestion

func _p_salles() -> void:
	var d: Dictionary = Partie.d
	_p_titre.text = "Gestion"
	if vue.has("salle"):
		_carte_salle(vue.salle, true)
	# Les comptes du jour : gains - dépenses = solde
	var c := _ajoute_carte(_contenu)
	var paye: bool = d.minute >= Donnees.DESCENTE
	var gains: float = Partie._somme(d.recettes)
	var dep: float = Partie._somme(d.depenses) + (0 if paye else Partie.total_salaires())
	var l := _ligne(8)
	c.add_child(l)
	_montant(l, "Gains du jour", gains, "hausse", VERT)
	_montant(l, "Dépenses", dep, "baisse", ROUGE)
	c.add_child(HSeparator.new())
	var solde := gains - dep
	var l2 := _ligne()
	c.add_child(l2)
	l2.add_child(_texte("Solde", 17, ENCRE, gras, true))
	l2.add_child(_texte(("+" if solde >= 0 else "") + Donnees.francs(solde), 24, VERT if solde >= 0 else ROUGE, titre))
	if not paye:
		c.add_child(_texte("Les salaires de ce soir (%s) sont déjà comptés." % Donnees.francs(Partie.total_salaires()), 14, DOUX, null, true))
	for cle in Donnees.SALLES:
		if cle != vue.get("salle", ""):
			_carte_salle(cle, false)
	var v := _ajoute_carte(_contenu)
	v.add_child(_texte("Entretien", 20, ENCRE, titre))
	_jauge_nommee(v, "Propreté", d.proprete)
	_jauge_nommee(v, "Matériel", d.materiel)
	v.add_child(_texte("Un immeuble sale fait baisser le moral. Un matériel usé tombe en panne pendant le JT.", 14, DOUX, null, true))
	v.add_child(_bouton("Tout nettoyer et réviser : %s" % Donnees.francs(Donnees.COUT_ENTRETIEN), Partie.entretenir, "or", d.proprete < 95 or d.materiel < 95))


func _montant(parent: Control, nom: String, n: float, icone: String, col: Color) -> void:
	var v := _colonne(0)
	parent.add_child(v)
	v.add_child(_texte(nom, 14, DOUX, gras))
	var l := _ligne(5)
	l.add_child(_icone(icone, 13, col))
	l.add_child(_texte(Donnees.francs(n), 20, col, titre))
	v.add_child(l)


func _carte_salle(cle: String, choisie: bool) -> void:
	var s: Dictionary = Donnees.SALLES[cle]
	var n: int = Partie.d.niveaux[cle]
	var eq := Partie.effectif(cle)
	var pl := Partie.places(cle)
	var v := _ajoute_carte(_contenu, Color("eaf1fd") if choisie else CARTE, Color("2563c9") if choisie else TRAIT)
	var l := _ligne(10)
	v.add_child(l)
	var ic := PanelContainer.new()
	ic.add_theme_stylebox_override("panel", _style((s.couleur as Color).darkened(0.3), 9, 9))
	ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	ic.add_child(_icone(ICONES_SALLES[cle], 28))
	l.add_child(ic)
	var t := _colonne(1)
	l.add_child(t)
	var l1 := _ligne()
	t.add_child(l1)
	l1.add_child(_texte(s.nom, 20, ENCRE, titre, true))
	l1.add_child(_etiquette("Niveau %d / 3" % n, VERT if n == 3 else NUIT2))
	t.add_child(_texte(s.role, 14, DOUX, null, true))
	# Employés
	var le := _ligne(8)
	v.add_child(le)
	var tm := _texte(s.metiers, 15, ENCRE, gras)
	tm.custom_minimum_size.x = 128
	le.add_child(tm)
	le.add_child(_jauge(100.0 * eq / pl, Color("2563c9"), 10))
	le.add_child(_texte("%d / %d" % [eq, pl], 16, ENCRE, gras))
	# Argent
	var la := _ligne(14)
	v.add_child(la)
	if Donnees.POSTE_RECETTE.has(cle):
		_montant(la, "Gains du jour", Partie.gains(cle), "hausse", VERT)
	_montant(la, "Salaires par jour", Partie.salaires(cle), "baisse", ROUGE)
	# Actions
	var b := HFlowContainer.new()
	b.add_theme_constant_override("h_separation", 6)
	b.add_theme_constant_override("v_separation", 6)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	v.add_child(b)
	if cle == "journalistes":
		b.add_child(_bouton("Voir l'équipe", func(): ouvrir("equipe"), "bleu"))
	else:
		b.add_child(_bouton("Recruter : %s" % Donnees.francs(s.salaire * 2), func():
			if Partie.embaucher(cle): camera.montrer(cle), "bleu", eq < pl))
		if eq > mini(1, Donnees.EFFECTIFS_DEPART[cle]):
			b.add_child(_bouton("Réduire", Partie.reduire.bind(cle), "clair"))
	if n < 3:
		b.add_child(_bouton("Améliorer : %s" % Donnees.francs(s.prix[n - 1]), func():
			if Partie.ameliorer(cle):
				son("argent")
				camera.montrer(cle), "rouge", Partie.d.argent >= s.prix[n - 1]))
		if choisie or n == 1:
			v.add_child(_texte("Travaux : " + s.effet, 14, DOUX, null, true))


# ---------------------------------------------------------------- Panneau Bilan

func _comptes(v: VBoxContainer, r: Dictionary, dep: Dictionary) -> void:
	var total := 0.0
	for t in [[r, 1.0, VERT], [dep, -1.0, ROUGE]]:
		for k in t[0]:
			total += t[0][k] * t[1]
			_ligne_compte(v, k, t[0][k] * t[1], t[2])
	if r.is_empty() and dep.is_empty():
		v.add_child(_texte("Rien pour l'instant.", 15, DOUX))
	else:
		v.add_child(HSeparator.new())
		_ligne_compte(v, "Résultat", total, VERT if total >= 0 else ROUGE, 18)


func _ligne_compte(v: VBoxContainer, nom: String, n: float, col: Color, taille := 15) -> void:
	var l := _ligne()
	l.add_child(_texte(nom, taille, ENCRE, gras if taille > 15 else normal, true))
	l.add_child(_texte(("+" if n >= 0 else "") + Donnees.francs(n), taille, col, gras))
	v.add_child(l)


func _p_bilan() -> void:
	var d: Dictionary = Partie.d
	_p_titre.text = "Bilan"
	var o := _ajoute_carte(_contenu, NUIT, NUIT)
	o.add_child(_texte("Objectif : 100 de réputation", 19, Color.WHITE, titre, true))
	o.add_child(_jauge(d.reputation, OR, 12))
	o.add_child(_texte("Tu en es à %d. Deviens le premier groupe de presse du pays." % int(d.reputation) if not d.gagne else "Objectif atteint ! Tu es numéro 1. Continue aussi longtemps que tu veux.", 15, Color("d5dbe8"), null, true))
	_titre_section("Aujourd'hui")
	_comptes(_ajoute_carte(_contenu), d.recettes, d.depenses)
	_titre_section("Concurrence, dernières audiences")
	var v := _ajoute_carte(_contenu)
	var vu := false
	for cle in ["matin", "midi", "soir"]:
		if d.resultats.has(cle):
			vu = true
			v.add_child(_texte(Donnees.EDITIONS[cle].nom, 17, ENCRE, titre))
			_barres(v, d.resultats[cle].scores, ENCRE)
	if not vu:
		v.add_child(_texte("Les audiences arrivent après le premier JT.", 15, DOUX, null, true))
	if d.historique.size() >= 2:
		_titre_section("Argent, jour après jour")
		var g := Courbe.new()
		g.valeurs = d.historique.map(func(x): return x.argent)
		g.police = gras
		g.custom_minimum_size = Vector2(100, 130)
		_ajoute_carte(_contenu).add_child(g)


func _barres(v: VBoxContainer, scores: Array, col: Color) -> void:
	var maxi := 1.0
	for s in scores:
		maxi = maxf(maxi, s.audience)
	for s in scores:
		var l := _ligne(8)
		var t := _texte(s.nom, 14, col, gras if s.moi else normal)
		t.custom_minimum_size.x = 84
		l.add_child(t)
		l.add_child(_jauge(100.0 * s.audience / maxi, ROUGE if s.moi else Color("8793aa"), 10))
		var n := _texte(Donnees.nombre(snappedf(s.audience, 1000)), 14, col, gras)
		n.custom_minimum_size.x = 66
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.add_child(n)
		v.add_child(l)


class Courbe extends Control:
	var valeurs: Array = []
	var police: Font

	func _draw() -> void:
		var mini := 0.0
		var maxi := 1.0
		for v in valeurs:
			mini = minf(mini, v)
			maxi = maxf(maxi, v)
		var h := size.y - 22.0
		var pts := PackedVector2Array()
		for i in valeurs.size():
			pts.append(Vector2(6 + (size.x - 12) * i / maxf(1, valeurs.size() - 1), 18 + (h - 18) * (1.0 - (valeurs[i] - mini) / (maxi - mini))))
		var zero := 18 + (h - 18) * (1.0 - (0.0 - mini) / (maxi - mini))
		draw_line(Vector2(0, zero), Vector2(size.x, zero), Color("c9cfda"), 1.0)
		draw_polyline(pts, Color("157f4f"), 3.0, true)
		draw_circle(pts[pts.size() - 1], 5.0, Color("157f4f"))
		var t := Donnees.francs(valeurs[valeurs.size() - 1])
		draw_string(police, Vector2(0, 12), t, HORIZONTAL_ALIGNMENT_RIGHT, size.x, 14, Color("1b2233"))
		draw_string(police, Vector2(0, size.y - 3), "Jour %d" % maxi_jour(true), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("5a6377"))
		draw_string(police, Vector2(0, size.y - 3), "Jour %d" % maxi_jour(false), HORIZONTAL_ALIGNMENT_RIGHT, size.x, 13, Color("5a6377"))

	func maxi_jour(premier: bool) -> int:
		var h: Array = Partie.d.historique
		return h[0].jour if premier else h[h.size() - 1].jour


# ---------------------------------------------------------------- Cartes de résultat

func _resultat(r: Dictionary) -> void:
	_vide(_carte)
	_carte.size = Vector2.ZERO
	var v := _colonne(6)
	if r.edition == "journal":
		_carte.add_theme_stylebox_override("panel", _style(Color("fffdf6"), 6, 14, Color("cfc8b8"), 1))
		_carte.add_child(v)
		var m := _texte("Empire Presse", 30, NUIT, une)
		m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(m)
		v.add_child(HSeparator.new())
		var t := _texte(r.titre, 21, NUIT, une, true)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(t)
		v.add_child(HSeparator.new())
		v.add_child(_texte("%s vendus sur %s imprimés" % [Donnees.nombre(r.vendus), Donnees.nombre(r.tirage)], 16, ENCRE, gras, true))
		v.add_child(_texte("+%s" % Donnees.francs(r.recette), 18, VERT, gras))
		if r.demande > r.tirage * 1.1:
			v.add_child(_texte("Tout est parti ! Tu peux augmenter le tirage.", 14, DOUX, null, true))
		elif r.vendus < r.tirage * 0.7:
			v.add_child(_texte("Trop d'invendus. Baisse le tirage ou améliore la une.", 14, ROUGE, null, true))
	else:
		_carte.add_theme_stylebox_override("panel", _style(NUIT, 14, 14, ROUGE if r.rang > 1 else OR, 2))
		_carte.add_child(v)
		var l := _ligne()
		v.add_child(l)
		l.add_child(_texte(r.nom, 24, Color.WHITE, titre, true))
		if r.vide:
			l.add_child(_etiquette("Écran noir", ROUGE))
		else:
			l.add_child(_etiquette("1er sur 3" if r.rang == 1 else "%de sur 3" % r.rang, OR if r.rang == 1 else NUIT2, NUIT if r.rang == 1 else Color.WHITE))
		_barres(v, r.scores, Color.WHITE)
		if r.pub > 0:
			v.add_child(_texte("Pub %s : +%s" % [r.marque, Donnees.francs(r.pub)], 16, Color("7be0a8"), gras, true))
		elif r.pub_ratee:
			v.add_child(_texte("%s ne paie pas : audience trop basse." % r.marque, 15, Color("ff9d9d"), gras, true))
		elif not r.vide:
			v.add_child(_texte("Aucune pub dans cette édition.", 15, Color("d5dbe8"), null, true))
		v.add_child(_texte("Réputation %s%s" % ["+" if r.reputation > 0 else "", str(snappedf(r.reputation, 0.1)).replace(".", ",")], 15, Color("7be0a8") if r.reputation > 0 else Color("ff9d9d"), gras))
	if r.get("pub", 0) > 0 or r.get("recette", 0) > 0:
		son("argent")
	_carte.visible = true
	_carte.position = Vector2((racine.size.x - _carte.custom_minimum_size.x) * 0.5 if portrait else 12.0, -240)
	_carte_t = 6.5


# ---------------------------------------------------------------- Fenêtres

func _ouvre_fenetre() -> void:
	_vide(_f_contenu)
	_fenetre.size = Vector2.ZERO
	_voile.visible = true
	_carte.visible = false


func _ferme_fenetre() -> void:
	_voile.visible = false
	Partie.en_attente = false


func _bouton_large(t: String, a: Callable, genre := "plein", actif := true) -> void:
	var b := _bouton(t, a, genre, actif)
	b.custom_minimum_size.y = 52
	b.add_theme_font_size_override("font_size", 17)
	if t.length() > 32:
		b.add_theme_font_size_override("font_size", 15)
	_f_contenu.add_child(b)


func _menu() -> void:
	var en_cours := Partie.active
	Partie.en_attente = true
	_ouvre_fenetre()
	var t := _texte("Empire Presse", 44, NUIT, une)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_f_contenu.add_child(t)
	var s := _texte("Dirige ton groupe de presse privée : le journal télévisé et le journal papier.", 16, DOUX, null, true)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_f_contenu.add_child(s)
	if en_cours:
		_bouton_large("Reprendre", _ferme_fenetre, "rouge")
		_bouton_large("Sauvegarder", func():
			Partie.sauvegarder()
			_ferme_fenetre()
			_message("Partie sauvegardée.", "bien"), "clair")
	elif Partie.sauvegarde_existe():
		_bouton_large("Continuer ma partie", func():
			if Partie.charger():
				_demarrer()
				if not Partie.absence.is_empty(): _retour()
			else: _nouvelle(), "rouge")
	var cle := "nouvelle"
	var risque := en_cours or Partie.sauvegarde_existe()
	_bouton_large("Sûr ? La partie actuelle sera effacée" if _confirme == cle else "Nouvelle partie", func():
		if risque and _confirme != cle:
			_confirme = cle
			_menu()
		else:
			_confirme = ""
			_nouvelle(), "clair" if risque and _confirme != cle else "rouge")
	_bouton_large("Comment jouer", _aide, "clair")
	_bouton_large("Son : %s" % ("coupé" if muet else "activé"), func():
		muet = not muet
		_menu(), "clair")


func _aide() -> void:
	_ouvre_fenetre()
	_f_contenu.add_child(_texte("Comment jouer", 30, ENCRE, titre))
	for p in ["7h : l'équipe arrive. Envoie tes journalistes sur les sujets.",
			"9h30, midi et 19h : le JT passe à l'antenne. Remplis les places avec tes reportages et ajoute une pub.",
			"21h : le journal papier part à l'imprimerie. Il est vendu le lendemain à 6h.",
			"22h : la descente. Tout le monde rentre et tu paies les salaires.",
			"Vérifie les reportages à la rédaction, sinon gare aux fausses informations !",
			"Touche une salle pour y entrer. Glisse pour te déplacer, pince ou utilise la molette pour zoomer."]:
		var l := _ligne(10)
		var i := _icone("valide", 20, ROUGE)
		i.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		l.add_child(i)
		l.add_child(_texte(p, 16, ENCRE, null, true))
		_f_contenu.add_child(l)
	_bouton_large("Compris", _menu, "rouge")


func _nouvelle() -> void:
	Partie.nouvelle_partie()
	_demarrer()


func _demarrer() -> void:
	monde.installer()
	fermer()
	camera.vue_depart()
	_ferme_fenetre()
	_fil_txt.text = "Bienvenue ! L'équipe arrive à 7h."


## Ce qui s'est passé pendant que le jeu était fermé.
func _retour() -> void:
	var a: Dictionary = Partie.absence
	Partie.en_attente = true
	_ouvre_fenetre()
	var t := _texte("Heureux de te revoir", 32, ENCRE, titre, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_f_contenu.add_child(t)
	var p := _texte("Pendant ton absence (%s), l'accueil a reçu %s personnes." % [_duree(a.heures * 60.0), Donnees.nombre(a.clients)], 16, DOUX, null, true)
	p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_f_contenu.add_child(p)
	var v := _ajoute_carte(_f_contenu, Color("e7f6ec"), Color("bfe3cc"))
	var g := _texte("+" + Donnees.francs(a.gain), 38, VERT, titre)
	g.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(g)
	if a.heures > a.comptees:
		var q := _texte("Seules les 8 premières heures comptent.", 14, DOUX, null, true)
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_f_contenu.add_child(q)
	son("argent")
	_bouton_large("Continuer", _ferme_fenetre, "rouge")


## Utilisé par les tests : passe le menu.
func demarrer_direct() -> void:
	_demarrer()


func _dilemme(q: Dictionary) -> void:
	son("alerte")
	_ouvre_fenetre()
	var e := _ligne()
	e.add_child(_etiquette("Décision à prendre", ROUGE))
	_f_contenu.add_child(e)
	_f_contenu.add_child(_texte(q.titre, 30, ENCRE, titre, true))
	_f_contenu.add_child(_texte(q.texte, 17, ENCRE, null, true))
	for c in q.choix:
		_bouton_large(c.nom, func():
			_ferme_fenetre()
			Partie.choisir(c), "plein" if c == q.choix[0] else "clair")


func _fin_de_jour(b: Dictionary) -> void:
	Partie.en_attente = true
	_ouvre_fenetre()
	var h := _ligne()
	h.add_child(_texte("Fin du jour %d" % b.jour, 30, ENCRE, titre, true))
	h.add_child(_etiquette("Réputation %d / 100" % int(b.reputation), NUIT2))
	_f_contenu.add_child(h)
	# Deux colonnes : ce qui rentre, ce qui sort
	var deux := _ligne(14)
	_f_contenu.add_child(deux)
	for q in [["Gains", b.recettes, VERT], ["Dépenses", b.depenses, ROUGE]]:
		var v := _colonne(4)
		deux.add_child(v)
		v.add_child(_texte(q[0], 19, q[2], titre))
		if q[1].is_empty():
			v.add_child(_texte("Rien", 14, DOUX))
		for k in q[1]:
			var l := _ligne(4)
			l.add_child(_texte(k, 14, ENCRE, null, true))
			l.add_child(_texte(Donnees.francs(q[1][k]), 14, q[2], gras))
			v.add_child(l)
	var solde: float = Partie._somme(b.recettes) - Partie._somme(b.depenses)
	var c := _ajoute_carte(_f_contenu, Color("e7f6ec") if solde >= 0 else Color("fdecec"), Color("bfe3cc") if solde >= 0 else Color("f0c4c4"))
	var ls := _ligne()
	c.add_child(ls)
	var ts := _texte("Solde du jour", 17, ENCRE, gras, true)
	ts.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ls.add_child(ts)
	ls.add_child(_texte(("+" if solde >= 0 else "") + Donnees.francs(solde), 28, VERT if solde >= 0 else ROUGE, titre))
	_bouton_large("Continuer", _ferme_fenetre, "rouge")


func _fin(gagne: bool) -> void:
	_ouvre_fenetre()
	Partie.en_attente = true
	if gagne:
		son("jingle")
		_f_contenu.add_child(_texte("Numéro 1 du pays !", 38, VERT, titre, true))
		_f_contenu.add_child(_texte("Ton groupe de presse atteint 100 de réputation au jour %d. Tout le monde lit ton journal et regarde ton JT." % (Partie.d.jour - 1), 17, ENCRE, null, true))
		_bouton_large("Continuer la partie", _ferme_fenetre, "rouge")
	else:
		son("alerte")
		_f_contenu.add_child(_texte("Faillite", 38, ROUGE, titre))
		_f_contenu.add_child(_texte("Les dettes sont trop lourdes et la banque ferme le journal. Tu as tenu %d jours. Conseil : remplis chaque JT, vends de la pub et surveille le tirage." % (Partie.d.jour - 1), 17, ENCRE, null, true))
		_bouton_large("Nouvelle partie", _nouvelle, "rouge")
