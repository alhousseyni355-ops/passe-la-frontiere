class_name Monde
extends Node3D
## Le monde en 3D : l'immeuble, les meubles et l'équipe. Il ne décide de rien : il regarde Partie (les règles) et le montre.
## À côté : public.gd (visiteurs et spectateurs), garage.gd (véhicules), ecrans.gd (écrans, papier, cassettes),
## ombres.gd (ombres au sol), quartier.gd (la ville).

const K := 1.2                                     # gens et meubles un peu agrandis, pour bien les voir sur un téléphone
const PAS := 0.25                                  # taille d'une case pour trouver les chemins
const REGION := Rect2i(-48, -14, 348, 212)         # zone où l'on peut marcher (en cases)
const MARGE_MUR := 0.30                            # espace gardé autour des murs et des meubles
const MARGE_MEUBLE := 0.24
const PASSANTS := 8
const RUE := -0.1                                  # hauteur du sol dehors
const OMBRES_MAX := 130                            # ronds d'ombre sous les pieds

var gens := {}                 # id d'employé -> Personnage
var passants: Array[Personnage] = []
var allure := 1.0              # toujours 1 dans le jeu (plus vite seulement pour les essais)
var billets := []              # argent qui s'envole : {p, texte, t, couleur}
var en_direct := {"studio": false, "emissions": false, "quiz": false}      # une émission est en train d'être filmée ici
var moment := ""               # pendant le journal : "jt", "interview" ou "meteo"
var imprimeur_present := false
var batiment: Batiment
var quartier: Quartier
var public: Public
var garage: Garage
var ecrans: Ecrans
var camera: CameraJeu
var apercu := ""               # salle dont on montre les places vides
var choisi := ""               # place choisie dans le menu
var _meubles := {}             # id de place -> MeshInstance3D
var _matieres := {}            # salle -> matière des meubles
var _lueurs := {}
var _spots := {}               # studio -> projecteurs du direct : [x, z, rayon, force]
var _grille: AStarGrid2D
var _prises := {}              # siège -> personnage
var _fantomes := {}
var _mat_fantome: ShaderMaterial
var _mat_choisi: ShaderMaterial
var _cadre: MeshInstance3D
var _flanerie := 3.0
var _temps := 0.0
var _lent := 0.0
var _soleil: DirectionalLight3D
var _env: Environment
var _faisceaux := {}           # studio -> cônes de lumière
var _repas := {}               # table -> [petit déjeuner, repas de midi et du soir]
var _fondus := {}              # salle -> tous ses meubles réunis en un seul objet (bien plus léger à dessiner)
var _apparait := {}            # meubles qui viennent d'être achetés, encore dessinés à part
var _fumees := {}              # meuble en panne -> fumée
var _outils := {}              # technicien au travail -> étincelles
var _allumees := {}            # salles où quelqu'un travaille la nuit
var _foule: Array[Personnage] = []
var _voisins := {}             # mètre carré -> ceux qui s'y trouvent
var _ombres: Ombres
var _ombres_ville: Ombres
var _pieds: MultiMesh          # les ronds d'ombre sous les gens
var _grille_vieille := false
var _ombres_vieilles := 0.0


func _ready() -> void:
	_lumiere()
	for cle in Donnees.PIECES:
		_matieres[cle] = Objets.matiere()
		_lueurs[cle] = Vector3.ONE * 0.2
	_lueurs["couloir"] = Vector3.ONE * 0.2
	_lueurs[""] = Vector3.ONE * 0.03
	_ombres = Ombres.new()
	add_child(_ombres)
	_ombres.preparer(Rect2(-1, -1, 67, 47), 20.0)
	_ombres_ville = Ombres.new()
	add_child(_ombres_ville)
	_ombres_ville.preparer(Rect2(-50, -40, 150, 110), 9.0, Vector2(0.16, 0.6))
	for cle in _matieres:
		_ombres.donner(_matieres[cle])
	_mat_fantome = Maquette.matiere(Objets.CODE_FANTOME)
	_mat_choisi = Maquette.matiere(Objets.CODE_FANTOME)
	ecrans = Ecrans.new(self)
	add_child(ecrans)
	garage = Garage.new(self)
	add_child(garage)
	public = Public.new(self)
	add_child(public)
	var o := MultiMeshInstance3D.new()
	_pieds = MultiMesh.new()
	_pieds.transform_format = MultiMesh.TRANSFORM_3D
	_pieds.use_colors = true
	var q := PlaneMesh.new()
	q.size = Vector2(0.92, 0.92)
	_pieds.mesh = q
	_pieds.instance_count = OMBRES_MAX
	for i in OMBRES_MAX:
		_pieds.set_instance_color(i, Color.WHITE)
		_pieds.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -5, 0)))
	o.multimesh = _pieds
	o.material_override = Maquette.matiere(Effets.CODE_OMBRE)
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.custom_aabb = AABB(Vector3(-60, -3, -40), Vector3(180, 10, 120))
	add_child(o)
	_batir()
	Partie.evenement.connect(_sur_evenement)
	Partie.pret = _pret


## Construit l'immeuble et la ville du plan en cours.
func _batir() -> void:
	if batiment:
		batiment.queue_free()
		quartier.queue_free()
	batiment = Batiment.new()
	add_child(batiment)
	batiment.construire()
	quartier = Quartier.new()
	add_child(quartier)
	quartier.construire()
	for cle in batiment.matieres:
		for m in batiment.matieres[cle]:
			_ombres.donner(m)
	for m in quartier.matieres_sol():
		_ombres_ville.donner(m)
	_ombres_ville.cuire(quartier.ombres(), RUE)


# ---------------------------------------------------------------- Places et meubles

static func lieu(id: String) -> Array:       # [position, angle en degrés]
	var p := Partie.place(id)
	var z: Rect2 = Donnees.SALLES[id.get_slice(":", 0)].zone
	return [Vector3(z.position.x + p[1], RUE if id.begins_with("parking") else 0.0, z.position.y + p[2]), float(p[3])]


static func objet(id: String, niveau: int) -> String:
	return "%s_%d" % [Donnees.modele(Partie.place(id)[0], id.get_slice(":", 0)), niveau]


static func genre(id: String) -> String:
	var m: String = Partie.place(id)[0]
	return Donnees.MEUBLES[m].get("modele", m)


## Point mesuré depuis un meuble -> point de la carte.
static func point(id: String, v: Vector3, angle := 0.0) -> Dictionary:
	var l := lieu(id)
	return {"p": l[0] + Basis(Vector3.UP, deg_to_rad(l[1])) * v * K, "regard": deg_to_rad(l[1] + angle)}


static func _repere(id: String, q: Array) -> Dictionary:
	var r := point(id, Vector3(q[0], q[1], q[2]), q[3])
	r.clip = q[4]
	return r


## Les places assises d'un meuble (visiteurs, pause, réunion, public, invités).
static func sieges(id: String) -> Array:
	return Objets.reperes(objet(id, Partie.niveau(id)), "p").map(func(q): return Monde._repere(id, q))


## Toutes les places de ces meubles dans une salle.
func sieges_de(cle: String, noms: Array) -> Array:
	var l := []
	for id in Partie.d.meubles:
		if id.begins_with(cle + ":") and Partie.place(id)[0] in noms:
			l.append_array(sieges(id))
	return l


## Où travaille cet employé ? (siège du bureau, derrière la caméra, sur le plateau…)
static func poste_de(e: Dictionary) -> Dictionary:
	var w := Objets.reperes(objet(e.poste, maxi(1, Partie.niveau(e.poste))), "w")
	if w.is_empty():
		var q := point(e.poste, Vector3(0, 0, 0.9), 180.0)
		q.clip = "debout"
		return q
	return _repere(e.poste, w[mini(int(e.get("rang", 0)), w.size() - 1)])


## Place prise au sol par un meuble, pour que les gens le contournent.
static func emprise(id: String) -> Array:
	var nom := objet(id, maxi(Partie.niveau(id), 1))
	var l := Objets.reperes(nom, "s")
	var o := lieu(id)
	if genre(id) == "deco":           # la décoration est mesurée en mètres depuis le coin de la salle
		return l.map(func(q): return Rect2(o[0].x + q[0], o[0].z + q[1], q[2], q[3]))
	if l.is_empty():
		var b := Objets.boite(nom)
		l = [[b.position.x, b.position.z, b.size.x, b.size.z]]
	var a := deg_to_rad(o[1])
	var r := []
	for q in l:
		var c: Vector3 = o[0] + Basis(Vector3.UP, a) * Vector3(q[0] + q[2] / 2.0, 0, q[1] + q[3] / 2.0) * K
		var t := Vector2(absf(cos(a)) * q[2] + absf(sin(a)) * q[3], absf(sin(a)) * q[2] + absf(cos(a)) * q[3]) * K
		r.append(Rect2(Vector2(c.x, c.z) - t / 2.0, t))
	return r


func _poser(id: String) -> MeshInstance3D:
	if _meubles.has(id):
		_meubles[id].queue_free()
	var l := lieu(id)
	var cle := id.get_slice(":", 0)
	var o := Objets.poser(objet(id, Partie.niveau(id)), self, _matieres[cle], l[0], l[1], true, K)
	_meubles[id] = o
	if genre(id) in ["camionnette", "camion"]:
		var b := Objets.boite(objet(id, Partie.niveau(id)))
		Effets.ombre(o, b.size.x + 0.5, b.size.z + 0.5)
	ecrans.poser(id, o)
	return o


## Ce meuble ne bouge jamais : on peut le dessiner avec les autres.
static func _immobile(id: String) -> bool:
	return genre(id) not in ["camera", "camionnette", "camion"]


## Réunit les meubles d'une salle en un seul objet.
func _fondre(cle: String) -> void:
	if _fondus.has(cle):
		_fondus[cle].queue_free()
		_fondus.erase(cle)
	var st := SurfaceTool.new()
	var n := 0
	for id in _meubles:
		if id.get_slice(":", 0) == cle and _immobile(id) and not _apparait.has(id):
			var o: MeshInstance3D = _meubles[id]
			var l := lieu(id)
			st.append_from(o.mesh, 0, Transform3D(Basis(Vector3.UP, deg_to_rad(l[1])).scaled(Vector3.ONE * K), l[0]))
			o.layers = 0                       # il n'est plus dessiné seul (mais ses écrans le restent)
			n += 1
	if n > 0:
		var tout := MeshInstance3D.new()
		tout.mesh = st.commit()
		tout.material_override = _matieres[cle]
		tout.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(tout)
		_fondus[cle] = tout


## Les ombres de l'immeuble sont photographiées une seule fois, et refaites après un achat.
func _cuire() -> void:
	var l := [[batiment.murs().mesh, Transform3D()]]
	for cle in _fondus:
		if cle != "parking":
			l.append([_fondus[cle].mesh, Transform3D()])
	for id in _meubles:
		if genre(id) == "camera":
			l.append([_meubles[id].mesh, Transform3D(Basis(Vector3.UP, deg_to_rad(lieu(id)[1])).scaled(Vector3.ONE * K), lieu(id)[0])])
	for cle in Ecrans.CASIERS:
		l.append([Objets.maille("fixe_casier"), Ecrans.casier(cle)])
	_ombres.cuire(l)


# ---------------------------------------------------------------- Chemins

func _case(p: Vector3) -> Vector2i:
	return Vector2i(int(floor(p.x / PAS)), int(floor(p.z / PAS)))


func refaire_grille() -> void:
	_grille_vieille = false
	_grille = AStarGrid2D.new()
	_grille.region = REGION
	_grille.cell_size = Vector2(PAS, PAS)
	_grille.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grille.update()
	var tous: Array = batiment.obstacles.duplicate()
	tous.append_array(quartier.obstacles)
	var pile: Vector3 = Donnees.plan.pile
	tous.append(Rect2(pile.x - 0.66, pile.z - 0.58, 1.32, 1.16))
	var quai: Array = Donnees.plan.portes[1]          # le quai est réservé aux chauffeurs : tous les autres passent par l'accueil
	tous.append(Rect2(quai[0] - 0.1, quai[1] - quai[3] / 2.0, 0.2, quai[3]))
	for cle in Ecrans.CASIERS:
		var t := Ecrans.casier(cle)
		var c := t * Vector3(0, 0, 0)
		var s: Vector3 = (t.basis * Vector3(0.55, 0, 0.2)).abs()
		tous.append(Rect2(c.x - s.x, c.z - s.z, s.x * 2.0, s.z * 2.0))
	for id in Partie.d.get("meubles", {}):
		if genre(id) not in ["tapis", "tele"]:
			tous.append_array(emprise(id))
	for r in tous:
		# Les murs sont fins : on garde un peu plus d'espace autour pour ne jamais les traverser
		var mx := MARGE_MUR if r.size.x < 0.35 else MARGE_MEUBLE
		var mz := MARGE_MUR if r.size.y < 0.35 else MARGE_MEUBLE
		for x in range(int(ceil((r.position.x - mx) / PAS - 0.5)), int(floor((r.end.x + mx) / PAS - 0.5)) + 1):
			for z in range(int(ceil((r.position.y - mz) / PAS - 0.5)), int(floor((r.end.y + mz) / PAS - 0.5)) + 1):
				if _grille.is_in_boundsv(Vector2i(x, z)):
					_grille.set_point_solid(Vector2i(x, z), true)


func libre(c: Vector2i) -> bool:
	return _grille.is_in_boundsv(c) and not _grille.is_point_solid(c)


func _case_libre(p: Vector3, vers: Vector3) -> Vector2i:
	var c := _case(p)
	if libre(c):
		return c
	var ici := Batiment.salle_en(p.x, p.z)
	for r in [9, 18]:           # la case libre la plus proche, en restant dans la même pièce
		var mieux := c
		var note := 1e9
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var q := c + Vector2i(dx, dz)
				var w := Vector3((q.x + 0.5) * PAS, 0, (q.y + 0.5) * PAS)
				if libre(q) and Batiment.salle_en(w.x, w.z) == ici:
					var n := Vector2(dx, dz).length() + 0.02 * w.distance_to(vers)
					if n < note:
						note = n
						mieux = q
		if mieux != c:
			return mieux
	return c


## Un recoin d'où l'on ne peut pas sortir : personne n'ira plus. Renvoie faux si c'est un vrai passage.
func _boucher(c: Vector2i) -> bool:
	if not libre(c):
		return false
	var vus := {c: true}
	var l := [c]
	while l.size() > 0:
		var q: Vector2i = l.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var w: Vector2i = q + d
			if libre(w) and not vus.has(w):
				vus[w] = true
				l.append(w)
		if vus.size() > 600:
			return false
	for q in vus:
		_grille.set_point_solid(q, true)
	return true


## Liste des points à suivre pour aller de "a" à "b" sans traverser les murs ni les meubles.
func chemin(a: Vector3, b: Vector3) -> PackedVector3Array:
	if _grille_vieille:
		refaire_grille()
	var pts := PackedVector3Array()
	var ids := _grille.get_id_path(_case_libre(a, b), _case_libre(b, a))
	for i in 8:                  # pas de route : l'une des deux cases est dans un recoin fermé, entre un meuble et un mur
		if ids.size() > 0 or not (_boucher(_case_libre(b, a)) or _boucher(_case_libre(a, b))):
			break
		ids = _grille.get_id_path(_case_libre(a, b), _case_libre(b, a))
	if ids.size() > 0:
		var i := 0
		while i < ids.size() - 1:
			var j := mini(i + 48, ids.size() - 1)
			while j > i + 1 and not _vue_libre(ids[i], ids[j]):
				j -= 1
			i = j
			pts.append(Vector3((ids[i].x + 0.5) * PAS, 0, (ids[i].y + 0.5) * PAS))
		if pts.size() > 0 and not _ligne_libre(a, pts[0]):     # on sort d'abord de derrière le meuble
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
	var n := maxi(absi(b.x - a.x), absi(b.y - a.y)) * 5
	for i in range(1, n):
		var q := Vector2(a) + Vector2(0.5, 0.5) + Vector2(b - a) * float(i) / n
		if _grille.is_point_solid(Vector2i(int(floor(q.x)), int(floor(q.y)))):
			return false
	return true


func hauteur(x: float, z: float) -> float:
	return 0.0 if Batiment.dedans(x, z) else RUE + Quartier.marches(x, z)


## Deux personnes ne se traversent pas : celle qui marche s'écarte un peu sur sa droite.
func ecarter(p: Personnage, delta: float) -> void:
	var sens := Vector3(sin(p._regard), 0, cos(p._regard))
	var d := Vector3.ZERO
	var ici := Vector2i(int(floor(p.position.x)), int(floor(p.position.z)))
	for a in range(-1, 2):
		for b in range(-1, 2):
			for o in _voisins.get(ici + Vector2i(a, b), []):
				if o == p or not is_instance_valid(o) or not o.visible:
					continue
				var v: Vector3 = p.position - o.position
				v.y = 0.0
				var l := v.length()
				if l > 0.85 or l < 0.001:
					continue
				if v.dot(sens) < 0.15:           # il est devant, ou à côté
					d += Vector3(-sens.z, 0, sens.x) * (0.85 - l) * 1.5
				d += v / l * (0.85 - l)
	if d == Vector3.ZERO:
		return
	d = d.limit_length(0.9) * delta * allure * 3.2
	for e in [d, Vector3(d.x, 0, 0), Vector3(0, 0, d.z)]:
		if libre(_case(p.position + e)):
			p.position += e
			p.devie = true
			return


func doit_attendre(p: Personnage) -> bool:
	return garage.doit_attendre(p)


# ---------------------------------------------------------------- Installation

## Appelé quand une partie commence, se charge ou reprend : tout est remis en place d'un coup.
func installer() -> void:
	for k in gens:
		gens[k].queue_free()
	gens = {}
	for id in _meubles:
		_meubles[id].queue_free()
	_meubles = {}
	for k in _fumees:
		_fumees[k].queue_free()
	_fumees = {}
	for k in _outils:
		_outils[k].queue_free()
	_outils = {}
	for cle in _fondus:
		_fondus[cle].queue_free()
	_fondus = {}
	_prises = {}
	billets = []
	quartier.vider()
	ecrans.vider()
	_repas = {}
	_apparait = {}
	for id in Partie.d.meubles:
		_poser(id)
	for cle in Donnees.SALLES:
		_fondre(cle)
	ecrans.refaire_bandes()
	ecrans.ranger()
	garage.installer()
	refaire_grille()
	_direct()
	for id in Partie.d.pannes:
		_tomber_en_panne(id)
	for e in Partie.d.equipe:
		var p := _ajouter(e)
		_mettre_en_place(p, e)
	public.installer()
	if passants.is_empty():
		for i in PASSANTS:
			var v := Personnage.new().creer(self, {"look": i * 53 + 11, "femme": i % 2 == 1})
			add_child(v)
			passants.append(v)
	for i in passants.size():
		passants[i].placer({"p": Vector3(-30.0 + i * 14.0, RUE, 58.4 + 0.35 * (i % 3))})
	_faire_faisceaux()
	_cuire()
	montrer_places("", "")
	_lent = 0.0


## Place quelqu'un là où il doit être, selon ce qu'il fait dans la partie.
func _mettre_en_place(p: Personnage, e: Dictionary) -> void:
	match e.etat:
		"poste", "ecrit": p.placer(poste_de(e))
		"pause":
			p.placer(_place_pause(p))
			p.etat = "pause"
		"loge":
			p.placer(_place_loge(p))
			p.etat = "loge"
		"livre":
			p.placer(_chez_imprimeur(Partie.imprimante()))
			p.etat = "livre"
		"greve":
			p.placer(_piquet(e))
			p.etat = "greve"
		"cassette":
			p.placer(poste_de(e))
			p.etat = "cassette"
		"repare":
			p.placer(_pres_de(e.tache) if e.get("tache", "") != "" else poste_de(e))
			p.etat = "repare"
		"menage", "entretien":
			if e.get("tache", "") != "":
				p.placer(debout(e.tache) if e.etat == "menage" else _pres_de(e.tache))
				p.etat = e.etat
			else:
				p.placer(poste_de(e))
		_:
			p.placer(_maison())
			if e.etat == "terrain" and _meubles.has(e.van):
				_meubles[e.van].hide()
				garage._dehors[e.van] = true


func _ajouter(e: Dictionary) -> Personnage:
	var p := Personnage.new().creer(self, e)
	p.infos = e
	add_child(p)
	gens[e.id] = p
	return p


func _maison() -> Dictionary:
	var q: Array = Quartier.METROS[0 if randf() < 0.72 else 1]      # chacun repart en métro
	return {"p": Vector3(q[0] - 1.6 * q[1], RUE, 47.0 + randf_range(-0.4, 0.4)), "dehors": true}


func sortie_metro(cote := -1) -> Vector3:       # en haut des marches d'une bouche de métro
	var q: Array = Quartier.METROS[cote if cote >= 0 else (0 if randf() < 0.72 else 1)]
	return Vector3(q[0] - 1.4 * q[1], RUE - 2.2, 47.0 + randf_range(-0.4, 0.4))


# ---------------------------------------------------------------- Sièges et déplacements

func liberer(p: Personnage) -> void:
	for k in _prises.keys():
		if _prises[k] == p:
			_prises.erase(k)


## Réserve un siège libre parmi ces meubles. {} s'il n'y en a pas.
func siege(p: Personnage, noms: Array, salle := "") -> Dictionary:
	liberer(p)
	var l := []
	for id in Partie.d.meubles:
		if Partie.place(id)[0] in noms and (salle == "" or id.begins_with(salle + ":")):
			for q in sieges(id):
				if not _prises.has(q.p):
					l.append(q)
	if l.is_empty():
		return {}
	var q: Dictionary = l[randi() % l.size()]
	_prises[q.p] = p
	return q


func debout(cle: String) -> Dictionary:
	var z: Rect2 = Donnees.SALLES[cle].zone.grow(-1.6)
	if cle == "accueil":                   # pas devant le grand mur du logo
		z = z.grow_side(SIDE_TOP, -3.0)
	for i in 12:
		var p := Vector3(randf_range(z.position.x, z.end.x), 0, randf_range(z.position.y, z.end.y))
		if libre(_case(p)):
			return {"p": p, "regard": randf() * TAU, "clip": "attend"}
	return {"p": Vector3(z.get_center().x, 0, z.get_center().y), "regard": 0.0, "clip": "attend"}


func _place_pause(p: Personnage) -> Dictionary:
	var nuit: bool = p.infos.get("metier", "") == "imprimeur"      # les imprimeurs ont leur table de repos
	var q := siege(p, ["tablerepos"] if nuit else ["tablecafe"])
	if q.is_empty() and not nuit:
		q = siege(p, ["canape"], "pause")
	if q.is_empty():
		q = debout("imprimerie" if nuit else "pause")
		q.clip = "boit"
	if q.clip == "assis":
		q.clip = "boit_assis"
	return q


## Au maquillage, avant de passer à l'antenne.
func _place_loge(p: Personnage) -> Dictionary:
	var q := siege(p, ["coiffeuse"])
	if q.is_empty():
		q = siege(p, ["canape"], "loges")
	if q.is_empty():
		q = debout("loges")
		q.clip = "note"
	return q


## Devant la machine à qui le reporter donne son travail.
func _chez_imprimeur(vers: String) -> Dictionary:
	if vers == "":
		return debout("imprimerie")
	var q := _devant(vers, 0.75, 1.5)
	q.clip = "donne"
	return q


## Debout devant un meuble, face à lui.
func _devant(id: String, dx := 0.0, dz := 0.95) -> Dictionary:
	for v in [[dx, dz], [-dx, dz], [dx, dz + 0.35], [0.0, dz + 0.2], [-dx - 0.5, dz + 0.3], [dx + 0.6, dz + 0.3]]:
		var q := point(id, Vector3(v[0], 0, v[1]), 180.0)
		if libre(_case(q.p)):
			q.clip = "debout"
			return q
	var q := point(id, Vector3(dx, 0, dz + 0.3), 180.0)
	q.clip = "debout"
	return q


## À côté d'un appareil, pour l'entretenir ou le réparer.
func _pres_de(id: String) -> Dictionary:
	var b := Objets.boite(objet(id, maxi(1, Partie.niveau(id))))
	var x := b.size.x / 2.0 + 0.55
	var z := maxf(b.end.z, 0.3) + 0.55
	for v in [[Vector3(0, 0, z), 180.0], [Vector3(x * 0.5, 0, z), 180.0], [Vector3(-x * 0.5, 0, z), 180.0], [Vector3(x, 0, 0), -90.0], [Vector3(-x, 0, 0), 90.0], [Vector3(0, 0, z + 0.4), 180.0], [Vector3(0, 0, -z), 0.0]]:
		var q := point(id, v[0], v[1])
		if libre(_case(q.p)):
			q.clip = "charge"
			return q
	var q := point(id, Vector3(0, 0, z), 180.0)
	q.clip = "charge"
	return q


## Devant l'entrée, avec une pancarte.
func _piquet(e: Dictionary) -> Dictionary:
	var i: int = Partie.d.equipe.find(e)
	return {"p": Vector3(Donnees.plan.entree - 6.0 + (i % 11) * 1.2, RUE, 47.3 + int(i / 11.0) * 1.0), "regard": 0.25 - 0.05 * (i % 11), "clip": "proteste"}


func _envoyer(id: int, but: Dictionary, etat := "") -> void:
	if gens.has(id):
		var p: Personnage = gens[id]
		if etat not in ["flane", "pause", "loge"]:
			liberer(p)
		_ranger_outils(id)
		p.etat = etat
		p.aller(but)


func _au_poste(id: int, marche := "marche") -> void:
	var e = Partie.employe(id)
	if e != null and gens.has(id):
		var q := poste_de(e)
		q.marche = marche
		_envoyer(id, q)


func _plus_tard(s: float, f: Callable) -> void:
	var t := create_tween()
	t.tween_interval(s / maxf(allure, 0.5))
	t.tween_callback(f)


## Les règles demandent : ce studio est-il prêt ? "" si oui, sinon ce que l'on attend.
func _pret(cle: String) -> String:
	for e in Partie.d.equipe:
		if e.poste.begins_with(cle + ":") and e.etat == "poste" and gens.has(e.id) and (gens[e.id].occupe() or gens[e.id].dehors):
			return "le présentateur s'installe" if e.metier == "journaliste" else ("la météo s'installe" if e.metier == "meteo" else "le caméraman s'installe")
	var retard: int = Partie.d.antenne.get("retard", 0)
	if retard < 6:                      # quelqu'un travaille encore dans le studio : on ferme la porte après lui
		for id in gens:
			var e: Dictionary = gens[id].infos
			if e.etat in ["cassette", "repare", "entretien", "menage"] and Batiment.salle_en(gens[id].position.x, gens[id].position.z) == cle:
				return "%s termine dans le studio" % e.nom.get_slice(" ", 0)
	return public.manque(cle, retard)


# ---------------------------------------------------------------- Ce qui se passe dans la partie

func _sur_evenement(nom: String, i: Dictionary) -> void:
	match nom:
		"matin":
			var n := 0
			for e in Partie.d.equipe:
				if e.etat in ["poste", "pause", "loge", "greve"] and gens.has(e.id) and gens[e.id].dehors:
					_plus_tard(0.8 * n, _arriver.bind(e.id))
					n += 1
		"soir":
			_direct()
			var n := 0
			for id in gens:
				var e = Partie.employe(id)
				if not gens[id].dehors and (e == null or e.etat == "maison"):      # l'imprimerie et le ménage restent
					_plus_tard(0.4 * n, _envoyer.bind(id, _maison(), "part"))
					n += 1
			public.tous_partent()
			garage.tous_rentrent()
		"poste", "pause", "loge": _arriver(i.id)
		"greve":
			if gens.has(i.id):
				_envoyer(i.id, _piquet(Partie.employe(i.id)), "greve")
		"menage":                        # à la descente, le ménage va de salle en salle
			if gens.has(i.id):
				if gens[i.id].dehors:
					gens[i.id].position = sortie_metro()
				var q := debout(i.vers)
				q.clip = "menage"
				gens[i.id].reste = randf_range(3.5, 5.5)
				_envoyer(i.id, q, "menage")
		"entretien":
			if gens.has(i.id):
				var q := _pres_de(i.vers)
				q.marche = "porte_outil"
				_envoyer(i.id, q, "entretien")
		"panne": _tomber_en_panne(i.id)
		"repare":                        # le technicien court réparer, sa caisse à outils à la main
			if gens.has(i.id):
				var q := _pres_de(i.vers)
				q.marche = "porte_outil"
				q.clip = "repare_haut" if genre(i.vers) in ["lumiere", "serveur", "distrib", "frigo", "regiemur", "murinfo"] else "repare"
				_envoyer(i.id, q, "repare")
		"reparee":
			if _fumees.has(i.id):
				_fumees[i.id].queue_free()
				_fumees.erase(i.id)
			if _meubles.has(i.id):
				Effets.confettis(self, lieu(i.id)[0] - Vector3(0, 2.4, 0), Vector2(2, 2))
				billets.append({"p": lieu(i.id)[0] + Vector3(0, 2.6, 0), "texte": "Réparé !", "t": 0.0, "couleur": Color("8dff9d")})
		"cassette": _cassette(i)
		"rangee":                        # l'archiviste la range à sa place dans l'armoire
			ecrans.ranger()
			if gens.has(i.id):
				var p: Personnage = gens[i.id]
				p.jouer("range")
				p.etat = "flane"
				p.reste = 1.6
		"casiers": ecrans.ranger()
		"camion_part": garage.camion_part(i.id)
		"camion_rentre": garage.camion_rentre(i.id, i.gain)
		"envoi":                         # le reporter arrive, prend un véhicule et s'en va
			if gens.has(i.id):
				var p: Personnage = gens[i.id]
				p.position = sortie_metro(1)
				if i.van != "" and _meubles.has(i.van):
					_envoyer(i.id, {"p": point(i.van, Vector3(-0.4, 0, 1.6)).p, "dehors": true}, "van:" + i.van.get_slice(":", 1))
				else:
					var q := _maison()
					q.p = Vector3(Quartier.METROS[0][0] - 1.6, RUE, 47.0)
					_envoyer(i.id, q, "part")
		"retour":
			if gens.has(i.id):
				if i.van != "" and _meubles.has(i.van):
					garage.rentre(i.van, _descend.bind(i.id, i.van))
				else:
					gens[i.id].position = sortie_metro()
					_au_poste(i.id, "porte")
		"livre":                         # il porte ses feuilles à l'imprimerie
			if gens.has(i.id):
				var p: Personnage = gens[i.id]
				if p.dehors:
					p.position = sortie_metro()
				var q := _chez_imprimeur(i.vers)
				q.marche = "porte"
				_envoyer(i.id, q, "livre")
				_imprimeur_accueille(i.vers)
		"fini":
			if gens.has(i.id) and not gens[i.id].dehors:
				_envoyer(i.id, _maison(), "part")
		"embauche":
			var e = Partie.employe(i.id)
			_ajouter(e).placer(_maison())
			if e.etat in ["poste", "pause", "loge"]:
				_arriver(i.id)
		"depart":
			if gens.has(i.id):
				var p: Personnage = gens[i.id]
				liberer(p)
				_ranger_outils(i.id)
				gens.erase(i.id)
				if p.dehors:
					p.queue_free()
				else:
					p.aller(_maison())
					p.arrive.connect(p.queue_free)
		"meuble": _apparition(i.id)
		"rang":
			var c: Vector2 = Donnees.SALLES.accueil.zone.get_center()
			Effets.confettis(self, Vector3(c.x, 0, c.y), Vector2(14, 12))
		"conference": _reunion()
		"appel": billets.append({"p": lieu("pause:4")[0] + Vector3(0, 2.6, 0), "texte": "On y va !", "t": 0.0, "couleur": Color("ffd75e")})
		"jt_debut", "emission":
			_direct()
			if i.get("salle", "studio") != "":
				public.commence(i.get("salle", "studio"))
		"emission_fin", "jt_fin":
			_direct()
			var cle: String = i.get("salle", "studio")
			if cle != "":
				public.finit(cle)
				_annonce(cle + ":0", i.audience)
		"annule":
			_direct()
			if i.salle != "":
				public.finit(i.salle)
		"client": public.client_servi()
		"heure":                         # l'argent de l'heure sort des salles qui l'ont gagné
			var ou := {"Publicité": "studio:0", "Petites annonces": "accueil:0", "Distributeurs": "accueil:11", "Site et abonnés": "archives:6", "Sponsors": "studio:1"}
			for k in i.detail:
				if ou.has(k) and i.detail[k] >= 50.0:
					argent(lieu(ou[k])[0] + Vector3(0, 2.4, 0), i.detail[k])
		"marche_paye":
			argent(lieu("redaction:0")[0] + Vector3(0, 2.4, 0), i.montant)
		"ville":                         # on change d'immeuble
			_batir()
			installer()


## Il sort du métro et rejoint sa place : en salle de pause (petit déjeuner), au maquillage ou à son poste.
func _arriver(id: int) -> void:
	var e = Partie.employe(id)
	if e == null or not gens.has(id):
		return
	var p: Personnage = gens[id]
	if p.dehors:
		p.position = sortie_metro()
	match e.etat:
		"pause": _envoyer(id, _place_pause(p), "pause")
		"loge": _envoyer(id, _place_loge(p), "loge")
		"greve": _envoyer(id, _piquet(e), "greve")
		"poste": _au_poste(id)


## Un reporter descend de son véhicule.
func _descend(id: int, van: String) -> void:
	if not gens.has(id) or not Partie.est_ouvert() or not gens[id].dehors:
		return
	gens[id].position = point(van, Vector3(-0.4, 0, 1.6)).p
	if Partie.employe(id).etat in ["terrain", "maison"]:
		return
	if Partie.employe(id).etat == "livre" and Partie.employe(id).mission == 0:
		_sur_evenement("livre", {"id": id, "vers": Partie.imprimante()})
	else:
		_au_poste(id, "porte")


## La cassette voyage : studio -> régie -> montage -> archives. phase : 0 il va la chercher, 1 il la rapporte, 2 il monte le film, 3 il le dépose.
func _cassette(i: Dictionary) -> void:
	if not gens.has(i.id):
		return
	var q := {}
	match int(i.phase):
		0:
			if Ecrans.CASIERS.has(i.ou):
				q = _au_casier(i.ou)
			else:
				q = _pres_de(i.ou + ":1")
				q.clip = "donne"
		1:
			var cle: String = i.ou.get_slice(":", 0)
			var e = Partie.employe(i.id)
			q = _au_casier(cle) if e.metier == "realisateur" else (_devant(i.ou, 0.0, 0.85) if e.metier == "archiviste" else poste_de(e))
			if e.metier == "archiviste":
				q.clip = "range"
			q.marche = "porte_cassette"
		2:
			gens[i.id].etat = "cassette"
			gens[i.id].jouer("console")
			return
		3:
			q = _au_casier("montage")
			q.marche = "porte_cassette"
			gens[i.id].reste = 1.6
	_envoyer(i.id, q, "flane" if i.phase == 3 else "cassette")


func _au_casier(cle: String) -> Dictionary:
	var t := Ecrans.casier(cle)
	return {"p": t * Vector3(0, 0, 0.86), "regard": deg_to_rad(Ecrans.CASIERS[cle][2] + 180.0), "clip": "range"}


func _tomber_en_panne(id: String) -> void:
	if _meubles.has(id) and not _fumees.has(id):
		_fumees[id] = Effets.fumee(self, lieu(id)[0] + Vector3(0, Objets.boite(objet(id, Partie.niveau(id))).end.y * K * 0.8, 0))


func _ranger_outils(id: int) -> void:
	if _outils.has(id):
		_outils[id].queue_free()
		_outils.erase(id)


## Un imprimeur au repos se lève pour prendre les feuilles du reporter, puis retourne s'asseoir.
func _imprimeur_accueille(vers: String) -> void:
	for tour in 2:                     # d'abord celui de cette machine, sinon un collègue
		for e in Partie.d.equipe:
			if e.metier == "imprimeur" and e.etat == "pause" and gens.has(e.id) and gens[e.id].etat == "pause" and (tour == 1 or e.poste == vers):
				gens[e.id].reste = 9.0
				var q := poste_de(e)
				if vers != "" and e.poste != vers:
					q = _devant(vers, -0.45, 1.1)
					q.clip = "charge"
				_envoyer(e.id, q, "flane")
				return


func _annonce(id: String, audience: float) -> void:
	billets.append({"p": lieu(id)[0] + Vector3(0, 2.6, 0), "texte": "%s téléspectateurs" % Donnees.nombre(audience), "t": 0.0, "couleur": Color("ffd75e")})


func argent(p: Vector3, montant: float) -> void:
	billets.append({"p": p, "texte": "+" + Donnees.francs(roundf(montant)), "t": 0.0, "couleur": Color("8dff9d")})


## Conférence de rédaction de 8h30 : tout le monde autour de la table.
func _reunion() -> void:
	if not Partie.d.meubles.has("reunion:0"):
		return
	for e in Partie.d.equipe:
		if e.metier in ["redacteur", "commercial", "realisateur", "comptable", "cm"] and e.etat == "poste" and gens.has(e.id) and gens[e.id].etat == "":
			var q := siege(gens[e.id], ["table"])
			if q.is_empty():
				return
			q = q.duplicate()
			q.clip = ["parle_assis", "assis", "tape"][randi() % 3]
			gens[e.id].reste = 11.0
			_envoyer(e.id, q, "flane")


# ---------------------------------------------------------------- Construire : aperçu vert, puis apparition

## Montre les places vides d'une salle ouverte, et le meuble choisi en vert vif.
func montrer_places(cle: String, id: String) -> void:
	for k in _fantomes:
		_fantomes[k].queue_free()
	_fantomes = {}
	if _cadre:
		_cadre.queue_free()
		_cadre = null
	apercu = cle
	choisi = id
	if cle == "":
		return
	for i in Donnees.SALLES[cle].places.size():
		var q := "%s:%d" % [cle, i]
		if Partie.niveau(q) == 0:
			var l := lieu(q)
			_fantomes[q] = Objets.poser(objet(q, 1), self, _mat_choisi if q == id else _mat_fantome, l[0], l[1], false, K)
	if id != "":            # un cadre lumineux au sol autour de la place choisie
		var m := Maquette.new()
		var l := emprise(id)
		var r: Rect2 = l[0].grow(0.32) if l.size() > 0 else Donnees.SALLES[cle].zone.grow(-0.5)      # un décor accroché aux murs : toute la salle
		for k in l:
			r = r.merge(k.grow(0.32))
		var y: float = lieu(id)[0].y + 0.03
		for c in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			var s := Vector2(1 if c.x == r.position.x else -1, 1 if c.y == r.position.y else -1)
			var t := minf(0.7, minf(r.size.x, r.size.y) * 0.4)
			m.boite(Vector3(c.x + s.x * t / 2.0, y, c.y), Vector3(t, 0.03, 0.09), Color("35e07a"), 0.0, 1.0)
			m.boite(Vector3(c.x, y, c.y + s.y * t / 2.0), Vector3(0.09, 0.03, t), Color("35e07a"), 0.0, 1.0)
		_cadre = m.poser(self, Maquette.matiere(Maquette.CODE_BRILLE), false)


## Le meuble acheté apparaît : éclair blanc, petit rebond, nuage de poussière.
func _apparition(id: String) -> void:
	if _fantomes.has(id):
		_fantomes[id].queue_free()
		_fantomes.erase(id)
	var o := _poser(id)
	var cle := id.get_slice(":", 0)
	var g := genre(id)
	_apparait[id] = true
	_fondre(cle)
	var mat := Objets.matiere()
	_ombres.donner(mat)
	mat.set_shader_parameter("lueur", _lueurs[cle])
	mat.set_shader_parameter("blanc", 1.0)
	o.material_override = mat
	o.scale = Vector3.ONE * K * (0.55 if g not in ["deco", "tapis"] else 1.0)
	var t := o.create_tween()          # lié à l'objet : s'il est remplacé entre-temps, l'animation s'arrête avec lui
	t.tween_property(o, "scale", Vector3.ONE * K * (1.12 if g not in ["deco", "tapis"] else 1.0), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(o, "scale", Vector3.ONE * K, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_method(func(v): mat.set_shader_parameter("blanc", v), 1.0, 0.0, 0.5)
	t.tween_callback(func():
		if is_instance_valid(o) and _meubles.get(id) == o:
			o.material_override = _matieres[cle]
			_apparait.erase(id)
			_fondre(cle))
	if g != "deco":
		var b := Objets.boite(objet(id, Partie.niveau(id)))
		Effets.poussiere(self, lieu(id)[0], maxf(b.size.x, b.size.z) * 0.5 * K)
	else:
		batiment.repeindre()
	_repas.erase(id)
	_grille_vieille = true
	_ombres_vieilles = 0.7
	match g:
		"gradin": public.tribunes.relever()
		"etagere": ecrans.ranger()
		"lumiere", "plateau", "debat", "quiz", "salon", "meteo": _faire_faisceaux()
	ecrans.refaire_bandes()
	for e in Partie.d.equipe:      # le siège a pu bouger un peu
		if e.poste == id and gens.has(e.id) and not gens[e.id].occupe() and gens[e.id].etat == "" and gens[e.id].visible:
			gens[e.id].placer(poste_de(e))


# ---------------------------------------------------------------- La vie de bureau

func _vie_de_bureau(delta: float) -> void:
	_flanerie -= delta
	var balade := 0
	for id in gens:
		var p: Personnage = gens[id]
		if p.dehors or p.occupe():
			balade += 1 if p.etat == "flane" else 0
			continue
		match p.etat:
			"flane":
				balade += 1
				p.reste -= delta
				if p.reste <= 0.0:
					_arriver(id)
			"menage", "entretien": _nuit(id, p, delta)
			"repare": _reparer(id, p)
			"", "pause", "loge", "greve": _geste(p)
	if not Partie.est_ouvert() or _flanerie > 0.0 or gens.is_empty() or balade > 2 + gens.size() / 6.0:
		return
	_flanerie = randf_range(3.0, 8.0)
	var id = gens.keys()[randi() % gens.size()]
	var p: Personnage = gens[id]
	var e: Dictionary = p.infos
	if p.occupe() or not p.visible:
		return
	if e.etat == "pause" and p.etat == "pause":      # il va se servir : cuisine, frigo, micro-ondes ou distributeur
		var l: Array = Partie.d.meubles.keys().filter(func(k): return k.begins_with("pause:") and Monde.genre(k) in ["cuisine", "distrib", "frigo", "microondes"])
		if l.size() > 0 and e.metier in Partie.STUDIO:
			var b := _devant(l[randi() % l.size()], randf_range(-0.4, 0.4))
			b.clip = "boit"
			p.reste = randf_range(4.0, 8.0)
			_envoyer(id, b, "flane")
		return
	if p.etat != "" or e.etat != "poste" or e.metier in Partie.STUDIO or e.metier in ["hote", "maquilleur"]:
		return
	if e.metier == "realisateur" and (Partie.en_direct() != "" or Partie.programme(Partie.d.minute + 20).salle != ""):
		return
	var q := {}
	if e.metier == "agent":            # une ronde de ménage, jamais dans un studio qui se prépare ou qui tourne
		var l: Array = Donnees.SALLES.keys().filter(func(s): return s != "parking" and (not en_direct.has(s) or Partie.etat_studio(s) == ""))
		q = debout(l[randi() % l.size()])
		q.clip = "menage"
		p.reste = 7.0
	else:
		var choix := []
		for k in Partie.d.meubles:
			var m := genre(k)
			if m in ["cuisine", "distrib", "microondes"]:
				choix.append([k, "boit"])
			elif m in ["etagere", "tableau", "murinfo"]:
				choix.append([k, "lit"])
			elif m in ["bureau", "montage", "console"] and k != e.poste:
				choix.append([k, "parle"])
			elif m == "serveur" and e.metier == "technicien":
				choix.append([k, "note"])
				choix.append([k, "note"])
		if choix.is_empty():
			return
		var c: Array = choix[randi() % choix.size()]
		q = _devant(c[0], randf_range(-0.6, 0.6) if c[1] != "parle" else 1.0, 0.95)
		q.clip = c[1]
		p.reste = randf_range(4.0, 8.0)
		if e.metier == "technicien":
			q.marche = "porte_outil"
		elif randf() < 0.35:
			q.marche = "porte"
	_envoyer(id, q, "flane")


## Le soir : passer le balai, régler les caméras.
func _nuit(id: int, p: Personnage, delta: float) -> void:
	p.reste -= delta
	if p.reste > 0.0:
		return
	if p.etat == "menage":
		var ou: String = p.infos.get("tache", "")
		var q := debout(ou if ou != "" else "accueil")
		q.clip = "menage"
		p.reste = randf_range(3.5, 5.5)
		_envoyer(id, q, "menage")
	else:
		p.reste = 3.0
		p.jouer("note" if p.clip == "repare_haut" else "repare_haut")


## Le technicien au travail : des étincelles, puis tout repart.
func _reparer(id: int, p: Personnage) -> void:
	var e: Dictionary = p.infos
	if e.etat == "repare" and e.get("phase", 0) == 1 and not _outils.has(id):
		_outils[id] = Effets.etincelles(self, p.position + Vector3(sin(p._regard), 0, cos(p._regard)) * 0.75 + Vector3(0, 1.35 if p.clip == "repare_haut" else 0.6, 0))


## Le geste de chacun à son poste, selon ce qui se passe.
func _geste(p: Personnage) -> void:
	var e: Dictionary = p.infos
	if p.etat == "pause":
		if p.clip in ["boit_assis", "parle_assis", "assis", "patiente"]:
			p.jouer(["boit_assis", "parle_assis", "boit_assis", "assis", "patiente"][int(_temps / 11.0 + e.id * 1.7) % 5])
		return
	if p.etat == "greve":
		p.jouer("proteste" if int(_temps / 8.0 + e.id * 0.7) % 4 < 3 else "telephone")
		return
	if p.etat == "loge":
		return
	var cle: String = e.poste.get_slice(":", 0)
	var direct: bool = en_direct.get(cle, false)
	var quoi: String = Partie.place(e.poste)[0]
	match e.metier:
		"journaliste":            # à deux, ils parlent chacun leur tour
			if cle == "studio" and direct:
				var l: Array = Partie.d.equipe.filter(func(x): return x.poste == e.poste and x.etat == "poste")
				var intervieweur: bool = moment == "interview" and l.back() == e
				if intervieweur != p.role.has("interview"):      # il change de fauteuil pour l'interview, puis revient à la table
					p.role = {"interview": true} if intervieweur else {}
					var w := poste_de(e)
					if intervieweur:
						w = _repere(Partie.salon(), Objets.reperes(objet(Partie.salon(), Partie.niveau(Partie.salon())), "w")[0])
					p.aller(w)
					return
				if intervieweur:
					p.jouer("ecoute" if int(_temps / 8.0) % 3 < 2 else "parle_assis")
				elif moment == "jt":
					p.jouer("presente" if int(_temps / 11.0) % maxi(1, l.size()) == l.find(e) else "ecoute")
				else:
					p.jouer("ecoute")
				return
			if p.role.has("interview"):
				p.role = {}
				p.aller(poste_de(e))
				return
			if quoi == "quiz":
				p.jouer("micro" if direct and fmod(_temps, 7.0) < 4.5 else ("note" if not direct else "debout"))
			else:
				p.jouer("parle_assis" if direct and int(_temps / 9.0) % 3 == 0 else ("ecoute" if direct else ("lit" if poste_de(e).clip == "debout" else "tape")))
		"meteo": p.jouer("meteo" if direct and moment == "meteo" else ("attend" if direct else "salue" if fmod(_temps, 17.0) < 2.4 else "note"))
		"cameraman":
			var filme: bool = direct and (cle != "studio" or quoi == {"jt": "camera", "interview": "camera_i", "meteo": "camera_m"}.get(moment, "camera"))
			p.jouer("filme" if filme or not direct and fmod(_temps + e.id * 3.0, 21.0) < 9.0 else "debout")
		"hote": p.jouer("parle_assis" if public._file.has(e.poste) and not public._file[e.poste].occupe() else ("telephone" if fmod(_temps + e.id * 7.0, 31.0) < 6.0 and p.clip != "tape" else "tape"))
		"maquilleur":              # il maquille celui qui est assis devant son miroir
			var l := sieges(e.poste)
			var client: Personnage = _prises.get(l[0].p) if l.size() > 0 else null
			p.jouer("soigne" if client != null and is_instance_valid(client) and not client.occupe() else "attend")
		"reporter":
			if e.etat == "ecrit":
				p.jouer("tape")
		"redacteur", "commercial": p.jouer("parle_assis" if fmod(_temps + e.id * 5.1, 14.0) < 7.0 else "tape")
		"imprimeur": p.jouer(["charge", "note", "charge", "donne"][int(_temps / 6.0 + e.id * 1.3) % 4])


## Pendant le direct, chaque caméra pivote doucement, et son caméraman tourne avec elle.
func _panoramique() -> void:
	for e in Partie.d.equipe:
		if e.metier != "cameraman" or not gens.has(e.id) or not _meubles.has(e.poste):
			continue
		var c: MeshInstance3D = _meubles[e.poste]
		var p: Personnage = gens[e.id]
		var a := 0.0
		var l := lieu(e.poste)
		if en_direct.get(e.poste.get_slice(":", 0), false) and p.etat == "" and not p.occupe() and p.visible and e.etat == "poste" and p.clip == "filme":
			a = 8.0 * sin(_temps * 0.5 + e.id * 2.1)
			var q := poste_de(e)
			p.position = l[0] + Basis(Vector3.UP, deg_to_rad(a)) * (q.p - l[0])
			p.rotation.y = q.regard + deg_to_rad(a)
			p._regard = p.rotation.y
		elif absf(Personnage.angle_difference_(c.rotation.y, deg_to_rad(l[1]))) < 0.002:
			continue
		c.rotation.y = lerp_angle(c.rotation.y, deg_to_rad(l[1] + a), 0.12)


## Les tables des repas sont toujours là, et servies aux bonnes heures : petit déjeuner jusqu'à 10h30, midi, puis le soir.
func _servir() -> void:
	var m: int = Partie.d.minute
	var quoi := 0 if m >= Donnees.OUVERTURE and m < 630 else (1 if (m >= 720 and m < 840) or (m >= 1140 and m < 1260) else -1)
	for id in _meubles:
		if Partie.place(id)[0] in ["tablecafe", "tablerepos"]:
			if not _repas.has(id) or not is_instance_valid(_repas[id][0]):
				var mat: ShaderMaterial = _matieres[id.get_slice(":", 0)]
				_repas[id] = [Objets.poser("fixe_dejeuner", _meubles[id], mat, Vector3(0, 0.748, 0), 30.0, false), Objets.poser("fixe_repas", _meubles[id], mat, Vector3(0, 0.748, 0), 10.0, false)]
			for k in 2:
				_repas[id][k].visible = quoi == k and (k == 1 or id.begins_with("pause:"))


## La lumière reste allumée là où l'on travaille la nuit.
func _eclairage_de_nuit() -> void:
	_allumees = {}
	imprimeur_present = false
	for e in Partie.d.equipe:
		if e.etat in ["menage", "entretien", "repare"] and e.get("tache", "") != "":
			_allumees[e.tache.get_slice(":", 0)] = true
		elif e.metier == "imprimeur" and e.etat != "maison":
			_allumees["imprimerie"] = true
			imprimeur_present = imprimeur_present or e.etat == "poste"
	for id in Partie.d.camions:
		if Partie.d.camions[id].etat == "charge":
			_allumees["imprimerie"] = true


## Barres au-dessus des têtes : le vrai avancement quand il existe, sinon le travail en cours.
func _barres() -> void:
	var t := Partie.temps() + Partie._reste
	for id in gens:
		var p: Personnage = gens[id]
		var e: Dictionary = p.infos
		p.barre = -1.0
		if p.dehors or p.occupe() or p.etat not in ["", "livre", "menage", "entretien", "repare", "cassette"]:
			continue
		if p.etat in ["menage", "entretien"]:
			var duree := float(Donnees.DUREE_MENAGE if p.etat == "menage" else Donnees.DUREE_ENTRETIEN)
			p.barre = clampf(1.0 - (e.fin - t) / duree, 0.02, 1.0)
		elif p.etat == "repare" or p.etat == "cassette":
			if e.get("phase", 0) == (1 if p.etat == "repare" else 2):
				p.barre = clampf((t - e.debut) / maxf(1.0, e.fin - e.debut), 0.02, 1.0)
		elif e.metier == "reporter":
			if e.etat in ["ecrit", "livre"]:
				p.barre = clampf((t - e.debut) / maxf(1.0, e.fin - e.debut), 0.02, 1.0)
		elif e.metier in ["journaliste", "cameraman", "realisateur", "meteo"]:
			var a: Dictionary = Partie.d.antenne
			if a.get("etat", "") == "direct" and (e.metier == "realisateur" or e.poste.begins_with(a.salle + ":")):
				p.barre = clampf((Partie.d.minute + Partie._reste - a.h) / maxf(1.0, a.fin - a.h), 0.0, 1.0)
		elif e.metier == "hote":
			if public._file.has(e.poste) and not public._file[e.poste].occupe():
				p.barre = fposmod(Partie.d.clients, 1.0)
		elif e.metier not in ["agent", "maquilleur", "archiviste"]:
			p.barre = fposmod(_temps / 9.0 + id * 0.17, 1.0)


# ---------------------------------------------------------------- Chaque image

func _direct() -> void:
	var d := Partie.en_direct()
	for k in en_direct:
		en_direct[k] = d == k
	moment = Partie.moment_jt()
	batiment.ferme = d


func _process(delta: float) -> void:
	allure = Partie.acceleration
	Personnage.horloge = fmod(Personnage.horloge + delta * minf(allure, 3.0), 3600.0)
	RenderingServer.global_shader_parameter_set("horloge", Personnage.horloge)
	if Partie.d.is_empty():
		_lent -= delta
		if _lent <= 0.0:
			_lent = 0.1
			_ambiance(10.0, 0.1)
		return
	var vite := delta * allure
	_temps += vite
	for b in billets:
		b.t += delta
	while billets.size() > 0 and billets[0].t > 2.4:
		billets.pop_front()
	quartier.rouler(vite)
	garage.rouler(vite)
	ecrans.tourner(delta)
	_foule.clear()
	_voisins.clear()
	for l in [gens.values(), public.gens, public.politiques.map(func(q): return q.p), garage.gens()]:
		for p in l:
			if is_instance_valid(p) and not p.dehors:
				_foule.append(p)
				var c := Vector2i(int(floor(p.position.x)), int(floor(p.position.z)))
				if _voisins.has(c):
					_voisins[c].append(p)
				else:
					_voisins[c] = [p]
	_vie_de_bureau(vite)
	public.vivre(vite)
	_panoramique()
	_ombres_des_pieds()
	batiment.animer(_foule, delta * maxf(1.0, allure))
	for p in passants:            # des gens se promènent sur le quai
		if not p.occupe():
			p.placer({"p": Vector3(p.position.x, RUE, p.position.z)})
			p.suivre(PackedVector3Array([Vector3(110.0 if p.position.x < 30.0 else -50.0, RUE, p.position.z)]), {})
	for id in gens:      # un reporter arrivé à son véhicule : il démarre
		var p: Personnage = gens[id]
		if p.dehors and p.etat.begins_with("van:"):
			garage.part("parking:" + p.etat.get_slice(":", 1))
			p.etat = "parti"
	if apercu != "":
		var puls := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 260.0)
		_mat_fantome.set_shader_parameter("force", 0.16 + 0.05 * puls)
		_mat_choisi.set_shader_parameter("force", 0.62 + 0.30 * puls)
	if _ombres_vieilles > 0.0:
		_ombres_vieilles -= delta
		if _ombres_vieilles <= 0.0:
			_cuire()
	_lent -= delta
	if _lent > 0.0:
		return
	# Ce qui change lentement n'est calculé que dix fois par seconde : le téléphone chauffe moins
	var pas := 0.1 - _lent
	_lent = 0.1
	_direct()
	_eclairage_de_nuit()
	_ambiance((Partie.d.minute + Partie._reste) / 60.0, pas)
	_barres()
	_servir()
	var allumees := _allumees.duplicate()
	if Partie.est_ouvert():
		for cle in Donnees.SALLES:
			allumees[cle] = true
	ecrans.regler(allumees)
	for p in _foule:
		_eclairer(p)
	for p in passants:
		p.eclairer(_lueurs[""])


func _ombres_des_pieds() -> void:
	var n := 0
	for p in _foule:
		if n < OMBRES_MAX and p.position.y > -0.4:
			_pieds.set_instance_transform(n, Transform3D(Basis(), Vector3(p.position.x, p.position.y + 0.075, p.position.z)))
			n += 1
	_pieds.visible_instance_count = n


# ---------------------------------------------------------------- Lumière et temps qui passe

func _lumiere() -> void:
	_soleil = DirectionalLight3D.new()
	_soleil.basis = Basis.looking_at(Vector3(Ombres.PENTE.x, -1.0, Ombres.PENTE.y).normalized())
	_soleil.shadow_enabled = false            # les ombres au sol sont dans ombres.gd : rien à recalculer à chaque image
	add_child(_soleil)
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)


## Ce que les projecteurs éclairent dans ce studio : [x, z, rayon]
func _plateau(cle: String) -> Vector3:
	var noms: Array = {"studio": [{"interview": "salon", "meteo": "meteo"}.get(moment, "plateau")], "emissions": ["debat"], "quiz": ["quiz"]}[cle]
	for id in Partie.d.meubles:
		if id.begins_with(cle + ":") and Partie.place(id)[0] in noms:
			var p: Vector3 = lieu(id)[0]
			return Vector3(p.x, p.z + {"salon": -0.1, "meteo": 0.0, "plateau": 0.3}.get(noms[0], 0.0), {"salon": 3.0, "meteo": 2.9}.get(noms[0], 4.7))
	return Vector3(0, 0, 1)


## Cônes de lumière : de chaque projecteur vers le plateau filmé.
func _faire_faisceaux() -> void:
	for cle in _faisceaux:
		_faisceaux[cle].queue_free()
	_faisceaux = {}
	for cle in en_direct:
		var c := _plateau(cle)
		if c.z <= 1.0:
			continue
		var m := Maquette.new()
		var lampes := []
		for id in Partie.d.meubles:
			if id.begins_with(cle + ":") and genre(id) == "lumiere":
				for q in Objets.reperes(objet(id, Partie.niveau(id)), "l"):
					lampes.append(point(id, Vector3(q[0], q[1], q[2])).p)
		if lampes.is_empty():
			lampes = [Vector3(c.x, 2.5, c.y + 4.0)]
		for i in lampes.size():
			var a: Vector3 = lampes[i]
			var b := Vector3(c.x + (i - (lampes.size() - 1) / 2.0) * c.z * 0.9 / maxf(1.0, lampes.size() / 2.0), 0.9, c.y - 0.2)
			var axe := (b - a).normalized()
			var u := axe.cross(Vector3.UP).normalized()
			var w := u.cross(axe)
			var r := c.z * 0.30
			for k in 14:
				var q := TAU * k / 14.0
				var s := TAU * (k + 1) / 14.0
				m._tri(a, b + (u * cos(q) + w * sin(q)) * r, b + (u * cos(s) + w * sin(s)) * r, Vector3.UP, Vector3.UP, Vector3.UP, Color.WHITE, Color.BLACK, Color.BLACK)
		var mat := Maquette.matiere(Quartier.CODE_HALO)
		mat.set_shader_parameter("force", 0.0)
		_faisceaux[cle] = m.poser(self, mat, false)
		_faisceaux[cle].visible = false
		_faisceaux[cle].set_meta("moment", moment)


## Lumière reçue par quelqu'un : celle de sa salle, plus les projecteurs s'il est sur le plateau.
func _eclairer(p: Personnage) -> void:
	var cle := Batiment.salle_en(p.position.x, p.position.z)
	var l: Vector3 = _lueurs[cle]
	var noir := 0.0
	if _spots.has(cle) and _spots[cle].w > 0.02:
		var s: Vector4 = _spots[cle]
		var k := s.w * (1.0 - smoothstep(s.z * 0.8, s.z, Vector2(p.position.x - s.x, p.position.z - s.y).length()))
		noir = 0.44 * (s.w - k)
		l = l * (1.0 - noir) + Vector3(0.52, 0.47, 0.38) * k
	p.eclairer(l, noir)


func _ambiance(h: float, delta: float) -> void:
	# heure, couleur du soleil, force du soleil, couleur d'ambiance, force d'ambiance
	var clefs := [[0.0, Color("8fa2ff"), 0.10, Color("6f7fd0"), 0.42], [5.2, Color("93a0ff"), 0.12, Color("7a86cf"), 0.44], [6.6, Color("ffc48e"), 0.60, Color("c9b8cf"), 0.52],
		[8.5, Color("fff0d2"), 0.95, Color("e2e9ff"), 0.54], [13.0, Color("fff8ea"), 1.05, Color("e8edff"), 0.56], [17.0, Color("ffe0ae"), 0.95, Color("ecdfe8"), 0.54],
		[18.6, Color("ffa066"), 0.6, Color("c0a4c4"), 0.48], [20.0, Color("8f9cff"), 0.14, Color("7a80c8"), 0.44], [24.0, Color("8fa2ff"), 0.10, Color("6f7fd0"), 0.42]]
	var a: Array = clefs[0]
	var b: Array = clefs[1]
	for i in clefs.size() - 1:
		if h >= clefs[i][0] and h <= clefs[i + 1][0]:
			a = clefs[i]
			b = clefs[i + 1]
	var t: float = (h - a[0]) / maxf(b[0] - a[0], 0.001)
	_soleil.light_color = a[1].lerp(b[1], t)
	_env.ambient_light_color = a[3].lerp(b[3], t)
	var nuit := clampf(maxf((6.6 - h) / 1.4, (h - 18.0) / 1.6), 0.0, 1.0)
	var soleil := lerpf(a[2], b[2], t)
	var ciel := lerpf(a[4], b[4], t)
	var cs := _soleil.light_color.srgb_to_linear() * soleil
	var cc := _env.ambient_light_color.srgb_to_linear() * ciel
	_soleil.light_energy = soleil
	_env.ambient_light_energy = ciel
	_env.background_color = Color("a7a49b").lerp(Color("1d2745"), nuit)
	var ouvert := h >= 5.9 and h < 22.6
	var chaud := Vector3(1.0, 0.92, 0.78)
	var froid := Vector3(0.78, 0.88, 1.0)
	var k := 1.0 - exp(-delta * 4.0)
	for cle in _lueurs:
		if cle == "" or cle == "parking":
			_lueurs[cle] = Vector3.ONE * lerpf(0.0, 0.06, nuit)
		else:
			var f := lerpf(0.06, 0.85, nuit) if ouvert else 0.05
			if cle == "accueil" or cle == "couloir":
				f = lerpf(0.06, 0.75, nuit) if ouvert else 0.18
			if not ouvert and _allumees.has(cle):
				f = lerpf(0.06, 0.80, nuit)
			if en_direct.has(cle):
				f = maxf(f * 0.95, 0.30)
			_lueurs[cle] = _lueurs[cle].lerp((Vector3(0.94, 0.96, 1.0) if en_direct.has(cle) else froid if cle in ["technique", "regie", "montage"] else chaud) * f, k)
		if _matieres.has(cle):
			_matieres[cle].set_shader_parameter("lueur", _lueurs[cle])
		for m in batiment.matieres.get(cle, []):
			m.set_shader_parameter("lueur", _lueurs[cle])
	ecrans.eclairer(_lueurs["imprimerie"])
	for cle in en_direct:                 # les projecteurs s'allument sur le plateau, le reste du studio passe dans la pénombre
		if not Partie.d.is_empty() and Donnees.SALLES.has(cle):
			_projecteurs(cle, k)
	quartier.nuit(nuit, _soleil.basis.z, Vector3(cs.r, cs.g, cs.b), Vector3(cc.r, cc.g, cc.b))


func _projecteurs(cle: String, k: float) -> void:
	var c := _plateau(cle)
	var s: Vector4 = _spots.get(cle, Vector4(c.x, c.y, c.z, 0.0))
	var veut := 1.0 if en_direct[cle] else 0.0
	if s.w < 0.02 and veut == 0.0 and _spots.has(cle):
		return
	s = s.lerp(Vector4(c.x, c.y, c.z, veut), k)
	if veut == 0.0 and s.w < 0.02:
		s.w = 0.0
	_spots[cle] = s
	_matieres[cle].set_shader_parameter("spot", s)
	for m in batiment.matieres.get(cle, []):
		m.set_shader_parameter("spot", s)
	var t: ShaderMaterial = public.tribunes.mat[cle]
	t.set_shader_parameter("lueur", _lueurs[cle] * (1.0 - 0.30 * s.w))
	t.set_shader_parameter("noir", 0.34 * s.w)
	if _faisceaux.has(cle):
		if veut > 0.0 and _faisceaux[cle].get_meta("moment") != moment and cle == "studio":
			_faire_faisceaux()
		_faisceaux[cle].visible = s.w > 0.02
		_faisceaux[cle].material_override.set_shader_parameter("force", 0.42 * s.w)
	if batiment.voyants.has(cle):
		batiment.voyants[cle].set_shader_parameter("force", s.w)


# ---------------------------------------------------------------- Ce que regarde la caméra

## L'endroit où il se passe quelque chose en ce moment : [salle, point à regarder]
func endroit_vivant() -> Array:
	var m: int = Partie.d.minute
	var a: Dictionary = Partie.d.antenne
	var cle: String = a.get("salle", "") if a.get("etat", "") in ["attente", "direct"] else ""
	if Partie.guide_bloque():
		cle = Partie.tuto()[4]
	elif cle == "" and (Partie.presses_en_marche() or m < Donnees.OUVERTURE or m >= Donnees.FERMETURE):
		cle = "imprimerie"
	elif cle == "":
		cle = "accueil"
	var c: Vector2 = Donnees.SALLES[cle].zone.get_center()
	var p := Vector3(c.x, 0, c.y)
	if en_direct.has(cle):
		var q := _plateau(cle)
		p = Vector3(q.x, 0, q.y + 2.4)
	elif cle == "accueil":
		p = Vector3(Donnees.plan.entree, 0, c.y - 0.5)
	return [cle, p]


# ---------------------------------------------------------------- Ce que touche le doigt

func _au_sol(cam: Camera3D, ecran: Vector2, y: float) -> Vector3:
	var a := cam.project_ray_origin(ecran)
	var v := cam.project_ray_normal(ecran)
	return a + v * ((y - a.y) / v.y) if absf(v.y) > 0.001 else a


## Quelle salle se trouve sous ce point de l'écran ? "" si aucune.
func salle_sous(cam: Camera3D, ecran: Vector2) -> String:
	var p := _au_sol(cam, ecran, 0.4)
	var s := Batiment.salle_en(p.x, p.z)
	return s if Donnees.SALLES.has(s) else ""


## Quel meuble (ou place vide, si le menu de la salle est ouvert) est sous le doigt ?
func place_sous(cam: Camera3D, ecran: Vector2, cle: String) -> String:
	var p := _au_sol(cam, ecran, 0.5)
	var mieux := ""
	var note := 0.9
	for i in Donnees.SALLES[cle].places.size():
		var id := "%s:%d" % [cle, i]
		for r in emprise(id):
			var q := Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.z, r.position.y, r.end.y))
			var d := q.distance_to(Vector2(p.x, p.z)) + (0.1 if genre(id) in ["plateau", "debat", "quiz"] else (0.25 if genre(id) in ["tapis", "deco"] else 0.0))
			if d < note:
				note = d
				mieux = id
	return mieux
