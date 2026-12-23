extends Node
## Prend une photo du jeu : godot --path . --fixed-fps 20 res://tests/Capture.tscn -- heure sortie.png action niveau images
## action : un onglet, "menu", "aide", "jour", "dilemme", "reunion", "pause", "arrivee", "live" ou "-"
func _ready() -> void:
	Partie.fichier = "user://essai_photo.sav"
	var a := OS.get_cmdline_user_args()
	var action: String = a[2] if a.size() > 2 else "-"
	var images := int(a[4]) if a.size() > 4 else 30
	Partie.nouvelle_partie(5)
	Partie.set_process(false)
	var but := int(float(a[0]) * 60)
	while Partie.d.minute < mini(but, Donnees.ARRIVEE + 3):
		Partie.avancer_minute()
	if but > 430:
		for i in mini(2, Partie.d.sujets.size()):
			Partie.envoyer(Partie.d.journalistes[i].id, Partie.d.sujets[0].id)
		Partie.signer(Partie.d.offres[0].id)
		Partie.signer(Partie.d.offres[1].id)
	if a.size() > 3:
		for s in Donnees.SALLES:
			Partie.d.niveaux[s] = int(a[3])
		while Partie.d.journalistes.size() < Partie.places_journalistes() and Partie.d.candidats.size():
			if not Partie.recruter(Partie.d.candidats[0].id):
				break       # avant 7h, on ne recrute pas
		for s in Partie.d.effectifs:
			Partie.d.effectifs[s] = Partie.places(s)
	while Partie.d.minute < but:
		for cle in Donnees.EDITIONS:
			if Donnees.EDITIONS[cle].heure - Partie.d.minute == 40:
				Partie.remplir(cle)
		Partie.avancer_minute()
	for cle in Donnees.EDITIONS:
		Partie.remplir(cle)
	var p = load("res://scenes/Principal.tscn").instantiate()
	add_child(p)
	var ui = p.get_node("Interface")
	var zoom := ""             # "live:studio" = partie en cours, vue sur le studio
	if ":" in action:
		zoom = action.get_slice(":", 1)
		action = action.get_slice(":", 0)
	if action not in ["menu", "aide"]:
		ui.demarrer_direct()
	match action:
		"-", "menu": pass
		"aide": ui._aide()
		"live", "arrivee": Partie.set_process(true)
		"jour": ui._fin_de_jour({"jour": 3, "recettes": {"Publicité": 320000.0, "Journal papier": 260000.0}, "depenses": {"Salaires": 196500.0, "Impression": 100000.0}, "reputation": 34.0})
		"retour":
			Partie.absence = {"heures": 11.4, "comptees": 8.0, "clients": 57, "gain": 85500.0}
			ui._retour()
		"dilemme": ui._dilemme(Donnees.DILEMMES[0])
		"reunion":
			Partie.reunion("Sport")
			ui.camera.montrer("reunion")
		"pause":
			for j in Partie.d.journalistes:
				Partie.mettre_en_pause(j.id)
			ui.camera.montrer("pause")
		"carte": ui._resultat(Partie.d.resultats.values().back())
		"papier": ui._resultat({"edition": "journal", "nom": "Journal papier", "vendus": 1840.0, "tirage": 2000, "demande": 1840.0, "titre": "Un village construit seul son pont", "recette": 460000.0, "reputation": 0.8})
		"envoyer": ui.ouvrir("sujets", {"type": "envoyer", "id": Partie.d.sujets[0].id})
		"choisir": ui.ouvrir("editions", {"type": "choisir", "edition": "soir", "place": 0})
		_: ui.ouvrir(action)
	if zoom != "":
		ui.camera.montrer(zoom)
		ui.camera.largeur *= 0.72
	get_viewport().disable_3d = true      # on ne dessine que la fin, pour aller vite
	for i in images:
		if i == images - 6:
			get_viewport().disable_3d = false
		await get_tree().process_frame
	print("dessins : ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), "  triangles : ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	get_viewport().get_texture().get_image().save_png(a[1])
	get_tree().quit()
