extends Node
## Prend une photo du jeu : godot --path . --fixed-fps 20 res://tests/Capture.tscn -- heure sortie.png action niveau images
## action : "-", "vue:x,z,largeur", "salle:studio", "place:studio:3", un menu ("personnel", "programmes"…) ou une fenêtre ("retour")
func _ready() -> void:
	Partie.fichier = "user://essai_photo.sav"
	var a := OS.get_cmdline_user_args()
	var action: String = a[2] if a.size() > 2 else "-"
	var niveau := int(a[3]) if a.size() > 3 else 0
	var images := int(a[4]) if a.size() > 4 else 30
	Partie.nouvelle_partie(5)
	Partie.set_process(false)
	if niveau > 0:
		preparer(niveau)
	if action.begins_with("guide:"):          # guide:étape:vue
		guide(int(action.get_slice(":", 1)))
	var jours := int(float(a[0]) / 24.0)          # 57 = 9h, deux jours plus tard
	while Partie.d.jour <= jours or Partie.d.minute < int(fmod(float(a[0]), 24.0) * 60):
		Partie.avancer()
		if niveau > 0 and Partie.d.minute % 20 == 0 and Partie.reporters_libres().size() > 0:
			Partie.envoyer([Partie.reporters_libres()[0].id])
	var p = load("res://scenes/Principal.tscn").instantiate()
	add_child(p)
	var ui = p.get_node("Interface")
	var cam: CameraJeu = p.get_node("Camera")
	var genre := action.get_slice(":", 0)
	var reste := action.substr(genre.length() + 1)
	while ui._voile.visible and action != "bienvenue":
		ui._fermer_fenetre()
	if genre == "guide":
		reste = action.substr(8)
		genre = reste.get_slice(":", 0)
		reste = reste.substr(genre.length() + 1)
	match genre:
		"-", "", "bienvenue": pass
		"vue":
			var v := reste.split_floats(",")
			cam.cible = Vector3(v[0], 0, v[1])
			cam.largeur = v[2]
		"zoom":
			cam.montrer(reste)
			cam.largeur *= 0.6
		_: ui.photo(genre, reste)
	Partie.set_process(genre in ["vue", "zoom", "live"])
	get_viewport().disable_3d = true      # on ne dessine que la fin, pour aller vite
	for i in images:
		if i == images - 6:
			get_viewport().disable_3d = false
		await get_tree().process_frame
	print("dessins : ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), "  triangles : ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	if a.size() > 6:                      # film : nombre de photos, images entre deux photos, puis meuble à construire
		for k in int(a[5]):
			if a.size() > 7 and k == 1:
				Partie.d.argent = 1e7
				Partie.construire(a[7])
			for i in int(a[6]):
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(a[1].replace(".png", "_%d.png" % k))
	get_viewport().get_texture().get_image().save_png(a[1])
	get_tree().quit()


## Fait les premières étapes du guide.
static func guide(n: int) -> void:
	for i in n:
		var t := Partie.tuto()
		var b: String = t[0].get_slice(":", 1)
		match t[0].get_slice(":", 0):
			"meubles": Partie.construire(t[4] + (":1" if b == "camera" else ":0"))
			"poste": Partie.embaucher(Donnees.MEUBLES[b].metier, 0, t[4] + (":1" if b == "camera" else ":0"))
			"envois": Partie.envoyer([Partie.reporters_libres()[0].id])


## Un grand immeuble pour les photos : tout est construit au même niveau, tout le monde est là.
static func preparer(niveau: int) -> void:
	if niveau >= 10:                      # 14 : niveau 4, dans la deuxième ville
		niveau %= 10
		Partie.d.argent = 1e9
		Partie.ouvrir_chaine(1)
		Partie.aller_a(1)
	Partie.d.rep = [8.0, 34.0, 58.0, 82.0][niveau - 1]
	Partie.d.argent = 25000000.0
	Partie.d.tuto = 9
	for cle in Donnees.SALLES:
		for i in Donnees.SALLES[cle].places.size():
			Partie.d.meubles["%s:%d" % [cle, i]] = niveau
	for cle in Donnees.SALLES:
		for id in Partie.postes_libres(cle):
			Partie._ajouter_employe(Partie._profil(Partie.metier_de(id), 1 + Partie._al.randi() % 5), id)
	for e in Partie.d.equipe:
		e.etat = "maison" if e.metier == "reporter" else "poste"
	Partie.d.grille = ["education", "culture", "debat", "sport", "debat"]
	Partie._calculer()
