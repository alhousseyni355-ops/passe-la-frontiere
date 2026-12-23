extends Node
## Joue une vraie partie en appuyant sur les boutons, comme avec le doigt.
## godot --headless --path . --fixed-fps 60 res://tests/TestInterface.tscn -- 0      (0 à 3 : taille de l'écran)
var ui: Interface
var erreurs := 0


func _ready() -> void:
	seed(4)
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
		var r: Rect2 = b.get_global_rect()
		if b is Button:
			verifie(r.position.x >= ecran.position.x and r.end.x <= ecran.end.x, "%s : « %s » sort de l'écran" % [ou, texte_de(b)])
			verifie(r.size.x >= 40 and r.size.y >= 42, "%s : « %s » trop petit" % [ou, texte_de(b)])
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


func _partie(f: Vector2i) -> void:
	print("Écran ", f, " -> ", get_viewport().get_visible_rect().size)
	var p = load("res://scenes/Principal.tscn").instantiate()
	add_child(p)
	ui = p.get_node("Interface")
	await attendre(8)
	Partie.set_process(false)
	verifie(Partie.active and ui.vue.is_empty() and not ui._voile.visible, "la partie démarre sans menu")
	await verifier_ecran("départ")
	# 1. On touche la Rédaction dans le décor, comme le guide le demande
	await attendre(60)
	var c: Vector2 = Donnees.SALLES.redaction.zone.get_center()
	await toucher(ui.camera.unproject_position(Vector3(c.x, 0.4, c.y)))
	verifie(ui.vue.get("cle", "") == "redaction", "toucher la Rédaction ouvre sa fiche (%s)" % ui.vue)
	verifie(Partie.place(ui.vue.id)[0] == "bureau_r" and Partie.niveau(ui.vue.id) == 0, "le guide choisit un bureau libre")
	verifie(ui.monde._fantomes.has(ui.vue.id), "aperçu vert visible")
	await verifier_ecran("fiche de la Rédaction")
	var avant: float = Partie.d.argent
	await appuyer("Construire ·")
	verifie(Partie.d.meubles.size() == 8 and Partie.d.argent < avant, "bureau construit")
	verifie(Partie.d.tuto == 1, "étape 1 du guide")
	# 2. Recruter
	await appuyer("Recruter", ui._entete)
	await verifier_ecran("recrutement")
	await appuyer("Recruter", ui._contenu)
	verifie(Partie.d.equipe.size() == 6 and Partie.d.tuto == 2, "journaliste recruté")
	# On touche un meuble dans la salle
	await attendre(40)
	var q := ui.camera.unproject_position(Monde.lieu("redaction:0")[0] + Vector3(0, 0.6, 0))
	if ui.portrait:
		await toucher(q)
		verifie(ui.vue.get("id", "") == "redaction:0", "toucher un bureau le choisit (%s)" % ui.vue)
	await toucher(ui._p_fermer.get_global_rect().get_center())
	verifie(ui.vue.is_empty(), "la croix ferme le menu")
	# 3. Programmes
	await appuyer("Programmes", ui._bas)
	await verifier_ecran("programmes")
	await appuyer(Partie.d.sujets[1].titre)
	verifie(Partie.d.sujet == 1, "sujet choisi")
	await appuyer("10:30")
	await verifier_ecran("choix d'émission")
	await appuyer("Éducation")
	verifie(Partie.d.grille[1] == "education" and Partie.d.tuto == 3, "émission programmée")
	# 4. Le bouton Voir du guide mène à la caméra
	ui.fermer()
	await attendre(12)
	await appuyer("Voir", ui._guide)
	verifie(ui.vue.get("id", "") == "studio:1", "le guide montre la caméra (%s)" % ui.vue)
	await appuyer("Améliorer")
	verifie(Partie.niveau("studio:1") == 2 and Partie.d.tuto == 4, "caméra améliorée")
	while Partie.d.minute < 610:
		Partie.avancer()
	await attendre(12)
	verifie(ui._voile.visible, "fenêtre de fin du guide")
	await verifier_ecran("fin du guide")
	await appuyer("C'est parti")
	verifie(not ui._voile.visible and not Partie.en_attente, "la fenêtre se ferme")
	# Les occasions
	for g in Donnees.OCCASIONS:
		Partie.d.occasions = []
		Partie.proposer(g)
		await attendre(12)
		verifie(ui._droite.get_child_count() == 1, "occasion visible : " + g)
		ui.fermer()
		await attendre(4)
		await toucher(ui._droite.get_child(0).get_global_rect().get_center())
		await verifier_ecran("occasion " + g)
		await appuyer(Donnees.OCCASIONS[g].accepte)
		verifie(Partie.d.occasions.is_empty() and not ui._voile.visible, "occasion acceptée : " + g)
	# Vitesse
	for i in 4:
		await toucher(ui._vitesses[i][0].get_global_rect().get_center())
		verifie(Partie.vitesse == i, "vitesse %d" % i)
	# Tous les menus, au début puis avec un grand immeuble
	for niveau in [0, 2, 4]:
		if niveau > 0:
			preload("res://tests/capture.gd").preparer(niveau)
			ui.monde.installer()
			Partie.d.pannes["studio:1"] = Partie.temps() + 500
			while Partie.d.minute < 1000 + niveau:
				Partie.avancer()
			for i in 3:
				Partie.d.histo.append({"jour": i + 1, "r": 5e5, "p": 7e5 * i, "pic": 0.0, "rep": 9.0, "net": 5e5 - 7e5 * i})
			while ui._voile.visible:
				await appuyer("Continuer")
		for o in Interface.ONGLETS:
			await appuyer(o[1], ui._bas) if ui._bas.visible else ui.ouvrir({"type": o[0]})
			verifie(ui.vue.type == o[0], "menu " + o[1])
			await verifier_ecran("%s, niveau %d" % [o[1], niveau])
			ui.fermer()
			await attendre(2)
		for cle in Donnees.SALLES:
			ui.ouvrir({"type": "salle", "cle": cle})
			await verifier_ecran("%s, niveau %d" % [cle, niveau])
			if Partie.ouverte(cle):
				for i in Donnees.SALLES[cle].places.size():
					ui.ouvrir({"type": "salle", "cle": cle, "id": "%s:%d" % [cle, i]}, false)
					await verifier_ecran("%s:%d (%s), niveau %d" % [cle, i, Partie.place("%s:%d" % [cle, i])[0], niveau])
		ui.ouvrir({"type": "employe", "id": Partie.d.equipe[0].id, "retour": {"type": "personnel"}})
		await verifier_ecran("employé")
	# Former, licencier, réparer
	ui.ouvrir({"type": "salle", "cle": "studio", "id": "studio:1"})
	Partie.d.pannes["studio:1"] = Partie.temps() + 500
	Partie.changement.emit()
	await attendre(20)
	await appuyer("Réparer")
	verifie(not Partie.d.pannes.has("studio:1"), "caméra réparée")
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
	await appuyer("Tout effacer")
	verifie(Partie.d.jour == 1 and Partie.d.equipe.size() == 5 and ui.vue.is_empty(), "nouvelle partie")
	await attendre(20)
