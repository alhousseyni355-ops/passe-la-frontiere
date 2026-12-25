extends Node
## Joue une vraie partie en appuyant sur les boutons, comme avec le doigt.
## godot --headless --path . --fixed-fps 60 res://tests/TestInterface.tscn -- 0      (0 à 3 : taille de l'écran)
var ui: Interface
var erreurs := 0


func _ready() -> void:
	seed(4)
	Donnees.ESSAI = false
	var formats := [Vector2i(360, 640), Vector2i(393, 852), Vector2i(820, 1180), Vector2i(1280, 720)]
	var a := OS.get_cmdline_user_args()
	var n := int(a[0]) if a.size() > 0 else 0
	Partie.fichier = "user://essai_interface%d.sav" % n
	if FileAccess.file_exists(Partie.fichier):
		DirAccess.remove_absolute(Partie.fichier)
	get_window().size = formats[n]
	await _partie(formats[n])
	print("INTERFACE : tout est bon" if erreurs == 0 else "INTERFACE : %d erreur(s)" % erreurs)
	get_tree().quit(0 if erreurs == 0 else 1)


func verifie(ok: bool, quoi: String) -> void:
	if not ok:
		erreurs += 1
		if erreurs < 30:
			print("  ERREUR : ", quoi)


func attendre(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func boutons(n: Node, l := []) -> Array:
	if n is BaseButton and n.is_visible_in_tree():
		l.append(n)
	for c in n.get_children():
		boutons(c, l)
	return l


func texte_de(b: Node) -> String:
	if b is Control and not b.visible:
		return ""
	var t: String = b.text if b is Button or b is Label else ""
	for c in b.get_children():
		t += " " + texte_de(c)
	return t.strip_edges()


## Appuie sur le bouton qui contient ce texte.
func appuyer(quoi: String, ou: Node = null, n := 0) -> bool:
	for b in boutons(ou if ou else ui.racine):
		if quoi in texte_de(b) and not b.disabled:
			if n > 0:
				n -= 1
				continue
			if ui._defile.is_ancestor_of(b):
				ui._defile.ensure_control_visible(b)
				await attendre(3)
			var recu := []
			var note := func(c): recu.append(c)
			ui.camera.salle_touchee.connect(note)
			await toucher(b.get_global_rect().get_center())
			ui.camera.salle_touchee.disconnect(note)
			verifie(recu.is_empty(), "le bouton « %s » laisse passer le toucher vers %s" % [quoi, recu])
			return true
	verifie(false, "bouton introuvable : %s (menu ouvert : %s)" % [quoi, ui.vue])
	return false


func toucher(p: Vector2) -> void:
	for appui in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = appui
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if appui else 0
		e.position = p
		e.global_position = p
		get_viewport().push_input(e, true)
		await attendre(2)
	await attendre(24)


func _controles(n: Node, l := []) -> Array:
	for c in n.get_children():
		if c is Control and c.is_visible_in_tree():
			l.append(c)
			_controles(c, l)
	return l


## Rien ne sort de l'écran, rien n'est coupé, tout se touche facilement.
func verifier_ecran(ou: String) -> void:
	await attendre(4)
	var ecran := ui.racine.get_global_rect().grow(1.0)
	for b in _controles(ui.racine):
		var r: Rect2 = b.get_global_transform() * Rect2(Vector2.ZERO, b.size)
		if b is Button:
			verifie(r.position.x >= ecran.position.x and r.end.x <= ecran.end.x, "%s : « %s » sort de l'écran" % [ou, texte_de(b)])
			verifie(r.size.x >= 40 and r.size.y >= 40, "%s : « %s » trop petit" % [ou, texte_de(b)])
			if not ui._defile.is_ancestor_of(b):
				verifie(r.end.y <= ecran.end.y and r.position.y >= 0, "%s : « %s » trop haut ou trop bas (%s)" % [ou, texte_de(b), r])
			for c in _controles(b):          # le contenu reste dans le bouton
				if not (c is ProgressBar) and not (c.get_parent() is PanelContainer) and not (c is PanelContainer):
					verifie(b.get_global_rect().grow(2.0).encloses(c.get_global_rect()), "%s : « %s » déborde de son bouton (%s dans %s)" % [ou, texte_de(b), c.get_global_rect(), r])
		elif b is Label and b.clip_text and b.text != "":
			var l: float = b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
			verifie(l <= b.size.x + 1.0, "%s : texte coupé « %s » (%d au lieu de %d)" % [ou, b.text, b.size.x, l])
	if ui._panneau.visible:
		var bas: float = ui._entete.get_global_rect().end.y
		verifie(bas <= ui._panneau.get_global_rect().end.y, "%s : la fiche dépasse du menu" % ou)
	if ui._voile.visible:
		verifie(ecran.encloses(ui._fenetre.get_global_rect()), "%s : fenêtre trop grande %s" % [ou, ui._fenetre.get_global_rect()])


func _doigt(i: int, p: Vector2, genre: String, avant := Vector2.ZERO) -> void:
	var e: InputEvent
	if genre == "glisse":
		e = InputEventScreenDrag.new()
		e.relative = p - avant
	else:
		e = InputEventScreenTouch.new()
		e.pressed = genre == "pose"
	e.index = i
	e.position = p
	get_viewport().push_input(e, true)


## Point du sol qui se trouve sous ce point de l'écran.
func _sol(p: Vector2) -> Vector3:
	return Plane(Vector3.UP, 0.0).intersects_ray(ui.camera.project_ray_origin(p), ui.camera.project_ray_normal(p))


## Glisser, pincer, boutons + et - : le sol suit les doigts, et rien ne saute.
func _gestes() -> void:
	var t := get_viewport().get_visible_rect().size
	var c := t * Vector2(0.4 if not ui.portrait else 0.5, 0.52)
	ui.camera.vue_depart()
	await attendre(90)
	var s0 := _sol(c)
	_doigt(0, c, "pose")
	var p := c
	for i in 12:
		var q := p + Vector2(6, -4)
		_doigt(0, q, "glisse", p)
		p = q
		await attendre(1)
		verifie(_sol(p).distance_to(s0) < 0.12, "le sol suit le doigt (%.2f m, image %d)" % [_sol(p).distance_to(s0), i])
	# un deuxième doigt se pose, puis on écarte
	var p2 := p + Vector2(60, 60)
	var place := ui.camera.position
	_doigt(1, p2, "pose")
	await attendre(2)
	verifie(ui.camera.position.distance_to(place) < 0.02, "poser un deuxième doigt ne bouge pas la vue")
	var m0 := _sol((p + p2) / 2.0)
	var large := ui.camera.largeur
	for i in 10:
		var q := p2 + Vector2(7, 5)
		_doigt(1, q, "glisse", p2)
		p2 = q
		var q1 := p - Vector2(5, 3)
		_doigt(0, q1, "glisse", p)
		p = q1
		await attendre(1)
	verifie(ui.camera.largeur < large * 0.7, "écarter les doigts rapproche (%.1f -> %.1f)" % [large, ui.camera.largeur])
	verifie(_sol((p + p2) / 2.0).distance_to(m0) < 0.15, "le point entre les doigts reste en place (%.2f m)" % _sol((p + p2) / 2.0).distance_to(m0))
	place = ui.camera.position
	_doigt(1, p2, "leve")
	await attendre(3)
	verifie(ui.camera.position.distance_to(place) < 0.02, "lever un doigt ne bouge pas la vue")
	_doigt(0, p, "leve")
	await attendre(20)
	verifie(ui.camera.position.distance_to(place) < 0.02 and ui.vue.is_empty(), "lever l'autre non plus, et aucun menu ne s'ouvre")
	large = ui.camera.largeur
	await toucher(ui._zoom.get_child(1).get_global_rect().get_center())
	await attendre(40)
	verifie(ui.camera.largeur > large * 1.2, "le bouton - éloigne")
	large = ui.camera.largeur
	await toucher(ui._zoom.get_child(0).get_global_rect().get_center())
	await attendre(40)
	verifie(ui.camera.largeur < large * 0.8 and ui.vue.is_empty(), "le bouton + rapproche")
	ui.camera.vue_depart()
	await attendre(60)


## Version 5 : la liste garde sa place, l'équipe arrive à l'appel, la grève, la partie d'essai, la deuxième chaîne.
func _nouveautes() -> void:
	# En bas de la liste, on choisit puis on améliore : la liste ne remonte pas
	Partie.d.argent = 9e8
	Partie.d.meubles["redaction:7"] = 1
	Partie.changement.emit()
	ui.ouvrir({"type": "salle", "cle": "redaction"})
	await attendre(30)
	var bas: int = int(ui._defile.get_v_scroll_bar().max_value - ui._defile.get_v_scroll_bar().page)
	if bas > 40:
		ui._defile.scroll_vertical = bas
		await attendre(4)
		var y: int = ui._defile.scroll_vertical
		ui.ouvrir({"type": "salle", "cle": "redaction", "id": "redaction:7"}, false)
		await attendre(8)
		verifie(absi(ui._defile.scroll_vertical - y) < 60, "choisir un meuble garde la place de la liste (%d -> %d)" % [y, ui._defile.scroll_vertical])
		y = ui._defile.scroll_vertical
		for k in 2:
			await appuyer("Améliorer ·")
			await attendre(8)
			verifie(absi(ui._defile.scroll_vertical - y) < 60, "améliorer garde la place de la liste (%d -> %d)" % [y, ui._defile.scroll_vertical])
			y = ui._defile.scroll_vertical
		verifie(Partie.niveau("redaction:7") == 3, "bureau amélioré deux fois")
	else:
		print("  (liste trop courte pour défiler)")
	ui.fermer()
	# Panne : aucun bouton pour réparer, un technicien y va
	Partie.d.pannes = {}
	for e in Partie.d.equipe:
		if e.metier == "technicien":
			e.etat = "poste"
			e.tache = ""
	Partie.d.minute = 700
	Partie.panne("regie:1")
	ui.ouvrir({"type": "salle", "cle": "regie", "id": "regie:1"})
	await verifier_ecran("panne")
	verifie(not boutons(ui.racine).any(func(b): return "Réparer" in texte_de(b)), "plus de bouton « Réparer »")
	var t := 0
	while Partie.d.pannes.has("regie:1") and t < 90:
		Partie.avancer()
		t += 1
	verifie(t > 3 and t < 90, "un technicien a réparé (%d minutes)" % t)
	ui.fermer()
	ui._a_montrer = 0
	while ui._voile.visible:
		ui._fermer_fenetre()
	# Appeler l'équipe avant une émission
	Partie.d.minute = 11 * 60 + 45
	Partie.d.antenne = {}
	for e in Partie.d.equipe:
		if e.metier in Partie.STUDIO:
			e.etat = "pause"
	Partie.changement.emit()
	await attendre(40)
	if ui._b_appel.visible:
		await verifier_ecran("appel")
		await toucher(ui._b_appel.get_global_rect().get_center())
		verifie(Partie.d.equipe.any(func(e): return e.metier in Partie.STUDIO and e.etat == "poste"), "l'équipe appelée se met en route")
	else:
		verifie(false, "bouton « Appeler l'équipe » absent à %s" % Donnees.heure(Partie.d.minute))
	# Colère, puis grève, puis prime
	Partie.d.colere = 70.0
	Partie.changement.emit()
	await attendre(20)
	ui._ouvrir_fenetre(ui._conditions)
	await verifier_ecran("équipe mécontente")
	ui._fermer_fenetre()
	Partie.d.greve = Partie.temps() + 900
	for e in Partie.d.equipe:
		if e.metier in ["journaliste", "cameraman", "technicien"]:
			e.etat = "greve"
	Partie.changement.emit()
	await attendre(20)
	verifie(ui._droite.get_child_count() > 0, "la grève se voit")
	ui._ouvrir_fenetre(ui._conditions)
	await verifier_ecran("grève")
	await appuyer("Donner une prime", ui._fenetre)
	verifie(Partie.d.greve == 0 and not ui._voile.visible, "la prime arrête la grève")
	# Partie d'essai et deuxième chaîne
	Donnees.ESSAI = true
	Partie.d.meubles["pause:4"] = 1
	Partie.changement.emit()
	ui.ouvrir({"type": "construire"})
	await attendre(30)
	await verifier_ecran("construire, essai")
	await appuyer("Tout équiper", ui._contenu)
	verifie(Partie.niveau("pause:4") >= 2, "tout équiper monte d'un niveau")
	await appuyer("Ouvrir", ui._contenu)
	verifie(Partie.chaine_ouverte(1), "deuxième chaîne ouverte")
	await verifier_ecran("deux chaînes")
	var ici: int = Partie.d.equipe.size()
	await appuyer("Y aller", ui._contenu)
	await attendre(20)
	verifie(Partie.d.ville == 1 and Partie.d.equipe.size() < ici, "dans la deuxième ville")
	await verifier_ecran("deuxième ville")
	ui.ouvrir({"type": "construire"})
	await attendre(30)
	await appuyer("Tout équiper", ui._contenu)
	verifie(Partie.niveau("accueil:0") >= 1, "la deuxième chaîne s'équipe")
	for cle in Donnees.SALLES:
		ui.ouvrir({"type": "salle", "cle": cle})
		await verifier_ecran("ville 2, " + cle)
	ui.ouvrir({"type": "construire"})
	await attendre(6)
	await appuyer("Y aller", ui._contenu)
	await attendre(20)
	verifie(Partie.d.ville == 0 and Partie.d.equipe.size() == ici, "retour dans la première ville")
	Donnees.ESSAI = false
	ui.fermer()


func _partie(f: Vector2i) -> void:
	print("Écran ", f, " -> ", get_viewport().get_visible_rect().size)
	var p = load("res://scenes/Principal.tscn").instantiate()
	add_child(p)
	ui = p.get_node("Interface")
	await attendre(8)
	Partie.set_process(false)
	if OS.get_cmdline_user_args().has("neuf"):          # seulement les nouveautés
		preload("res://tests/capture.gd").preparer(4)
		Partie.d.tuto = Donnees.TUTO_LIBRE
		ui.monde.installer()
		ui._fermer_fenetre()
		await _nouveautes()
		return
	verifie(Partie.active and ui.vue.is_empty() and ui._voile.visible, "Awa accueille le joueur")
	await verifier_ecran("bienvenue")
	await appuyer("Commencer")
	verifie(not ui._voile.visible, "la fenêtre d'accueil se ferme")
	await verifier_ecran("départ")
	Partie.set_process(true)
	# 1. Le guide : on touche exactement là où la main le montre, du début à la fin
	var gestes := 0
	var avant := -1
	while Partie.guide_bloque() and gestes < 40:
		await attendre(50)
		verifie(ui._guide.visible and ui._guide_txt.text != "", "Awa explique l'étape %d" % Partie.d.tuto)
		verifie(ui._main.cible != Vector2.INF, "la main montre quelque chose à l'étape %d (%s)" % [Partie.d.tuto, ui.vue])
		verifie(ui.racine.get_global_rect().has_point(ui._main.cible), "la main est dans l'écran")
		await verifier_ecran("guide %d %s" % [Partie.d.tuto, ui.vue.get("type", "")])
		if Partie.d.tuto != avant:
			avant = Partie.d.tuto
			print("  étape ", avant, " : ", ui._guide_txt.text)
		if ui._main.cible == Vector2.INF:
			break
		await toucher(ui._main.cible)
		gestes += 1
	verifie(Partie.d.tuto == Donnees.TUTO_LIBRE, "le guide se termine en suivant la main (étape %d, %d gestes)" % [Partie.d.tuto, gestes])
	verifie(gestes <= 24, "le guide est court (%d gestes)" % gestes)
	verifie(Partie.jt_possible() and Partie.occupe("camera", "studio") and Partie.reporters()[0].etat == "terrain", "studio prêt, reporter parti")
	verifie(Partie.d.minute <= Donnees.DEBUT + 2, "l'horloge a attendu (%s)" % Donnees.heure(Partie.d.minute))
	print("  guide fini en ", gestes, " gestes")
	Partie.set_process(false)
	await attendre(30)
	verifie(ui.vue.is_empty() and ui._voile.visible, "le menu se ferme et Awa dit au revoir")
	await verifier_ecran("fin du guide")
	await appuyer("C'est parti")
	await attendre(12)
	verifie(not ui._voile.visible and not ui._guide.visible and ui._main.cible == Vector2.INF, "Awa et la main sont parties")
	# 2. Le premier journal : l'assistante ne revient pas
	while Partie.d.minute < 600:
		Partie.avancer()
		if Partie.d.minute % 30 == 0:
			await attendre(6)
			verifie(not ui._guide.visible, "pas de guide à %s" % Donnees.heure(Partie.d.minute))
	await attendre(12)
	verifie(ui._antenne.text == "JT de 9h30", "journal en direct (%s)" % ui._antenne.text)
	while Partie.d.minute < 692:
		Partie.avancer()
	await attendre(12)
	while ui._voile.visible or ui._a_montrer > 0:          # un client a pu proposer un marché
		ui._a_montrer = 0
		ui._fermer_fenetre()
		await attendre(4)
	verifie(not ui._guide.visible, "aucune bulle après le journal")
	await _gestes()
	verifie(ui._gauche.get_children().all(func(b): return b.visible), "tous les boutons sont là")
	# 3. On touche un meuble dans la salle, on débloque, on améliore
	Partie.d.argent = 3e6
	ui.ouvrir({"type": "salle", "cle": "redaction"})
	await attendre(60)
	if ui.portrait:
		await toucher(ui.camera.unproject_position(Monde.lieu("redaction:3")[0] + Vector3(0, 0.6, 0)))
		verifie(ui.vue.get("id", "") == "redaction:3", "toucher une place la choisit (%s)" % ui.vue)
	else:
		ui.ouvrir({"type": "salle", "cle": "redaction", "id": "redaction:3"})
	verifie(ui.monde._fantomes.has(ui.vue.id), "aperçu vert visible")
	var id: String = ui.vue.id
	await appuyer("Débloquer ·")
	verifie(Partie.niveau(id) == 1, "bureau débloqué")
	await appuyer("Améliorer ·")
	verifie(Partie.niveau(id) == 2, "bureau amélioré")
	await toucher(ui._p_fermer.get_global_rect().get_center())
	verifie(ui.vue.is_empty(), "la croix ferme le menu")
	# 4. Le recrutement
	await appuyer("Recruter", ui._bas)
	await verifier_ecran("recrutement")
	verifie(ui.vue.type == "personnel", "menu du recrutement")
	var nb0: int = Partie.reporters().size()
	await appuyer("Recruter", ui._contenu, 1)
	verifie(ui.vue.type == "recruter" and Partie.metier_de(ui.vue.id) == "reporter", "choix d'un reporter (%s)" % ui.vue)
	await verifier_ecran("candidats")
	await appuyer("Recruter", ui._contenu)
	verifie(Partie.reporters().size() == nb0 + 1 and ui.vue.type == "personnel", "reporter recruté")
	await appuyer("Ajouter un poste", ui._contenu)
	verifie(ui.vue.type == "salle", "« Ajouter un poste » mène au meuble")
	# 5. Envoyer les reporters
	ui.fermer()
	await attendre(6)
	await toucher(ui._b_reporters.get_global_rect().get_center())
	verifie(ui.vue.get("type", "") == "reportages", "le micro ouvre les reporters")
	await verifier_ecran("reporters")
	await appuyer("Envoyer", ui._contenu if ui._entete.get_child_count() == 0 else ui.racine)
	verifie(Partie.reporters().any(func(e): return e.etat == "terrain"), "reporter envoyé")
	ui.fermer()
	# 6. Programmes
	await appuyer("Programmes", ui._bas)
	await verifier_ecran("programmes")
	await appuyer("14:30")
	await verifier_ecran("choix d'émission")
	await appuyer("Éducation")
	verifie(Partie.d.grille[1] == "education", "émission programmée")
	ui.fermer()
	# 7. Un marché s'ouvre tout seul ; il manque des reporters, puis on accepte
	Partie.d.occasions = []
	for e in Partie.reporters():
		e.etat = "terrain"
		e.fin = Partie.temps() + 50
		e.mission = 0
	Partie.proposer("marche")
	await attendre(30)
	verifie(ui._voile.visible and ui._offre == Partie.d.occasions[0].id, "le marché s'ouvre tout seul")
	await verifier_ecran("marché sans reporter")
	await appuyer("Plus tard", ui._fenetre)
	for e in Partie.reporters():
		e.etat = "maison"
		e.energie = 100.0
	Partie.d.prochaine = Partie.temps() + 900
	for g in ["info", "invite", "sponsor", "pic", "marche"]:
		Partie.d.occasions = []
		Partie.proposer(g)
		await attendre(12)
		verifie(ui._droite.get_child_count() == 1, "occasion visible : " + g)
		if ui._voile.visible:
			await appuyer("Décider plus tard", ui._fenetre)
		await toucher(ui._droite.get_child(0).get_global_rect().get_center())
		await verifier_ecran("occasion " + g)
		await appuyer(Donnees.OCCASIONS[g].accepte)
		verifie(Partie.d.occasions.is_empty() and not ui._voile.visible, "occasion acceptée : " + g)
		for e in Partie.reporters():
			if g != "marche":
				e.etat = "maison"
				e.mission = 0
	verifie(Partie.d.marches.size() == 1, "marché en cours")
	ui.ouvrir({"type": "reportages"})
	await verifier_ecran("reporters et marché")
	while Partie.d.marches.size() > 0 and Partie.d.minute < 1300:
		Partie.avancer()
	verifie(Partie.d.compteurs.get("marches", 0) == 1, "marché payé")
	while ui._voile.visible:
		ui._fermer_fenetre()
	ui.fermer()
	# Aucun bouton de vitesse, aucun cadenas
	verifie(not ("_vitesses" in ui) and is_equal_approx(Partie.rythme(), 2.0), "une journée dure 12 minutes")
	# Tous les menus, au début puis avec un grand immeuble
	for niveau in [0, 2, 4]:
		ui.fermer()
		if niveau > 0:
			preload("res://tests/capture.gd").preparer(niveau)
			ui.monde.installer()
			Partie.panne("studio:1")
			while Partie.d.minute < 1000 + niveau:
				Partie.avancer()
			for i in 3:
				Partie.d.histo.append({"jour": i + 1, "r": 5e5, "p": 7e5 * i, "achats": 0.0, "pic": 0.0, "rep": 9.0, "net": 5e5 - 7e5 * i})
			while ui._voile.visible or ui._a_montrer > 0:
				ui._a_montrer = 0
				ui._fermer_fenetre()
				await attendre(4)
		for o in Interface.ONGLETS + [["reportages", "Reporters"]]:
			await appuyer(o[1], ui._bas) if o[0] != "reportages" else ui.ouvrir({"type": o[0]})
			verifie(ui.vue.type == o[0], "menu " + o[1])
			await verifier_ecran("%s, niveau %d" % [o[1], niveau])
			ui.fermer()
			await attendre(2)
		for cle in Donnees.SALLES:
			ui.ouvrir({"type": "salle", "cle": cle})
			await verifier_ecran("%s, niveau %d" % [cle, niveau])
			for i in Donnees.SALLES[cle].places.size():
				ui.ouvrir({"type": "salle", "cle": cle, "id": "%s:%d" % [cle, i]}, false)
				await verifier_ecran("%s:%d (%s), niveau %d" % [cle, i, Partie.place("%s:%d" % [cle, i])[0], niveau])
		ui.ouvrir({"type": "employe", "id": Partie.d.equipe[0].id, "retour": {"type": "personnel"}})
		await verifier_ecran("employé")
	await _nouveautes()
	# Former, licencier
	var nb: int = Partie.d.equipe.size()
	ui.ouvrir({"type": "employe", "id": Partie.d.equipe[2].id, "retour": {"type": "personnel"}})
	await attendre(6)
	await appuyer("Licencier")
	await appuyer("Confirmer")
	verifie(Partie.d.equipe.size() == nb - 1 and ui.vue.type == "personnel", "licenciement")
	# Mission
	ui.ouvrir({"type": "stats"})
	await attendre(6)
	var solde: float = Partie.d.argent
	await appuyer("Récupérer")
	verifie(Partie.d.argent > solde, "récompense reçue")
	# Retour après une absence
	Partie.simuler_absence(9000)
	await attendre(20)
	verifie(ui._voile.visible, "fenêtre de retour")
	await attendre(90)
	await verifier_ecran("retour")
	await appuyer("Continuer")
	for i in 4:
		ui._ouvrir_fenetre(ui._nouveau_rang.bind(i))
		await verifier_ecran("rang %d" % i)
		await appuyer("Continuer")
	# Sauvegarde et reprise
	Partie.sauvegarder()
	var argent: float = Partie.d.argent
	Partie.d = {}
	verifie(Partie.charger() and is_equal_approx(Partie.d.argent, argent), "la partie se recharge")
	ui.demarrer()
	await attendre(6)
	# Réglages et nouvelle partie
	ui.ouvrir({"type": "reglages"})
	await verifier_ecran("réglages")
	await appuyer("Nouvelle partie")
	await verifier_ecran("nouvelle partie")
	Donnees.ESSAI = true
	await appuyer("Tout effacer")
	verifie(Partie.d.argent >= Donnees.ARGENT_ESSAI, "la partie d'essai commence riche")
	verifie(Partie.d.jour == 1 and Partie.d.equipe.is_empty() and ui.vue.is_empty() and ui._voile.visible, "nouvelle partie")
	await attendre(20)
