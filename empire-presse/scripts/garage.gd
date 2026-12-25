class_name Garage
extends Node3D
## Les véhicules : ceux des reporters, et les camions du journal qui font des allers et retours toute la journée.
## Les chauffeurs descendent, entrent à l'imprimerie par le quai, chargent les paquets, puis repartent livrer en ville.

const RUE := -0.1

var monde: Monde
var passages := {}             # véhicule -> x : il traverse le trottoir, les piétons attendent
var chauffeurs := {}           # camion -> Personnage
var _trajets := {}             # véhicule -> tween en cours
var _dehors := {}              # véhicules partis, ou sur la route
var _demarre := {}             # camions qui partent dès que leur chauffeur est monté
var _pile: MeshInstance3D      # la palette des journaux prêts, près du quai
var _pile_n := -1
var _haut := 1.0


func _init(m: Monde) -> void:
	monde = m


func installer() -> void:
	for id in _trajets:
		if _trajets[id]:
			_trajets[id].kill()
	_trajets = {}
	passages = {}
	_dehors = {}
	_demarre = {}
	_haut = 1.0
	for id in chauffeurs:
		chauffeurs[id].queue_free()
	chauffeurs = {}
	if _pile:
		_pile.queue_free()
	_pile = Objets.poser("fixe_pile0", self, monde._matieres.imprimerie, Donnees.plan.pile, 0.0, false, Monde.K)
	_pile_n = -1
	for id in Partie.d.camions:            # les camions déjà en ville
		if Partie.d.camions[id].etat == "route" and monde._meubles.has(id):
			monde._meubles[id].hide()
			_dehors[id] = true


func gens() -> Array:
	return chauffeurs.values()


# ---------------------------------------------------------------- Sortir et rentrer

func _trajet(id: String) -> Tween:
	if _trajets.has(id) and _trajets[id]:
		_trajets[id].kill()
	_trajets[id] = create_tween()
	return _trajets[id]


## Personne sur le trottoir, devant la sortie du parking ?
func _trottoir_libre(x: float) -> bool:
	for p in monde._foule + monde.passants:
		if is_instance_valid(p) and absf(p.position.x - x) < 2.3 and p.position.z > 44.0 and p.position.z < 50.5:
			return false
	return true


## Un piéton s'arrête devant un véhicule qui traverse le trottoir.
func doit_attendre(p: Personnage) -> bool:
	if passages.is_empty() or p.position.z < 44.0 or p.position.z > 50.5:
		return false
	for k in passages:
		var d: float = passages[k] - p.position.x
		if absf(d) > 1.9 and absf(d) < 3.6 and d * sin(p._regard) > 0.0:
			return true
	return false


## Il attend à sa place que la rue et le trottoir soient libres, puis part d'un seul mouvement : il ne bloque personne.
func part(id: String) -> void:
	var o: Node3D = monde._meubles[id]
	var p: Vector3 = Monde.lieu(id)[0]
	_trajet(id).kill()
	_dehors[id] = true
	o.position = p
	o.show()
	monde.quartier.engager(o, p.x, func():
		passages[id] = p.x
		o.position.x = p.x
		var t := _trajet(id)
		t.tween_method(_sortir.bind(o, p), 0.0, 1.0, 1.9 / maxf(monde.allure, 0.5)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_callback(func(): passages.erase(id)), o.hide, INF, _trottoir_libre.bind(p.x), 1.9)


## De la place de parking (k = 0) à la rue (k = 1) : tout droit, puis un virage à gauche.
func _sortir(k: float, o: Node3D, p: Vector3) -> void:
	if not is_instance_valid(o):
		return
	var droit := 48.0 - p.z
	var d := k * (droit + 5.0)
	if d < droit:
		o.position = Vector3(p.x, p.y, p.z + d)
		o.rotation.y = -PI / 2
	else:
		var a := (d - droit) / 5.0 * PI / 2
		o.position = Vector3(p.x + 3.2 * (1.0 - cos(a)), p.y, 48.0 + 3.2 * sin(a))
		o.rotation.y = -PI / 2 + a


## Il arrive par la rue, se gare en marche arrière, puis on appelle "descend".
func rentre(id: String, descend: Callable) -> void:
	var o: Node3D = monde._meubles[id]
	var p: Vector3 = Monde.lieu(id)[0]
	_trajet(id).kill()
	_dehors[id] = true
	o.hide()
	o.rotation.y = 0.0
	o.position = Vector3(p.x - 38.0, p.y, 51.2)
	var numero := o.get_instance_id()
	monde.quartier.engager(o, p.x - 38.0, func(): pass, func():
		var garee := instance_from_id(numero) as Node3D
		if garee == null:                           # remplacé par un neuf pendant le trajet
			passages.erase(id)
			_dehors.erase(id)
			descend.call()
			return
		var t := _trajet(id)
		var vite := maxf(monde.allure, 0.5)
		t.tween_method(_sortir.bind(garee, p), 1.0, 0.62, 0.75 / vite)
		t.tween_callback(monde.quartier.quitter.bind(garee))
		t.tween_method(_sortir.bind(garee, p), 0.62, 0.0, 1.0 / vite).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_callback(func():
			passages.erase(id)
			_dehors.erase(id)
			descend.call()), p.x + 3.2)
	monde.quartier.approche(o, func(): passages[id] = p.x)


## Le soir, aucun véhicule de reportage ne reste dehors.
func tous_rentrent() -> void:
	for id in monde._meubles:
		if Partie.place(id)[0] == "camionnette" and not monde._meubles[id].visible:
			rentre(id, func(): pass)


# ---------------------------------------------------------------- Les chauffeurs

func camion_part(id: String) -> void:
	if monde._meubles.has(id):
		_demarre[id] = true


func camion_rentre(id: String, gain: float) -> void:
	_demarre.erase(id)
	if monde._meubles.has(id):
		rentre(id, func(): monde.argent(Monde.lieu(id)[0] + Vector3(0, 3.4, 0), gain))


## Les points du trajet entre la cabine, l'arrière du camion et la palette.
func _points(id: String) -> Dictionary:
	var rang := 0.3 * int(id.get_slice(":", 1))
	var q: float = Donnees.plan.quai
	var mur: float = Donnees.plan.portes[1][0]
	var pile: Vector3 = Donnees.plan.pile
	var arriere: float = Objets.boite(Monde.objet(id, Partie.niveau(id))).position.x
	var derriere := Monde.point(id, Vector3(arriere - 0.42, 0, 0.0), 90.0)
	var z: float = q - 0.25 + rang
	return {"cabine": Monde.point(id, Vector3(1.5, 0, 1.42), 180.0), "couloir": Vector3(Monde.point(id, Vector3(1.5, 0, 1.42)).p.x, RUE, z), "derriere": derriere, "avant_porte": Vector3(mur + 1.3, RUE, z), "porte": Vector3(mur - 1.0, 0, z),
		"pile": {"p": pile + Vector3(-0.45 + 0.9 * int(id.get_slice(":", 1)), 0, -1.05), "regard": 0.0, "clip": "charge"}}


func _conduire(id: String, delta: float) -> void:
	var o: MeshInstance3D = monde._meubles.get(id)
	var k: Dictionary = Partie.d.camions.get(id, {})
	var c: Personnage = chauffeurs.get(id)
	if o == null:
		return
	var garee: bool = not _dehors.has(id) and o.visible
	if garee and k.get("etat", "") == "charge" and k.fin - Partie.temps() > 12 and (c == null or c.etat == "" and c.dehors):
		if c == null:
			c = Personnage.new().creer(monde, {"look": 23 + 31 * int(id.get_slice(":", 1)), "femme": false, "metier": "chauffeur"})
			add_child(c)
			chauffeurs[id] = c
		c.placer(_points(id).cabine)
		c.etat = "vers_pile"
		_marcher(c, id, ["cabine", "couloir", "avant_porte", "porte"], _points(id).pile)
	if c != null and not c.occupe() and not c.dehors:
		c.reste -= delta
		var fini: bool = k.get("etat", "") != "charge" or k.fin - Partie.temps() < 8
		var q := _points(id)
		if c.reste <= 0.0:
			match c.etat:
				"vers_pile":
					c.porter_paquet(true)
					c.etat = "vers_camion"
					var but: Dictionary = q.derriere
					but.clip = "donne"
					but.marche = "porte"
					c.reste = 0.6
					_marcher(c, id, ["porte", "avant_porte"], but)
				"vers_camion":
					c.porter_paquet(false)
					if fini:
						c.etat = "monte"
						var but: Dictionary = q.cabine
						but.dehors = true
						_marcher(c, id, ["couloir"], but)
					else:
						c.etat = "vers_pile"
						c.reste = 0.7
						_marcher(c, id, ["avant_porte", "porte"], q.pile)
	if c != null and c.etat == "monte" and c.dehors:
		c.etat = ""
	if _demarre.has(id) and garee and (c == null or c.dehors):
		_demarre.erase(id)
		part(id)


func _marcher(c: Personnage, id: String, noms: Array, but: Dictionary) -> void:
	var q := _points(id)
	var l := PackedVector3Array()
	for n in noms:
		l.append(q[n].p if q[n] is Dictionary else q[n])
	l.append(but.p)
	c.suivre(l, but)


# ---------------------------------------------------------------- Chaque image

func rouler(delta: float) -> void:
	for id in monde._meubles:
		if id.begins_with("parking:") and Partie.place(id)[0] == "camion":
			_conduire(id, delta)
	for c in chauffeurs.values():          # il porte un paquet : ses gestes restent ceux d'un porteur
		if c.dehors and c.paquet:
			c.porter_paquet(false)
	var stock: float = Partie.d.stock + Partie.d.imprimes
	_haut = maxf(_haut, stock)
	if stock <= 0.0:
		_haut = maxf(1.0, Partie.d.tirage)
	var n := clampi(ceili(5.0 * stock / _haut), 0, 5)
	if n != _pile_n:
		_pile_n = n
		_pile.mesh = Objets.maille("fixe_pile%d" % n)
