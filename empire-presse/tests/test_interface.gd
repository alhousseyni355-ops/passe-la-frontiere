extends Node
## Joue une vraie partie en appuyant sur les boutons, comme avec le doigt.
## godot --headless --path . --fixed-fps 60 res://tests/TestInterface.tscn
var ui: Interface
var erreurs := 0


func _ready() -> void:
	seed(4)
	Partie.fichier = "user://essai_interface.sav"
	var formats := [Vector2i(1280, 720), Vector2i(393, 700), Vector2i(780, 360)]
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:   # un seul format : -- 0, 1 ou 2
		formats = [formats[int(a[0])]]
		Partie.fichier = "user://essai_interface%s.sav" % a[0]
	for f in formats:
		get_window().size = f
		await _partie(f)
	print("INTERFACE : tout est bon" if erreurs == 0 else "INTERFACE : %d erreur(s)" % erreurs)
	get_tree().quit(0 if erreurs == 0 else 1)


func verifie(ok: bool, quoi: String) -> void:
	if not ok:
		erreurs += 1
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
	return t


func appuyer(debut: String, ou: Node = null, n := 0) -> bool:
	for b in boutons(ou if ou else ui.racine):
		if texte_de(b).strip_edges().begins_with(debut) and not b.disabled:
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
			verifie(recu.is_empty(), "le bouton « %s » laisse passer le toucher vers %s" % [debut, recu])
			return true
	verifie(false, "bouton introuvable : %s (menu ouvert : « %s » %s)" % [debut, ui.ouvert, ui.vue])
	return false


func toucher(p: Vector2) -> void:
	for appui in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = appui
		e.position = p
		e.global_position = p
		get_viewport().push_input(e, true)
		await attendre(2)
	await attendre(18)


func debordements(ou: String) -> void:
	var ecran := ui.racine.get_global_rect().grow(1.0)
	for b in boutons(ui.racine):
		var r: Rect2 = b.get_global_rect()
		verifie(r.position.x >= ecran.position.x and r.end.x <= ecran.end.x, "%s : « %s » sort de l'écran" % [ou, texte_de(b)])
		if not ui._defile.is_ancestor_of(b):
			verifie(r.end.y <= ecran.end.y and r.position.y >= 0, "%s : « %s » trop haut ou trop bas" % [ou, texte_de(b)])
		verifie(r.size.x >= 38 and r.size.y >= 40, "%s : « %s » trop petit" % [ou, texte_de(b)])


func _partie(f: Vector2i) -> void:
	print("Écran ", f)
	Partie.active = false
	Partie.d = {}
	var p = load("res://scenes/Principal.tscn").instantiate()
	add_child(p)
	ui = p.get_node("Interface")
	await attendre(6)
	debordements("menu")
	await appuyer("Comment jouer")
	debordements("aide")
	await appuyer("Compris")
	await appuyer("Nouvelle partie")
	if ui._voile.visible:
		await appuyer("Sûr")
	verifie(Partie.active and not ui._voile.visible, "la partie démarre")
	Partie.set_process(false)
	while Partie.d.minute < 425:
		Partie.avancer_minute()
	# Sujets
	await appuyer("Sujets")
	verifie(ui.ouvert == "sujets", "onglet Sujets")
	await appuyer("Envoyer quelqu'un")
	debordements("choix du journaliste")
	await appuyer("Envoyer", ui._contenu)
	verifie(Partie.d.journalistes.any(func(j): return j.etat == "mission"), "un journaliste part")
	await appuyer("Faire la réunion")
	debordements("réunion")
	await appuyer(Donnees.THEMES[0], ui._contenu)
	verifie(Partie.d.reunion_faite, "réunion faite")
	# Éditions
	await appuyer("Éditions")
	await appuyer("Ouverture")
	debordements("choix du reportage")
	await appuyer("Choisir", ui._contenu)
	verifie(Partie.d.grille.matin.reportages[0] >= 0, "reportage placé")
	await appuyer("Remplir automatiquement", ui._contenu)
	# Pub
	await appuyer("Pub", ui._bas)
	await appuyer("Signer", ui._contenu)
	verifie(Partie.d.contrats.size() == 1, "contrat signé")
	await appuyer("Éditions")
	await appuyer("Pub", ui._contenu)
	debordements("choix de la pub")
	await appuyer("Choisir", ui._contenu)
	verifie(Partie.d.grille.matin.pub >= 0, "pub placée")
	# Un journaliste rentre : on vérifie son reportage
	while Partie.d.minute < 900 and Partie.d.reportages.all(func(r): return r.verifie):
		Partie.avancer_minute()
		if ui._voile.visible:
			await attendre(2)
			await toucher(boutons(ui._voile)[0].get_global_rect().get_center())
	await attendre(20)
	await appuyer("Vérifier", ui._contenu)
	verifie(not Partie.d.verif.is_empty(), "vérification lancée")
	# Équipe
	await appuyer("Équipe")
	debordements("équipe")
	var avant: int = Partie.d.journalistes.size()
	if avant < Partie.places_journalistes():
		await appuyer("Recruter")
		verifie(Partie.d.journalistes.size() == avant + 1, "recrutement")
	avant = Partie.d.journalistes.size()
	await appuyer("Renvoyer")
	verifie(Partie.d.journalistes.size() == avant, "renvoi confirmé avant")
	await appuyer("Sûr")
	verifie(Partie.d.journalistes.size() == avant - 1, "renvoi")
	# Gestion
	await appuyer("Gestion")
	debordements("gestion")
	var postes: int = Partie._somme(Partie.d.effectifs)
	await appuyer("Recruter")
	verifie(Partie._somme(Partie.d.effectifs) == postes + 1, "un employé recruté dans un service")
	await appuyer("Réduire")
	verifie(Partie._somme(Partie.d.effectifs) == postes, "service réduit")
	await appuyer("Améliorer")
	verifie(Partie.d.niveaux.values().any(func(n): return n > 1), "amélioration")
	await appuyer("Bilan")
	debordements("bilan")
	ui.fermer()
	await attendre(40)
	# Toucher chaque salle dans l'immeuble
	for cle in Donnees.SALLES:
		ui.camera.montrer(cle)
		await attendre(60)
		var vue3d: Rect2 = ui.camera.zone
		var ecran := ui.racine.size
		var centre := Vector2(vue3d.get_center().x * ecran.x, vue3d.get_center().y * ecran.y)
		var recu := []
		var note := func(c): recu.append(c)
		ui.camera.salle_touchee.connect(note)
		await toucher(centre)
		ui.camera.salle_touchee.disconnect(note)
		verifie(recu == [cle], "toucher %s donne %s" % [cle, recu])
		ui.fermer()
	# Vitesse, puis trois jours entiers à toute allure avec toutes les fenêtres
	await toucher(ui._vitesses[3][0].get_global_rect().get_center())
	verifie(Partie.vitesse == 4, "vitesse x4")
	await toucher(ui._vitesses[0][0].get_global_rect().get_center())
	verifie(Partie.vitesse == 0, "pause")
	var jour: int = Partie.d.jour
	var tours := 0
	while Partie.d.jour < jour + 3 and tours < 9000 and Partie.active:
		tours += 1
		if ui._voile.visible:
			await attendre(2)
			debordements("fenêtre")
			var b := boutons(ui._voile)
			await toucher(b[0].get_global_rect().get_center())
			continue
		Partie.avancer_minute()
		if tours % 20 == 0:
			for k in ["matin", "midi", "soir", "journal"]:
				Partie.remplir(k)
			await get_tree().process_frame
	verifie(Partie.d.jour >= jour + 3, "trois jours passent (jour %d)" % Partie.d.jour)
	for o in Interface.ONGLETS:
		ui.ouvrir(o[0])
		await attendre(6)
		debordements(o[1])
	print("  jour %d, %s, réputation %d" % [Partie.d.jour, Donnees.francs(Partie.d.argent), Partie.d.reputation])
	# On quitte, on revient, on continue
	Partie.sauvegarder()
	var souvenir := var_to_str(Partie.d)
	p.free()
	Partie.active = false
	Partie.d = {}
	p = load("res://scenes/Principal.tscn").instantiate()
	add_child(p)
	ui = p.get_node("Interface")
	await attendre(6)
	debordements("menu avec sauvegarde")
	await appuyer("Continuer ma partie")
	verifie(Partie.active and var_to_str(Partie.d) == souvenir, "la partie sauvegardée revient à l'identique")
	Partie.set_process(false)
	ui.ouvrir("editions")
	for i in 700:
		if not ui._voile.visible:
			Partie.avancer_minute()
	await attendre(10)
	# On ferme le jeu cinq heures : l'accueil a travaillé
	Partie.d.quitte = 0.0
	Partie.sauvegarder()
	var f2 := FileAccess.open(Partie.fichier, FileAccess.READ_WRITE)
	var s: Dictionary = f2.get_var()
	s.quitte = Time.get_unix_time_from_system() - 5 * 3600
	f2.seek(0)
	f2.store_var(s)
	f2.close()
	p.free()
	Partie.active = false
	Partie.d = {}
	p = load("res://scenes/Principal.tscn").instantiate()
	add_child(p)
	ui = p.get_node("Interface")
	await attendre(6)
	await appuyer("Continuer ma partie")
	verifie(ui._voile.visible and not Partie.absence.is_empty(), "fenêtre de retour")
	debordements("retour")
	await appuyer("Continuer")
	verifie(not ui._voile.visible, "fenêtre de retour fermée")
	p.queue_free()
	Partie.active = false
	await attendre(3)
