class_name Interface
extends CanvasLayer
## Tous les menus. L'écran est construit par le code, pensé pour un téléphone tenu debout ;
## sur un écran large, le menu ouvert se range à droite.

const NUIT := Color("15233f")
const MARINE := Color("1f3a6d")
const BLEU := Color("2563c9")
const ORANGE := Color("ff7a1a")
const VERT := Color("1f9d55")
const VERT_TXT := Color("12783f")
const ROUGE := Color("d7263d")
const OR := Color("ffc93c")
const PAPIER := Color("eef2f9")
const CARTE := Color("ffffff")
const ENCRE := Color("16213a")
const DOUX := Color("56607a")
const TRAIT := Color("d5dcea")
const ONGLETS := [["construire", "Construire"], ["personnel", "Personnel"], ["programmes", "Programmes"], ["finances", "Finances"], ["stats", "Statistiques"]]
const ICONE_ONGLET := {"construire": "construire", "personnel": "equipe", "programmes": "editions", "finances": "argent", "stats": "bilan"}
const COULEUR_SALLE := {"accueil": "e9a800", "redaction": "2563c9", "studio": "d7263d", "parking": "5a6377", "pause": "e0641c", "montage": "7b4fa3", "regie": "16809c", "reunion": "8a5a34", "technique": "2f6f9c", "stockage": "3f8f5a", "archives": "0f8a5f", "imprimerie": "a23b72"}
const RECETTES := {"Publicité": "Plus il y a de public, plus elle rapporte.", "Petites annonces": "Payées par les visiteurs, à l'accueil.", "Distributeurs": "Boissons et biscuits vendus.", "Site et abonnés": "Selon le nombre d'abonnés.",
	"Journal papier": "Vendu chaque matin à 6h.", "Sponsors": "Versé à chaque journal télévisé.", "Commandes": "Films livrés à tes clients.", "Missions": "Récompenses.", "Aide à la presse": "Pour repartir quand la caisse est vide."}
const DEPENSES := {"Salaires": "Versés à 22h à toute l'équipe.", "Électricité": "Selon le matériel installé.", "Internet": "Liaison et site.", "Entretien": "Selon le nombre de salles.", "Production": "Émissions, sujets, invités.", "Matériel": "Achats et améliorations.",
	"Travaux": "Nouvelles salles.", "Recrutement": "Prime d'arrivée.", "Formation": "Une étoile de plus.", "Marketing": "Affiches dans la ville.", "Réparations": "Matériel en panne.", "Impression": "Encre et papier."}

var normal: Font
var gras: Font
var titre: Font
var racine: Control
var monde: Monde
var camera: CameraJeu
var portraits: Portraits
var etiquettes: Etiquettes
var portrait := true
var vue := {}                  # menu ouvert : {"type": …, …}
var muet := false
var ombres := true
var _mesure := 0.0
var _images := 0
var _lent := 0
var _allege := 0                # 0 : belle image ... 3 : image la plus légère

var _haut: PanelContainer
var _argent: Label
var _net: Label
var _net_i: TextureRect
var _heure: Label
var _jour: Label
var _antenne: Label
var _antenne_p: Control
var _puces := {}
var _ligne_puces: HBoxContainer
var _vitesses := []
var _bloc_vitesses: HBoxContainer
var _gauche: VBoxContainer
var _pastille: PanelContainer
var _droite: VBoxContainer
var _bas: PanelContainer
var _onglets := {}
var _panneau: PanelContainer
var _p_icone: PanelContainer
var _p_titre: Label
var _p_sous: Label
var _p_retour: Button
var _p_fermer: Button
var _entete: VBoxContainer
var _contenu: VBoxContainer
var _defile: ScrollContainer
var _guide: PanelContainer
var _guide_txt: Label
var _guide_n: Label
var _info: PanelContainer
var _info_t := 0.0
var _info_salle := ""
var _info_c: HBoxContainer
var _voile: ColorRect
var _fenetre: PanelContainer
var _f_contenu: VBoxContainer
var _a_refaire := false
var _attente := 0.0
var _vivants: Array[Callable] = []
var _sons := {}
var _lecteurs := []
var _confirme := ""
var _marge_haut := 0.0
var _marge_bas := 0.0
var _suite := []               # fenêtres en attente


## Bouton « retour » d'Android : ferme le menu ouvert, ou quitte le jeu (la partie est gardée).
func _notification(q: int) -> void:
	if q != NOTIFICATION_WM_GO_BACK_REQUEST or _voile == null or _voile.visible:
		return
	if vue.is_empty():
		Partie.sauvegarder()
		get_tree().quit()
	elif vue.has("retour"):
		ouvrir(vue.retour)
	else:
		fermer()


func _ready() -> void:
	get_tree().quit_on_go_back = false
	normal = load("res://assets/polices/Barlow-Medium.woff2")
	gras = load("res://assets/polices/Barlow-Bold.woff2")
	titre = load("res://assets/polices/BarlowCondensed-Bold.woff2")
	monde = get_node("../Monde")
	camera = get_node("../Camera")
	camera.monde = monde
	monde.camera = camera
	camera.salle_touchee.connect(_salle_touchee)
	camera.place_touchee.connect(func(id): ouvrir({"type": "salle", "cle": id.get_slice(":", 0), "id": id}, false))
	portraits = Portraits.new()
	add_child(portraits)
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
	Partie.evenement.connect(_evenement)
	demarrer()


## Pas de menu d'accueil : on arrive directement dans la chaîne.
func demarrer() -> void:
	if Partie.d.is_empty() and not Partie.charger():
		Partie.nouvelle_partie()
	_reglages_lire()
	monde.installer()
	camera.vue_depart()
	fermer()
	_rafraichir()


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


## Texte sur une ligne, coupé par "…" s'il manque de place.
func _coupe(t: String, taille := 15, col := ENCRE, police: Font = null) -> Label:
	var l := _texte(t, taille, col, police)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _bouton(t: String, action: Callable, fond := MARINE, actif := true, taille := 16) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(44, 46)
	b.add_theme_font_override("font", gras)
	b.add_theme_font_size_override("font_size", taille)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = not actif
	for e in ["normal", "hover", "pressed", "disabled"]:
		var s := _style(fond, 12, 8)
		s.content_margin_left = 14
		s.content_margin_right = 14
		b.add_theme_stylebox_override(e, s)
	_teinter(b, fond)
	var col := ENCRE if fond.get_luminance() > 0.55 else Color.WHITE
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, col)
	b.add_theme_color_override("font_disabled_color", Color("69738a"))
	b.pressed.connect(func():
		son("clic")
		action.call())
	return b


## Bouton en relief : le bord du bas est plus foncé, et il s'enfonce quand on appuie.
func _teinter(b: Button, fond: Color) -> void:
	for e in [["normal", fond, 4], ["hover", fond.lightened(0.06), 4], ["pressed", fond.darkened(0.08), 1], ["disabled", Color("dde2ec"), 4]]:
		var s := b.get_theme_stylebox(e[0]) as StyleBoxFlat
		s.bg_color = e[1]
		s.border_color = (e[1] as Color).darkened(0.26 if e[0] != "disabled" else 0.1)
		s.border_width_bottom = e[2]
		s.content_margin_bottom = 7.0 + e[2]
		s.content_margin_top = 11.0 - e[2]


func _icone(nom: String, taille := 22, col := Color.WHITE) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load("res://assets/icones/%s.svg" % nom)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(taille, taille)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.modulate = col
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _au_centre(b: Control, c: Control, taille: int) -> void:
	c.set_anchors_preset(Control.PRESET_CENTER)
	c.offset_left = -taille / 2.0
	c.offset_right = taille / 2.0
	c.offset_top = -taille / 2.0 - 1.5
	c.offset_bottom = taille / 2.0 - 1.5
	b.add_child(c)


func _bouton_icone(nom: String, action: Callable, fond := MARINE, taille := 44, col := Color.WHITE) -> Button:
	var b := _bouton("", action, fond)
	b.custom_minimum_size = Vector2(taille, taille)
	_au_centre(b, _icone(nom, int(taille * 0.52), col), int(taille * 0.52))
	return b


func _tuile(nom: String, fond: Color, taille := 40) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _style(fond, int(taille * 0.26), int(taille * 0.2)))
	p.custom_minimum_size = Vector2(taille, taille)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(_icone(nom, int(taille * 0.58)))
	return p


func _ligne(sep := 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


func _colonne(sep := 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


func _ajoute_carte(parent: Control, fond := CARTE, bord := TRAIT, sep := 8, marge := 11) -> VBoxContainer:
	var p := PanelContainer.new()
	var s := _style(fond, 13, marge, bord, 1)
	s.border_width_bottom = 3
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := _colonne(sep)
	p.add_child(v)
	parent.add_child(p)
	return v


func _etiquette(t: String, fond: Color, col := Color.WHITE, taille := 13) -> PanelContainer:
	var p := PanelContainer.new()
	var s := _style(fond, 7, 2)
	s.content_margin_left = 8
	s.content_margin_right = 8
	p.add_theme_stylebox_override("panel", s)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(_texte(t, taille, col, gras))
	return p


func _jauge(v: float, col: Color, h := 9) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.max_value = 100
	b.step = 0.1
	b.value = v
	b.custom_minimum_size = Vector2(40, h)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := int(h / 2.0)
	b.add_theme_stylebox_override("background", _style(Color("d3dae8"), r, 0))
	b.add_theme_stylebox_override("fill", _style(col, r, 0))
	return b


func _etoiles(v: float, taille := 15, vide := Color("cdd4e2")) -> HBoxContainer:
	var h := _ligne(1)
	h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for i in 5:
		h.add_child(_icone("etoile", taille, Color("f2a900") if v >= i + 0.75 else (Color("f2a900").lerp(vide, 0.5) if v >= i + 0.25 else vide)))
	return h


func _section(t: String, parent: Control = null, a_droite := "") -> void:
	var h := _ligne()
	h.add_child(_coupe(t, 20, ENCRE, titre))
	if a_droite != "":
		h.add_child(_texte(a_droite, 14, DOUX, gras))
	(parent if parent else _contenu).add_child(h)


func _espace(parent: Control) -> void:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)


func _vide(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()


func _moins(n: float) -> String:
	return ("-" if n >= 0.5 else "") + Donnees.francs(n)


func _signe(n: float) -> String:
	return ("+" if n >= 0.0 else "") + Donnees.francs(n)


# ---------------------------------------------------------------- Construction de l'écran

func _construire() -> void:
	racine = Control.new()
	racine.set_anchors_preset(Control.PRESET_FULL_RECT)
	racine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(racine)
	etiquettes = Etiquettes.new()
	etiquettes.monde = monde
	etiquettes.camera = camera
	etiquettes.police = gras
	etiquettes.condensee = titre
	etiquettes.set_anchors_preset(Control.PRESET_FULL_RECT)
	etiquettes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	racine.add_child(etiquettes)
	# En haut : l'argent, l'heure, les réglages, puis réputation, public, abonnés
	_haut = PanelContainer.new()
	var sh := _style(Color(NUIT, 0.95), 16, 9)
	_haut.add_theme_stylebox_override("panel", sh)
	racine.add_child(_haut)
	var v := _colonne(7)
	_haut.add_child(v)
	var h := _ligne(9)
	v.add_child(h)
	h.add_child(_tuile("argent", VERT, 42))
	var va := _colonne(-4)
	va.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(va)
	_argent = _coupe("0 F", 27, Color.WHITE, titre)
	va.add_child(_argent)
	var hn := _ligne(4)
	_net_i = _icone("hausse", 11, Color("6fe39a"))
	_net = _coupe("", 14, Color("6fe39a"), gras)
	hn.add_child(_net_i)
	hn.add_child(_net)
	va.add_child(hn)
	var vt := _colonne(-4)
	vt.size_flags_horizontal = Control.SIZE_SHRINK_END
	vt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vt.custom_minimum_size.x = 128
	h.add_child(vt)
	var ht := _ligne(7)
	ht.alignment = BoxContainer.ALIGNMENT_END
	_jour = _texte("Jour 1", 15, Color("b9c8e6"), gras)
	_jour.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ht.add_child(_jour)
	_heure = _texte("07:00", 27, Color.WHITE, titre)
	ht.add_child(_heure)
	vt.add_child(ht)
	var hd := _ligne(5)
	hd.alignment = BoxContainer.ALIGNMENT_END
	_antenne_p = _tuile_point()
	hd.add_child(_antenne_p)
	_antenne = _texte("", 13, Color("ffb9c1"), gras)
	hd.add_child(_antenne)
	vt.add_child(hd)
	var br := _bouton_icone("reglages", func(): ouvrir({"type": "reglages"}), Color("33528c"), 44)
	br.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(br)
	_ligne_puces = _ligne(6)
	v.add_child(_ligne_puces)
	for q in [["rep", "etoile", OR], ["audience", "audience", Color("8fc7ff")], ["abonnes", "abonnes", Color("8ff0b4")]]:
		var p := PanelContainer.new()
		var s := _style(Color("2a4377"), 9, 4)
		s.content_margin_left = 8
		s.content_margin_right = 8
		p.add_theme_stylebox_override("panel", s)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var hp := _ligne(5)
		hp.add_child(_icone(q[1], 16, q[2]))
		var l := _coupe("", 14, Color.WHITE, gras)
		hp.add_child(l)
		p.add_child(hp)
		_ligne_puces.add_child(p)
		_puces[q[0]] = l
	(_puces.rep.get_parent().get_parent() as Control).size_flags_stretch_ratio = 1.55
	# Vitesse du temps
	_bloc_vitesses = _ligne(4)
	for q in [["pause", 0], ["v1", 1], ["v2", 2], ["v3", 3]]:
		var b := _bouton_icone(q[0], _vitesse.bind(q[1]), MARINE, 42)
		b.mouse_filter = Control.MOUSE_FILTER_STOP      # le toucher ne doit pas atteindre la salle derrière
		_bloc_vitesses.add_child(b)
		_vitesses.append([b, q[1]])
	racine.add_child(_bloc_vitesses)
	# À gauche : missions, plan général. À droite : les occasions.
	_gauche = _colonne(8)
	racine.add_child(_gauche)
	var bm := _bouton_icone("mission", func(): ouvrir({"type": "stats"}), ORANGE, 52)
	bm.mouse_filter = Control.MOUSE_FILTER_STOP
	_gauche.add_child(bm)
	_pastille = _etiquette("1", ROUGE, Color.WHITE, 13)
	_pastille.position = Vector2(34, -6)
	bm.add_child(_pastille)
	var bc := _bouton_icone("carte", func(): fermer(); camera.vue_generale(), MARINE, 52)
	bc.mouse_filter = Control.MOUSE_FILTER_STOP
	_gauche.add_child(bc)
	_droite = _colonne(8)
	racine.add_child(_droite)
	# Message court, sous le haut de l'écran
	_info = PanelContainer.new()
	_info.add_theme_stylebox_override("panel", _style(Color(NUIT, 0.96), 12, 9))
	_info.visible = false
	_info.gui_input.connect(_toucher_info)
	_info_c = _ligne(9)
	_info.add_child(_info_c)
	racine.add_child(_info)
	# Guide : ce qu'il faut faire maintenant
	_guide = PanelContainer.new()
	var sg := _style(ORANGE, 14, 9, Color.WHITE, 2)
	_guide.add_theme_stylebox_override("panel", sg)
	racine.add_child(_guide)
	var hg := _ligne(9)
	_guide.add_child(hg)
	hg.add_child(_tuile("mission", Color("c9540a"), 40))
	var vg := _colonne(0)
	vg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hg.add_child(vg)
	_guide_n = _texte("", 13, Color("4a1d00"), gras)
	vg.add_child(_guide_n)
	_guide_txt = _texte("", 16, Color("2b1100"), gras, true)
	vg.add_child(_guide_txt)
	var bg := _bouton("Voir", func(): _voir(Partie.tuto()), Color.WHITE)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	bg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hg.add_child(bg)
	# Gros boutons du bas
	_bas = PanelContainer.new()
	_bas.add_theme_stylebox_override("panel", _style(Color(NUIT, 0.95), 16, 7))
	racine.add_child(_bas)
	var lb := _ligne(6)
	_bas.add_child(lb)
	for o in ONGLETS:
		var b := _bouton("", func(): ouvrir({"type": o[0]}), ORANGE if o[0] == "construire" else Color("33528c"))
		b.custom_minimum_size = Vector2(60, 62)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var vb := _colonne(1)
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.offset_bottom = -4
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		var col := Color("2b1100") if o[0] == "construire" else Color.WHITE
		var ic := _icone(ICONE_ONGLET[o[0]], 26, col)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vb.add_child(ic)
		var l := _texte(o[1], 14, col, titre)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(l)
		b.add_child(vb)
		lb.add_child(b)
		_onglets[o[0]] = b
	# Le menu ouvert
	_panneau = PanelContainer.new()
	var sp := _style(PAPIER, 20, 0)
	sp.shadow_color = Color(0.03, 0.06, 0.14, 0.35)
	sp.shadow_size = 10
	_panneau.add_theme_stylebox_override("panel", sp)
	_panneau.visible = false
	racine.add_child(_panneau)
	var pv := _colonne(0)
	_panneau.add_child(pv)
	var tete := PanelContainer.new()
	var st := _style(MARINE, 0, 8)
	st.corner_radius_top_left = 20
	st.corner_radius_top_right = 20
	st.content_margin_left = 11
	tete.add_theme_stylebox_override("panel", st)
	pv.add_child(tete)
	var ligne := _ligne(9)
	tete.add_child(ligne)
	_p_retour = _bouton_icone("retour", _reculer, Color("33528c"), 44)
	ligne.add_child(_p_retour)
	_p_icone = PanelContainer.new()
	_p_icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_p_icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ligne.add_child(_p_icone)
	var tv := _colonne(-4)
	tv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ligne.add_child(tv)
	_p_titre = _coupe("", 23, Color.WHITE, titre)
	tv.add_child(_p_titre)
	_p_sous = _coupe("", 14, Color("c3d1ec"), normal)
	tv.add_child(_p_sous)
	_p_fermer = _bouton_icone("fermer", fermer, ROUGE, 44)
	ligne.add_child(_p_fermer)
	var m1 := MarginContainer.new()
	for c in ["margin_left", "margin_right", "margin_top"]:
		m1.add_theme_constant_override(c, 9)
	pv.add_child(m1)
	_entete = _colonne(8)
	m1.add_child(_entete)
	var m2 := MarginContainer.new()
	m2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for c in ["margin_left", "margin_right", "margin_top"]:
		m2.add_theme_constant_override(c, 9)
	pv.add_child(m2)
	_defile = ScrollContainer.new()
	_defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_defile.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_defile.size_flags_vertical = Control.SIZE_EXPAND_FILL
	m2.add_child(_defile)
	_contenu = _colonne(9)
	_contenu.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_contenu.mouse_filter = Control.MOUSE_FILTER_PASS
	_defile.add_child(_contenu)
	# Fenêtre au milieu
	_voile = ColorRect.new()
	_voile.color = Color(0.04, 0.07, 0.15, 0.66)
	_voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	_voile.visible = false
	racine.add_child(_voile)
	_fenetre = PanelContainer.new()
	_fenetre.add_theme_stylebox_override("panel", _style(PAPIER, 20, 16, Color.WHITE, 2))
	_voile.add_child(_fenetre)
	_f_contenu = _colonne(10)
	_fenetre.add_child(_f_contenu)
	_fenetre.minimum_size_changed.connect(_centrer)


func _tuile_point() -> Control:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", _style(Color("ff4256"), 5, 0))
	p.custom_minimum_size = Vector2(9, 9)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _boite(c: Control, r: Rect2) -> void:
	c.position = r.position
	c.size = r.size


func _disposer() -> void:
	var t := get_viewport().get_visible_rect().size
	portrait = t.x < t.y * 1.05
	_marge_haut = 6.0
	_marge_bas = 6.0
	if OS.has_feature("mobile"):          # encoche et barre du téléphone
		var sur := DisplayServer.get_display_safe_area()
		var e := Vector2(DisplayServer.window_get_size())
		if e.y > 0.0:
			_marge_haut = maxf(6.0, sur.position.y / e.y * t.y + 2.0)
			_marge_bas = maxf(6.0, (e.y - sur.end.y) / e.y * t.y + 2.0)
	var l := minf(t.x - 12.0, 560.0) if portrait else minf(t.x - 480.0, 520.0)
	var x := (t.x - l) / 2.0 if portrait else 8.0
	_boite(_haut, Rect2(x, _marge_haut, l, 0))
	var y := _marge_haut + 104.0
	_bloc_vitesses.position = Vector2(x, y)
	_gauche.position = Vector2(x, y + 54.0)
	_droite.position = Vector2((x + l if portrait else t.x) - 58.0 - (0.0 if portrait else 8.0), y)
	_boite(_bas, Rect2(x, t.y - 80.0 - _marge_bas, l, 78.0))
	_boite(_guide, Rect2(x, t.y - 80.0 - _marge_bas - 80.0, l, 70.0))
	_taille_panneau()
	_placer_info()
	_centrer()


func _part() -> float:
	if vue.get("type", "") == "salle" and not Partie.ouverte(vue.cle):
		return 0.46
	return {"salle": 0.57, "recruter": 0.62, "employe": 0.52}.get(vue.get("type", ""), 0.74)


func _taille_panneau() -> void:
	var t := get_viewport().get_visible_rect().size
	var sp := _panneau.get_theme_stylebox("panel") as StyleBoxFlat
	sp.corner_radius_bottom_left = 0 if portrait else 20
	sp.corner_radius_bottom_right = sp.corner_radius_bottom_left
	for c in [_gauche, _droite, _bloc_vitesses]:      # le menu ouvert laisse toute la place à la salle
		c.visible = not (portrait and _panneau.visible)
	if portrait:
		var l := minf(t.x, 580.0)
		var h := maxf(t.y * _part(), minf(430.0, t.y - 150.0))
		_boite(_panneau, Rect2((t.x - l) / 2.0, t.y - h, l, h))
		if _panneau.visible:
			camera.zone = Rect2(0, 100.0 / t.y, 1, maxf(0.12, (t.y - h - 100.0) / t.y))
		else:
			camera.zone = Rect2(0, 104.0 / t.y, 1, (t.y - 104.0 - 90.0) / t.y)
	else:
		_boite(_panneau, Rect2(t.x - 452.0, 8, 444.0, t.y - 8.0))
		camera.zone = Rect2(0, 0.1, (t.x - 460.0) / t.x if _panneau.visible else 1.0, 0.8)


func _centrer() -> void:
	var t := get_viewport().get_visible_rect().size
	var l := minf(t.x - 28.0, 420.0)
	_fenetre.custom_minimum_size = Vector2(l, 0)
	_fenetre.size = Vector2(l, 0)
	_fenetre.position = ((t - Vector2(l, _fenetre.get_combined_minimum_size().y)) / 2.0).round()


# ---------------------------------------------------------------- Ouvrir et fermer

func ouvrir(v: Dictionary, bouger := true) -> void:
	var avant := vue
	vue = v
	_confirme = ""
	_panneau.visible = true
	_bas.visible = not portrait
	_guide.visible = false
	_defile.scroll_vertical = 0
	_taille_panneau()
	_placer_info()
	var cle: String = v.get("cle", "")
	if v.type == "salle":
		camera.salle = cle
		if bouger and (avant.get("cle", "") != cle):
			camera.montrer(cle)
	else:
		camera.salle = ""
	_remplir()


func fermer() -> void:
	vue = {}
	camera.salle = ""
	_panneau.visible = false
	_bas.visible = true
	monde.montrer_places("", "")
	_taille_panneau()
	_placer_info()
	_actualiser()


func _reculer() -> void:
	if vue.has("retour"):
		ouvrir(vue.retour)
	else:
		fermer()


func _salle_touchee(cle: String) -> void:
	son("clic")
	ouvrir({"type": "salle", "cle": cle})


func _vitesse(v: int) -> void:
	Partie.vitesse = v
	_actualiser()


## Bouton "Voir" d'une mission : ouvre le bon menu, au bon endroit.
func _voir(m: Array) -> void:
	if m.is_empty():
		return
	var a: String = m[0].get_slice(":", 0)
	var b: String = m[0].get_slice(":", 1) if ":" in m[0] else ""
	match a:
		"programmes": ouvrir({"type": "programmes"})
		"sponsors", "commandes": ouvrir({"type": "programmes"})
		"jt", "audience", "rang":
			fermer()
			camera.montrer("studio")
		"equipe":
			for cle in Donnees.SALLES:
				for id in Partie.postes_libres(cle):
					if Partie.metier_de(id) == b:
						ouvrir({"type": "salle", "cle": cle, "id": id})
						return
			_voir(["meubles:" + _meuble_du_metier(b)])
		"meubles", "niveau":
			for cle in Donnees.SALLES:
				for i in Donnees.SALLES[cle].places.size():
					var id := "%s:%d" % [cle, i]
					if Partie.place(id)[0] == b and (Partie.niveau(id) == 0 if a == "meubles" else Partie.niveau(id) in [1, 2, 3]) or Partie.place(id)[0] == b and not Partie.ouverte(cle):
						ouvrir({"type": "salle", "cle": cle, "id": id})
						return
		_: ouvrir({"type": "salle", "cle": b if a == "salle" else m[4]})


func _meuble_du_metier(metier: String) -> String:
	for m in Donnees.MEUBLES:
		if Donnees.MEUBLES[m].get("metier", "") == metier:
			return m
	return ""


## Endroit montré par la flèche orange.
func _cible_guide() -> String:
	var m := Partie.tuto()
	if m.is_empty() or _voile.visible:
		return ""
	var a: String = m[0].get_slice(":", 0)
	if a in ["programmes", "jt"]:
		return ""
	return m[4] if vue.is_empty() else ""


# ---------------------------------------------------------------- Mise à jour

## Si le téléphone peine, l'image s'allège toute seule : moins fine, puis sans ombres.
func _alleger(delta: float) -> void:
	_mesure += delta
	_images += 1
	if _mesure < 4.0:
		return
	var vitesse := _images / _mesure
	_mesure = 0.0
	_images = 0
	_lent = _lent + 1 if vitesse < 26.0 else 0
	if _lent < 2 or _allege > 2:
		return
	_lent = 0
	_allege += 1
	if _allege == 2:
		monde.regler_ombres(false)
	else:
		get_viewport().scaling_3d_scale = [1.0, 0.75, 0.75, 0.55][_allege]


func _process(delta: float) -> void:
	if Partie.d.is_empty():
		return
	if delta < 0.5:
		_alleger(delta)
	_attente -= delta
	if _info.visible:
		_info_t -= delta
		if _info_t < 0.0:
			_info.visible = false
	if _attente > 0.0:
		return
	_attente = 0.15
	if _a_refaire and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_a_refaire = false
		_rafraichir()
	_actualiser()
	for f in _vivants:
		f.call()


func _rafraichir() -> void:
	if _panneau.visible and not vue.is_empty():
		var y := _defile.scroll_vertical
		_remplir()
		if y > 0:
			await get_tree().process_frame
			_defile.scroll_vertical = y
	_occasions()
	if not Partie.absence.is_empty():
		var a := Partie.absence
		Partie.absence = {}
		if a.compte >= 120:
			monde.installer()
			_ouvrir_fenetre(_retour.bind(a))


func _actualiser() -> void:
	var d: Dictionary = Partie.d
	if d.is_empty():
		return
	_argent.text = Donnees.francs(d.argent)
	_argent.add_theme_color_override("font_color", Color.WHITE if d.argent >= 0 else Color("ff9aa5"))
	var n := Partie.net_du_jour()
	var c := Color("6fe39a") if n >= 0 else Color("ffb0a0")
	_net.text = "%s%s\u00a0F aujourd'hui" % ["+" if n >= 0.0 else "", Donnees.court(n)]
	_net.add_theme_color_override("font_color", c)
	_net_i.texture = load("res://assets/icones/%s.svg" % ("hausse" if n >= 0 else "baisse"))
	_net_i.modulate = c
	_jour.text = "Jour %d" % d.jour
	_heure.text = Donnees.heure(d.minute)
	var p := Partie.programme(d.minute)
	_antenne_p.visible = p.genre == "jt"
	_antenne.text = p.nom if p.genre != "creux" else ("Musique" if Partie.est_ouvert() else "Nuit")
	_antenne.add_theme_color_override("font_color", Color("ff9aa5") if p.genre == "jt" else Color("b9c8e6"))
	_puces.rep.text = "%d · %s" % [int(d.rep), Donnees.RANGS[Partie.rang()].nom]
	_puces.audience.text = Donnees.nombre(d.audience)
	_puces.abonnes.text = Donnees.nombre(d.abonnes)
	for q in _vitesses:
		_teinter(q[0], ORANGE if q[1] == Partie.vitesse else MARINE)
	var pretes := 0
	for m in d.missions:
		if Partie.mission_prete(m):
			pretes += 1
	_pastille.visible = pretes > 0
	(_pastille.get_child(0) as Label).text = str(pretes)
	var t := Partie.tuto()
	_guide.visible = t.size() > 0 and vue.is_empty()
	if t.size() > 0:
		_guide_n.text = "Étape %d sur %d · récompense %s" % [d.tuto + 1, Donnees.TUTO.size(), Donnees.francs(t[3])]
		_guide_txt.text = t[2] + ("  (%d/%d)" % [mini(int(Partie.avancement(t[0])), t[1]), t[1]] if t[1] > 1 and not t[0].begins_with("niveau") else "")
	etiquettes.guide = _cible_guide()


# ---------------------------------------------------------------- Messages

func _message(texte: String, genre: String, salle: String) -> void:
	if genre == "direct":
		son("jingle")
	elif genre == "alerte":
		son("alerte")
	var q: Array = {"bien": ["valide", VERT], "alerte": ["cle", ROUGE], "direct": ["studio", ROUGE], "info": ["sujets", BLEU]}[genre]
	_vide(_info_c)
	_info_c.add_child(_tuile(q[0], q[1], 30))
	var l := _texte(texte, 15, Color.WHITE, gras, true)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_info_c.add_child(l)
	_info.visible = true
	_info_t = 3.6
	_info_salle = salle
	_placer_info()
	await get_tree().process_frame
	_info.size.y = 0


## Le message laisse voir et toucher la salle quand un menu est ouvert.
func _placer_info() -> void:
	var ouvert := portrait and _panneau.visible
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE if ouvert else Control.MOUSE_FILTER_STOP
	_info.position = Vector2(_haut.position.x + (0.0 if ouvert else 58.0), _marge_haut + (100.0 if ouvert else 158.0))
	_info.size = Vector2(_haut.size.x - (0.0 if ouvert else 122.0), 0)


func _toucher_info(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_info.visible = false
		if _info_salle != "":
			ouvrir({"type": "salle", "cle": _info_salle})


func _evenement(nom: String, i: Dictionary) -> void:
	match nom:
		"rang": _ouvrir_fenetre(_nouveau_rang.bind(i.rang))
		"tuto":
			son("bien")
			_message("Bravo ! +%s" % Donnees.francs(i.gain), "bien", "")
			if i.fini:
				_ouvrir_fenetre(_fin_tuto)
		"meuble": son("bien")
		"journaux", "impression": son("presse")
		"client": pass
		"soir":
			_message("Fin du jour %d : %s" % [i.jour, _signe(i.net)], "bien" if i.net >= 0 else "info", "")


func _ouvrir_fenetre(f: Callable) -> void:
	if _voile.visible:
		_suite.append(f)
		return
	_vide(_f_contenu)
	f.call()
	_voile.visible = true
	Partie.en_attente = true
	_centrer()


func _fermer_fenetre() -> void:
	_voile.visible = false
	Partie.en_attente = false
	_vide(_f_contenu)
	if _suite.size() > 0:
		_ouvrir_fenetre(_suite.pop_front())


func _f_titre(t: String, icone := "", col := MARINE, sous := "") -> void:
	var h := _ligne(11)
	if icone != "":
		h.add_child(_tuile(icone, col, 50))
	var v := _colonne(-2)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_child(_texte(t, 26, ENCRE, titre, true))
	if sous != "":
		v.add_child(_texte(sous, 15, DOUX, normal, true))
	h.add_child(v)
	_f_contenu.add_child(h)


func _f_ligne(parent: Control, a: String, b: String, col := ENCRE) -> void:
	var h := _ligne()
	h.add_child(_texte(a, 16, DOUX, normal, true))
	h.add_child(_texte(b, 18, col, titre))
	parent.add_child(h)


# ---------------------------------------------------------------- Fenêtres

## « Heureux de vous revoir ! »
func _retour(a: Dictionary) -> void:
	_f_titre("Heureux de vous revoir !", "bien", VERT)
	var m := int(a.duree / 60.0)
	@warning_ignore("integer_division")
	var duree := "%d h %02d min" % [m / 60, m % 60] if m >= 60 else "%d min" % m
	_f_contenu.add_child(_texte("Absence : %s. L'équipe a continué seule%s." % [duree, " pendant 2 h, le maximum" if a.duree > a.compte + 60 else ""], 16, DOUX, normal, true))
	var c := _ajoute_carte(_f_contenu, CARTE, TRAIT, 3)
	_f_ligne(c, "Recettes", "+" + Donnees.francs(a.recettes), VERT_TXT)
	_f_ligne(c, "Dépenses", _moins(a.depenses), ROUGE)
	_f_ligne(c, "Solde", _signe(a.solde), VERT_TXT if a.solde >= 0 else ROUGE)
	_f_ligne(c, "Réputation", ("%+.1f" % a.rep).replace(".", ","), VERT_TXT if a.rep >= 0 else ROUGE)
	_f_ligne(c, "Public en ce moment", Donnees.nombre(a.audience))
	if a.abonnes >= 1:
		_f_ligne(c, "Nouveaux abonnés", "+" + Donnees.nombre(a.abonnes), VERT_TXT)
	var e := _ajoute_carte(_f_contenu, CARTE, TRAIT, 3)
	e.add_child(_texte("Ce que l'équipe a fait", 18, ENCRE, titre))
	for q in [["jt", "journaux télévisés"], ["reportages", "reportages rapportés"], ["visites", "visiteurs reçus"], ["journaux", "journaux vendus"], ["commandes", "commandes livrées"]]:
		if a.actions.get(q[0], 0) >= 1:
			_f_ligne(e, q[1].capitalize() if q[1].length() < 3 else q[1][0].to_upper() + q[1].substr(1), Donnees.nombre(a.actions[q[0]]))
	if a.dernier != "":
		e.add_child(_texte("Dernière nouvelle : " + a.dernier, 15, DOUX, normal, true))
	_f_contenu.add_child(_bouton("Continuer", _fermer_fenetre, ORANGE, true, 18))


func _nouveau_rang(r: int) -> void:
	son("jingle")
	_f_titre("Tu deviens « %s » !" % Donnees.RANGS[r].nom, "etoile", Color("e9a800"), "Toute la ville parle de ta chaîne.")
	var c := _ajoute_carte(_f_contenu, CARTE, TRAIT, 5)
	c.add_child(_texte("Tu peux maintenant :", 18, ENCRE, titre))
	for cle in Donnees.SALLES:
		if Donnees.SALLES[cle].rang == r:
			var h := _ligne()
			h.add_child(_tuile(Donnees.SALLES[cle].icone, Color(COULEUR_SALLE[cle]), 28))
			h.add_child(_texte("Ouvrir : %s" % Donnees.SALLES[cle].nom, 16, ENCRE, normal, true))
			c.add_child(h)
	for n in [3, 4]:
		if Donnees.RANG_NIVEAU[n] == r:
			var h := _ligne()
			h.add_child(_tuile("hausse", VERT, 28))
			h.add_child(_texte("Acheter le matériel « %s »" % Donnees.NIVEAUX[n], 16, ENCRE, normal, true))
			c.add_child(h)
	if r == 3:
		c.add_child(_texte("Tu es au sommet. Continue à battre tes records !", 16, ENCRE, normal, true))
	_f_contenu.add_child(_bouton("Continuer", _fermer_fenetre, ORANGE, true, 18))


func _fin_tuto() -> void:
	_f_titre("Ta chaîne est lancée !", "studio", ROUGE, "À toi de la faire grandir.")
	var c := _ajoute_carte(_f_contenu, CARTE, TRAIT, 7)
	for q in [["construire", ORANGE, "Ouvre des salles et améliore le matériel, du niveau 1 au niveau 4."], ["editions", BLEU, "Choisis tes émissions. Les journaux passent à 9h30, midi et 19h."], ["mission", VERT, "Les missions rapportent beaucoup : touche le drapeau orange."],
			["eclair", ROUGE, "Des occasions apparaissent à droite. Elles ne durent pas !"]]:
		var h := _ligne(10)
		h.add_child(_tuile(q[0], q[1], 34))
		h.add_child(_texte(q[2], 16, ENCRE, normal, true))
		c.add_child(h)
	_f_contenu.add_child(_bouton("C'est parti", _fermer_fenetre, ORANGE, true, 18))


func _occasions() -> void:
	_vide(_droite)
	for o in Partie.d.occasions:
		var i: Dictionary = Donnees.OCCASIONS[o.genre]
		var b := _bouton_icone(i.icone, func(): _ouvrir_fenetre(_occasion.bind(o)), Color(i.couleur), 56)
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		var j := _jauge(100, Color.WHITE, 5)
		j.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		j.offset_left = 7
		j.offset_right = -7
		j.offset_top = -11
		j.offset_bottom = -6
		b.add_child(j)
		b.set_meta("o", o)
		b.set_meta("j", j)
		_droite.add_child(b)
	if not _vivants.has(_temps_occasions):
		_vivants.append(_temps_occasions)


func _temps_occasions() -> void:
	for b in _droite.get_children():
		var o: Dictionary = b.get_meta("o")
		b.get_meta("j").value = 100.0 * (o.fin - Partie.temps()) / o.duree


func _occasion(o: Dictionary) -> void:
	var i: Dictionary = Donnees.OCCASIONS[o.genre]
	_f_titre(i.nom, i.icone, Color(i.couleur))
	_f_contenu.add_child(_texte(o.texte, 17, ENCRE, normal, true))
	var c := _ajoute_carte(_f_contenu, CARTE, TRAIT, 4)
	c.add_child(_texte(i.effet, 16, ENCRE, gras, true))
	if o.montant != 0.0:
		_f_ligne(c, {"sponsor": "À chaque journal, 9 fois", "commande": "Tu reçois"}.get(o.genre, "Coût"), _signe(o.montant), VERT_TXT if o.montant > 0 else ROUGE)
	var peut: bool = o.montant >= 0.0 or Partie.peut(-o.montant)
	var h := _ligne(9)
	var non := _bouton("Refuser", func(): Partie.refuser(o.id); _fermer_fenetre(), Color("c9d2e3"))
	non.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(non)
	var oui := _bouton(i.accepte if peut else "Pas assez d'argent", func():
		Partie.accepter(o.id)
		son("argent")
		_fermer_fenetre(), VERT, peut)
	oui.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	oui.size_flags_stretch_ratio = 1.6
	h.add_child(oui)
	_f_contenu.add_child(h)


# ---------------------------------------------------------------- Le contenu des menus

func _remplir() -> void:
	_vivants = [_temps_occasions]
	_vide(_entete)
	_vide(_contenu)
	_p_retour.visible = vue.has("retour")
	if vue.type != "salle":
		monde.montrer_places("", "")
	match vue.type:
		"salle": _salle(vue.cle)
		"recruter": _recruter(vue.id)
		"employe": _employe(vue.id)
		"construire": _liste_salles()
		"personnel": _personnel()
		"programmes": _programmes()
		"choisir": _choisir(vue.case)
		"finances": _finances()
		"stats": _stats()
		"reglages": _reglages()
	_entete.get_parent().visible = _entete.get_child_count() > 0
	var bas := Control.new()          # un peu d'air en bas de la liste
	bas.custom_minimum_size.y = 8.0 + _marge_bas
	bas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_contenu.add_child(bas)


func _tete(t: String, sous: String, icone: String, col := ORANGE) -> void:
	_p_titre.text = t
	_p_sous.text = sous
	_p_sous.visible = sous != ""
	_vide(_p_icone)
	_p_icone.add_theme_stylebox_override("panel", _style(Color.TRANSPARENT, 0, 0))
	_p_icone.add_child(_tuile(icone, col, 42))


# ---- Une salle

func _gain_salle(cle: String) -> String:
	var s: Dictionary = Partie.s
	match cle:
		"accueil": return "%d visiteurs / h · %s / h" % [roundi(Partie.visites_par_heure()), Donnees.francs(Partie.visites_par_heure() * Partie.prix_annonce())]
		"redaction": return "%d reportages prêts pour l'antenne" % Partie.d.reportages.size()
		"studio": return "Note du studio %d / 100 · pub %s / h" % [roundi(Partie.note_studio() * 100), Donnees.francs(Partie.recette_pub() * 60)]
		"parking", "technique": return "Antenne captée par %s personnes" % Donnees.nombre(Partie.portee())
		"pause": return "Moral de l'équipe : %d / 100" % roundi(Partie.moral())
		"montage": return "Reportages montés : +%d %%" % roundi(minf(24.0, s.montage * 0.13))
		"regie": return "Note du studio %d / 100" % roundi(Partie.note_studio() * 100)
		"reunion": return "Prix des publicités : +%d %%" % roundi(s.pub)
		"archives": return "%s abonnés · %s / h" % [Donnees.nombre(Partie.d.abonnes), Donnees.francs(Partie.recette_web())]
		"stockage": return "Usure évitée : %d %% · matériel %d %%" % [roundi(s.proprete), roundi(s.stock)]
		"imprimerie": return "%s journaux par jour" % Donnees.nombre(minf(s.papier, Partie.demande_journaux()))
	return Donnees.SALLES[cle].texte


func _valeur(e: String, v: float) -> String:
	var u: String = Donnees.EFFETS[e][1]
	return ("+" if v > 0.0 and "%" in u else "") + Donnees.nombre(v) + u


func _salle(cle: String) -> void:
	var i: Dictionary = Donnees.SALLES[cle]
	_tete(i.nom, _gain_salle(cle) if Partie.ouverte(cle) else i.texte, i.icone, Color(COULEUR_SALLE[cle]))
	if not Partie.ouverte(cle):
		monde.montrer_places("", "")
		_salle_fermee(cle, i)
		return
	_vivants.append(func(): _p_sous.text = _gain_salle(cle))
	# L'équipe de la salle
	var cap := Partie.capacite(cle)
	var ici := Partie.equipe_de(cle).size()
	var libres := Partie.postes_libres(cle)
	if cap > 0:
		var h := _ligne(9)
		h.add_child(_icone("equipe", 22, MARINE))
		var v := _colonne(2)
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		v.add_child(_coupe("Équipe %d / %d" % [ici, cap], 15, ENCRE, gras))
		v.add_child(_jauge(100.0 * ici / cap, VERT if ici == cap else ORANGE, 8))
		h.add_child(v)
		var id_libre: String = libres[0] if libres.size() > 0 else ""
		if libres.has(vue.get("id", "")):
			id_libre = vue.id
		h.add_child(_bouton("Recruter" if libres.size() > 0 else "Complet", func(): ouvrir({"type": "recruter", "id": id_libre, "retour": vue}), ORANGE, libres.size() > 0))
		_entete.add_child(h)
	# Le meuble choisi
	var nb: int = i.places.size()
	if not vue.has("id"):
		vue.id = _premier(cle)
	var id: String = vue.id
	monde.montrer_places(cle, id)
	_fiche(id)
	# Tous les meubles de la salle
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 7)
	g.add_theme_constant_override("v_separation", 7)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.mouse_filter = Control.MOUSE_FILTER_PASS
	_contenu.add_child(g)
	for k in nb:
		g.add_child(_vignette("%s:%d" % [cle, k], id))


## Ce qu'il vaut mieux montrer en premier : le conseil du guide, une panne, ou l'achat le moins cher.
func _premier(cle: String) -> String:
	var mieux := cle + ":0"
	var note := 1e12
	var guide := Partie.tuto()
	var voulu: String = guide[0].get_slice(":", 1) if guide.size() > 0 and guide[4] == cle and ":" in guide[0] else ""
	for k in Donnees.SALLES[cle].places.size():
		var id := "%s:%d" % [cle, k]
		var p := float(Partie.prix_meuble(id)) if Partie.prix_meuble(id) > 0 else 1e11
		if Partie.d.pannes.has(id):
			p = -1.0
		var m: String = Partie.place(id)[0]
		if m == "plante":
			p += 1e6
		if m == voulu and (Partie.niveau(id) == 0 or guide[0].begins_with("niveau")):
			p = -2.0
		if p < note:
			note = p
			mieux = id
	return mieux


func _vignette(id: String, choisi: String) -> Button:
	var n := Partie.niveau(id)
	var actif := id == choisi
	var b := _bouton("", func(): ouvrir({"type": "salle", "cle": id.get_slice(":", 0), "id": id} if not vue.has("retour") else {"type": "salle", "cle": id.get_slice(":", 0), "id": id, "retour": vue.retour}, false), Color("fff1e4") if actif else CARTE)
	b.custom_minimum_size = Vector2(70, 80)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for e in ["normal", "hover", "pressed"]:
		var s := b.get_theme_stylebox(e) as StyleBoxFlat
		s.border_color = ORANGE if actif else Color("c6d0e2")
		s.set_border_width_all(3 if actif else 1)
		s.border_width_bottom = 4
	var t := TextureRect.new()
	t.texture = Objets.vignette(Monde.objet(id, maxi(n, 1)))
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.modulate = Color.WHITE if n > 0 else Color(1, 1, 1, 0.38)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.offset_left = 7
	t.offset_right = -7
	t.offset_top = 3
	t.offset_bottom = -8
	b.add_child(t)
	var e: PanelContainer
	if n == 0:
		e = _etiquette("+", VERT, Color.WHITE, 16)
	else:
		e = _etiquette("MAX" if n == 4 else str(n), Color("e9a800") if n == 4 else MARINE, ENCRE if n == 4 else Color.WHITE)
	e.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	e.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	e.grow_vertical = Control.GROW_DIRECTION_BEGIN
	e.offset_right = -4
	e.offset_bottom = -7
	e.offset_left = -4
	e.offset_top = -7
	b.add_child(e)
	if Partie.d.pannes.has(id) or n > 0 and Partie.metier_de(id) != "" and Partie.rendement(id) == 0.0:
		var a := _tuile("cle" if Partie.d.pannes.has(id) else "equipe", ROUGE if Partie.d.pannes.has(id) else ORANGE, 24)
		a.position = Vector2(4, 4)
		b.add_child(a)
	return b


## La fiche du meuble choisi : ce qu'il apporte, et le bouton pour construire ou améliorer.
func _fiche(id: String) -> void:
	var m: Dictionary = Donnees.MEUBLES[Partie.place(id)[0]]
	var n := Partie.niveau(id)
	var c := _ajoute_carte(_entete, CARTE, TRAIT, 8, 9)
	var h := _ligne(10)
	c.add_child(h)
	var cadre := PanelContainer.new()
	cadre.add_theme_stylebox_override("panel", _style(Color("e4ebf8"), 12, 4))
	cadre.custom_minimum_size = Vector2(88, 88)
	cadre.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var im := TextureRect.new()
	im.texture = Objets.vignette(Monde.objet(id, mini(n + 1, 4)))
	im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	im.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cadre.add_child(im)
	h.add_child(cadre)
	var v := _colonne(1)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	v.add_child(_coupe(m.nom, 20, ENCRE, titre))
	var hn := _ligne(6)
	hn.add_child(_etiquette(Donnees.NIVEAUX[n] if n > 0 else "Place libre", MARINE if n > 0 else Color("69738a")))
	if n < 4:
		hn.add_child(_icone("fleche", 15, DOUX))
		hn.add_child(_etiquette(Donnees.NIVEAUX[n + 1], VERT))
	v.add_child(hn)
	for e in m.effets:
		var he := _ligne(5)
		he.add_child(_coupe(Donnees.EFFETS[e][0], 14, DOUX, normal))
		if n > 0 and n < 4:
			he.add_child(_texte(_valeur(e, m.effets[e][n - 1]).trim_suffix(Donnees.EFFETS[e][1]), 15, DOUX, gras))
			he.add_child(_icone("fleche", 13, DOUX))
		he.add_child(_texte(_valeur(e, m.effets[e][mini(n, 3)]), 15, VERT_TXT, gras))
		v.add_child(he)
	var postes := Donnees.postes(Partie.place(id)[0], mini(n + 1, 4))
	if postes > Donnees.postes(Partie.place(id)[0], n) and n < 4:
		var hp := _ligne(5)
		hp.add_child(_coupe("Poste : " + Donnees.METIERS[m.metier].nom, 14, DOUX, normal))
		hp.add_child(_texte("+1", 15, VERT_TXT, gras))
		v.add_child(hp)
	elif n == 0 or n == 4:
		v.add_child(_coupe(m.texte, 14, DOUX, normal))
	for e in Partie.d.equipe:          # qui travaille ici ?
		if e.poste == id:
			var b := _bouton("", func(): ouvrir({"type": "employe", "id": e.id, "retour": vue}), Color("e4ebf8"))
			b.custom_minimum_size.y = 46
			var hb := _ligne(8)
			hb.set_anchors_preset(Control.PRESET_FULL_RECT)
			hb.offset_left = 8
			hb.offset_right = -8
			hb.offset_bottom = -3
			hb.add_child(portraits.cadre(e, 36, Color("c9d8f2")))
			hb.add_child(_coupe(e.nom, 15, ENCRE, gras))
			hb.add_child(_etoiles(e.talent, 13))
			hb.add_child(_icone("fleche", 15, DOUX))
			b.add_child(hb)
			c.add_child(b)
	if Partie.d.pannes.has(id):
		var p := Partie.prix_reparation(id)
		c.add_child(_bouton("Réparer · " + Donnees.francs(p), func(): if Partie.reparer(id): son("argent"), ROUGE, Partie.peut(p)))
		return
	if n == 4:
		c.add_child(_bouton("Niveau maximum", func(): pass, VERT, false))
		return
	var prix := Partie.prix_meuble(id)
	if Partie.rang() < Partie.rang_meuble(id):
		c.add_child(_bouton("Rang demandé : %s" % Donnees.RANGS[Partie.rang_meuble(id)].nom, func(): pass, VERT, false, 15))
		return
	var verbe := "Construire" if n == 0 else "Améliorer"
	var b := _bouton("", func():
		if Partie.construire(id):
			son("argent"), VERT, true, 18)
	c.add_child(b)
	var maj := func():
		b.disabled = not Partie.peut(prix)
		b.text = "%s · %s" % [verbe, Donnees.francs(prix)] if Partie.peut(prix) else "%s · il manque %s" % [Donnees.francs(prix), Donnees.francs(prix - Partie.d.argent)]
	maj.call()
	_vivants.append(maj)


func _salle_fermee(cle: String, i: Dictionary) -> void:
	var c := _ajoute_carte(_entete)
	c.add_child(_texte("Ce que tu pourras y mettre", 18, ENCRE, titre))
	var vus := []
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 7)
	g.add_theme_constant_override("v_separation", 4)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(g)
	for p in i.places:
		if vus.has(p[0]) or p[0] == "plante" and vus.size() > 3:
			continue
		vus.append(p[0])
		var v := _colonne(0)
		var t := TextureRect.new()
		t.texture = Objets.vignette(Donnees.modele(p[0]) + "_2")
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.custom_minimum_size = Vector2(60, 62)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(t)
		var l := _texte(Donnees.MEUBLES[p[0]].nom, 13, DOUX, normal, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		g.add_child(v)
	if Partie.rang() < i.rang:
		var h := _ligne()
		h.add_child(_tuile("cadenas", Color("69738a"), 34))
		h.add_child(_texte("Il faut le rang « %s » : réputation %d. Tu as %d." % [Donnees.RANGS[i.rang].nom, Donnees.RANGS[i.rang].rep, int(Partie.d.rep)], 15, ENCRE, gras, true))
		_entete.add_child(h)
		_entete.add_child(_bouton("Ouvrir · " + Donnees.francs(i.prix), func(): pass, VERT, false, 18))
		return
	var b := _bouton("", func():
		if Partie.ouvrir_salle(cle):
			son("jingle")
			ouvrir({"type": "salle", "cle": cle}), VERT, true, 18)
	_entete.add_child(b)
	var maj := func():
		b.disabled = not Partie.peut(i.prix)
		b.text = "Ouvrir · " + Donnees.francs(i.prix) if Partie.peut(i.prix) else "%s · il manque %s" % [Donnees.francs(i.prix), Donnees.francs(i.prix - Partie.d.argent)]
	maj.call()
	_vivants.append(maj)


# ---- Recruter, employés

func _recruter(id: String) -> void:
	var metier := Partie.metier_de(id)
	var m: Dictionary = Donnees.METIERS[metier]
	var cle: String = id.get_slice(":", 0)
	_tete("Recruter : " + m.nom.to_lower(), Donnees.SALLES[cle].nom, "equipe", ORANGE)
	_entete.add_child(_texte(m.texte, 16, DOUX, normal, true))
	var libre := Partie.postes_libres(cle).has(id)
	if not libre:
		_contenu.add_child(_texte("Ce poste est maintenant occupé.", 17, ENCRE, gras, true))
		return
	var l := Partie.candidats(metier)
	for i in l.size():
		var k: Dictionary = l[i]
		var c := _ajoute_carte(_contenu)
		var h := _ligne(10)
		c.add_child(h)
		h.add_child(portraits.cadre(k, 72))
		var v := _colonne(1)
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(v)
		v.add_child(_coupe(k.nom, 18, ENCRE, titre))
		v.add_child(_etoiles(k.talent, 17))
		v.add_child(_coupe("Salaire : %s / jour" % Donnees.francs(k.salaire), 15, DOUX, normal))
		var p := Partie.prix_embauche(k)
		var b := _bouton("Recruter\n" + Donnees.francs(p), func():
			if Partie.embaucher(metier, i, id):
				son("argent")
				_reculer(), VERT, Partie.peut(p), 15)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
	_contenu.add_child(_texte("D'autres personnes se présentent chaque matin. Plus ta réputation est haute, plus elles ont de talent.", 14, DOUX, normal, true))


func _etat(e: Dictionary) -> String:
	return {"maison": "À la maison", "poste": "À son poste", "terrain": "En reportage", "ecrit": "Écrit son reportage", "pause": "En pause"}.get(e.etat, "")


func _personnel() -> void:
	var d: Dictionary = Partie.d
	var libres := []
	for cle in Donnees.SALLES:
		if Partie.ouverte(cle):
			for id in Partie.postes_libres(cle):
				libres.append(id)
	_tete("Personnel", "%d personnes · %s de salaires par jour" % [d.equipe.size(), Donnees.francs(Partie.charges()["Salaires"])], "equipe", BLEU)
	var c := _ajoute_carte(_entete, CARTE, TRAIT, 4)
	var h := _ligne()
	h.add_child(_icone("bien", 22, MARINE))
	h.add_child(_coupe("Moral de l'équipe", 16, ENCRE, gras))
	h.add_child(_texte("%d / 100" % roundi(Partie.moral()), 18, ENCRE, titre))
	c.add_child(h)
	c.add_child(_jauge(Partie.moral(), VERT if Partie.moral() > 55 else ORANGE, 9))
	if Partie.moral() < 60:
		c.add_child(_texte("Des plantes, un canapé, une cuisine : l'ambiance fait travailler plus vite.", 14, DOUX, normal, true))
	if libres.size() > 0:
		_section("Postes libres", null, str(libres.size()))
		var vus := {}
		for id in libres:
			var metier := Partie.metier_de(id)
			var q: String = id.get_slice(":", 0) + metier
			vus[q] = vus.get(q, 0) + 1
			if vus[q] > 1:
				continue
			var k := _ajoute_carte(_contenu, CARTE, TRAIT, 6, 8)
			var hk := _ligne(10)
			k.add_child(hk)
			hk.add_child(_tuile(Donnees.SALLES[id.get_slice(":", 0)].icone, Color(COULEUR_SALLE[id.get_slice(":", 0)]), 40))
			var v := _colonne(-1)
			v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			hk.add_child(v)
			v.add_child(_coupe(Donnees.METIERS[metier].nom, 17, ENCRE, titre))
			v.add_child(_coupe(Donnees.SALLES[id.get_slice(":", 0)].nom, 14, DOUX, normal))
			hk.add_child(_bouton("Recruter", func(): ouvrir({"type": "recruter", "id": id, "retour": {"type": "personnel"}}), ORANGE))
	for cle in Donnees.SALLES:
		var l := Partie.equipe_de(cle)
		if l.is_empty():
			continue
		_section(Donnees.SALLES[cle].nom, null, "%d / %d" % [l.size(), Partie.capacite(cle)])
		for e in l:
			_contenu.add_child(_ligne_employe(e))


func _ligne_employe(e: Dictionary) -> Button:
	var b := _bouton("", func(): ouvrir({"type": "employe", "id": e.id, "retour": {"type": "personnel"}}), CARTE)
	b.custom_minimum_size = Vector2(0, 62)
	var h := _ligne(9)
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 8
	h.offset_right = -10
	h.offset_bottom = -3
	b.add_child(h)
	h.add_child(portraits.cadre(e, 48))
	var v := _colonne(-1)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	v.add_child(_coupe(e.nom, 17, ENCRE, titre))
	var et := _coupe("", 14, DOUX, normal)
	v.add_child(et)
	var w := _colonne(4)
	w.size_flags_horizontal = Control.SIZE_SHRINK_END
	w.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	w.custom_minimum_size.x = 78
	h.add_child(w)
	w.add_child(_etoiles(e.talent, 14))
	var j := _jauge(e.energie, VERT, 6)
	w.add_child(j)
	var maj := func():
		et.text = "%s · %s" % [Donnees.METIERS[e.metier].nom, _etat(e).to_lower()]
		j.value = e.energie
	maj.call()
	_vivants.append(maj)
	h.add_child(_icone("fleche", 15, DOUX))
	return b


func _employe(id: int) -> void:
	var e = Partie.employe(id)
	if e == null:
		_reculer.call_deferred()
		return
	var m: Dictionary = Donnees.METIERS[e.metier]
	_tete(e.nom, "%s · %s" % [m.nom, Donnees.SALLES[e.poste.get_slice(":", 0)].nom], "equipe", BLEU)
	var c := _ajoute_carte(_contenu)
	var h := _ligne(12)
	c.add_child(h)
	h.add_child(portraits.cadre(e, 104))
	var v := _colonne(4)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	v.add_child(_etoiles(e.talent, 21))
	v.add_child(_coupe("%s / jour" % Donnees.francs(e.salaire), 19, ENCRE, titre))
	v.add_child(_texte("Dans l'équipe depuis le jour %d" % e.depuis, 14, DOUX, normal, true))
	var et := _coupe("", 15, ENCRE, gras)
	v.add_child(et)
	var j := _jauge(e.energie, VERT, 10)
	var he := _ligne()
	he.add_child(_icone("eclair", 18, Color("d98a00")))
	he.add_child(_texte("Énergie", 15, DOUX, normal))
	he.add_child(j)
	c.add_child(he)
	var maj := func():
		et.text = _etat(e)
		j.value = e.energie
	maj.call()
	_vivants.append(maj)
	c.add_child(_texte(m.texte, 15, DOUX, normal, true))
	var hb := _ligne(9)
	_contenu.add_child(hb)
	var non := _bouton("Confirmer le départ" if _confirme == "licencier" else "Licencier", func():
		if _confirme == "licencier":
			Partie.licencier(id)
			_reculer()
		else:
			_confirme = "licencier"
			_remplir(), ROUGE if _confirme == "licencier" else Color("c9d2e3"), true, 15)
	non.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(non)
	var p := Partie.prix_formation(e)
	var f := _bouton("Talent maximum" if e.talent >= 5.0 else "Former +1 étoile\n" + Donnees.francs(p), func():
		if Partie.former(id):
			son("argent"), VERT, e.talent < 5.0 and Partie.peut(p), 15)
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f.size_flags_stretch_ratio = 1.25
	hb.add_child(f)


# ---- Construire : la liste des salles

func _liste_salles() -> void:
	_tete("Construire", "Choisis une salle", "construire", ORANGE)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.mouse_filter = Control.MOUSE_FILTER_PASS
	_contenu.add_child(g)
	for cle in Donnees.SALLES:
		var i: Dictionary = Donnees.SALLES[cle]
		var ouverte := Partie.ouverte(cle)
		var bloquee: bool = Partie.rang() < i.rang and not ouverte
		var b := _bouton("", func(): ouvrir({"type": "salle", "cle": cle, "retour": {"type": "construire"}}), CARTE)
		b.custom_minimum_size = Vector2(150, 88)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := _colonne(6)
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.offset_left = 9
		v.offset_right = -9
		v.offset_top = 7
		v.offset_bottom = -9
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		b.add_child(v)
		var h := _ligne(8)
		h.add_child(_tuile("cadenas" if bloquee else i.icone, Color(COULEUR_SALLE[cle]) if not bloquee else Color("69738a"), 38))
		var t := _texte(i.nom, 18, ENCRE, titre, true)
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		t.add_theme_constant_override("line_spacing", -4)
		h.add_child(t)
		v.add_child(h)
		if ouverte:
			var n := 0
			var total: int = i.places.size() * 4
			for k in i.places.size():
				n += Partie.niveau("%s:%d" % [cle, k])
			var hj := _ligne(6)
			hj.add_child(_jauge(100.0 * n / total, VERT, 8))
			hj.add_child(_texte("%d %%" % int(100.0 * n / total), 14, DOUX, gras))
			v.add_child(hj)
		else:
			v.add_child(_coupe(Donnees.RANGS[i.rang].nom if bloquee else Donnees.francs(i.prix), 16, DOUX if bloquee else (VERT_TXT if Partie.peut(i.prix) else ROUGE), gras))
		g.add_child(b)


# ---- Programmes

func _programmes() -> void:
	var d: Dictionary = Partie.d
	_tete("Programmes", "Journaux fixes, émissions à ton choix", "editions", ROUGE)
	# La une du prochain journal
	var c := _ajoute_carte(_contenu)
	if d.sujet < 0:
		c.add_child(_texte("Le grand sujet du jour", 20, ENCRE, titre))
		c.add_child(_texte("Choisis avant 8h30, sinon l'équipe prend le premier.", 14, DOUX, normal, true))
		for i in d.sujets.size():
			var s: Dictionary = d.sujets[i]
			var b := _bouton("", func():
				if Partie.choisir_sujet(i):
					son("bien"), Color("e4ebf8"), Partie.peut(s.cout))
			b.custom_minimum_size.y = 64
			var h := _ligne(8)
			h.set_anchors_preset(Control.PRESET_FULL_RECT)
			h.offset_left = 10
			h.offset_right = -10
			h.offset_bottom = -3
			b.add_child(h)
			var v := _colonne(1)
			v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(v)
			v.add_child(_coupe(s.titre, 16, ENCRE, gras))
			var hs := _ligne(6)
			hs.add_child(_etiquette(s.theme, Color(Donnees.THEMES[s.theme])))
			hs.add_child(_texte("journal +%d %%" % roundi(s.bonus * 100), 14, VERT_TXT, gras))
			v.add_child(hs)
			h.add_child(_texte("Gratuit" if s.cout == 0 else Donnees.francs(s.cout), 16, ENCRE, titre))
			c.add_child(b)
	else:
		var s: Dictionary = d.sujets[d.sujet]
		c.add_child(_texte("À la une aujourd'hui", 14, DOUX, gras))
		c.add_child(_texte(s.titre, 19, ENCRE, titre, true))
		var hs := _ligne(6)
		hs.add_child(_etiquette(s.theme, Color(Donnees.THEMES[s.theme])))
		hs.add_child(_texte("journal +%d %%" % roundi(s.bonus * 100), 14, VERT_TXT, gras))
		c.add_child(hs)
	if d.invite != "":
		var hi := _ligne()
		hi.add_child(_tuile("invite", Color("a23b9a"), 32))
		hi.add_child(_texte("%s vient au prochain journal" % d.invite, 15, ENCRE, gras, true))
		c.add_child(hi)
	# La grille
	_section("La grille du jour")
	var l := []
	for k in Donnees.JT:
		l.append([Donnees.JT[k].heure, "jt", k])
	for i in Donnees.CASES.size():
		l.append([Donnees.CASES[i], "case", i])
	l.sort_custom(func(a, b): return a[0] < b[0])
	for q in l:
		_contenu.add_child(_ligne_grille(q[0], q[1], q[2]))
	_contenu.add_child(_texte("La grille reste la même les jours suivants, jusqu'à ce que tu la changes.", 14, DOUX, normal, true))
	# Reportages prêts
	_section("Prêts pour le prochain journal", null, "%d en réserve" % d.reportages.size())
	var r := _ajoute_carte(_contenu, CARTE, TRAIT, 7)
	for x in Partie.meilleurs():
		var h := _ligne(8)
		var v := _colonne(-1)
		v.add_child(_coupe(x.titre, 15, ENCRE, gras))
		v.add_child(_coupe("%s · %s%s" % [x.auteur, x.theme, " · monté" if x.monte else ""], 13, DOUX, normal))
		h.add_child(v)
		h.add_child(_etoiles(x.q * 5.0, 14))
		r.add_child(h)
	if d.reportages.is_empty():
		r.add_child(_texte("Aucun reportage. Les journalistes en rapportent toute la journée.", 15, DOUX, normal, true))
	# Publicité pour la chaîne, sponsors
	_section("Faire connaître la chaîne")
	var a := _ajoute_carte(_contenu)
	var ha := _ligne(10)
	a.add_child(ha)
	ha.add_child(_tuile("sujets", ORANGE, 40))
	var va := _colonne(-1)
	va.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ha.add_child(va)
	va.add_child(_coupe("Affiches en ville", 17, ENCRE, titre))
	va.add_child(_coupe("Public +15 % pendant 24 h", 14, DOUX, normal))
	var en_cours: bool = d.marketing > Partie.temps()
	ha.add_child(_bouton("En cours" if en_cours else Donnees.francs(Partie.prix_marketing()), func():
		if Partie.faire_marketing():
			son("argent"), VERT, not en_cours and Partie.peut(Partie.prix_marketing())))
	for s in d.sponsors:
		var h := _ligne()
		h.add_child(_icone("pub", 18, VERT_TXT))
		h.add_child(_texte("%s : %s par journal, encore %d" % [s.nom, Donnees.francs(s.montant), s.reste], 15, ENCRE, normal, true))
		a.add_child(h)
	for s in d.commandes:
		var h := _ligne()
		h.add_child(_icone("argent", 18, VERT_TXT))
		h.add_child(_texte("Film pour %s : %s dans %d h" % [s.nom, Donnees.francs(s.montant), ceili((s.fin - Partie.temps()) / 60.0)], 15, ENCRE, normal, true))
		a.add_child(h)


func _ligne_grille(m: int, genre: String, k) -> Button:
	var jt := genre == "jt"
	var cle: String = "" if jt else Partie.d.grille[k]
	var i: Dictionary = {} if jt else Donnees.EMISSIONS[cle]
	var ici: bool = Partie.d.minute >= m and Partie.d.minute < m + (Donnees.DUREE_JT if jt else Donnees.DUREE_EMISSION)
	var b := _bouton("", func(): if not jt: ouvrir({"type": "choisir", "case": k, "retour": {"type": "programmes"}}), Color("e4ebf8") if jt else CARTE)
	b.custom_minimum_size.y = 56
	if ici:
		for e in ["normal", "hover", "pressed"]:
			var s := b.get_theme_stylebox(e) as StyleBoxFlat
			s.border_color = ORANGE
			s.set_border_width_all(2)
			s.border_width_bottom = 4
	var h := _ligne(9)
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 10
	h.offset_right = -10
	h.offset_bottom = -3
	b.add_child(h)
	var t := _texte(Donnees.heure(m), 19, ENCRE, titre)
	t.custom_minimum_size.x = 46
	h.add_child(t)
	h.add_child(_tuile("studio" if jt else i.icone, ROUGE if jt else Color(i.couleur), 34))
	var v := _colonne(-2)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	v.add_child(_coupe(Donnees.JT[k].nom if jt else i.nom, 17, ENCRE, titre))
	var note := Partie.note_jt() if jt else Partie.note_emission(cle, k)
	v.add_child(_coupe(("En direct · " if ici else "") + "%s personnes" % Donnees.nombre(snappedf(Partie.audience_prevue(note, m + 20), 100)), 14, DOUX, normal))
	h.add_child(_icone("cadenas" if jt else "fleche", 16, DOUX))
	return b


func _choisir(k: int) -> void:
	var m: int = Donnees.CASES[k]
	_tete("Émission de %s" % Donnees.heure_dite(m), "Une heure d'antenne, tous les jours", "editions", ROUGE)
	var l: Array = Donnees.EMISSIONS.keys()
	for cle in l:
		var i: Dictionary = Donnees.EMISSIONS[cle]
		var peut := Partie.peut_programmer(cle)
		var prise: bool = Partie.d.grille[k] == cle
		var b := _bouton("", func():
			Partie.programmer(k, cle)
			son("bien")
			ouvrir({"type": "programmes"}), Color("fff1e4") if prise else CARTE, peut)
		b.custom_minimum_size.y = 74
		if prise:
			for e in ["normal", "hover", "pressed"]:
				var s := b.get_theme_stylebox(e) as StyleBoxFlat
				s.border_color = ORANGE
				s.set_border_width_all(2)
				s.border_width_bottom = 4
		var h := _ligne(10)
		h.set_anchors_preset(Control.PRESET_FULL_RECT)
		h.offset_left = 10
		h.offset_right = -10
		h.offset_bottom = -3
		b.add_child(h)
		h.add_child(_tuile(i.icone if peut else "cadenas", Color(i.couleur) if peut else Color("69738a"), 44))
		var v := _colonne(-1)
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(v)
		v.add_child(_coupe(i.nom, 18, ENCRE, titre))
		if peut:
			v.add_child(_coupe(i.texte, 14, DOUX, normal))
			var note := Partie.note_emission(cle, k)
			v.add_child(_coupe("%s personnes" % Donnees.nombre(snappedf(Partie.audience_prevue(note, m + 20), 100)), 14, VERT_TXT, gras))
		else:
			v.add_child(_texte("Il faut : %s%s" % [Donnees.MEUBLES[i.besoin.get_slice(":", 0)].nom.to_lower(), "" if i.besoin.ends_with(":1") else " niveau " + i.besoin.get_slice(":", 1)], 14, DOUX, normal, true))
		h.add_child(_texte("Gratuit" if i.cout == 0 else Donnees.francs(Partie.cout_emission(cle)), 16, ENCRE, titre))
		_contenu.add_child(b)


# ---- Finances

func _finances() -> void:
	var d: Dictionary = Partie.d
	_tete("Finances", "Jour %d" % d.jour, "argent", VERT)
	var c := _ajoute_carte(_entete, CARTE, TRAIT, 2)
	var h := _ligne(12)
	c.add_child(h)
	for q in [["En caisse", func(): return Donnees.francs(d.argent)], ["Aujourd'hui", func(): return _signe(Partie.net_du_jour())]]:
		var v := _colonne(-4)
		v.add_child(_texte(q[0], 14, DOUX, normal))
		var l := _coupe(q[1].call(), 25, ENCRE, titre)
		v.add_child(l)
		h.add_child(v)
		var f: Callable = q[1]
		_vivants.append(func(): l.text = f.call())
	_section("Recettes", null, "+" + Donnees.francs(Partie.somme(d.recettes)))
	_lignes_argent(d.recettes, RECETTES, VERT_TXT, "+", "Pas encore de recette aujourd'hui.")
	_section("Dépenses", null, _moins(Partie.somme(d.depenses)))
	_lignes_argent(d.depenses, DEPENSES, ROUGE, "-", "Aucune dépense aujourd'hui.")
	if d.minute < Donnees.FERMETURE:
		var ch := Partie.charges()
		_section("À payer ce soir à 22h", null, _moins(Partie.somme(ch)))
		_lignes_argent(ch, DEPENSES, DOUX, "-", "")
	_section("Bénéfice des derniers jours")
	var g := _ajoute_carte(_contenu, CARTE, TRAIT, 4)
	if d.histo.is_empty():
		g.add_child(_texte("Le graphique commence demain matin.", 15, DOUX, normal, true))
	else:
		var b := Barres.new()
		b.donnees = d.histo
		b.police = gras
		b.custom_minimum_size.y = 168
		g.add_child(b)


func _lignes_argent(t: Dictionary, textes: Dictionary, col: Color, signe: String, vide: String) -> void:
	var c := _ajoute_carte(_contenu, CARTE, TRAIT, 7)
	var l := t.keys()
	l.sort_custom(func(a, b): return t[a] > t[b])
	for k in l:
		if t[k] < 1.0:
			continue
		var h := _ligne()
		var v := _colonne(-2)
		v.add_child(_coupe(k, 16, ENCRE, gras))
		v.add_child(_texte(textes.get(k, ""), 14, DOUX, normal, true))
		h.add_child(v)
		var m := _texte(signe + Donnees.francs(t[k]), 18, col, titre)
		m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(m)
		c.add_child(h)
	if c.get_child_count() == 0:
		c.add_child(_texte(vide, 15, DOUX, normal, true))


## Bénéfice de chaque jour : bleu au-dessus de la ligne, orange en dessous. Toucher une barre donne le détail.
class Barres extends Control:
	var donnees := []
	var police: Font
	var choix := -1

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choix = donnees.size() - 1

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseMotion or e is InputEventMouseButton and e.pressed:
			var i := int(e.position.x / (size.x / 14.0))
			if i >= 0 and i < donnees.size() and i != choix:
				choix = i
				queue_redraw()

	func _draw() -> void:
		var haut := 1.0
		var bas := 0.0
		for x in donnees:
			haut = maxf(haut, x.net)
			bas = minf(bas, x.net)
		var zone := Rect2(0, 34, size.x, size.y - 34 - 20)
		var y0 := zone.position.y + zone.size.y * haut / (haut - bas)
		var pas := size.x / 14.0
		var large := minf(pas - 6.0, 22.0)
		for i in donnees.size():
			var v: float = donnees[i].net
			var h := absf(v) / (haut - bas) * zone.size.y
			var s := StyleBoxFlat.new()
			s.bg_color = (Color("2563c9") if v >= 0 else Color("d9541e"))
			if i != choix:
				s.bg_color = s.bg_color.lerp(Color.WHITE, 0.35)
			var r := int(minf(4.0, h))
			if v >= 0:
				s.corner_radius_top_left = r
				s.corner_radius_top_right = r
			else:
				s.corner_radius_bottom_left = r
				s.corner_radius_bottom_right = r
			draw_style_box(s, Rect2(pas * i + (pas - large) / 2.0, y0 - h if v >= 0 else y0, large, maxf(h, 1.5)))
			if i == choix or i == 0 and choix > 1 or i == donnees.size() - 1 and choix < i - 1:
				draw_string(police, Vector2(pas * i - 20, size.y - 3), "J%d" % donnees[i].jour, HORIZONTAL_ALIGNMENT_CENTER, pas + 40, 13, Color("16213a") if i == choix else Color("56607a"))
		draw_line(Vector2(0, y0), Vector2(size.x, y0), Color("9aa6bd"), 1.0)
		if choix >= 0 and choix < donnees.size():
			var x: Dictionary = donnees[choix]
			draw_string(police, Vector2(0, 16), "Jour %d : %s%s" % [x.jour, "+" if x.net >= 0 else "", Donnees.francs(x.net)], HORIZONTAL_ALIGNMENT_LEFT, size.x, 16, Color("16213a"))


# ---- Statistiques et missions

func _stats() -> void:
	var d: Dictionary = Partie.d
	var r := Partie.rang()
	_tete("Objectifs et statistiques", Donnees.RANGS[r].nom, "bilan", Color("7340a8"))
	# Le rang
	var c := _ajoute_carte(_contenu, CARTE, TRAIT, 5)
	var h := _ligne()
	h.add_child(_icone("etoile", 22, Color("f2a900")))
	h.add_child(_coupe("Réputation", 17, ENCRE, titre))
	h.add_child(_texte("%s / 100" % ("%.1f" % d.rep).replace(".", ","), 19, ENCRE, titre))
	c.add_child(h)
	if r < 3:
		var a: float = Donnees.RANGS[r].rep
		var b: float = Donnees.RANGS[r + 1].rep
		c.add_child(_jauge(100.0 * (d.rep - a) / (b - a), Color("f2a900"), 11))
		c.add_child(_texte("À %d de réputation, tu deviens « %s ». De bons journaux la font monter." % [int(b), Donnees.RANGS[r + 1].nom], 14, DOUX, normal, true))
	else:
		c.add_child(_jauge(d.rep, Color("f2a900"), 11))
	# Les missions
	_section("Missions")
	var t := Partie.tuto()
	if t.size() > 0:
		_mission(t, -1)
	for i in d.missions.size():
		_mission(d.missions[i], i)
	var o: Dictionary = d.objectif
	if not o.is_empty():
		_section("Objectif du jour")
		_mission([o.cle, o.but, o.texte, o.gain, "studio"], -2, o.fait)
	# Les chiffres
	_section("Ta chaîne en chiffres")
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_contenu.add_child(g)
	var k: Dictionary = d.compteurs
	for q in [["Record de public", Donnees.nombre(d.record)], ["Public du jour", Donnees.nombre(d.pic)], ["Personnes qui captent", Donnees.nombre(Partie.portee())], ["Note du studio", "%d / 100" % roundi(Partie.note_studio() * 100)], ["Journaux télévisés", Donnees.nombre(k.get("jt", 0))],
			["Reportages", Donnees.nombre(k.get("reportages", 0))], ["Visiteurs", Donnees.nombre(k.get("visites", 0))], ["Journaux vendus", Donnees.nombre(k.get("journaux", 0))], ["Abonnés", Donnees.nombre(d.abonnes)], ["Total gagné", Donnees.francs(k.get("total_r", 0))]]:
		var v := _ajoute_carte(g, CARTE, TRAIT, -3, 9)
		v.add_child(_coupe(q[0], 14, DOUX, normal))
		v.add_child(_coupe(q[1], 21, ENCRE, titre))


func _mission(m: Array, i: int, faite := false) -> void:
	var pret := Partie.mission_prete(m) and i >= 0
	var c := _ajoute_carte(_contenu, Color("e6f7ec") if pret or faite else (Color("fff1e4") if i == -1 else CARTE), Color("8fd3a8") if pret or faite else TRAIT, 5, 10)
	var h := _ligne(9)
	c.add_child(h)
	var v := _colonne(4)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	v.add_child(_texte(m[2], 16, ENCRE, gras, true))
	var hj := _ligne(8)
	v.add_child(hj)
	var j := _jauge(0, VERT, 8)
	hj.add_child(j)
	var l := _texte("", 14, DOUX, gras)
	hj.add_child(l)
	var maj := func():
		var a := minf(Partie.avancement(m[0]), m[1])
		if faite:
			a = m[1]
		j.value = 100.0 * a / m[1]
		l.text = "%s / %s" % [Donnees.nombre(floorf(a)), Donnees.nombre(m[1])]
	maj.call()
	_vivants.append(maj)
	var gain := _ligne(4)
	gain.add_child(_icone("argent", 16, VERT_TXT))
	gain.add_child(_texte("+" + Donnees.francs(m[3]), 15, VERT_TXT, gras))
	v.add_child(gain)
	if faite:
		h.add_child(_tuile("valide", VERT, 40))
	elif pret:
		var b := _bouton("Récupérer", func():
			if Partie.recuperer(i):
				son("argent"), VERT)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
	elif i >= -1:
		var b := _bouton("Voir", func(): _voir(m), Color("c9d2e3"))
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)


# ---- Réglages

func _reglages_lire() -> void:
	var f := ConfigFile.new()
	if f.load("user://reglages.cfg") == OK:
		muet = f.get_value("jeu", "muet", false)
		ombres = f.get_value("jeu", "ombres", true)
	monde.regler_ombres(ombres)


func _reglages_ecrire() -> void:
	var f := ConfigFile.new()
	f.set_value("jeu", "muet", muet)
	f.set_value("jeu", "ombres", ombres)
	f.save("user://reglages.cfg")
	monde.regler_ombres(ombres)
	_remplir()


func _reglages() -> void:
	_tete("Réglages", "La partie est sauvegardée toute seule", "reglages", Color("5a6377"))
	for q in [["Sons", "muet" if muet else "son", not muet, func(): muet = not muet; _reglages_ecrire()], ["Ombres (à couper si le jeu ralentit)", "studio", ombres, func(): ombres = not ombres; _reglages_ecrire()]]:
		var c := _ajoute_carte(_contenu, CARTE, TRAIT, 0, 8)
		var h := _ligne(10)
		c.add_child(h)
		h.add_child(_tuile(q[1], MARINE, 38))
		var l := _texte(q[0], 16, ENCRE, gras, true)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(l)
		var b := _bouton("Oui" if q[2] else "Non", q[3], VERT if q[2] else Color("c9d2e3"))
		b.custom_minimum_size.x = 74
		h.add_child(b)
	_section("Comment jouer")
	var a := _ajoute_carte(_contenu, CARTE, TRAIT, 8)
	for t in ["Glisse un doigt pour te déplacer, écarte deux doigts pour zoomer.", "Touche une salle pour construire, améliorer et recruter. Le meuble vert montre où il sera posé.", "Les journaux télévisés passent à 9h30, midi et 19h. Entre eux, tu choisis les émissions.",
			"Un bon journal, c'est de bons reportages, un beau studio et une équipe en forme.", "Plus de public rapporte plus de publicité. Les salaires sont payés à 22h.", "Tu ne peux pas perdre : si la caisse est vide, une aide arrive à 8h.", "Quand tu fermes le jeu, l'équipe continue seule pendant 2 heures."]:
		var h := _ligne(9)
		var i := _icone("valide", 17, VERT_TXT)
		i.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		h.add_child(i)
		h.add_child(_texte(t, 15, ENCRE, normal, true))
		a.add_child(h)
	_section("Recommencer")
	if _confirme == "neuf":
		_contenu.add_child(_texte("Ta chaîne sera effacée pour toujours.", 15, ROUGE, gras, true))
		var h := _ligne(9)
		_contenu.add_child(h)
		var non := _bouton("Garder ma chaîne", func(): _confirme = ""; _remplir(), Color("c9d2e3"), true, 15)
		var oui := _bouton("Tout effacer", func():
			Partie.nouvelle_partie()
			Partie.sauvegarder()
			demarrer(), ROUGE, true, 15)
		for b in [non, oui]:
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(b)
	else:
		_contenu.add_child(_bouton("Nouvelle partie", func(): _confirme = "neuf"; _remplir(), Color("c9d2e3")))


# ---------------------------------------------------------------- Pour les photos et les essais

func photo(genre: String, reste: String) -> void:
	match genre:
		"salle": ouvrir({"type": "salle", "cle": reste})
		"place": ouvrir({"type": "salle", "cle": reste.get_slice(":", 0), "id": reste})
		"recruter":
			for e in Partie.d.equipe.filter(func(x): return x.poste == reste):
				Partie.licencier(e.id)
			ouvrir({"type": "recruter", "id": reste, "retour": {"type": "personnel"}})
		"employe": ouvrir({"type": "employe", "id": Partie.d.equipe[int(reste)].id, "retour": {"type": "personnel"}})
		"choisir": ouvrir({"type": "choisir", "case": int(reste), "retour": {"type": "programmes"}})
		"rang": _ouvrir_fenetre(_nouveau_rang.bind(int(reste)))
		"fin_tuto": _ouvrir_fenetre(_fin_tuto)
		"occasion":
			Partie.proposer(reste)
			_ouvrir_fenetre(_occasion.bind(Partie.d.occasions.back()))
		"retour":
			Partie.simuler_absence(int(reste))
			_rafraichir()
		_: ouvrir({"type": genre})
