class_name Interface
extends CanvasLayer
## Tous les menus. L'écran est construit par le code, pensé pour un téléphone tenu debout ;
## sur un écran large, le menu ouvert se range à droite.

const NUIT := Color("0f1d45")
const MARINE := Color("1f4bc4")
const BLEU := Color("2c66ea")
const BANDEAU := Color("173a9e")
const ORANGE := Color("ffa31a")
const BRUN := Color("5a2600")          # icônes et textes posés sur l'orange
const VERT := Color("17a055")
const VERT_TXT := Color("12783f")
const ROUGE := Color("e0332f")
const OR := Color("ffc93c")
const PAPIER := Color("e8eefb")
const CARTE := Color("ffffff")
const ENCRE := Color("16213a")
const DOUX := Color("56607a")
const TRAIT := Color("d5dcea")
const ONGLETS := [["construire", "Construire"], ["personnel", "Recruter"], ["programmes", "Programmes"], ["finances", "Finances"], ["stats", "Objectifs"]]
const ICONE_ONGLET := {"construire": "construire", "personnel": "equipe", "programmes": "editions", "finances": "argent", "stats": "etoile"}
const COULEUR_SALLE := {"accueil": "e9a800", "redaction": "2563c9", "studio": "d7263d", "emissions": "7340a8", "quiz": "0f8f94", "loges": "c04a78", "parking": "5a6377", "pause": "e0641c", "montage": "7b4fa3", "regie": "16809c", "reunion": "8a5a34", "technique": "2f6f9c", "stockage": "3f8f5a", "archives": "0f8a5f", "imprimerie": "a23b72"}
const RECETTES := {"Publicité": "Plus il y a de public, plus elle rapporte.", "Petites annonces": "Payées par les visiteurs, à l'accueil.", "Distributeurs": "Boissons et biscuits vendus.", "Site et abonnés": "Selon le nombre d'abonnés.",
	"Journal papier": "Vendu en ville par tes camions.", "Sponsors": "Versé à chaque journal télévisé.", "Marchés": "Missions faites par tes reporters.", "Missions": "Récompenses.", "Aide à la presse": "Pour t'aider quand la caisse est vide."}
const DEPENSES := {"Salaires": "Payés un peu à chaque heure.", "Électricité": "Selon le matériel installé.", "Internet": "Liaison et site.", "Entretien": "Selon le nombre de meubles.", "Production": "Émissions, sujets, invités.", "Matériel": "Ce que tu as débloqué ou amélioré.",
	"Recrutement": "Prime d'arrivée.", "Formation": "Une étoile de plus.", "Marketing": "Affiches dans la ville.", "Réparations": "Matériel en panne.", "Impression": "Encre et papier, payés sur les ventes."}
const LIEU := {"studio": "le studio TV", "redaction": "la rédaction"}                                  # pour les phrases du guide
const OBJET := {"plateau": "la table du journal", "camera": "la caméra", "bureau_r": "le bureau de reporter"}
const MUSIQUE := "res://assets/musique/sahel.mp3"
const AWA := {"look": 2, "femme": true, "metier": "commercial"}      # la guide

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
var eco := false               # image un peu moins fine, pour que le téléphone chauffe moins
var musique := true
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
var _public: Label
var _jauge_rep: JaugeRonde
var _haut_h := 80.0
var _b_reglages: Button
var _zoom: VBoxContainer
var _gauche: VBoxContainer
var _pastille: PanelContainer
var _droite: VBoxContainer
var _bas: PanelContainer
var _b_appel: Button           # « Appeler l'équipe », quand une émission est en retard
var _salle_appel := ""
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
var _main: MainGuide
var _reperes := {}             # boutons du menu ouvert que la main peut montrer
var _vise = null               # bouton que la main montre en ce moment
var _perdu := 0.0
var _b_reporters: Button
var _n_reporters: PanelContainer
var _info: PanelContainer
var _info_t := 0.0
var _info_salle := ""
var _info_c: HBoxContainer
var _voile: ColorRect
var _fenetre: PanelContainer
var _f_contenu: VBoxContainer
var _une: EcranRetour          # l'écran « Heureux de vous revoir »
var _a_refaire := false
var _places := {}              # hauteur de chaque liste déjà ouverte
var _cible := 0
var _cible_n := 0
var _recule := false
var _guidait := false
var _attente := 0.0
var _vivants: Array[Callable] = []
var _sons := {}
var _air: AudioStreamPlayer      # la musique de fond (dans le navigateur, c'est la page qui la joue)
var _lecteurs := []
var _confirme := ""
var _marge_haut := 0.0
var _vif := 2.0
var _tard := 60.0          # combien de temps on attend encore la partie gardée en ligne
var _marge_bas := 0.0
var _suite := []               # fenêtres en attente
var _fenetre_f := Callable()
var _offre := -1               # l'offre montrée dans la fenêtre, et ce qu'on peut en faire
var _offre_etat := ""
var _a_montrer := 0            # offre qui s'ouvrira dès que l'écran sera libre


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
	normal = load("res://assets/polices/Nunito-Bold.woff2")
	gras = load("res://assets/polices/Nunito-ExtraBold.woff2")
	titre = load("res://assets/polices/Nunito-Black.woff2")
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
	if Partie.d.is_empty():
		var debut := Time.get_ticks_msec()
		while not Nuage.pret() and Time.get_ticks_msec() - debut < 9000:      # la page cherche la partie gardée en ligne
			await get_tree().create_timer(0.15).timeout
		if not Partie.charger():
			Partie.nouvelle_partie()
	_reglages_lire()
	_installer()
	if Partie.d.tuto == 0 and Partie.guide_bloque():
		_ouvrir_fenetre(_bienvenue)
	for i in 4:
		await get_tree().process_frame
	Nuage.affiche()


func _installer() -> void:
	monde.installer()
	camera.vue_depart()
	fermer()
	_rafraichir()


## La partie gardée en ligne a répondu après le départ, et elle est plus récente : on la reprend.
func _nuage_tardif() -> void:
	var v = Nuage.tardif(Partie.charge_le)
	if typeof(v) == TYPE_DICTIONARY and Partie.reprendre(v):
		while _voile.visible:
			_fermer_fenetre()
		_reglages_lire()
		_installer()
		_message("Ta partie en ligne est de retour", "bien", "")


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
		var s := _style(fond, 7, 8)
		s.content_margin_left = 13
		s.content_margin_right = 13
		b.add_theme_stylebox_override(e, s)
	_teinter(b, fond)
	var col := _encre(fond)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, col)
	b.add_theme_color_override("font_disabled_color", Color("69738a"))
	b.pressed.connect(func():
		son("clic")
		action.call())
	return b


## Couleur du texte et des icônes posés sur ce fond.
func _encre(fond: Color) -> Color:
	return BRUN if fond == ORANGE else (ENCRE if fond.get_luminance() > 0.62 else Color.WHITE)


## Bouton en relief : le bord du bas est plus foncé, et il s'enfonce quand on appuie.
func _teinter(b: Button, fond: Color) -> void:
	for e in [["normal", fond, 5], ["hover", fond.lightened(0.05), 5], ["pressed", fond.darkened(0.06), 1], ["disabled", Color("d5dcea"), 5]]:
		var s := b.get_theme_stylebox(e[0]) as StyleBoxFlat
		s.bg_color = e[1]
		s.border_color = Color("e8641c") if fond == ORANGE and e[0] != "disabled" else (e[1] as Color).darkened(0.30 if e[0] != "disabled" else 0.12)
		s.border_width_bottom = e[2]
		s.content_margin_bottom = 7.0 + e[2]
		s.content_margin_top = 12.0 - e[2]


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


func _bouton_icone(nom: String, action: Callable, fond := BLEU, taille := 46, col := Color.TRANSPARENT) -> Button:
	var b := _bouton("", action, fond)
	b.custom_minimum_size = Vector2(taille, taille)
	_au_centre(b, _icone(nom, int(taille * 0.56), col if col.a > 0.0 else _encre(fond)), int(taille * 0.56))
	return b


func _tuile(nom: String, fond: Color, taille := 40) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _style(fond, int(taille * 0.17), int(taille * 0.2)))
	p.custom_minimum_size = Vector2(taille, taille)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(_icone(nom, int(taille * 0.58), _encre(fond)))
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
	var s := _style(fond, 9, marge, bord, 1)
	s.border_width_bottom = 3
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := _colonne(sep)
	p.add_child(v)
	parent.add_child(p)
	return v


func _etiquette(t: String, fond: Color, col := Color.TRANSPARENT, taille := 13) -> PanelContainer:
	var p := PanelContainer.new()
	var s := _style(fond, 5, 1)
	s.content_margin_left = 8
	s.content_margin_right = 8
	p.add_theme_stylebox_override("panel", s)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(_texte(t, taille, col if col.a > 0.0 else _encre(fond), gras))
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


## 1 reporter libre, 3 reporters libres
func _nb(n: int, mots: String) -> String:
	return "%d %s" % [n, mots if n < 2 else "s ".join(mots.split(" ")) + "s"]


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
	# En haut : la réputation dans la jauge ronde, l'argent, l'heure
	_haut = PanelContainer.new()
	_haut.add_theme_stylebox_override("panel", _style(Color.TRANSPARENT, 0, 0))
	racine.add_child(_haut)
	var h := _ligne(5)
	_haut.add_child(h)
	var hg0 := _ligne(-12)
	hg0.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(hg0)
	_jauge_rep = JaugeRonde.new()
	_jauge_rep.police = titre
	_jauge_rep.custom_minimum_size = Vector2(76, 76)
	_jauge_rep.z_index = 1
	_jauge_rep.touche.connect(func(): son("clic"); ouvrir({"type": "stats"}))
	hg0.add_child(_jauge_rep)
	var va := _colonne(4)
	va.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hg0.add_child(va)
	var b1 := _bandeau(va, 36, 18)
	b1.add_child(_icone("argent", 24, Color("5fe08d")))
	_argent = _coupe("0 F", 21, Color.WHITE, titre)
	b1.add_child(_argent)
	var b2 := _bandeau(va, 27, 18, NUIT)
	_net_i = _icone("hausse", 13, Color("6fe39a"))
	b2.add_child(_net_i)
	_net = _texte("", 14, Color("6fe39a"), gras)
	b2.add_child(_net)
	_espace(b2)
	b2.add_child(_icone("audience", 16, Color("8fc7ff")))
	_public = _texte("0", 14, Color.WHITE, gras)
	b2.add_child(_public)
	var vt := _colonne(4)
	vt.size_flags_horizontal = Control.SIZE_SHRINK_END
	vt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vt.custom_minimum_size.x = 142
	h.add_child(vt)
	var b3 := _bandeau(vt, 36, 9)
	_jour = _coupe("Jour 1", 14, Color("c3d5ff"), gras)
	b3.add_child(_jour)
	_heure = _texte("07:00", 21, Color.WHITE, titre)
	b3.add_child(_heure)
	var b4 := _bandeau(vt, 27, 9, NUIT)
	_antenne_p = _tuile_point()
	b4.add_child(_antenne_p)
	_antenne = _coupe("", 13, Color("ffb9c1"), gras)
	b4.add_child(_antenne)
	_b_reglages = _bouton_icone("reglages", func(): ouvrir({"type": "reglages"}), Color(NUIT, 0.72), 46)
	_b_reglages.mouse_filter = Control.MOUSE_FILTER_STOP
	racine.add_child(_b_reglages)
	_zoom = _colonne(7)
	racine.add_child(_zoom)
	for q in [["plus", 0.72], ["moins", 1.39]]:
		var bz := _bouton_icone(q[0], func(): camera.rapprocher(q[1]), Color(NUIT, 0.72), 48)
		bz.mouse_filter = Control.MOUSE_FILTER_STOP
		_zoom.add_child(bz)
	# À gauche : missions, plan général. À droite : les occasions.
	_gauche = _colonne(8)
	racine.add_child(_gauche)
	var bm := _bouton_icone("mission", func(): ouvrir({"type": "stats"}), BLEU, 54)
	bm.mouse_filter = Control.MOUSE_FILTER_STOP
	_gauche.add_child(bm)
	_pastille = _etiquette("1", ROUGE, Color.WHITE, 13)
	_pastille.position = Vector2(36, -6)
	bm.add_child(_pastille)
	var bc := _bouton_icone("carte", func(): fermer(); camera.vue_generale(), Color(NUIT, 0.72), 54)
	bc.mouse_filter = Control.MOUSE_FILTER_STOP
	_gauche.add_child(bc)
	_b_reporters = _bouton_icone("journalistes", func(): ouvrir({"type": "reportages"}), Color("0f9a66"), 54)
	_b_reporters.mouse_filter = Control.MOUSE_FILTER_STOP
	_gauche.add_child(_b_reporters)
	_n_reporters = _etiquette("1", ORANGE, BRUN, 13)
	_n_reporters.position = Vector2(36, -6)
	_b_reporters.add_child(_n_reporters)
	_droite = _colonne(8)
	racine.add_child(_droite)
	# Message court, sous le haut de l'écran
	_info = PanelContainer.new()
	_info.add_theme_stylebox_override("panel", _style(Color(NUIT, 0.94), 7, 9))
	_info.visible = false
	_info.gui_input.connect(_toucher_info)
	_info_c = _ligne(9)
	_info.add_child(_info_c)
	racine.add_child(_info)
	# Awa, la guide : ce qu'il faut faire maintenant
	_guide = PanelContainer.new()
	var sg := _style(CARTE, 10, 8, ORANGE, 3)
	sg.shadow_color = Color(0.03, 0.06, 0.14, 0.30)
	sg.shadow_size = 6
	_guide.add_theme_stylebox_override("panel", sg)
	racine.add_child(_guide)
	var hg := _ligne(10)
	_guide.add_child(hg)
	hg.add_child(portraits.cadre(AWA, 54, Color("ffe2c7")))
	var vg := _colonne(-1)
	vg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hg.add_child(vg)
	_guide_n = _coupe("", 14, Color("a84300"), gras)
	vg.add_child(_guide_n)
	_guide_txt = _texte("", 17, ENCRE, gras, true)
	_guide_txt.add_theme_constant_override("line_spacing", -2)
	vg.add_child(_guide_txt)
	# Gros boutons du bas
	_b_appel = _bouton("", _appeler, ROUGE, true, 17)
	_b_appel.visible = false
	_b_appel.mouse_filter = Control.MOUSE_FILTER_STOP
	racine.add_child(_b_appel)
	_bas = PanelContainer.new()
	_bas.add_theme_stylebox_override("panel", _style(Color.TRANSPARENT, 0, 0))
	racine.add_child(_bas)
	var lb := _ligne(7)
	_bas.add_child(lb)
	for o in ONGLETS:
		var b := _bouton("", func(): ouvrir({"type": o[0]}), ORANGE if o[0] == "construire" else BLEU)
		b.custom_minimum_size = Vector2(60, 72)
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var vb := _colonne(1)
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.offset_bottom = -5
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		var col := BRUN if o[0] == "construire" else Color.WHITE
		var ic := _icone(ICONE_ONGLET[o[0]], 32, col)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vb.add_child(ic)
		var l := _texte(o[1], 12, col, gras)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(l)
		b.add_child(vb)
		lb.add_child(b)
		_onglets[o[0]] = b
	# Le menu ouvert
	_panneau = PanelContainer.new()
	var sp := _style(PAPIER, 14, 0)
	sp.shadow_color = Color(0.03, 0.06, 0.14, 0.35)
	sp.shadow_size = 10
	_panneau.add_theme_stylebox_override("panel", sp)
	_panneau.visible = false
	racine.add_child(_panneau)
	var pv := _colonne(0)
	_panneau.add_child(pv)
	var tete := PanelContainer.new()
	var st := _style(MARINE, 0, 8)
	st.corner_radius_top_left = 14
	st.corner_radius_top_right = 14
	st.content_margin_left = 11
	tete.add_theme_stylebox_override("panel", st)
	pv.add_child(tete)
	var ligne := _ligne(9)
	tete.add_child(ligne)
	_p_retour = _bouton_icone("retour", _reculer, BLEU, 46)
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
	_p_fermer = _bouton_icone("fermer", fermer, ROUGE, 46)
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
	_fenetre.add_theme_stylebox_override("panel", _style(PAPIER, 14, 15, Color.WHITE, 3))
	_voile.add_child(_fenetre)
	_f_contenu = _colonne(10)
	_fenetre.add_child(_f_contenu)
	_fenetre.minimum_size_changed.connect(_centrer)
	_main = MainGuide.new()
	_main.image = load("res://assets/icones/main.svg")
	_main.set_anchors_preset(Control.PRESET_FULL_RECT)
	_main.mouse_filter = Control.MOUSE_FILTER_IGNORE
	racine.add_child(_main)


## Un bandeau bleu de l'écran de jeu.
func _bandeau(parent: Control, haut: int, gauche: int, fond := BANDEAU) -> HBoxContainer:
	var p := PanelContainer.new()
	var s := _style(Color(fond, 0.94), 5, 0)
	s.content_margin_left = gauche
	s.content_margin_right = 9
	p.add_theme_stylebox_override("panel", s)
	p.custom_minimum_size.y = haut
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := _ligne(5)
	p.add_child(h)
	parent.add_child(p)
	return h


## La réputation, sur 100 : un anneau orange autour d'un disque clair.
class JaugeRonde extends Control:
	signal touche
	var police: Font
	var valeur := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func montrer(v: float) -> void:
		if int(v * 4.0) != int(valeur * 4.0):
			valeur = v
			queue_redraw()

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			touche.emit()

	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) / 2.0
		draw_circle(c, r, Color("0f1d45"))
		draw_arc(c, r - 6.5, 0.0, TAU, 60, Color("2a3f7d"), 7.0, true)
		draw_arc(c, r - 6.5, -PI / 2.0, -PI / 2.0 + TAU * clampf(valeur / 100.0, 0.02, 1.0), 60, Color("ff8a3c"), 7.0, true)
		draw_circle(c, r - 13.0, Color("d8f1fb"))
		var t := str(int(valeur))
		var l := police.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		var p := police.get_string_size("%", HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		draw_string(police, c + Vector2(-(l + p) / 2.0, 8), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("0f1d45"))
		draw_string(police, c + Vector2(-(l + p) / 2.0 + l + 1.0, 8), "%", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("0f1d45"))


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
	else:
		var m := Nuage.marges() * t.y
		_marge_haut = maxf(6.0, m.x + 2.0)
		_marge_bas = maxf(6.0, m.y - 6.0)
	var l := minf(t.x - 12.0, 560.0) if portrait else minf(t.x - 480.0, 520.0)
	var x := (t.x - l) / 2.0 if portrait else 8.0
	_boite(_haut, Rect2(x, _marge_haut, l, 0))
	_boite(_bas, Rect2(x, t.y - 74.0 - _marge_bas, l, 72.0))
	_boite(_b_appel, Rect2(x + 62.0, t.y - 74.0 - _marge_bas - 62.0, l - 124.0, 52.0))
	_placer_guide()
	_taille_panneau()
	_placer_info()
	_centrer()


## La bulle d'Awa, sous le haut de l'écran. Elle disparaît avec Awa à la fin du guide.
func _placer_guide() -> void:
	var t := get_viewport().get_visible_rect().size
	var guide := Partie.guide_bloque()
	_haut.size.y = 0
	_haut_h = _marge_haut + _haut.get_combined_minimum_size().y
	var l := _haut.size.x
	var h := maxf(_guide.get_combined_minimum_size().y, 72.0)
	_boite(_guide, Rect2(_haut.position.x, _haut_h + 6.0, l, h))
	var y := _haut_h + 8.0 + (h + 6.0 if guide else 0.0)
	var droite := _haut.position.x + l if portrait else t.x - 8.0
	_gauche.position = Vector2(_haut.position.x, y)
	_b_reglages.position = Vector2(droite - 48.0, y)
	_droite.position = Vector2(droite - 58.0, y + 56.0)
	_zoom.position = Vector2(droite - 50.0, t.y - 74.0 - _marge_bas - 112.0)


func _part() -> float:
	if Partie.guide_bloque():
		return {"recruter": 0.56, "salle": 0.52}.get(vue.get("type", ""), 0.62)
	return {"salle": 0.57, "recruter": 0.62, "employe": 0.52}.get(vue.get("type", ""), 0.74)


func _taille_panneau() -> void:
	var t := get_viewport().get_visible_rect().size
	var sp := _panneau.get_theme_stylebox("panel") as StyleBoxFlat
	sp.corner_radius_bottom_left = 0 if portrait else 14
	sp.corner_radius_bottom_right = sp.corner_radius_bottom_left
	for c in [_gauche, _droite, _b_reglages, _zoom]:      # le menu ouvert laisse toute la place à la salle
		c.visible = not _panneau.visible or not portrait and c == _gauche
	var haut := _haut_h + 6.0 + (_guide.size.y + 6.0 if Partie.guide_bloque() else 0.0)
	if portrait:
		var l := minf(t.x, 580.0)
		var h := maxf(t.y * _part(), minf(430.0, t.y - 46.0 - haut))
		_boite(_panneau, Rect2((t.x - l) / 2.0, t.y - h, l, h))
		if _panneau.visible:
			camera.zone = Rect2(0, haut / t.y, 1, maxf(0.12, (t.y - h - haut) / t.y))
		else:
			camera.zone = Rect2(0, haut / t.y, 1, (t.y - haut - 90.0) / t.y)
	else:
		_boite(_panneau, Rect2(t.x - 452.0, 8, 444.0, t.y - 8.0))
		camera.zone = Rect2(0, 0.1, (t.x - 460.0) / t.x if _panneau.visible else 1.0, 0.8)


func _centrer() -> void:
	var t := get_viewport().get_visible_rect().size
	if _une != null:
		_une.disposer()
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
	_retenir(avant)
	_viser(_places.get(_nom_vue(v), 0) if v.type == "salle" or _recule else 0)
	_recule = false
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


## Chaque liste garde sa place : après un achat ou un retour en arrière, on retrouve ce qu'on regardait.
func _nom_vue(v: Dictionary) -> String:
	return "%s:%s" % [v.get("type", ""), v.get("cle", "")]


func _retenir(v: Dictionary) -> void:
	if not v.is_empty() and _panneau.visible:
		_places[_nom_vue(v)] = _ou()


func _ou() -> int:
	return _cible if _cible_n > 0 else _defile.scroll_vertical


## Remet la liste à cette hauteur, le temps que les cartes trouvent leur taille.
func _viser(y: int) -> void:
	_cible = y
	_cible_n = 4
	_defile.scroll_vertical = y


func fermer() -> void:
	_retenir(vue)
	vue = {}
	camera.salle = ""
	_panneau.visible = false
	_bas.visible = true
	monde.montrer_places("", "")
	_taille_panneau()
	_placer_info()
	_actualiser()
	if Partie.guide_bloque():
		camera.vers(Partie.tuto()[4])          # la salle de l'étape suivante, bien visible


func _reculer() -> void:
	if vue.has("retour"):
		_recule = true
		ouvrir(vue.retour)
	else:
		fermer()


func _salle_touchee(cle: String) -> void:
	son("clic")
	ouvrir({"type": "salle", "cle": cle})


## Bouton "Voir" d'une mission : ouvre le bon menu, au bon endroit.
func _voir(m: Array) -> void:
	if m.is_empty():
		return
	var a: String = m[0].get_slice(":", 0)
	var b: String = m[0].get_slice(":", 1) if ":" in m[0] else ""
	match a:
		"programmes", "sponsors", "emissions", "quiz": ouvrir({"type": "programmes"})
		"reportages", "envois", "marches": ouvrir({"type": "reportages"})
		"jt", "audience", "rang":
			fermer()
			camera.montrer("studio")
		"equipe":
			var p := _postes_du_metier(b)
			var id: String = p[2] if p[2] != "" else p[3]
			ouvrir({"type": "recruter", "id": id, "retour": {"type": "personnel"}} if p[2] != "" else ({"type": "salle", "cle": id.get_slice(":", 0), "id": id} if id != "" else {"type": "personnel"}))
		"poste": _voir(["equipe:" + Donnees.MEUBLES[b].metier])
		"meubles", "niveau":
			for cle in Donnees.SALLES:
				for i in Donnees.SALLES[cle].places.size():
					var id := "%s:%d" % [cle, i]
					if Partie.place(id)[0] == b and (Partie.niveau(id) == 0 if a == "meubles" else Partie.niveau(id) in [1, 2, 3]):
						ouvrir({"type": "salle", "cle": cle, "id": id})
						return
			ouvrir({"type": "salle", "cle": m[4]})
		_: ouvrir({"type": "salle", "cle": b if a == "salle" else m[4]})


## Un métier dans toute la chaîne : [personnes, postes, un poste libre, un meuble à débloquer pour créer un poste]
func _postes_du_metier(metier: String) -> Array:
	var r := [0, 0, "", ""]
	var t := Partie.tuto()
	var voulu: String = t[0].get_slice(":", 1) if t.size() > 0 and ":" in t[0] else ""
	for cle in Donnees.SALLES:
		for i in Donnees.SALLES[cle].places.size():
			var id := "%s:%d" % [cle, i]
			if Partie.metier_de(id) != metier:
				continue
			var n := Partie.niveau(id)
			var m: String = Partie.place(id)[0]
			r[1] += Donnees.postes(m, n)
			if r[3] == "" and n < 4 and Donnees.postes(m, n + 1) > Donnees.postes(m, n):
				r[3] = id
		for id in Partie.postes_libres(cle):
			if Partie.metier_de(id) == metier and (r[2] == "" or Partie.place(id)[0] == voulu and Partie.place(r[2])[0] != voulu):
				r[2] = id
	r[0] = Partie.d.equipe.filter(func(e): return e.metier == metier).size()
	return r


# ---------------------------------------------------------------- Le guide du début, avec la main

## La main qui touche l'écran, là où il faut appuyer.
class MainGuide extends Control:
	const TOUR := 1.25
	var image: Texture2D
	var cible := Vector2.INF
	var _t := 0.0

	func _process(delta: float) -> void:
		_t = fmod(_t + delta, TOUR)
		queue_redraw()

	func _draw() -> void:
		if cible == Vector2.INF:
			return
		var p := _t / TOUR
		var pose := smoothstep(0.05, 0.36, p) * (1.0 - smoothstep(0.58, 0.95, p))      # 0 : levée, 1 : posée
		if p > 0.34:
			var o := (p - 0.34) / 0.66
			draw_arc(cible, 10.0 + 30.0 * o, 0.0, TAU, 40, Color(1, 1, 1, 0.9 * (1.0 - o)), 8.0, true)
			draw_arc(cible, 10.0 + 30.0 * o, 0.0, TAU, 40, Color(1.0, 0.48, 0.10, 1.0 - o), 4.5, true)
		var sens := Vector2(-1.0 if cible.x > size.x - 74.0 else 1.0, -1.0 if cible.y > size.y - 84.0 else 1.0)      # la main reste dans l'écran
		draw_set_transform(cible + Vector2(13, 17) * sens * (1.0 - pose), -0.30 * sens.x * sens.y, sens * (0.80 - 0.05 * pose))
		draw_texture_rect(image, Rect2(-36, -9, 96, 96), false)


## Où poser la main, et quoi dire : [salle, bouton ou null, phrase]
func _conseil() -> Array:
	var t := Partie.tuto()
	if t.is_empty() or _voile.visible:
		return [null, ""]
	var a: String = t[0].get_slice(":", 0)
	var b: String = t[0].get_slice(":", 1)
	var type: String = vue.get("type", "")
	var ferme := [_p_fermer, "Bravo ! Ferme ce menu avec la croix rouge."] if d_ici(t) else [_p_fermer, "Ferme ce menu avec la croix rouge."]
	match a:
		"meubles":
			if type == "":
				return [t[4], "Touche %s." % LIEU[t[4]]]
			if type != "salle" or vue.cle != t[4]:
				return ferme
			var id: String = vue.get("id", "")
			if id != "" and Partie.place(id)[0] == b and Partie.niveau(id) == 0:
				return [_reperes.get("payer"), "Touche « Débloquer » pour poser %s." % OBJET[b]]
			return [_reperes.get(b), "Choisis %s." % OBJET[b]]
		"poste":
			var nom: String = Donnees.METIERS[Donnees.MEUBLES[b].metier].nom.to_lower()
			if type == "recruter" and Partie.place(vue.id)[0] == b:
				return [_reperes.get("candidat"), "Choisis ton %s." % nom]
			if type == "personnel":
				return [_reperes.get("recruter_" + Donnees.MEUBLES[b].metier), "Recrute un %s." % nom]
			if type == "salle" and vue.cle == t[4]:
				return [_reperes.get("recruter"), "Il te faut un %s. Touche « Recruter »." % nom]
			if type == "":
				return [_onglets.personnel, "Il te faut un %s. Touche « Recruter »." % nom]
			return ferme
		"envois":
			if type == "reportages" or type == "salle" and vue.cle == "redaction":
				return [_reperes.get("envoyer"), "Touche « Envoyer » : ton reporter part sur le terrain." if _reperes.has("envoyer") else "Recrute un reporter."]
			if type == "":
				return [_b_reporters, "Touche le micro vert : ce sont tes reporters."]
			return ferme
	return [null, ""]


## Une étape vient-elle de finir dans ce menu ? (pour dire bravo)
func d_ici(t: Array) -> bool:
	return vue.get("type", "") == "salle" and Partie.d.tuto > 0 and Donnees.TUTO[Partie.d.tuto - 1][4] == vue.cle and vue.cle != t[4]


## Suit à chaque image le bouton ou la salle que la main doit montrer.
func _guider(delta: float) -> void:
	var t := Partie.tuto()
	_guide.visible = Partie.guide_bloque() and t.size() > 0 and not _voile.visible      # une fois le guide fini, Awa s'en va
	if not _guide.visible:
		_main.cible = Vector2.INF
		return
	var q := _conseil()
	_guide_n.text = "Awa, ta guide · étape %d sur %d" % [Partie.d.tuto + 1, Donnees.TUTO.size()]
	if _guide_txt.text != q[1]:
		_guide_txt.text = q[1]
		_placer_guide.call_deferred()
	if q[0] == null:
		_main.cible = Vector2.INF
	elif q[0] is Control:
		var c: Control = q[0]
		if c != _vise and _defile.is_ancestor_of(c):
			_defile.ensure_control_visible(c)
		_vise = c
		var r := c.get_global_rect()
		_main.cible = r.position + r.size * Vector2(0.84 if r.size.x > 190.0 else 0.5, 0.56)      # un grand bouton reste lisible
	else:
		var z: Vector2 = Donnees.SALLES[q[0]].zone.get_center()
		var p := camera.unproject_position(Vector3(z.x, 0.4, z.y))
		var ecran := get_viewport().get_visible_rect().size
		var libre := Rect2(camera.zone.position * ecran, camera.zone.size * ecran).grow(-14.0)
		_perdu = 0.0 if libre.has_point(p) else _perdu + delta
		if _perdu > 1.6:          # la salle n'est plus à l'écran : on y retourne
			_perdu = 0.0
			camera.vers(q[0])
		_main.cible = p.clamp(libre.position, libre.end)
	if not q[0] is Control:
		_vise = null


## Appareil en panne : le technicien s'en occupe tout seul, on suit seulement où il en est.
func _etat_panne(id: String) -> Control:
	var h := _ligne(10)
	h.add_child(_tuile("cle", ROUGE, 34))
	var t := _texte("", 15, ROUGE, gras, true)
	h.add_child(t)
	var maj := func():
		if not Partie.d.pannes.has(id):
			return
		var e = Partie.employe(Partie.d.pannes[id].qui)
		var dit := "En panne : engagez un technicien, il viendra réparer." if Partie.d.equipe.filter(func(x): return x.metier == "technicien").is_empty() else "En panne : un technicien va venir."
		if e != null:
			dit = "%s arrive avec ses outils." % e.nom if e.get("phase", 0) == 0 else "%s répare en ce moment." % e.nom
		if t.text != dit:
			t.text = dit
	maj.call()
	_vivants.append(maj)
	return h


# ---------------------------------------------------------------- Mise à jour

## Si le téléphone peine, l'image s'allège toute seule.
func _alleger(delta: float) -> void:
	_mesure += delta
	_images += 1
	if _mesure < 4.0:
		return
	var vitesse := _images / _mesure
	_mesure = 0.0
	_images = 0
	_lent = _lent + 1 if vitesse < 22.0 else 0
	if _lent < 2 or _allege > 1 or Engine.max_fps < 30:
		return
	_lent = 0
	_allege += 1
	_qualite()


## Finesse de l'image 3D : celle choisie dans les réglages, moins si le téléphone peine. Les menus restent nets.
func _qualite() -> void:
	get_viewport().scaling_3d_scale = (0.8 if eco else 1.0) * [1.0, 0.78, 0.6][_allege]


func _process(delta: float) -> void:
	if Partie.d.is_empty():
		return
	# Sur un téléphone : 60 images par seconde quand on bouge la vue ou un menu, 30 sinon, pour qu'il ne chauffe pas
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or camera.en_mouvement():
		_vif = 1.2
	_vif -= delta
	# Personne n'a touché l'écran depuis 40 secondes : 24 images, comme au cinéma. En économie de batterie : 20.
	Engine.max_fps = 60 if _vif > 0.0 else (20 if eco else (24 if _vif < -40.0 else 30))
	if delta < 0.5:
		_alleger(delta)
	if _tard > 0.0:
		_tard -= delta
		if Nuage.pret():
			_tard = 0.0
			_nuage_tardif()
	if _cible_n > 0:
		_cible_n -= 1
		_defile.scroll_vertical = _cible
	_guider(delta)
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
	if _a_montrer > 0 and vue.is_empty() and not _voile.visible and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var n := _a_montrer
		_a_montrer = 0
		for o in Partie.d.occasions:
			if o.id == n:
				_ouvrir_fenetre(_occasion.bind(n))
	_actualiser()
	for f in _vivants:
		f.call()


func _rafraichir() -> void:
	if _panneau.visible and not vue.is_empty():
		var y := _ou()
		_remplir()
		_viser(y)
	_occasions()
	if _voile.visible and _offre >= 0 and _etat_offre(_offre) != _offre_etat:      # l'offre a pu changer, ou finir
		var f := _fenetre_f
		_vide(_f_contenu)
		f.call()
		await get_tree().process_frame
		await get_tree().process_frame
		_centrer()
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
	_argent.text = Donnees.francs(d.argent) if d.argent < 1e9 else "%s,%02d M F" % [Donnees.nombre(floorf(d.argent / 1e6)), int(d.argent / 1e4) % 100]
	_argent.add_theme_color_override("font_color", Color.WHITE if d.argent >= 0 else Color("ff9aa5"))
	var n := Partie.net_du_jour()
	var c := Color("6fe39a") if n > 0 else (Color("ffb0a0") if n < 0 else Color("b9c8e6"))
	_net.text = "%s%s\u00a0F" % ["+" if n > 0.0 else "", Donnees.court(n)] if Partie.est_ouvert() else "0\u00a0F"
	_net.add_theme_color_override("font_color", c)
	_net_i.texture = load("res://assets/icones/%s.svg" % ("hausse" if n > 0 else ("baisse" if n < 0 else "moins")))
	_net_i.modulate = c
	_jour.text = "Jour %d" % d.jour
	_heure.text = Donnees.heure(d.minute)
	var p := Partie.programme(d.minute)
	_antenne_p.visible = p.genre == "jt"
	if Partie.guide_bloque():
		_antenne.text = "Prépare ton studio"
	elif p.salle != "":
		_antenne.text = p.nom
	elif Partie.est_ouvert() and Partie.jt_possible() and d.minute < 1140:
		_antenne.text = "JT à " + Donnees.heure_dite(Partie.prochain_jt().heure)
	elif d.tirage > 0:
		_antenne.text = "Impression %d %%" % roundi(100.0 * d.imprimes / d.tirage) if d.imprimes < d.tirage else "Camions à charger"
	else:
		_antenne.text = p.nom
	_antenne.add_theme_color_override("font_color", Color("ff9aa5") if p.genre == "jt" else Color("b9c8e6"))
	_jauge_rep.montrer(d.rep)
	_public.text = Donnees.court(d.audience)
	var pretes := 0
	for m in d.missions:
		if Partie.mission_prete(m):
			pretes += 1
	_salle_appel = _a_appeler()
	_b_appel.visible = _salle_appel != "" and not _panneau.visible
	if _b_appel.visible:
		_b_appel.text = "Appeler l'équipe" if d.antenne.get("etat", "") != "attente" else "En retard : appeler l'équipe"
	_pastille.visible = pretes > 0
	(_pastille.get_child(0) as Label).text = str(pretes)
	var libres := Partie.reporters_libres().size() if Partie.heure_d_envoi() else 0
	_n_reporters.visible = libres > 0
	(_n_reporters.get_child(0) as Label).text = str(libres)
	for b in _gauche.get_children():          # les boutons arrivent un par un, quand on en a besoin
		b.visible = not Partie.guide_bloque() or b == _b_reporters and Partie.tuto()[0] == "envois"
	if _guidait != Partie.guide_bloque():
		_guidait = Partie.guide_bloque()
		_placer_guide()
		_taille_panneau()


## Le studio où il manque encore quelqu'un alors que l'émission va commencer. "" : tout va bien.
func _a_appeler() -> String:
	if Partie.guide_bloque() or Partie.d.greve > 0:
		return ""
	for cle in ["studio", "emissions", "quiz"]:
		var e := Partie.etat_studio(cle)
		if e == "attente" or e == "prepare" and Partie.a_venir(cle, Partie.d.minute).debut - Partie.d.minute <= 22:
			if Partie.d.equipe.any(func(x): return x.metier in Partie.STUDIO and x.poste.begins_with(cle + ":") and x.etat != "poste"):
				return cle
	return ""


func _appeler() -> void:
	var n := Partie.appeler(_salle_appel) if _salle_appel != "" else 0
	if n > 0:
		son("alerte")
		_message("%s : ils arrivent en studio" % _nb(n, "personne appelée"), "bien", _salle_appel)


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
	if Partie.guide_bloque():
		_info.position = Vector2(_haut.position.x, _guide.position.y + _guide.size.y + 6.0)
		_info.size = Vector2(_haut.size.x, 0)
		return
	_info.position = Vector2(_haut.position.x + (0.0 if ouvert else 62.0), _haut_h + (4.0 if ouvert else 8.0))
	_info.size = Vector2(_haut.size.x - (0.0 if ouvert else 124.0), 0)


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
			if Partie.d.tuto >= Donnees.TUTO_LIBRE:      # le reporter part, l'horloge démarre : Awa dit au revoir
				fermer()
				camera.vue_depart()
				_ouvrir_fenetre(_fin_tuto)
		"meuble": son("bien")
		"impression": son("presse")
		"camion_rentre": son("argent")
		"heure":
			if i.r > 0.0:
				son("argent")
		"marche_paye": son("argent")
		"occasion":
			if i.genre in ["marche", "info"]:
				_a_montrer = i.id
				if not vue.is_empty():
					_message("Un marché t'est proposé" if i.genre == "marche" else "Une info vient de tomber", "info", "")
		"soir":
			_message("Fin du jour %d : %s" % [i.jour, _signe(i.net)], "bien" if i.net >= 0 else "info", "")


func _ouvrir_fenetre(f: Callable) -> void:
	if _voile.visible:
		_suite.append(f)
		return
	_vide(_f_contenu)
	_fenetre_f = f
	_offre = -1
	_voile.visible = true
	f.call()
	_centrer()


func _fermer_fenetre() -> void:
	_voile.visible = false
	_fenetre.visible = true
	if _une != null:
		_une.queue_free()
		_une = null
	_offre = -1
	_fenetre_f = Callable()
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

## Tout au début : Awa se présente, puis la main prend le relais.
func _bienvenue() -> void:
	var h := _ligne(12)
	h.add_child(portraits.cadre(AWA, 92, Color("ffe2c7")))
	var v := _colonne(0)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_child(_texte("Bienvenue dans ta chaîne !", 26, ENCRE, titre, true))
	v.add_child(_texte("Je suis Awa, ta guide.", 16, DOUX, normal, true))
	h.add_child(v)
	_f_contenu.add_child(h)
	_f_contenu.add_child(_texte("Les salles sont ouvertes, mais ton studio est vide. On va préparer ton premier journal télévisé ensemble.", 17, ENCRE, normal, true))
	_f_contenu.add_child(_texte("Suis la main : elle te montre où toucher. L'horloge attend que tu sois prêt.", 17, ENCRE, normal, true))
	_f_contenu.add_child(_bouton("Commencer", _fermer_fenetre, ORANGE, true, 18))


## « Heureux de vous revoir ! » : la une du journal, à la place de la petite fenêtre.
func _retour(a: Dictionary) -> void:
	_fenetre.visible = false
	_une = EcranRetour.new(self, a)
	_voile.add_child(_une)
	son("argent")


func _nouveau_rang(r: int) -> void:
	son("jingle")
	_f_titre("Tu deviens « %s » !" % Donnees.RANGS[r].nom, "etoile", Color("e9a800"), "Toute la ville parle de ta chaîne.")
	var c := _ajoute_carte(_f_contenu, CARTE, TRAIT, 5)
	c.add_child(_texte("Tu peux maintenant :", 18, ENCRE, titre))
	for n in [3, 4]:
		if Donnees.RANG_NIVEAU[n] == r:
			var h := _ligne()
			h.add_child(_tuile("hausse", VERT, 28))
			h.add_child(_texte("Passer ton matériel au niveau « %s »" % Donnees.NIVEAUX[n], 16, ENCRE, normal, true))
			c.add_child(h)
			var h2 := _ligne()
			h2.add_child(_tuile("equipe", BLEU, 28))
			h2.add_child(_texte("Recruter des personnes avec plus de talent", 16, ENCRE, normal, true))
			c.add_child(h2)
	if r == 3:
		c.add_child(_texte("Tu es au sommet. Continue à battre tes records !", 16, ENCRE, normal, true))
	_f_contenu.add_child(_bouton("Continuer", _fermer_fenetre, ORANGE, true, 18))


func _fin_tuto() -> void:
	var h0 := _ligne(12)
	h0.add_child(portraits.cadre(AWA, 78, Color("ffe2c7")))
	var v0 := _colonne(0)
	v0.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v0.add_child(_texte("À toi de jouer !", 25, ENCRE, titre, true))
	v0.add_child(_texte("Ton studio est prêt et ton reporter est parti. Je te laisse diriger ta chaîne.", 15, DOUX, normal, true))
	h0.add_child(v0)
	_f_contenu.add_child(h0)
	var c := _ajoute_carte(_f_contenu, CARTE, TRAIT, 7)
	for q in [["horloge", MARINE, "Une journée dure 12 minutes. Les journaux passent à 9h30, midi et 19h, et durent 2 heures."], ["argent", VERT, "L'argent arrive à chaque heure. Plus tu as de public, plus tu gagnes."],
			["journalistes", Color("0f9a66"), "Envoie tes reporters chaque jour : sans reportages, le journal est moins regardé."],
			["imprimerie", Color("a23b72"), "La nuit, les imprimeurs travaillent. Le jour, les camions livrent le journal en ville et reviennent."],
			["construire", ORANGE, "Touche une salle pour débloquer et améliorer son matériel et son décor."]]:
		var h := _ligne(10)
		h.add_child(_tuile(q[0], q[1], 34))
		h.add_child(_texte(q[2], 15, ENCRE, normal, true))
		c.add_child(h)
	_f_contenu.add_child(_bouton("C'est parti", _fermer_fenetre, ORANGE, true, 18))


func _occasions() -> void:
	_vide(_droite)
	for o in Partie.d.occasions:
		var i: Dictionary = Donnees.OCCASIONS[o.genre]
		var b := _bouton_icone(i.icone, func(): _ouvrir_fenetre(_occasion.bind(o.id)), Color(i.couleur), 56)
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
	if Partie.d.greve > 0 or Partie.d.colere >= 60.0:          # l'équipe n'est pas contente
		var b := _bouton_icone("equipe", func(): _ouvrir_fenetre(_conditions), ROUGE, 56)
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		_droite.add_child(b)
	if not _vivants.has(_temps_occasions):
		_vivants.append(_temps_occasions)


func _temps_occasions() -> void:
	for b in _droite.get_children():
		if not b.has_meta("o"):
			continue
		var o: Dictionary = b.get_meta("o")
		b.get_meta("j").value = 100.0 * (o.fin - Partie.temps()) / o.duree


## La grève et ce qui fâche l'équipe : de quoi comprendre et agir tout de suite.
func _conditions() -> void:
	var d: Dictionary = Partie.d
	if d.greve > 0:
		_f_titre("L'équipe est en grève", "equipe", ROUGE, "Plus d'émission tant qu'elle ne reprend pas. La grève finit seule dans %d h." % maxi(1, roundi((d.greve - Partie.temps()) / 60.0)))
	else:
		_f_titre("L'équipe est mécontente", "equipe", ORANGE, "Si rien ne change, elle se mettra en grève.")
	_f_contenu.add_child(_carte_humeur())
	var c := _ajoute_carte(_f_contenu, CARTE, TRAIT, 7)
	c.add_child(_texte("Ce qui peut aider", 18, ENCRE, titre))
	for q in _plaintes():
		var h := _ligne(9)
		h.add_child(_tuile(q[0], q[1], 32))
		h.add_child(_texte(q[2], 15, ENCRE, normal, true))
		c.add_child(h)
	var hb := _ligne(8)
	_f_contenu.add_child(hb)
	for b in [_bouton("Améliorer la pause", func(): _fermer_fenetre(); ouvrir({"type": "salle", "cle": "pause"}), ORANGE, true, 16), _bouton("Fermer", _fermer_fenetre, Color("c9d2e3"), true, 16)]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(b)


func _plaintes() -> Array:
	var d: Dictionary = Partie.d
	var l := []
	var pause := 0
	for i in Donnees.SALLES.pause.places.size():
		pause += Partie.niveau("pause:%d" % i)
	if pause < Donnees.SALLES.pause.places.size() * 2:
		l.append(["pause_cafe", Color("e0641c"), "La salle de pause est trop simple : cuisine, frigo, canapés, tables."])
	if Partie.proprete() < 0.7:
		l.append(["nettoyage", Color("3f8f5a"), "Les salles sont sales : recrute des agents d'entretien."])
	var fatigue := 0
	for e in d.equipe:
		fatigue += 1 if e.energie < 40.0 else 0
	if fatigue * 4 > d.equipe.size():
		l.append(["horloge", BLEU, "%s : recrute pour partager le travail." % _nb(fatigue, "personne fatiguée")])
	l.append(["etoile", Color("e9a800"), "Des plantes, des tapis et un beau décor dans chaque salle rendent l'équipe heureuse."])
	return l


## Le moral, la colère et la prime.
func _carte_humeur() -> Control:
	var p := VBoxContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var c := _ajoute_carte(p, CARTE, TRAIT, 5)
	for q in [["Moral de l'équipe", Partie.moral(), VERT if Partie.moral() > 55 else ORANGE], ["Colère", Partie.d.colere if Partie.d.greve == 0 else 100.0, ROUGE]]:
		if q[0] == "Colère" and q[1] < 5.0:
			continue
		var h := _ligne()
		h.add_child(_coupe(q[0], 16, ENCRE, gras))
		h.add_child(_texte("%d / 100" % roundi(q[1]), 18, ENCRE, titre))
		c.add_child(h)
		c.add_child(_jauge(q[1], q[2], 9))
	if Partie.d.greve > 0 or Partie.d.colere >= 20.0:
		var prix := Partie.prix_prime()
		c.add_child(_bouton("Donner une prime · " + Donnees.francs(prix), func():
			if Partie.donner_prime():
				son("argent")
				if _voile.visible:
					_fermer_fenetre(), VERT, Partie.peut(prix), 17))
	return p


func _etat_offre(id: int) -> String:
	for o in Partie.d.occasions:
		if o.id == id:
			return "%s %d %d" % [Partie.acceptable(o), Partie.reporters_libres().size(), Partie.reporters().size()]
	return "fini"


func _occasion(id: int) -> void:
	_offre = id
	_offre_etat = _etat_offre(id)
	var l: Array = Partie.d.occasions.filter(func(x): return x.id == id)
	if l.is_empty():
		_f_titre("Trop tard", "horloge", Color("5a6377"), "Cette offre est terminée. D'autres vont arriver.")
		_f_contenu.add_child(_bouton("Fermer", _fermer_fenetre, ORANGE, true, 18))
		return
	var o: Dictionary = l[0]
	var i: Dictionary = Donnees.OCCASIONS[o.genre]
	_f_titre(i.nom, i.icone, Color(i.couleur))
	_f_contenu.add_child(_texte(o.texte, 18, ENCRE, gras, true))
	var c := _ajoute_carte(_f_contenu, CARTE, TRAIT, 4)
	c.add_child(_texte(i.effet, 16, ENCRE, normal, true))
	var libres := Partie.reporters_libres().size()
	if o.n > 0:
		_f_ligne(c, "Reporters demandés", str(o.n))
		_f_ligne(c, "Tes reporters libres", str(libres), VERT_TXT if libres >= o.n else ROUGE)
	if o.heures > 0.0:
		_f_ligne(c, "Durée de la mission", Donnees.heure_dite(int(o.heures * 60.0)))
	if o.montant != 0.0:
		_f_ligne(c, {"sponsor": "À chaque journal, 9 fois", "marche": "Tu gagnes"}.get(o.genre, "Coût"), _signe(o.montant), VERT_TXT if o.montant > 0 else ROUGE)
	var peut := Partie.acceptable(o)
	if o.n > 0 and not peut:
		_f_contenu.add_child(_texte("Tu n'as pas encore assez de reporters." if Partie.reporters().size() < o.n else ("Tes reporters sont déjà en mission. L'offre t'attend encore %d minutes." % maxi(1, o.fin - Partie.temps()) if Partie.heure_d_envoi() else "Les reporters partent entre 6h et 20h."), 16, ROUGE, gras, true))
	var h := _ligne(9)
	var non := _bouton("Refuser", func(): Partie.refuser(id); _fermer_fenetre(), Color("c9d2e3"))
	non.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(non)
	var oui: Button
	if peut:
		oui = _bouton(i.accepte, func():
			Partie.accepter(id)
			son("bien")
			_fermer_fenetre(), VERT)
	elif o.n > 0 and Partie.reporters().size() < o.n:
		oui = _bouton("Recruter un reporter", func(): _fermer_fenetre(); _voir(["equipe:reporter"]), ORANGE)
	elif o.n > 0:
		oui = _bouton("Plus tard", _fermer_fenetre, ORANGE)
	else:
		oui = _bouton("Pas assez d'argent", func(): pass, VERT, false)
	oui.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	oui.size_flags_stretch_ratio = 1.6
	h.add_child(oui)
	_f_contenu.add_child(h)
	if peut or o.n == 0:
		var b := _bouton("Décider plus tard", _fermer_fenetre, Color("e4ebf8"), true, 15)
		_f_contenu.add_child(b)


# ---------------------------------------------------------------- Le contenu des menus

func _remplir() -> void:
	_vivants = [_temps_occasions]
	_reperes = {}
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
		"reportages": _reportages()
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
		"redaction": return "%s · %s" % [_nb(Partie.d.reportages.size(), "reportage prêt"), _nb(Partie.reporters_libres().size(), "reporter libre")]
		"emissions", "quiz":
			if not Partie.emission_possible(cle):
				return "Il faut un journaliste et un caméraman"
			return _nb(Partie.d.grille.filter(func(g): return Partie.studio_de(g) == cle).size(), "émission prévue") + " chaque jour"
		"studio": return "Note du studio %d / 100 · pub %s / h" % [roundi(Partie.note_studio() * 100), Donnees.francs(Partie.recette_pub() * 60)]
		"parking": return "Camions : jusqu'à %s journaux par jour" % Donnees.nombre(Partie.charge_camions())
		"technique": return "Antenne captée par %s personnes" % Donnees.nombre(Partie.portee())
		"pause": return "Moral de l'équipe : %d / 100" % roundi(Partie.moral())
		"montage": return "%s · reportages : +%d %%" % [_nb(Partie.d.cassettes.filter(func(c): return c.ou == "regie").size(), "cassette à monter"), roundi(minf(24.0, s.montage * 0.13))]
		"regie": return "Note du studio %d / 100" % roundi(Partie.note_studio() * 100)
		"reunion": return "Prix des publicités : +%d %%" % roundi(s.pub)
		"archives": return "%d cassettes rangées · %s abonnés · %s / h" % [Partie.cassettes_rangees(), Donnees.nombre(Partie.d.abonnes), Donnees.francs(Partie.recette_web())]
		"stockage": return "Salles propres : %d %% · usure -%d %%" % [roundi(Partie.proprete() * 100.0), roundi(s.proprete)]
		"imprimerie":
			if Partie.d.tirage > 0:
				return "%s journaux imprimés sur %s" % [Donnees.nombre(Partie.d.imprimes), Donnees.nombre(Partie.d.tirage)]
			return "%s journaux prévus cette nuit" % Donnees.nombre(Partie.tirage_prevu())
	return Donnees.SALLES[cle].texte


func _valeur(e: String, v: float) -> String:
	var u: String = Donnees.EFFETS[e][1]
	return ("+" if v > 0.0 and "%" in u else "") + Donnees.nombre(v) + u


func _salle(cle: String) -> void:
	var i: Dictionary = Donnees.SALLES[cle]
	_tete(i.nom, _gain_salle(cle), i.icone, Color(COULEUR_SALLE[cle]))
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
		var t := Partie.tuto()
		for x in libres:          # pendant le guide, le poste demandé passe en premier
			if t.size() > 0 and t[0] == "poste:" + Partie.place(x)[0]:
				id_libre = x
		var br := _bouton("Recruter" if libres.size() > 0 else "Complet", func(): ouvrir({"type": "recruter", "id": id_libre, "retour": vue}), ORANGE, libres.size() > 0)
		if libres.size() > 0:
			_reperes["recruter"] = br
		h.add_child(br)
		_entete.add_child(h)
	if cle == "redaction" and Partie.reporters().size() > 0:
		_entete.add_child(_ligne_envoi())
	if Donnees.ESSAI and not Partie.guide_bloque() and Partie.equiper(cle, false) > 0:
		_entete.add_child(_bouton("Tout équiper · %s" % Donnees.francs(Partie.equiper(cle, false)), func():
			if Partie.peut(Partie.equiper(cle, false)):
				Partie.equiper(cle)
				son("argent"), MARINE, true, 15))
	# Le meuble choisi
	var nb: int = i.places.size()
	if not vue.has("id"):
		vue.id = "" if Partie.guide_bloque() else _premier(cle)      # pendant le guide, c'est au joueur de choisir
	var id: String = vue.id
	monde.montrer_places(cle, id)
	if id != "":
		_fiche(id)
	else:
		_section("Que veux-tu poser ?", _entete)
	# Tous les meubles de la salle, puis le décor
	for deco in [false, true]:
		var l := []
		for k in nb:
			if _est_deco("%s:%d" % [cle, k]) == deco:
				l.append("%s:%d" % [cle, k])
		if l.is_empty():
			continue
		if deco:
			_section("Décor", null, "%d / %d" % [l.filter(func(q): return Partie.niveau(q) > 0).size(), l.size()])
		var g := GridContainer.new()
		g.columns = 3 if _panneau.size.x < 500.0 else 4
		g.add_theme_constant_override("h_separation", 7)
		g.add_theme_constant_override("v_separation", 7)
		g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.mouse_filter = Control.MOUSE_FILTER_PASS
		_contenu.add_child(g)
		for q in l:
			var b := _vignette(q, id)
			g.add_child(b)
			if Partie.niveau(q) == 0 and not _reperes.has(Partie.place(q)[0]):
				_reperes[Partie.place(q)[0]] = b


func _est_deco(id: String) -> bool:
	return Donnees.MEUBLES[Partie.place(id)[0]].has("deco") or Partie.place(id)[0] == "plante"


## Ce qu'il vaut mieux montrer en premier : une panne, ou l'achat le moins cher.
func _premier(cle: String) -> String:
	var mieux := cle + ":0"
	var note := 1e12
	for k in Donnees.SALLES[cle].places.size():
		var id := "%s:%d" % [cle, k]
		var p := float(Partie.prix_meuble(id)) if Partie.prix_meuble(id) > 0 else 1e11
		if Partie.d.pannes.has(id):
			p = -1.0
		if _est_deco(id):
			p += 1e6
		if p < note:
			note = p
			mieux = id
	return mieux


func _vignette(id: String, choisi: String) -> Button:
	var n := Partie.niveau(id)
	var actif := id == choisi
	var b := _bouton("", func(): ouvrir({"type": "salle", "cle": id.get_slice(":", 0), "id": id} if not vue.has("retour") else {"type": "salle", "cle": id.get_slice(":", 0), "id": id, "retour": vue.retour}, false), Color("fff1e4") if actif else CARTE)
	b.custom_minimum_size = Vector2(90, 112)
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
	t.modulate = Color.WHITE if n > 0 else Color(1, 1, 1, 0.6)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.offset_left = 7
	t.offset_right = -7
	t.offset_top = 4
	t.offset_bottom = -42
	b.add_child(t)
	var nom := _texte(Donnees.MEUBLES[Partie.place(id)[0]].nom, 14, ENCRE if n > 0 else DOUX, normal, true)
	nom.add_theme_constant_override("line_spacing", -4)
	nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nom.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nom.max_lines_visible = 2
	nom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	nom.offset_left = 4
	nom.offset_right = -4
	nom.offset_top = -42
	nom.offset_bottom = -6
	b.add_child(nom)
	var e: PanelContainer
	if n == 0:
		e = _etiquette("+", VERT, Color.WHITE, 16)
	else:
		e = _etiquette("MAX" if n == 4 else "Niv. %d" % n, Color("e9a800") if n == 4 else MARINE, ENCRE if n == 4 else Color.WHITE)
	e.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	e.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	e.offset_right = -4
	e.offset_left = -4
	e.offset_top = 4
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
	hn.add_child(_etiquette(Donnees.NIVEAUX[n] if n > 0 else "À débloquer", MARINE if n > 0 else Color("69738a")))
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
		v.add_child(_texte(m.texte, 14, DOUX, normal, true))
	if Partie.place(id)[0] == "etagere" and n > 0:          # l'armoire se remplit cassette après cassette
		var ha := _ligne(8)
		var la := _texte("", 15, ENCRE, gras)
		ha.add_child(la)
		var ja := _jauge(0, BLEU, 9)
		ha.add_child(ja)
		c.add_child(ha)
		var maja := func():
			var k: int = Partie.d.armoires.get(id, []).size()
			var tout := Partie.capacite_armoire(id)
			la.text = "%d / %d cassettes%s" % [k, tout, " · pleine" if k >= tout else ""]
			ja.value = 100.0 * k / tout
		maja.call()
		_vivants.append(maja)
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
		c.add_child(_etat_panne(id))
		return
	if n == 4:
		c.add_child(_bouton("Niveau maximum", func(): pass, VERT, false))
		return
	var prix := Partie.prix_meuble(id)
	if Partie.rang() < Partie.rang_meuble(id):
		c.add_child(_bouton("Rang demandé : %s" % Donnees.RANGS[Partie.rang_meuble(id)].nom, func(): pass, VERT, false, 15))
		return
	var verbe := "Débloquer" if n == 0 else "Améliorer"
	var b := _bouton("", func():
		if Partie.construire(id):
			son("argent"), VERT, true, 18)
	c.add_child(b)
	_reperes["payer"] = b
	var maj := func():
		b.disabled = not Partie.peut(prix)
		b.text = "%s · %s" % [verbe, Donnees.francs(prix)] if Partie.peut(prix) else "%s · il manque %s" % [Donnees.francs(prix), Donnees.francs(prix - Partie.d.argent)]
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
		if Partie.peut(p) and not _reperes.has("candidat"):
			_reperes["candidat"] = b
	_contenu.add_child(_texte("D'autres personnes se présentent chaque matin. Plus ta réputation est haute, plus elles ont de talent.", 14, DOUX, normal, true))


func _etat(e: Dictionary) -> String:
	if e.metier in Partie.STUDIO and e.etat == "poste":
		return "À l'antenne" if Partie.programme(Partie.d.minute).salle == e.poste.get_slice(":", 0) else "Se prépare au studio"
	match e.etat:
		"maison":
			if e.metier != "reporter":
				return "À la maison"
			return "Prêt à partir" if e.energie >= 25.0 and Partie.heure_d_envoi() else "Se repose"
		"poste": return "Imprime le journal" if e.metier == "imprimeur" else "À son poste"
		"pause": return "Se repose avant la nuit" if e.metier == "imprimeur" else "En salle de pause"
		"charge": return "Charge le camion"
		"greve": return "En grève"
		"loge": return "Au maquillage"
		"repare": return "Répare : " + Donnees.MEUBLES[Partie.place(e.tache)[0]].nom.to_lower() if e.get("tache", "") != "" else "Va réparer"
		"cassette": return {"realisateur": "Rapporte une cassette du studio", "monteur": "Monte un film" if e.get("phase", 0) >= 2 else "Va chercher une cassette", "archiviste": "Range une cassette"}.get(e.metier, "Porte une cassette")
		"menage": return "Nettoie : " + Donnees.SALLES[e.tache].nom.to_lower() if e.get("tache", "") != "" else "Fait le ménage"
		"entretien": return "Entretient : " + Donnees.MEUBLES[Partie.place(e.tache)[0]].nom.to_lower() if e.get("tache", "") != "" else "À son poste"
		"terrain":
			for k in Partie.d.marches:
				if k.id == e.mission:
					return "En mission pour un client"
			return "En reportage"
		"ecrit": return "Écrit son reportage"
		"livre": return "À l'imprimerie"
	return ""


## Le recrutement : les trois métiers du journal d'abord, puis les autres, puis toute l'équipe.
func _personnel() -> void:
	var d: Dictionary = Partie.d
	_tete("Recrutement", "%d personne%s · %s de salaires par jour" % [d.equipe.size(), "s" if d.equipe.size() > 1 else "", Donnees.francs(Partie.charges()["Salaires"])], "equipe", BLEU)
	for m in Donnees.PRINCIPAUX:
		var i: Dictionary = Donnees.METIERS[m]
		var p := _postes_du_metier(m)
		var c := _ajoute_carte(_contenu, CARTE, TRAIT, 8, 10)
		var h := _ligne(11)
		c.add_child(h)
		h.add_child(portraits.cadre({"look": {"journaliste": 24, "cameraman": 12, "reporter": 8}[m], "femme": m == "journaliste", "metier": m}, 78, Color({"journaliste": "cfe0ff", "cameraman": "ffe2c7", "reporter": "cdeedd"}[m])))
		var v := _colonne(1)
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(v)
		v.add_child(_coupe(i.pluriel, 21, ENCRE, titre))
		v.add_child(_texte(i.texte, 14, DOUX, normal, true))
		var hb := _ligne(10)
		c.add_child(hb)
		var vj := _colonne(3)
		vj.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		vj.add_child(_coupe("%d sur %d poste%s" % [p[0], p[1], "s" if p[1] > 1 else ""] if p[1] > 0 else "Aucun poste", 15, ENCRE, gras))
		vj.add_child(_jauge(100.0 * p[0] / maxi(p[1], 1), VERT if p[0] >= p[1] and p[1] > 0 else ORANGE, 8))
		hb.add_child(vj)
		var b := _bouton_metier(m, p)
		b.custom_minimum_size.x = 150
		hb.add_child(b)
		_reperes["recruter_" + m] = b
	_section("Les autres métiers")
	for m in Donnees.METIERS:
		if m in Donnees.PRINCIPAUX:
			continue
		var p := _postes_du_metier(m)
		var id: String = p[2] if p[2] != "" else p[3]
		var cle := id.get_slice(":", 0)
		if cle == "":
			for e in d.equipe:
				if e.metier == m:
					cle = e.poste.get_slice(":", 0)
		var k := _ajoute_carte(_contenu, CARTE, TRAIT, 6, 8)
		var hk := _ligne(10)
		k.add_child(hk)
		hk.add_child(_tuile(Donnees.SALLES[cle].icone, Color(COULEUR_SALLE[cle]), 40))
		var v := _colonne(-1)
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hk.add_child(v)
		v.add_child(_coupe(Donnees.METIERS[m].nom, 17, ENCRE, titre))
		v.add_child(_coupe("%s · %d / %d" % [Donnees.SALLES[cle].nom, p[0], p[1]], 14, DOUX, normal))
		hk.add_child(_bouton_metier(m, p))
	if d.equipe.is_empty():
		return
	_section("Ton équipe", null, str(d.equipe.size()))
	_contenu.add_child(_carte_humeur())
	if Partie.d.colere >= 40.0 or Partie.d.greve > 0:
		_contenu.add_child(_bouton("Pourquoi l'équipe est mécontente ?", func(): _ouvrir_fenetre(_conditions), ORANGE, true, 15))
	if Partie.moral() < 60:
		_contenu.add_child(_texte("Des plantes, un canapé, une cuisine : l'ambiance fait travailler plus vite.", 14, DOUX, normal, true))
	for m in Donnees.METIERS:
		for e in d.equipe:
			if e.metier == m:
				_contenu.add_child(_ligne_employe(e))


## « Recruter » s'il reste un poste, sinon « Ajouter un poste » qui mène au bon meuble.
func _bouton_metier(m: String, p: Array) -> Button:
	if p[2] != "":
		return _bouton("Recruter", func(): ouvrir({"type": "recruter", "id": p[2], "retour": {"type": "personnel"}}), ORANGE)
	if p[3] != "":
		return _bouton("Ajouter un poste" if m in Donnees.PRINCIPAUX else "Ajouter", func(): ouvrir({"type": "salle", "cle": p[3].get_slice(":", 0), "id": p[3], "retour": {"type": "personnel"}}), MARINE, true, 15)
	return _bouton("Complet", func(): pass, VERT, false)


# ---- Les reporters : on les envoie, ils reviennent donner leur travail

## Ligne « 2 reporters prêts — Envoyer », dans la rédaction et dans le menu des reporters.
func _ligne_envoi() -> HBoxContainer:
	var libres := Partie.reporters_libres()
	var n := libres.size()
	var h := _ligne(9)
	h.add_child(_icone("journalistes", 22, MARINE))
	h.add_child(_coupe(_nb(n, "reporter prêt") if n > 0 else "Tes reporters sont occupés", 15, ENCRE, gras))
	if n == 0 and vue.type == "salle":
		h.add_child(_bouton("Suivre", func(): ouvrir({"type": "reportages", "retour": vue}), MARINE))
		return h
	var b := _bouton("Tous les envoyer" if n > 1 else "Envoyer", func():
		if Partie.envoyer(libres.map(func(e): return e.id)):
			son("bien"), VERT, n > 0 and Partie.heure_d_envoi())
	if n > 0:
		_reperes["envoyer"] = b
	h.add_child(b)
	return h


func _reportages() -> void:
	var d: Dictionary = Partie.d
	var l := Partie.reporters()
	_tete("Reporters", "Envoie-les chercher les nouvelles", "journalistes", Color("0f8a5f"))
	if l.is_empty():
		var p := _postes_du_metier("reporter")
		_entete.add_child(_texte("Les reporters filment ce qui se passe en ville. Ils rapportent les sujets du journal télévisé et du journal papier.", 16, DOUX, normal, true))
		_entete.add_child(_bouton("Recruter un reporter" if p[2] != "" else "Débloquer un bureau de reporter", func(): _voir(["equipe:reporter"]), ORANGE, true, 17))
	else:
		if l.size() > 1:
			_entete.add_child(_ligne_envoi())
		if not Partie.heure_d_envoi():
			_entete.add_child(_texte("Les départs se font entre 6h et 20h.", 15, DOUX, normal, true))
	# Les offres et les marchés acceptés
	for o in d.occasions:
		if o.n > 0:
			var i: Dictionary = Donnees.OCCASIONS[o.genre]
			var c := _ajoute_carte(_contenu, Color("fff1e4"), Color("f0bf94"), 4, 9)
			var h := _ligne(9)
			c.add_child(h)
			h.add_child(_tuile(i.icone, Color(i.couleur), 40))
			var v := _colonne(-1)
			v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(v)
			v.add_child(_texte(i.nom, 16, ENCRE, gras, true))
			v.add_child(_coupe(_signe(o.montant) if o.montant > 0.0 else "Très bon reportage", 15, VERT_TXT, gras))
			h.add_child(_bouton("Voir", func(): _ouvrir_fenetre(_occasion.bind(o.id)), ORANGE))
	for k in d.marches:
		var c := _ajoute_carte(_contenu, CARTE, TRAIT, 5, 10)
		c.add_child(_texte(k.titre, 16, ENCRE, gras, true))
		var h := _ligne(8)
		h.add_child(_texte("Marché en cours", 14, DOUX, normal, true))
		h.add_child(_texte("+" + Donnees.francs(k.montant), 17, VERT_TXT, titre))
		c.add_child(h)
		c.add_child(_avance(k.debut, func(): return k.fin))
	for e in l:
		var c := _ajoute_carte(_contenu, CARTE, TRAIT, 6, 9)
		var h := _ligne(10)
		c.add_child(h)
		h.add_child(portraits.cadre(e, 52))
		var v := _colonne(1)
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(v)
		v.add_child(_coupe(e.nom, 17, ENCRE, titre))
		v.add_child(_coupe(_etat(e), 14, DOUX, normal))
		if e.etat in ["terrain", "ecrit", "livre"]:
			v.add_child(_avance(e.debut, func(): return e.fin))
		else:
			v.add_child(_etoiles(e.talent, 14))
			var b := _bouton("Envoyer", func():
				if Partie.envoyer([e.id]):
					son("bien"), VERT, e.energie >= 25.0 and Partie.heure_d_envoi())
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(b)
			if not b.disabled and not _reperes.has("envoyer"):
				_reperes["envoyer"] = b
	if l.size() > 0:
		_contenu.add_child(_texte("Au retour, le reporter écrit son sujet à la rédaction, puis le donne aux imprimeurs. Il passe au journal suivant.", 14, DOUX, normal, true))


## Barre qui avance entre deux moments du jeu.
func _avance(debut: int, fin: Callable) -> ProgressBar:
	var j := _jauge(0, VERT, 8)
	var maj := func(): j.value = 100.0 * (Partie.temps() - debut) / maxf(1.0, fin.call() - debut)
	maj.call()
	_vivants.append(maj)
	return j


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
		et.text = _etat(e) if e.etat == "repare" else "%s · %s" % [Donnees.METIERS[e.metier].nom.replace("Présentateur m", "M"), _etat(e).to_lower()]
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
	_tete("Construire", "Toutes les salles sont ouvertes : équipe-les", "construire", ORANGE)
	if Donnees.ESSAI and not Partie.guide_bloque():
		var total := 0
		for cle in Donnees.SALLES:
			total += Partie.equiper(cle, false)
		if total > 0:
			var c := _ajoute_carte(_contenu, Color("e6f7ec"), Color("8fd3a8"), 6)
			c.add_child(_texte("Partie d'essai", 18, ENCRE, titre))
			c.add_child(_texte("Tous les niveaux sont ouverts. Ce bouton monte chaque salle d'un niveau et recrute l'équipe.", 14, DOUX, normal, true))
			c.add_child(_bouton("Tout équiper · " + Donnees.francs(total), func():
				for cle in Donnees.SALLES:
					if Partie.peut(Partie.equiper(cle, false)):
						Partie.equiper(cle)
				son("argent"), VERT, Partie.peut(total), 17))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.mouse_filter = Control.MOUSE_FILTER_PASS
	_contenu.add_child(g)
	for cle in Donnees.SALLES:
		var i: Dictionary = Donnees.SALLES[cle]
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
		h.add_child(_tuile(i.icone, Color(COULEUR_SALLE[cle]), 38))
		var t := _texte(i.nom, 18, ENCRE, titre, true)
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		t.add_theme_constant_override("line_spacing", -4)
		h.add_child(t)
		v.add_child(h)
		var n := 0
		for k in i.places.size():
			n += 1 if Partie.niveau("%s:%d" % [cle, k]) > 0 else 0
		var hj := _ligne(6)
		hj.add_child(_jauge(100.0 * n / i.places.size(), VERT, 8))
		hj.add_child(_texte("%d / %d" % [n, i.places.size()], 14, DOUX, gras))
		v.add_child(hj)
		g.add_child(b)
	if not Partie.guide_bloque():
		_chaines()


## Les chaînes : une autre ville, un autre immeuble, une autre équipe. Celle que l'on quitte continue de travailler.
func _chaines() -> void:
	if Donnees.PLANS.size() < 2:
		return
	_section("Tes chaînes")
	for i in Donnees.PLANS.size():
		var p: Dictionary = Donnees.PLANS[i]
		var c := _ajoute_carte(_contenu, CARTE, TRAIT, 6, 9)
		var h := _ligne(10)
		c.add_child(h)
		h.add_child(_tuile("carte", Color(p.couleur), 44))
		var v := _colonne(-2)
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(v)
		v.add_child(_coupe("Empire Presse " + p.nom, 18, ENCRE, titre))
		var ici: bool = Partie.d.ville == i
		var dit: String = p.texte
		if ici:
			dit = "Tu es ici."
		elif Partie.chaine_ouverte(i):
			dit = "Rapporte %s / h" % Donnees.francs(Partie.net_chaine(i))
		elif not Partie.chaine_possible(i):
			dit = "Au rang « %s »." % Donnees.RANGS[3].nom
		v.add_child(_texte(dit, 14, DOUX, normal, true))
		if ici:
			continue
		if Partie.chaine_ouverte(i):
			h.add_child(_bouton("Y aller", func(): _changer_ville(i), ORANGE))
		else:
			h.add_child(_bouton("Ouvrir\n" + Donnees.francs(Donnees.PRIX_CHAINE), func():
				if Partie.ouvrir_chaine(i):
					son("jingle"), VERT, Partie.chaine_possible(i) and Partie.peut(Donnees.PRIX_CHAINE), 15))


func _changer_ville(i: int) -> void:
	fermer()
	Partie.aller_a(i)
	camera.vue_depart()
	_message("Bienvenue à %s" % Donnees.PLANS[i].nom, "bien", "")


# ---- Programmes

func _programmes() -> void:
	var d: Dictionary = Partie.d
	_tete("Programmes", "3 journaux par jour, émissions à ton choix", "editions", ROUGE)
	for q in [["emissions", "tes émissions", "au studio des émissions"], ["quiz", "tes quiz", "au studio des quiz"]]:
		if not Partie.emission_possible(q[0]):
			var a := _ajoute_carte(_contenu, Color("fff1e4"), Color("f0bf94"), 8)
			a.add_child(_texte("Pour présenter %s, il faut un journaliste et un caméraman %s." % [q[1], q[2]], 15, ENCRE, gras, true))
			a.add_child(_bouton("Voir le studio des " + q[0].replace("emissions", "émissions"), func(): ouvrir({"type": "salle", "cle": q[0], "retour": {"type": "programmes"}}), ORANGE))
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
	if not d.invite.is_empty():
		var hi := _ligne()
		hi.add_child(_tuile("invite", Color("a23b9a"), 32))
		hi.add_child(_texte("%s vient au journal de %s" % [d.invite.nom, Donnees.heure_dite(d.invite.h)], 15, ENCRE, gras, true))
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
		r.add_child(_texte("Aucun reportage pour le moment.", 15, DOUX, normal, true))
		r.add_child(_bouton("Envoyer mes reporters", func(): ouvrir({"type": "reportages", "retour": {"type": "programmes"}}), ORANGE))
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
	var pret := Partie.jt_possible() if jt else Partie.peut_programmer(cle)
	v.add_child(_coupe(("Il faut un journaliste au studio" if jt else "Pas encore d'équipe : rediffusion") if not pret else ("En direct · " if ici else "") + "%s personnes" % Donnees.nombre(snappedf(Partie.audience_prevue(note, m + 20), 100)), 14, DOUX, normal))
	if jt:
		h.add_child(_texte("2 h", 15, DOUX, gras))
	else:
		h.add_child(_icone("fleche", 16, DOUX))
	return b


func _choisir(k: int) -> void:
	var m: int = Donnees.CASES[k]
	_tete("Émission de %s" % Donnees.heure_dite(m), "Une heure d'antenne, tous les jours", "editions", ROUGE)
	var rang_ := {"": 0, "emissions": 1, "quiz": 2}
	var l: Array = Donnees.EMISSIONS.keys()
	l.sort_custom(func(a, b): return rang_[Partie.studio_de(a)] * 100 + Donnees.EMISSIONS.keys().find(a) < rang_[Partie.studio_de(b)] * 100 + Donnees.EMISSIONS.keys().find(b))
	var studio := ""
	for cle in l:
		if Partie.studio_de(cle) != studio:
			studio = Partie.studio_de(cle)
			_section(Donnees.SALLES[studio].nom)
		var i: Dictionary = Donnees.EMISSIONS[cle]
		var peut: bool = cle == "rediffusion" or Partie.materiel_emission(cle)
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
		h.add_child(_tuile(i.icone, Color(i.couleur) if peut else Color("8a93a5"), 44))
		var v := _colonne(-1)
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(v)
		v.add_child(_coupe(i.nom, 18, ENCRE, titre))
		if peut:
			v.add_child(_texte(i.texte, 14, DOUX, normal, true))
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
	var suivante := (int(d.minute / 60.0) + 1) % 24
	var hh := _ligne(8)
	hh.add_child(_icone("horloge", 18, MARINE))
	var lh := _texte("", 15, ENCRE, gras, true)
	hh.add_child(lh)
	c.add_child(hh)
	var maj := func(): lh.text = "Cette heure : %s, versé à %dh" % [_signe(roundf(Partie.somme(d.heure_r) - Partie.somme(d.heure_p))), suivante] if Partie.est_ouvert() else "La nuit, rien n'est compté. Reprise à 6h."
	maj.call()
	_vivants.append(maj)
	_section("Aujourd'hui, heure par heure")
	var g1 := _ajoute_carte(_contenu, CARTE, TRAIT, 4)
	var b1 := Barres.new()
	var heures := []
	for i in 18:
		heures.append({"nom": "%dh" % (6 + i), "titre": "De %dh à %dh" % [6 + i, 7 + i], "net": 0.0})
	for x in d.courbe:
		heures[x.h - 6].net = x.net
	b1.donnees = heures
	b1.nombre = 18
	b1.choix = clampi((d.courbe.back().h if d.courbe.size() > 0 else 6) - 6, 0, 17) if Partie.est_ouvert() else 17
	b1.police = gras
	b1.custom_minimum_size.y = 150
	g1.add_child(b1)
	_section("Recettes", null, "+" + Donnees.francs(Partie.somme(d.recettes)))
	_lignes_argent(d.recettes, RECETTES, VERT_TXT, "+", "La première recette arrive à la prochaine heure." if Partie.est_ouvert() else "Rien la nuit.")
	var frais := {}
	var achats := {}
	for k in d.depenses:
		(achats if k in Partie.ACHATS else frais)[k] = d.depenses[k]
	_section("Frais", null, _moins(Partie.somme(frais)))
	_lignes_argent(frais, DEPENSES, ROUGE, "-", "Aucun frais pour le moment.")
	if achats.size() > 0:
		_section("Tes achats", null, _moins(Partie.somme(achats)))
		_lignes_argent(achats, DEPENSES, DOUX, "-", "")
	var ch := Partie.charges()
	_section("Frais d'une journée entière", null, _moins(Partie.somme(ch)))
	_lignes_argent(ch, DEPENSES, DOUX, "-", "")
	_section("Bénéfice des derniers jours")
	var g := _ajoute_carte(_contenu, CARTE, TRAIT, 4)
	if d.histo.is_empty():
		g.add_child(_texte("Le graphique commence ce soir à 22h.", 15, DOUX, normal, true))
	else:
		var b := Barres.new()
		b.donnees = d.histo.map(func(x): return {"nom": "J%d" % x.jour, "titre": "Jour %d" % x.jour, "net": x.net})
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


## Bénéfice par heure ou par jour : bleu au-dessus de la ligne, orange en dessous. Toucher une barre donne le détail.
class Barres extends Control:
	var donnees := []
	var police: Font
	var nombre := 14          # places en largeur
	var choix := -1

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if choix < 0:
			choix = donnees.size() - 1

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseMotion or e is InputEventMouseButton and e.pressed:
			var i := int(e.position.x / (size.x / nombre))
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
		var pas := size.x / nombre
		var large := minf(pas * 0.72, 22.0)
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
			if i == choix or i == 0 and choix > 2 or i == donnees.size() - 1 and choix < i - 2:
				var l := police.get_string_size(donnees[i].nom, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
				draw_string(police, Vector2(clampf(pas * (i + 0.5) - l / 2.0, 0.0, size.x - l), size.y - 3), donnees[i].nom, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("16213a") if i == choix else Color("56607a"))
		draw_line(Vector2(0, y0), Vector2(size.x, y0), Color("9aa6bd"), 1.0)
		if choix >= 0 and choix < donnees.size():
			var x: Dictionary = donnees[choix]
			draw_string(police, Vector2(0, 16), "%s : %s%s" % [x.titre, "+" if x.net > 0 else "", Donnees.francs(x.net)], HORIZONTAL_ALIGNMENT_LEFT, size.x, 16, Color("16213a"))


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
	for i in d.missions.size() if t.is_empty() else 0:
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
	for q in [["Record de public", Donnees.nombre(d.record)], ["Public du jour", Donnees.nombre(d.pic)], ["Personnes qui captent", Donnees.nombre(Partie.portee())], ["Note du studio", "%d / 100" % roundi(Partie.note_studio() * 100)], ["Journaux télévisés", Donnees.nombre(k.get("jt", 0))], ["Marchés terminés", Donnees.nombre(k.get("marches", 0))], ["Émissions", Donnees.nombre(k.get("emissions", 0))],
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
	f.load("user://reglages.cfg")
	var g: Dictionary = Partie.d.get("reglages", {})          # gardés avec la partie, donc aussi en ligne
	muet = g.get("muet", f.get_value("jeu", "muet", false))
	eco = g.get("eco", f.get_value("jeu", "eco", false))
	musique = g.get("musique", f.get_value("jeu", "musique", true))
	_appliquer()


func _reglages_ecrire() -> void:
	Partie.d.reglages = {"muet": muet, "eco": eco, "musique": musique}
	var f := ConfigFile.new()
	for k in Partie.d.reglages:
		f.set_value("jeu", k, Partie.d.reglages[k])
	f.save("user://reglages.cfg")
	_appliquer()
	_remplir()


func _appliquer() -> void:
	_qualite()
	Nuage.musique(musique)
	if Nuage.web() or not ResourceLoader.exists(MUSIQUE):
		return
	if _air == null:
		_air = AudioStreamPlayer.new()
		_air.stream = load(MUSIQUE)
		_air.stream.loop = true
		add_child(_air)
	if musique != _air.playing:
		_air.playing = musique


func _reglages() -> void:
	_tete("Réglages", "La partie est sauvegardée toute seule", "reglages", Color("5a6377"))
	var cs := _ajoute_carte(_contenu, Color("e6f7ec"), Color("8fd3a8"), 0, 9)
	var hs := _ligne(10)
	cs.add_child(hs)
	hs.add_child(_tuile("valide", VERT, 38))
	var ls := _texte("", 15, ENCRE, gras, true)
	ls.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hs.add_child(ls)
	var maj := func():
		var t: String = {"oui": "Partie gardée en ligne et sur ce téléphone.", "attente": "Partie gardée sur ce téléphone. Copie en ligne en cours…"}.get(Nuage.en_ligne(), "Partie gardée sur ce téléphone.")
		if ls.text != t:
			ls.text = t
	maj.call()
	_vivants.append(maj)
	for q in [["Musique", "bien", musique, func(): musique = not musique; _reglages_ecrire()], ["Bruitages", "muet" if muet else "son", not muet, func(): muet = not muet; _reglages_ecrire()], ["Économie de batterie", "eclair", eco, func(): eco = not eco; _reglages_ecrire()]]:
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
	for t in ["Glisse un doigt pour te déplacer. Écarte deux doigts, ou touche + et -, pour zoomer.", "Touche une salle pour débloquer du matériel, l'améliorer et recruter.", "Une journée du jeu dure 12 minutes. L'argent arrive à chaque heure.", "Les journaux passent à 9h30, midi et 19h. Ils durent 2 heures.",
			"Avant et après le journal, journalistes et caméramans sont en salle de pause.", "Les reporters viennent quand tu les envoies : touche le micro vert. Au retour, ils donnent leur travail aux imprimeurs.", "Un client propose un marché ? Accepte, et tes reporters font la mission.",
			"Un bon journal, c'est de bons reportages, un beau studio et une équipe en forme.", "Dès 20h, les techniciens entretiennent caméras et projecteurs. À 22h, les agents nettoient les salles.", "De 23h à 5h, on imprime. Le jour, les chauffeurs chargent les camions, livrent en ville et reviennent.", "Une émission attend son présentateur, ses caméramans et le public. En retard, elle te coûte de la réputation : touche « Appeler l'équipe ».", "Un appareil en panne ? Le technicien y va avec ses outils.", "Une équipe mal logée se met en grève : soigne la salle de pause, ou donne une prime.",
			"Le décor de chaque salle rend l'équipe plus heureuse, donc plus rapide.", "La nuit, tu ne perds rien.", "Tu ne peux pas perdre : si la caisse est vide, une aide arrive.", "Quand tu fermes le jeu, l'équipe continue seule pendant 2 heures."]:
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
		"bienvenue": _ouvrir_fenetre(_bienvenue)
		"occasion":
			Partie.proposer(reste)
			_ouvrir_fenetre(_occasion.bind(Partie.d.occasions.back().id))
		"retour":
			Partie.simuler_absence(int(reste))
			_rafraichir()
		_: ouvrir({"type": genre})
