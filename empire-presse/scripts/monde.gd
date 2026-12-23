class_name Monde
extends Node3D
## Le monde en 3D : l'immeuble vu d'en haut, la rue, et surtout les gens qui y vivent.
## Il ne décide de rien : il regarde Partie (les règles) et le montre.

const PAS := 0.5                                   # taille d'une case pour trouver les chemins
const REGION := Rect2i(-16, -8, 136, 88)           # zone où l'on peut marcher (en cases)
const VISITEURS_MAX := 14

var decors := {}               # cle -> Decor (places de travail, coins pause, obstacles)
var gens := {}                 # employés : "chef", "accueil0", ou numéro du journaliste
var visiteurs := []
var directeur: Personnage
var allure := 1.0              # vitesse de tout ce qui bouge
var billets := []              # argent qui s'envole : {p, texte, t}
var _noeuds := {}
var _matieres := {}            # cle -> matière de la salle (pour allumer et éteindre)
var _lueurs := {}
var _batiment: Decor
var _mat_dehors: ShaderMaterial
var _mat_couloir: ShaderMaterial
var _lueur_couloir := Vector3.ZERO
var _grille: AStarGrid2D
var _places_prises := {}       # coin pause -> personnage
var _file := []                # guichet -> visiteur
var _prochain_visiteur := 1.0
var _flanerie := 3.0
var _temps := 0.0
var _en_direct := false
var _antenne: Label3D
var _voitures := []
var _vans := []
var _camion: Node3D
var _camion_t := -1.0
var _soleil: DirectionalLight3D
var _ombres: bool = Engine.get_version_info().minor >= 2 and RenderingServer.get_rendering_device() == null
var _env: Environment
var _mat_fenetres: ShaderMaterial
var _halos: ShaderMaterial
var _police: Font


func _ready() -> void:
	_police = load("res://assets/polices/BarlowCondensed-Bold.woff2")
	_lumiere()
	_dehors()
	_batiment = Decor.new()
	_batiment.batiment()
	_mat_couloir = Maquette.matiere()
	_poser_decor(_batiment, self, _mat_couloir)
	for cle in Donnees.SALLES:
		_construire_salle(cle)
	_refaire_grille()
	Partie.evenement.connect(_sur_evenement)


# ---------------------------------------------------------------- Salles

func _construire_salle(cle: String) -> void:
	if _noeuds.has(cle):
		_noeuds[cle].queue_free()
	var niv: int = Partie.d.niveaux[cle] if Partie.d.has("niveaux") else 1
	var d := Decor.new()
	d.construire(cle, niv)
	var n := Node3D.new()
	n.position = d.o
	add_child(n)
	_noeuds[cle] = n
	decors[cle] = d
	if not _matieres.has(cle):
		_matieres[cle] = Maquette.matiere()
		_lueurs[cle] = Vector3.ONE * 0.3
	_poser_decor(d, n, _matieres[cle])
	if cle == "studio":
		_antenne = _texte("EN DIRECT", 76, Color.WHITE, 0.0072)
		_antenne.position = Vector3(11.9, 1.74, 0.27)
		n.add_child(_antenne)


func _poser_decor(d: Decor, n: Node3D, mat: ShaderMaterial) -> void:
	d.m.poser(n, mat)
	d.e.poser(n, Maquette.matiere(Maquette.CODE_BRILLE), false)
	d.v.poser(n, Maquette.matiere(Maquette.CODE_VOILE), false)
	for t in d.textes:
		var l := _texte(t[0], t[1], t[2], t[5])
		l.position = t[3]
		l.rotation.y = t[4]
		n.add_child(l)


func _texte(s: String, taille: int, col: Color, px := 0.01) -> Label3D:
	var l := Label3D.new()
	l.text = s
	l.font = _police
	l.font_size = taille
	l.outline_size = 0
	l.pixel_size = px
	l.modulate = col
	l.shaded = false
	l.double_sided = false
	return l


# ---------------------------------------------------------------- Chemins

func _case(p: Vector3) -> Vector2i:
	return Vector2i(int(floor(p.x / PAS)), int(floor(p.z / PAS)))


func _refaire_grille() -> void:
	_grille = AStarGrid2D.new()
	_grille.region = REGION
	_grille.cell_size = Vector2(PAS, PAS)
	_grille.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grille.update()
	var tous: Array = _batiment.blocs.duplicate()
	for cle in decors:
		tous.append_array(decors[cle].blocs)
	tous.append_array(_obstacles_dehors)
	for r in tous:
		# Les murs sont fins : on garde un peu plus d'espace autour pour ne jamais les traverser
		var mx: float = 0.2 if r.size.x < 0.35 else 0.1
		var mz: float = 0.2 if r.size.y < 0.35 else 0.1
		var a := Vector2i(int(ceil((r.position.x - mx) / PAS - 0.5)), int(ceil((r.position.y - mz) / PAS - 0.5)))
		var b := Vector2i(int(floor((r.end.x + mx) / PAS - 0.5)), int(floor((r.end.y + mz) / PAS - 0.5)))
		for x in range(a.x, b.x + 1):
			for z in range(a.y, b.y + 1):
				if _grille.is_in_boundsv(Vector2i(x, z)):
					_grille.set_point_solid(Vector2i(x, z), true)


func libre(c: Vector2i) -> bool:
	return _grille.is_in_boundsv(c) and not _grille.is_point_solid(c)


func _case_libre(p: Vector3, vers: Vector3) -> Vector2i:
	var c := _case(p)
	if libre(c):
		return c
	# La case libre la plus proche, en restant dans la même pièce
	var mieux := c
	var note := 1e9
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var q := c + Vector2i(dx, dz)
			if libre(q) and _piece(Vector3((q.x + 0.5) * PAS, 0, (q.y + 0.5) * PAS)) == _piece(p):
				var n := Vector2(dx, dz).length() + 0.02 * Vector3((q.x + 0.5) * PAS, 0, (q.y + 0.5) * PAS).distance_to(vers)
				if n < note:
					note = n
					mieux = q
	return mieux


func _piece(p: Vector3) -> String:
	var q := Vector2(p.x, p.z)
	if p.x < 0 or p.x > Decor.L or p.z < 0 or p.z > Decor.P:
		return "dehors"
	for cle in Decor.PLAN:
		if Decor.PLAN[cle].has_point(q):
			return cle
	return "couloir"


## Liste des points à suivre pour aller de "a" à "b" sans traverser les murs ni les meubles.
func chemin(a: Vector3, b: Vector3) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var ids := _grille.get_id_path(_case_libre(a, b), _case_libre(b, a))
	if ids.size() > 0:
		var i := 0
		while i < ids.size() - 1:
			var j := mini(i + 24, ids.size() - 1)
			while j > i + 1 and not _vue_libre(ids[i], ids[j]):
				j -= 1
			i = j
			pts.append(Vector3((ids[i].x + 0.5) * PAS, 0, (ids[i].y + 0.5) * PAS))
		# On sort d'abord de derrière le meuble si la ligne droite est bouchée
		if pts.size() > 0 and not _ligne_libre(a, pts[0]):
			pts.insert(0, Vector3((ids[0].x + 0.5) * PAS, 0, (ids[0].y + 0.5) * PAS))
	pts.append(b)
	return pts


func _ligne_libre(a: Vector3, b: Vector3) -> bool:
	var n := int(a.distance_to(b) / 0.2) + 1
	for i in n + 1:
		if not libre(_case(a.lerp(b, float(i) / n))):
			return false
	return true


func _vue_libre(a: Vector2i, b: Vector2i) -> bool:
	var n := maxi(absi(b.x - a.x), absi(b.y - a.y)) * 2
	for i in range(1, n):
		var t := float(i) / n
		var q := Vector2(a) + Vector2(0.5, 0.5) + Vector2(b - a) * t
		if _grille.is_point_solid(Vector2i(int(floor(q.x)), int(floor(q.y)))):
			return false
	return true


func hauteur(x: float, z: float) -> float:
	if x > 0.0 and x < Decor.L and z > 0.0 and z < Decor.P + 0.2:
		return 0.0
	if absf(x - Decor.ENTREE[0]) < 2.6 and z >= Decor.P:
		return lerpf(0.0, Decor.RUE, clampf((z - Decor.P - 0.2) / 1.6, 0.0, 1.0))
	return Decor.RUE


func lueur_en(p: Vector3) -> Vector3:
	var s := _piece(p)
	if s == "dehors":
		return Vector3.ONE * 0.04
	return _lueur_couloir if s == "couloir" else _lueurs[s]


# ---------------------------------------------------------------- Qui travaille ici

const TENUES := {
	"accueil": {"habit": Color("2f5fa8"), "accessoire": "badge", "pantalon": Color("26324a")},
	"nettoyage": {"habit": Color("2fa39a"), "accessoire": "tablier", "pantalon": Color("23766f")},
	"technique": {"habit": Color("6b7486"), "accessoire": "casque", "pantalon": Color("3c3c46")},
	"studio": {"habit": Color("33363f"), "accessoire": "casquette", "pantalon": Color("26324a")},
	"redaction": {"habit": Color("a23b72"), "accessoire": "badge"},
	"reunion": {"habit": Color("f1efe8"), "accessoire": "costume", "pantalon": Color("26324a")},
	"pause": {"habit": Color("f6f4ee"), "accessoire": "tablier", "pantalon": Color("3c3c46")},
}


## Appelé quand une partie commence ou se charge : place tout le monde.
func installer() -> void:
	for k in gens:
		gens[k].queue_free()
	for v in visiteurs:
		v.queue_free()
	gens = {}
	visiteurs = []
	_places_prises = {}
	billets = []
	for cle in Donnees.SALLES:
		_construire_salle(cle)
	_refaire_grille()
	_ajouter("chef", {"look": 9, "femme": true, "coiffure": 4, "habit": Color("6d3b8f"), "pantalon": Color("26324a"), "peau": Personnage.PEAUX[2], "accessoire": "badge"})
	_ajouter("presentateur", {"look": 11, "femme": true, "coiffure": 0, "habit": Decor.ROUGE, "pantalon": Color("26324a"), "peau": Personnage.PEAUX[1], "accessoire": "badge"})
	_ajouter("stagiaire1", {"look": 21, "femme": true, "coiffure": 5, "habit": Color("f2b134"), "peau": Personnage.PEAUX[0]})
	_ajouter("stagiaire2", {"look": 16, "femme": false, "coiffure": 4, "habit": Color("5d9c59"), "peau": Personnage.PEAUX[4]})
	directeur = _ajouter("directeur", {"look": 2, "femme": false, "coiffure": 1, "habit": Color("1d2f5c"), "pantalon": Color("1d2f5c"), "accessoire": "costume", "peau": Personnage.PEAUX[1]})
	for j in Partie.d.journalistes:
		_ajouter(j.id, {"look": j.look, "femme": j.femme, "accessoire": "gilet"})
	for s in TENUES:
		_ajuster_effectif(s, false)
	var present: bool = Partie.d.minute >= Donnees.ARRIVEE and Partie.d.minute < Donnees.DESCENTE
	for k in gens:
		gens[k].placer(_poste(k) if present and not _absent(k) else _maison())
	for i in VISITEURS_MAX:
		var g := i * 37 + 5
		var v := Personnage.new().creer(self, {"look": g, "femme": i % 2 == 0})
		add_child(v)
		v.placer(_maison())
		v.etat = "dehors"
		visiteurs.append(v)
	_file = [null, null, null, null]
	_en_direct = false
	for e in ["matin", "midi", "soir"]:   # partie reprise en plein journal télévisé
		var h: int = Donnees.EDITIONS[e].heure
		if Partie.d.minute >= h and Partie.d.minute < h + Donnees.DUREE_JT:
			_en_direct = true
			gens.presentateur.placer(decors.studio.postes[0])
			gens.presentateur.etat = "jt"
	if present:   # quelques visiteurs sont déjà là
		for i in 5:
			visiteurs[i].placer(_prendre_place(visiteurs[i], ["accueil"], true))
			visiteurs[i].etat = "attend"


func _ajouter(cle, o: Dictionary) -> Personnage:
	var p := Personnage.new().creer(self, o)
	add_child(p)
	gens[cle] = p
	return p


## Fait apparaître ou partir des employés quand on embauche ou réduit un service.
func _ajuster_effectif(s: String, marche := true) -> void:
	var n: int = Partie.d.effectifs[s]
	for i in 5:
		var cle := s + str(i)
		if i < n and not gens.has(cle):
			var o: Dictionary = TENUES[s].duplicate()
			var g: int = hash(cle) % 97
			o.merge({"look": g, "femme": (i + s.length()) % 2 == 0, "peau": Personnage.PEAUX[(g + i) % 6]})
			var p := _ajouter(cle, o)
			if marche:
				p.placer(_maison())
				p.aller(_poste(cle))
		elif i >= n and gens.has(cle):
			var p: Personnage = gens[cle]
			gens.erase(cle)
			p.barre = -1.0
			p.aller(_maison())
			p.arrive.connect(p.queue_free)


func _absent(k) -> bool:
	if typeof(k) != TYPE_INT:
		return false
	var j = Partie.journaliste(k)
	return j == null or j.etat in ["mission", "mission_nuit", "maison"]


func _maison() -> Dictionary:
	return {"p": Vector3(-6.5 if randf() < 0.5 else 48.0, Decor.RUE, randf_range(30.4, 31.6)), "dehors": true}


func _point(cle: String, x: float, z: float, regard := 0.0) -> Dictionary:
	var r: Rect2 = Decor.PLAN[cle]
	return {"p": Vector3(r.position.x + x, 0, r.position.y + z), "regard": regard}


func _poste(cle) -> Dictionary:
	if typeof(cle) == TYPE_INT:
		var rang := 0
		for j in Partie.d.journalistes:
			if j.id == cle:
				break
			rang += 1
		return decors.journalistes.postes[mini(rang, decors.journalistes.postes.size() - 3)]
	var pj: Array = decors.journalistes.postes
	match cle:
		"chef": return decors.redaction.postes[0]
		"presentateur": return decors.redaction.pauses[2]
		"stagiaire1": return pj[pj.size() - 2]
		"stagiaire2": return pj[pj.size() - 1]
		"directeur": return _point("accueil", 6.0, 6.0, 0.3)
	var s: String = cle.left(cle.length() - 1)
	var i: int = int(cle.right(1)) + {"studio": 2, "redaction": 1}.get(s, 0)
	var l: Array = decors[s].postes
	return l[mini(i, l.size() - 1)]


# ---------------------------------------------------------------- Coins pause, sièges

func _liberer(p: Personnage) -> void:
	for k in _places_prises.keys():
		if _places_prises[k] == p:
			_places_prises.erase(k)


## Réserve une place libre dans une de ces salles. "assis" : siège obligatoire.
func _prendre_place(p: Personnage, salles: Array, assis := false, debut := 0) -> Dictionary:
	_liberer(p)
	var choix := []
	for s in salles:
		var l: Array = _batiment.pauses if s == "couloir" else decors[s].pauses
		for i in range(debut, l.size()):
			if not _places_prises.has(l[i].p) and (not assis or l[i].assis):
				choix.append(l[i])
	if choix.is_empty():
		return _point("accueil", randf_range(5.0, 7.0), randf_range(6.0, 9.0), PI)
	var q: Dictionary = choix[randi() % choix.size()]
	_places_prises[q.p] = p
	return q


func _envoyer(k, but: Dictionary, etat := "") -> void:
	if gens.has(k):
		var p: Personnage = gens[k]
		if etat != "flane":
			_liberer(p)
		p.etat = etat
		p.aller(but, but.get("porte", false))


func _plus_tard(s: float, k, but: Dictionary) -> void:
	var t := create_tween()
	t.tween_interval(s / maxf(allure, 0.5))
	t.tween_callback(_envoyer.bind(k, but))


# ---------------------------------------------------------------- Ce qui se passe dans la partie

func _sur_evenement(nom: String, infos: Dictionary) -> void:
	match nom:
		"arrivee":
			var i := 0
			for k in gens:
				if not _absent(k):
					_plus_tard(0.3 * i, k, _poste(k))
					i += 1
		"descente":
			var i := 0
			for k in gens:
				if gens[k].dehors and not gens[k].occupe():
					continue
				_plus_tard(0.22 * i, k, _maison())
				i += 1
			for v in visiteurs:
				_faire_partir(v)
		"mission":
			var i: int = infos.id % _vans.size()
			_envoyer(infos.id, {"p": _vans[i].p + Vector3(-1.6, 0, 0), "dehors": true}, "van%d" % i)
		"depart":
			if gens.has(infos.id):
				var p: Personnage = gens[infos.id]
				_liberer(p)
				gens.erase(infos.id)
				p.aller(_maison())
				p.arrive.connect(p.queue_free)
		"retour":
			var i: int = infos.id % _vans.size()
			_van_rentre(i)
			if gens.has(infos.id):
				gens[infos.id].position = _vans[i].p + Vector3(-1.6, 0, 0)
				_envoyer(infos.id, _poste(infos.id))
		"libre":
			_envoyer(infos.id, _poste(infos.id))
		"recrue":
			var j = Partie.journaliste(infos.id)
			_ajouter(j.id, {"look": j.look, "femme": j.femme, "accessoire": "gilet"}).placer(_maison())
			_envoyer(j.id, _poste(j.id))
		"effectif":
			_ajuster_effectif(infos.salle)
		"pause":
			if gens.has(infos.id):
				var q := _prendre_place(gens[infos.id], ["pause"], true)
				gens[infos.id].etat = "repos"
				gens[infos.id].aller(q)
		"reunion":
			var i := 0
			for j in Partie.d.journalistes:
				if j.etat == "reunion" and i < 8:
					_envoyer(j.id, decors.reunion.pauses[i], "reunion")
					i += 1
			for k in ["stagiaire1", "stagiaire2"]:
				if i < 8:
					_envoyer(k, decors.reunion.pauses[i], "reunion")
					i += 1
			_envoyer("chef", decors.reunion.pauses[8], "reunion")
			_envoyer("directeur", _point("reunion", 7.4, 4.6, -PI / 2))
		"reunion_fin":
			for k in ["chef", "stagiaire1", "stagiaire2"]:
				_envoyer(k, _poste(k))
		"preparation":
			_envoyer("presentateur", decors.studio.pauses[1], "jt")
			for i in Partie.d.effectifs.studio:
				_envoyer("studio%d" % i, _poste("studio%d" % i), "jt")
			# Le public s'installe
			var n := 0
			for v in visiteurs:
				if v.etat == "dehors" and n < 6:
					v.etat = "public"
					v.position = _maison().p
					v.aller(_prendre_place(v, ["studio"], true, 2))
					n += 1
		"antenne_debut":
			_en_direct = true
			var place: Dictionary = decors.studio.postes[0]
			if gens.has("presentateur") and gens.presentateur.position.distance_to(place.p) > 7.0:
				gens.presentateur.placer(place)      # en retard : l'antenne n'attend pas
				gens.presentateur.etat = "jt"
			else:
				_envoyer("presentateur", place, "jt")
		"antenne_fin":
			_en_direct = false
			_envoyer("presentateur", _poste("presentateur"))
			for i in Partie.d.effectifs.studio:
				if gens.has("studio%d" % i):
					gens["studio%d" % i].etat = ""
			for v in visiteurs:
				if v.etat == "public":
					_faire_partir(v)
		"client":
			_client_paye(infos.montant)
		"travaux":
			_construire_salle(infos.salle)
			_refaire_grille()
			_confettis(infos.salle)
			for k in gens:   # on se remet à sa place dans la salle refaite
				if gens[k].visible and not gens[k].occupe() and gens[k].etat == "" and _piece(gens[k].position) == infos.salle:
					gens[k].aller(_poste(k))
		"livraison", "bouclage":
			_camion_t = 0.0


## Le directeur (toi) se rend dans la salle que tu touches.
func visiter(cle: String) -> void:
	if directeur and _ouvert():
		var r: Rect2 = Decor.PLAN[cle]
		var porte: float = Decor.PORTES[cle][0] if Decor.PORTES.has(cle) else 28.0
		var z := r.position.y + (1.5 if r.position.y > 0.0 else r.size.y - 1.5)
		_envoyer("directeur", {"p": Vector3(porte, 0, z if cle != "accueil" else 22.0), "regard": 0.4})


func _ouvert() -> bool:
	return Partie.d.minute >= Donnees.ARRIVEE and Partie.d.minute < Donnees.DESCENTE


func argent(p: Vector3, montant: float) -> void:
	billets.append({"p": p, "texte": "+" + Donnees.francs(montant), "t": 0.0})


# ---------------------------------------------------------------- Les visiteurs de l'accueil

func _faire_partir(v: Personnage) -> void:
	if v.etat == "dehors" or v.etat == "part":
		return
	_liberer(v)
	var i := _file.find(v)
	if i >= 0:
		_file[i] = null
	v.barre = -1.0
	v.etat = "part"
	v.aller(_maison())


func _guichet(i: int) -> Dictionary:
	var q: Dictionary = decors.accueil.postes[i]
	return {"p": q.p + Vector3(0, 0, 1.95), "regard": PI, "pose": "parle"}


func _client_paye(montant: float) -> void:
	for i in _file.size():
		var v = _file[i]
		if v and v.etat == "guichet" and not v.occupe():
			argent(v.position + Vector3(0, 1.9, 0), montant)
			_faire_partir(v)
			return
	argent(decors.accueil.postes[0].p + Vector3(0, 1.8, 1), montant)


func _vie_accueil(delta: float) -> void:
	for v in visiteurs:
		if v.etat == "part" and v.dehors:
			v.etat = "dehors"
	if not _ouvert() or Partie.d.minute > 20 * 60 + 30 or Partie.d.minute < 7 * 60 + 40:
		if Partie.d.minute > 20 * 60 + 30:
			for v in visiteurs:
				if v.etat in ["attend", "guichet"]:
					_faire_partir(v)
		return
	# Un guichet libre appelle quelqu'un qui attend
	for i in Partie.d.effectifs.accueil:
		if _file[i] == null and gens.has("accueil%d" % i) and not gens["accueil%d" % i].occupe():
			for v in visiteurs:
				if v.etat == "attend" and not v.occupe():
					_liberer(v)
					_file[i] = v
					v.etat = "guichet"
					v.aller(_guichet(i))
					break
	_prochain_visiteur -= delta * allure
	if _prochain_visiteur <= 0.0:
		var presents := 0
		for v in visiteurs:
			if v.etat in ["attend", "guichet"]:
				presents += 1
		_prochain_visiteur = randf_range(2.0, 4.5)
		if presents < 4 + int(Partie.d.reputation / 16.0):
			for v in visiteurs:
				if v.etat == "dehors":
					v.position = _maison().p
					v.etat = "attend"
					v.aller(_prendre_place(v, ["accueil"], true))
					break


# ---------------------------------------------------------------- La vie de bureau

func _vie_de_bureau(delta: float) -> void:
	if not _ouvert():
		return
	_flanerie -= delta * allure
	var en_balade := 0
	for k in gens:
		var p: Personnage = gens[k]
		if p.etat == "flane":
			en_balade += 1
			if not p.occupe():
				p.set_meta("reste", p.get_meta("reste", 0.0) - delta * allure)
				if p.get_meta("reste") <= 0.0:
					_envoyer(k, _poste(k))
	# Les stagiaires courent partout avec des dossiers
	for k in ["stagiaire1", "stagiaire2"]:
		var p: Personnage = gens.get(k)
		if p and p.etat == "" and not p.occupe() and randf() < delta * allure * 0.35:
			var s: Array = Donnees.SALLES.keys()
			_flaner(k, [s[randi() % s.size()]], true, 1.5)
	if _flanerie > 0.0 or en_balade > 6:
		return
	_flanerie = randf_range(1.5, 3.5)
	var cles := gens.keys()
	var k = cles[randi() % cles.size()]
	var p: Personnage = gens[k]
	if p.etat != "" or p.occupe() or p.dehors or typeof(k) == TYPE_STRING and (k.begins_with("accueil") or k == "directeur"):
		return
	if typeof(k) == TYPE_INT:
		var j = Partie.journaliste(k)
		if j == null or j.etat != "libre":
			return
	if typeof(k) == TYPE_STRING and k.begins_with("nettoyage"):
		var r: Rect2 = Decor.PLAN.values()[randi() % 8]   # une ronde de ménage
		p.set_meta("reste", 6.0)
		_envoyer(k, {"p": Vector3(randf_range(r.position.x + 1, r.end.x - 1), 0, randf_range(r.position.y + 1, r.end.y - 1)), "regard": randf() * TAU, "pose": "tape"}, "flane")
		return
	_flaner(k, [["pause"], ["couloir"], ["journalistes"], ["redaction"], ["pause"]][randi() % 5], randf() < 0.3, randf_range(4.0, 9.0))


func _flaner(k, salles: Array, porte: bool, duree: float) -> void:
	var p: Personnage = gens[k]
	var q := _prendre_place(p, salles).duplicate()
	q.porte = porte
	p.set_meta("reste", duree)
	_envoyer(k, q, "flane")


## Barres au-dessus des têtes : le vrai avancement quand il existe, sinon le travail en cours.
func _barres() -> void:
	var d: Dictionary = Partie.d
	for k in gens:
		var p: Personnage = gens[k]
		p.barre = -1.0
		if p.dehors or p.occupe() or p.etat == "flane":
			continue
		if typeof(k) == TYPE_INT:
			var j = Partie.journaliste(k)
			if j and j.etat == "pause":
				p.barre = j.energie / 100.0
			continue
		var i: int = hash(k) % 13
		if k.begins_with("accueil"):
			var n := int(k.right(1))
			if n < _file.size() and _file[n] and _file[n].etat == "guichet" and not _file[n].occupe():
				p.barre = fposmod(d.clients + n * 0.31, 1.0)
		elif k == "chef" or k.begins_with("redaction"):
			if not d.verif.is_empty():
				p.barre = clampf(float(Partie.temps() - d.verif.debut) / maxf(1, d.verif.fin - d.verif.debut), 0.0, 1.0)
		elif k == "presentateur" or k.begins_with("studio"):
			if _en_direct:
				for e in ["matin", "midi", "soir"]:
					var h: int = Donnees.EDITIONS[e].heure
					if d.minute >= h and d.minute <= h + Donnees.DUREE_JT:
						p.barre = float(d.minute - h) / Donnees.DUREE_JT
		elif k.begins_with("technique") or k.begins_with("reunion") or k.begins_with("pause") or k.begins_with("nettoyage"):
			p.barre = fposmod(_temps / 9.0 + i * 0.17, 1.0)


# ---------------------------------------------------------------- Chaque image

func _process(delta: float) -> void:
	if Partie.d.is_empty():
		allure = 1.0
		_ambiance(10.5)
		_rouler(delta)
		return
	var v: int = Partie.vitesse
	allure = 0.0 if v == 0 or Partie.en_attente else {1: 1.0, 2: 1.7, 4: 2.8}.get(v, 1.0)
	if allure > 0.0 and Partie.est_nuit():
		allure = 4.0
	_ambiance(Partie.d.minute / 60.0)
	if _antenne:
		_antenne.modulate = Color("ff5063") if _en_direct and fmod(Time.get_ticks_msec() / 1000.0, 1.0) < 0.7 else Color(1, 1, 1, 0.22)
	for b in billets:
		b.t += delta
	while billets.size() > 0 and billets[0].t > 2.2:
		billets.pop_front()
	if allure <= 0.0:
		return
	_temps += delta * allure
	_rouler(delta * allure)
	_vie_accueil(delta)
	_vie_de_bureau(delta)
	_barres()
	# Un journaliste arrivé à sa camionnette : elle démarre
	for k in gens:
		var p: Personnage = gens[k]
		if p.etat.begins_with("van") and p.dehors:
			_van_part(int(p.etat.right(1)))
			p.etat = "parti"


# ---------------------------------------------------------------- Lumière et temps qui passe

func _lumiere() -> void:
	_soleil = DirectionalLight3D.new()
	_soleil.basis = Basis.looking_at(Vector3(0.62, -1.0, -0.42).normalized())
	_soleil.shadow_enabled = true
	_soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_soleil.directional_shadow_max_distance = 130.0
	_soleil.shadow_bias = 0.08
	_soleil.shadow_blur = 1.2
	_soleil.shadow_opacity = 0.62
	add_child(_soleil)
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)


func _ambiance(h: float) -> void:
	# heure, couleur du soleil, force du soleil, couleur d'ambiance, force d'ambiance
	var clefs := [[0.0, Color("8fa2ff"), 0.10, Color("6f7fd0"), 0.42], [5.2, Color("93a0ff"), 0.12, Color("7a86cf"), 0.44], [6.6, Color("ffc48e"), 0.55, Color("c3b3cf"), 0.5],
		[8.5, Color("fff1d8"), 0.85, Color("dfe8ff"), 0.52], [13.0, Color("fffaf0"), 0.95, Color("e6ecff"), 0.55], [17.0, Color("ffe2b4"), 0.85, Color("e8dcea"), 0.52],
		[18.8, Color("ffa066"), 0.5, Color("b49ac6"), 0.46], [20.2, Color("8f9cff"), 0.14, Color("7a80c8"), 0.44], [24.0, Color("8fa2ff"), 0.10, Color("6f7fd0"), 0.42]]
	var a: Array = clefs[0]
	var b: Array = clefs[1]
	for i in clefs.size() - 1:
		if h >= clefs[i][0] and h <= clefs[i + 1][0]:
			a = clefs[i]
			b = clefs[i + 1]
	var t: float = (h - a[0]) / maxf(b[0] - a[0], 0.001)
	_soleil.light_color = a[1].lerp(b[1], t)
	_env.ambient_light_color = a[3].lerp(b[3], t)
	var nuit := clampf(maxf((6.6 - h) / 1.4, (h - 18.2) / 1.6), 0.0, 1.0)
	var soleil := lerpf(a[2], b[2], t)
	var ciel := lerpf(a[4], b[4], t)
	if _ombres:
		# Avec les ombres (Godot 4.2 et plus), le soleil est dessiné dans une deuxième passe :
		# on répartit la même lumière totale entre les deux passes.
		var total := pow(ciel + soleil * 0.79, 0.4545)
		var part := lerpf(0.60, 0.82, nuit)
		ciel = pow(total * part, 2.2)
		soleil = pow(total * (1.0 - part), 2.2) / 0.79
	_soleil.light_energy = soleil
	_env.ambient_light_energy = ciel
	_env.background_color = Color("86a873").lerp(Color("26345a"), nuit)
	# Lumières de l'immeuble : allumées le jour et le soir, éteintes après la descente
	var ouvert := h >= 6.7 and h < 22.5
	var chaud := Vector3(1.0, 0.93, 0.8)
	var froid := Vector3(0.8, 0.88, 1.0)
	for cle in _lueurs:
		var k := (lerpf(0.10, 1.0, nuit) if ouvert else 0.03)
		if cle == "accueil" and not ouvert:
			k = 0.16
		if cle == "studio" and _en_direct:
			k += 0.2
		var but: Vector3 = (froid if cle in ["studio", "technique"] else chaud) * k
		_lueurs[cle] = _lueurs[cle].lerp(but, 0.06)
		_matieres[cle].set_shader_parameter("lueur", _lueurs[cle])
	_lueur_couloir = _lueur_couloir.lerp(chaud * (lerpf(0.08, 0.8, nuit) if ouvert else 0.06), 0.06)
	_mat_couloir.set_shader_parameter("lueur", _lueur_couloir)
	_mat_dehors.set_shader_parameter("lueur", Vector3.ONE * 0.02)
	_mat_fenetres.set_shader_parameter("teinte", Color("6d8fb4").lerp(Color("ffd27a"), nuit))
	_halos.set_shader_parameter("force", nuit)


# ---------------------------------------------------------------- Dehors : pelouse, rue, parking, quartier

var _obstacles_dehors := []

const CODE_TEINTE := """shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec4 teinte : source_color = vec4(1.0);
void fragment() { ALBEDO = teinte.rgb; }"""
const CODE_HALO := """shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, blend_add;
uniform float force = 0.0;
void fragment() { ALBEDO = vec3(1.0, 0.78, 0.42) * COLOR.r * COLOR.r * force * 0.55; }"""


func _arbre(m: Maquette, x: float, z: float, s: float, r: RandomNumberGenerator) -> void:
	var p := Vector3(x, Decor.RUE, z)
	var c := Color("5c9a4a").lerp(Color("7fb050"), r.randf())
	m.cylindre(p, 0.2 * s, 0.13 * s, 1.7 * s, Color("7b5534"), 7)
	m.boule(p + Vector3(0, 2.6, 0) * s, Vector3(1.2, 1.05, 1.2) * s, c, 10, 7)
	m.boule(p + Vector3(0.7, 2.15, 0.35) * s, Vector3(0.75, 0.62, 0.7) * s, c.lightened(0.07), 9, 6)
	m.boule(p + Vector3(-0.6, 2.2, 0.4) * s, Vector3(0.7, 0.6, 0.7) * s, c.darkened(0.08), 9, 6)
	_obstacles_dehors.append(Rect2(x - 0.3, z - 0.3, 0.6, 0.6))


func _dehors() -> void:
	var m := Maquette.new()
	var f := Maquette.new()
	var halo := Maquette.new()
	var voile := Maquette.new()
	var r := RandomNumberGenerator.new()
	r.seed = 12
	var y := Decor.RUE
	m.boite(Vector3(20, y - 0.3, 10), Vector3(190, 0.5, 170), Color("8fb072"), 0.0, 1.0)
	for i in 90:   # touffes d'herbe
		var q := Vector3(r.randf_range(-40, 80), y - 0.04, r.randf_range(-40, 33))
		if q.x < -2 or q.z < -2 or q.x > 54:
			m.boule(q, Vector3(0.5, 0.08, 0.4) * r.randf_range(0.8, 2.2), Color("7da262").lerp(Color("a5c07f"), r.randf()), 7, 3, 0.0, 0.5)
	# Trottoirs autour de l'immeuble et sur la rue
	var tr := Color("cfc7b8")
	m.boite(Vector3(20, y - 0.02, 30.4), Vector3(190, 0.1, 5.0), tr, 0.0, 1.0)
	m.boite(Vector3(-1.4, y - 0.02, 13.4), Vector3(2.8, 0.1, 30), tr, 0.0, 1.0)
	m.boite(Vector3(20, y - 0.02, -1.4), Vector3(45, 0.1, 2.8), tr, 0.0, 1.0)
	for i in 80:
		m.boite(Vector3(-60 + i * 2.0, y + 0.032, 30.4), Vector3(0.03, 0.006, 4.9), tr.darkened(0.12))
	m.boite(Vector3(20, y - 0.02, 32.95), Vector3(190, 0.16, 0.2), tr.darkened(0.16))
	# Route à deux voies
	m.boite(Vector3(20, y - 0.06, 37.0), Vector3(190, 0.06, 8.0), Color("585d69"), 0.0, 1.0)
	for i in 46:
		m.boite(Vector3(-70 + i * 4.0, y - 0.028, 37.0), Vector3(2.0, 0.01, 0.16), Color("f3c74a"))
	m.boite(Vector3(20, y - 0.028, 33.4), Vector3(190, 0.01, 0.1), Color("eceae2"))
	m.boite(Vector3(20, y - 0.028, 40.6), Vector3(190, 0.01, 0.1), Color("eceae2"))
	for i in 7:   # passage piéton devant l'entrée
		m.boite(Vector3(28.0, y - 0.026, 33.9 + i * 1.03), Vector3(3.0, 0.012, 0.55), Color("f2f0ea"))
	m.boite(Vector3(20, y - 0.02, 43.0), Vector3(190, 0.12, 4.0), tr, 0.0, 1.0)
	# Parking à droite
	m.boite(Vector3(47.2, y - 0.03, 14.0), Vector3(13.6, 0.08, 30), Color("6b707c"), 0.0, 1.0)
	m.boite(Vector3(47.0, y + 0.0, 31.0), Vector3(5.0, 0.09, 5.0), Color("6b707c"), 0.0, 1.0)
	for i in 6:
		m.boite(Vector3(43.2, y + 0.014, 9.2 + i * 3.0), Vector3(4.6, 0.01, 0.12), Color("eceae2"))
		if i < 5:
			m.boite(Vector3(51.4, y + 0.014, 3.2 + i * 3.0), Vector3(4.6, 0.01, 0.12), Color("eceae2"))
	# Réverbères
	for q in [Vector2(-3.4, 32.2), Vector2(9.0, 32.2), Vector2(20.5, 32.2), Vector2(35.5, 32.2), Vector2(53.0, 32.2), Vector2(53.6, 18.0), Vector2(-3.2, 12.0)]:
		m.cylindre(Vector3(q.x, y, q.y), 0.1, 0.06, 4.0, Color("39404d"), 7)
		m.boite(Vector3(q.x + 0.4, y + 4.0, q.y), Vector3(1.0, 0.09, 0.12), Color("39404d"))
		m.boite(Vector3(q.x + 0.8, y + 3.94, q.y), Vector3(0.44, 0.1, 0.26), Color("e8e4d8"))
		_obstacles_dehors.append(Rect2(q.x - 0.2, q.y - 0.2, 0.4, 0.4))
		_halo(halo, Vector3(q.x + 0.8, y + 0.06, q.y), 3.6)
	_halo(halo, Vector3(28, y + 0.07, 30.6), 4.0)
	# Arbres et buissons
	for q in [[-6.0, 27.4, 1.0], [-6.4, 20.5, 1.2], [-5.6, 13.0, 1.05], [-6.8, 5.0, 1.25], [-5.5, -3.5, 1.1], [3.5, -5.6, 1.2], [11.0, -6.4, 1.0], [18.5, -5.4, 1.25], [27.0, -6.2, 1.1],
			[35.0, -5.6, 1.2], [43.5, -5.0, 1.0], [56.5, 3.0, 1.2], [57.2, 11.5, 1.0], [56.4, 20.0, 1.25], [57.0, 27.0, 1.05], [-12.0, 9.0, 1.4], [-13.5, 23.0, 1.2], [8.0, -12.0, 1.4], [30.0, -13.0, 1.3],
			[-1.0, 43.2, 1.0], [12.0, 43.4, 1.1], [38.0, 43.2, 1.05], [52.0, 43.4, 1.15]]:
		_arbre(m, q[0], q[1], q[2], r)
	for i in 9:
		for x in [2.0 + i * 2.4]:
			if x < 24.0:
				m.boule(Vector3(x, y + 0.1, 28.75), Vector3(0.75, 0.5, 0.34), Color("5f9a4d").lerp(Color("78ad58"), r.randf()), 9, 6, 0.0, 0.6)
				if i % 2 == 0:
					for k in 4:
						m.boule(Vector3(x - 0.4 + k * 0.26, y + 0.5, 28.95), Vector3(0.07, 0.07, 0.07), [Decor.ROUGE, Decor.OR, Decor.BLANC, Color("c93a86")][k], 6, 4)
	_obstacles_dehors.append(Rect2(1.0, 28.2, 23.0, 1.0))
	# Totem de la chaîne, kiosque, bancs
	m.boite(Vector3(34.6, y + 1.5, 29.4), Vector3(2.6, 3.0, 0.4), Color("111826"))
	m.boite(Vector3(34.6, y + 0.12, 29.4), Vector3(3.0, 0.24, 0.8), Color("cfc7b8"))
	m.boite(Vector3(34.6, y + 2.95, 29.4), Vector3(2.7, 0.12, 0.5), Decor.ROUGE)
	_obstacles_dehors.append(Rect2(33.1, 29.0, 3.0, 0.9))
	var t1 := _texte("EMPIRE\nPRESSE", 150, Decor.OR, 0.0062)
	t1.line_spacing = -30
	t1.position = Vector3(34.6, y + 1.75, 29.62)
	add_child(t1)
	var t2 := _texte("TÉLÉ ET JOURNAL", 60, Color.WHITE, 0.0056)
	t2.position = Vector3(34.6, y + 0.62, 29.62)
	add_child(t2)
	m.boite(Vector3(15.6, y + 1.15, 30.6), Vector3(2.4, 2.3, 1.6), Color("2f6d5a"))
	m.boite(Vector3(15.6, y + 2.42, 30.75), Vector3(2.9, 0.2, 2.2), Color("e8b04a"))
	m.boite(Vector3(15.6, y + 0.95, 31.5), Vector3(2.1, 0.1, 0.5), Decor.BOIS)
	for i in 5:
		m.boite(Vector3(14.8 + i * 0.4, y + 1.04, 31.5), Vector3(0.3, 0.06, 0.36), [Decor.BLANC, Color("dfe6ee"), Color("f0dcae")][i % 3])
		m.boite(Vector3(14.8 + i * 0.4, y + 1.66, 31.42), Vector3(0.32, 0.46, 0.03), [Decor.ROUGE, Decor.BLEU, Decor.OR, Decor.BLANC, Color("c93a86")][i])
	_obstacles_dehors.append(Rect2(14.2, 29.7, 2.8, 2.2))
	for x in [5.0, 39.0]:
		m.boite(Vector3(x, y + 0.45, 29.7), Vector3(2.0, 0.08, 0.5), Decor.BOIS)
		m.boite(Vector3(x, y + 0.75, 29.46), Vector3(2.0, 0.36, 0.06), Decor.BOIS)
		for dx in [-0.8, 0.8]:
			m.boite(Vector3(x + dx, y + 0.22, 29.7), Vector3(0.08, 0.44, 0.44), Decor.NOIR)
		_obstacles_dehors.append(Rect2(x - 1.1, 29.3, 2.2, 0.8))
	# Antenne satellite au bord du parking
	m.cylindre(Vector3(49.5, y, 0.4), 0.7, 0.5, 0.8, Color("8b93a1"), 12)
	m.cylindre(Vector3(49.5, y + 0.8, 0.4), 0.12, 0.12, 0.9, Decor.NOIR, 8)
	m.cylindre(Vector3(49.5, y + 1.7, 0.4), 0.15, 1.7, 0.6, Color("eef1f5"), 24, Basis(Vector3(1, 0, -1).normalized(), 0.7))
	_obstacles_dehors.append(Rect2(48.4, -0.8, 2.4, 2.4))
	for i in 9:
		m.cylindre(Vector3(45.0, y + i * 0.8, -1.0), 0.17 - i * 0.012, 0.16 - i * 0.012, 0.8, Decor.ROUGE if i % 2 == 0 else Decor.BLANC, 7)
	m.boule(Vector3(45.0, y + 7.3, -1.0), Vector3(0.14, 0.14, 0.14), Color("ff4a4a"), 8, 6)
	# Le quartier autour : des immeubles bas
	var tons := [Color("d9b99a"), Color("c9c2b4"), Color("b8c4cf"), Color("d8c9a4"), Color("c7a59a"), Color("aebfae")]
	for q in [[-28, 34 - 42, 14, 12, 6.0], [-28, 8, 13, 13, 4.5], [-28, 24, 14, 12, 7.0], [-10, -24, 15, 12, 5.0], [8, -25, 14, 12, 7.5], [26, -24, 15, 12, 5.5], [44, -22, 14, 12, 8.0],
			[72, -8, 14, 13, 6.5], [72, 9, 13, 14, 4.6], [72, 25, 13, 11, 7.0], [-24, 54, 15, 13, 3.0], [-5, 54, 16, 13, 2.2], [15, 54, 15, 13, 3.2], [35, 54, 17, 13, 2.0], [56, 54, 16, 13, 3.0]]:
		var c: Color = tons[r.randi() % tons.size()]
		var cx: float = q[0]
		var cz: float = q[1]
		var h: float = q[4]
		m.boite(Vector3(cx, y + h / 2, cz), Vector3(q[2], h, q[3]), c, 0.0, 0.88)
		m.boite(Vector3(cx, y + h + 0.05, cz), Vector3(q[2] - 0.6, 0.12, q[3] - 0.6), c.darkened(0.22), 0.0, 1.0)
		for k in [[0, -1], [0, 1], [-1, 0], [1, 0]]:
			m.boite(Vector3(cx + k[0] * (q[2] / 2.0 - 0.15), y + h + 0.25, cz + k[1] * (q[3] / 2.0 - 0.15)), Vector3(q[2] if k[0] == 0 else 0.3, 0.5, q[3] if k[1] == 0 else 0.3), c.lightened(0.12), 0.0, 1.0)
		m.boite(Vector3(cx + r.randf_range(-3, 3), y + h + 0.7, cz + r.randf_range(-3, 3)), Vector3(2.2, 1.2, 1.6), Color("a8afb9"))
		m.cylindre(Vector3(cx + r.randf_range(-4, 4), y + h, cz + r.randf_range(-4, 4)), 0.8, 0.8, 1.4, Color("8c9099"), 12)
		var fy := 1.4
		while fy < h - 0.6:
			var fx: float = -q[2] / 2.0 + 1.2
			while fx < q[2] / 2.0 - 0.6:
				if r.randf() < 0.75:
					f.boite(Vector3(cx + fx, y + fy, cz + q[3] / 2.0 + 0.02), Vector3(0.9, 1.0, 0.04), Color.WHITE)
				fx += 1.9
			var fz: float = -q[3] / 2.0 + 1.2
			while fz < q[3] / 2.0 - 0.6:
				if r.randf() < 0.75:
					f.boite(Vector3(cx + q[2] / 2.0 + 0.02, y + fy, cz + fz), Vector3(0.04, 1.0, 0.9), Color.WHITE)
				fz += 1.9
			fy += 2.0
	_mat_dehors = Maquette.matiere()
	m.poser(self, _mat_dehors)
	_mat_fenetres = Maquette.matiere(CODE_TEINTE)
	f.poser(self, _mat_fenetres, false)
	_halos = Maquette.matiere(CODE_HALO)
	halo.poser(self, _halos, false)
	# Ombre au pied de l'immeuble
	voile.quad(Vector3(40.1, y + 0.05, 0.4), Vector3(41.0, y + 0.05, 0.4), Vector3(41.0, y + 0.05, 28.2), Vector3(40.1, y + 0.05, 28.2), Color(0.05, 0.05, 0.12, 0.22))
	voile.quad(Vector3(0.2, y + 0.05, 28.1), Vector3(26, y + 0.05, 28.1), Vector3(26, y + 0.05, 28.6), Vector3(0.2, y + 0.05, 28.6), Color(0.05, 0.05, 0.12, 0.2))
	voile.poser(self, Maquette.matiere(Maquette.CODE_VOILE), false)
	# Voitures garées et voitures qui roulent
	for q in [[51.4, 4.7, "e4572e"], [51.4, 7.7, "f2f2f2"], [51.4, 13.7, "2e86ab"], [43.4, 22.7, "8d99ae"]]:
		var n := Node3D.new()
		n.position = Vector3(q[0], y, q[1])
		n.rotation.y = PI if q[0] > 47 else 0.0
		_voiture(n, Color(q[2]))
		add_child(n)
		_obstacles_dehors.append(Rect2(q[0] - 2.0, q[1] - 0.9, 4.0, 1.8))
	for q in [[-20.0, 38.9, 6.2, "e4572e"], [14.0, 38.9, 6.2, "f2f2f2"], [44.0, 38.9, 6.2, "5d9c59"], [60.0, 35.1, -5.4, "2e86ab"], [22.0, 35.1, -5.4, "f2b134"]]:
		var n := Node3D.new()
		n.position = Vector3(q[0], y, q[1])
		n.rotation.y = 0.0 if q[2] > 0 else PI
		_voiture(n, Color(q[3]))
		add_child(n)
		_voitures.append({"n": n, "v": q[2]})
	# Camionnettes de reportage
	for i in 3:
		var n := Node3D.new()
		var p := Vector3(43.4, y, 10.7 + i * 3.0)
		n.position = p
		_camionnette(n)
		add_child(n)
		_vans.append({"n": n, "p": p, "tween": null})
		_obstacles_dehors.append(Rect2(p.x - 1.2, p.z - 0.9, 3.4, 1.8))
	_camion = Node3D.new()
	_camion.position = Vector3(-60, y, 35.1)
	_camion.visible = false
	var c := Maquette.new()
	c.boite(Vector3(-0.8, 1.5, 0), Vector3(4.2, 2.2, 2.0), Decor.BLANC)
	c.boite(Vector3(2.1, 1.1, 0), Vector3(1.5, 1.4, 1.9), Decor.ROUGE)
	c.boite(Vector3(2.4, 1.5, 0), Vector3(0.96, 0.6, 1.94), Color("35465e"))
	_roues(c, [-1.9, 2.0], 1.0)
	c.poser(_camion, _mat_dehors)
	var t := _texte("LE JOURNAL", 110, Decor.ROUGE, 0.0085)
	t.position = Vector3(-0.8, 1.55, 1.02)
	_camion.add_child(t)
	add_child(_camion)


func _halo(m: Maquette, p: Vector3, r: float) -> void:
	for i in 20:
		var a := TAU * i / 20.0
		var b := TAU * (i + 1) / 20.0
		m._tri(p, p + Vector3(cos(b) * r, 0, sin(b) * r), p + Vector3(cos(a) * r, 0, sin(a) * r), Vector3.UP, Vector3.UP, Vector3.UP, Color.WHITE, Color.BLACK, Color.BLACK)


func _roues(m: Maquette, xs: Array, z: float) -> void:
	for x in xs:
		for c in [-1, 1]:
			m.cylindre(Vector3(x, 0.33, z * c - 0.1), 0.33, 0.33, 0.2, Color("1b1d22"), 12, Basis(Vector3.RIGHT, PI / 2))
			m.cylindre(Vector3(x, 0.33, z * c - 0.115), 0.17, 0.17, 0.23, Color("c9ced6"), 8, Basis(Vector3.RIGHT, PI / 2))


func _voiture(n: Node3D, col: Color) -> void:
	var m := Maquette.new()
	m.boite(Vector3(0, 0.6, 0), Vector3(3.7, 0.55, 1.6), col)
	m.boite(Vector3(-0.2, 1.08, 0), Vector3(2.0, 0.5, 1.4), Color("35465e"))
	m.boite(Vector3(-0.2, 1.36, 0), Vector3(1.8, 0.09, 1.34), col)
	m.boite(Vector3(1.86, 0.66, 0), Vector3(0.05, 0.16, 1.3), Color("fff2c2"))
	m.boite(Vector3(-1.86, 0.66, 0), Vector3(0.05, 0.16, 1.3), Color("b3202e"))
	_roues(m, [-1.15, 1.15], 0.76)
	m.poser(n, _mat_dehors)


func _camionnette(n: Node3D) -> void:
	var m := Maquette.new()
	m.boite(Vector3(-0.3, 1.1, 0), Vector3(3.4, 1.5, 1.7), Color("f4f5f7"))
	m.boite(Vector3(1.7, 0.8, 0), Vector3(0.9, 0.9, 1.66), Color("f4f5f7"))
	m.boite(Vector3(1.42, 1.45, 0), Vector3(0.12, 0.62, 1.5), Color("35465e"))
	m.boite(Vector3(0.6, 1.4, 0), Vector3(1.0, 0.5, 1.74), Color("35465e"))
	m.boite(Vector3(-0.3, 0.72, 0), Vector3(3.42, 0.22, 1.74), Decor.ROUGE)
	m.cylindre(Vector3(-1.0, 1.85, 0), 0.05, 0.05, 0.34, Decor.NOIR, 6)
	m.cylindre(Vector3(-1.0, 2.15, 0), 0.08, 0.55, 0.22, Color("e3e8ee"), 16, Basis(Vector3(1, 0, -1).normalized(), 0.6))
	_roues(m, [-1.2, 1.5], 0.8)
	m.poser(n, _mat_dehors)
	var t := _texte("EMPIRE TV", 80, Color("111826"), 0.0062)
	t.position = Vector3(-0.8, 1.35, 0.9)
	n.add_child(t)


func _rouler(delta: float) -> void:
	for v in _voitures:
		v.n.position.x += v.v * delta
		if absf(v.n.position.x - 20.0) > 62.0:
			v.n.position.x = 20.0 - signf(v.v) * 62.0
			v.n.visible = Partie.d.is_empty() or not Partie.est_nuit() or randf() < 0.4
	if _camion_t >= 0.0:
		_camion_t += delta
		_camion.visible = true
		_camion.position.x = lerpf(-46.0, 20.0, smoothstep(0.0, 3.0, _camion_t)) if _camion_t < 6.0 else lerpf(20.0, 84.0, smoothstep(6.0, 9.0, _camion_t))
		if _camion_t > 9.1:
			_camion_t = -1.0
			_camion.visible = false


func _van_part(i: int) -> void:
	var v: Dictionary = _vans[i]
	if v.tween:
		v.tween.kill()
	var n: Node3D = v.n
	var t := create_tween()
	v.tween = t
	t.tween_property(n, "position", Vector3(47.0, n.position.y, v.p.z), 0.7)
	t.parallel().tween_property(n, "rotation:y", -PI / 2, 0.8)
	t.tween_property(n, "position", Vector3(47.0, n.position.y, 35.0), 1.6)
	t.parallel().tween_property(n, "rotation:y", 0.0, 0.5).set_delay(1.3)
	t.tween_property(n, "position", Vector3(84.0, n.position.y, 38.9), 1.8)
	t.tween_callback(n.hide)


func _van_rentre(i: int) -> void:
	var v: Dictionary = _vans[i]
	if v.tween:
		v.tween.kill()
	var n: Node3D = v.n
	n.show()
	n.position = v.p
	n.rotation.y = 0.0


# ---------------------------------------------------------------- Divers

func _confettis(cle: String) -> void:
	var r: Rect2 = Decor.PLAN[cle]
	var p := CPUParticles3D.new()
	p.position = Vector3(r.get_center().x, 4.0, r.get_center().y)
	p.one_shot = true
	p.amount = 90
	p.lifetime = 2.0
	p.explosiveness = 0.9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(r.size.x * 0.4, 0.4, r.size.y * 0.4)
	p.gravity = Vector3(0, -2.6, 0)
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.8
	var q := BoxMesh.new()
	q.size = Vector3(0.2, 0.2, 0.03)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	q.material = mat
	p.mesh = q
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.33, 0.66, 1.0])
	g.colors = PackedColorArray([Decor.ROUGE, Decor.OR, Color("2e86ab"), Decor.VERT])
	p.color_initial_ramp = g
	p.emitting = true
	add_child(p)
	get_tree().create_timer(2.5).timeout.connect(p.queue_free)


## Quelle salle se trouve sous ce point de l'écran ? "" si aucune.
func salle_sous(camera: Camera3D, ecran: Vector2) -> String:
	var a := camera.project_ray_origin(ecran)
	var v := camera.project_ray_normal(ecran)
	if absf(v.y) < 0.001:
		return ""
	var p := a + v * ((0.4 - a.y) / v.y)
	var s := _piece(p)
	return s if Donnees.SALLES.has(s) else ""
