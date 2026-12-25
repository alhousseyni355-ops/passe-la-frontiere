class_name CameraJeu
extends Camera3D
## Caméra vue d'en haut, en biais : glisser pour se déplacer, pincer, molette ou boutons pour zoomer,
## toucher une salle pour y aller. Le sol suit exactement le doigt.

signal salle_touchee(cle: String)
signal place_touchee(id: String)      # un meuble (ou une place vide) de la salle dont le menu est ouvert

const LACET := PI / 4
const TANGAGE := deg_to_rad(38.0)
const PROCHE := 12.5           # à l'ouverture du jeu : assez près pour bien voir les gens
const PRES := 6.0              # le plus près et le plus loin, en mètres visibles
const LOIN := 110.0

var cible := Vector3(16, 0, 28)
var largeur := 36.0            # nombre de mètres visibles en largeur dans la zone libre
var zone := Rect2(0, 0, 1, 1)  # partie de l'écran non couverte par les menus (de 0 à 1)
var par_pixel := 0.05
var monde: Monde
var salle := ""                # salle dont le menu est ouvert : on peut toucher ses meubles
var _cible_lisse := Vector3(22, 0, 22)
var _largeur_lisse := 78.0
var _doigts := {}
var _souris := false
var _parcours := 0.0
var _ecart := 0.0              # écart entre les deux doigts, et leur milieu
var _milieu := Vector2.ZERO
var _elan := Vector2.ZERO      # vitesse du glissement, gardée un instant quand le doigt se lève
var _bouge := 0                # moment du dernier mouvement


func _ready() -> void:
	projection = PROJECTION_ORTHOGONAL
	near = 0.5


## Tout l'immeuble.
func vue_generale() -> void:
	_cadrer(Rect2(0, 0, 62, 46), 0.92)


## À chaque ouverture du jeu : de près, là où il se passe quelque chose (l'émission en direct, l'imprimerie la nuit, l'accueil).
func vue_depart() -> void:
	var libre := zone.size * get_viewport().get_visible_rect().size
	largeur = PROCHE if libre.x < libre.y else PROCHE * 2.0
	cible = monde.endroit_vivant()[1] if monde and not Partie.d.is_empty() else Vector3(18.5, 0, 36.0)
	_elan = Vector2.ZERO
	_largeur_lisse = largeur * 1.7          # un petit mouvement de zoom, comme une caméra qui s'approche
	_cible_lisse = cible


var _retenue := []


## Garde la vue du joueur avant d'ouvrir un menu, pour y revenir ensuite.
func retenir() -> void:
	_retenue = [cible, largeur]


func revenir() -> void:
	if _retenue.size() == 2:
		cible = _retenue[0]
		largeur = _retenue[1]
		_retenue = []


func montrer(cle: String) -> void:
	_cadrer(Donnees.SALLES[cle].zone, 1.06)


## Amène une salle au milieu de l'écran sans changer de menu, d'assez loin pour voir ses voisines.
func vers(cle: String) -> void:
	_cadrer(Donnees.SALLES[cle].zone, 1.15)


## Boutons + et - de l'écran.
func rapprocher(f: float) -> void:
	largeur = clampf(largeur * f, PRES, LOIN)


## Le joueur est-il en train de bouger la vue ? (l'image est alors plus fréquente)
func en_mouvement() -> bool:
	return not _doigts.is_empty() or _souris or Time.get_ticks_msec() - _bouge < 700 or _cible_lisse.distance_to(cible) > 0.05 or absf(_largeur_lisse - largeur) > 0.1


## Choisit la distance pour que ce rectangle du sol tienne dans la partie libre de l'écran.
func _cadrer(r: Rect2, marge: float) -> void:
	cible = Vector3(r.get_center().x, 0, r.get_center().y)
	_elan = Vector2.ZERO
	var libre := zone.size * get_viewport().get_visible_rect().size
	var l := (r.size.x + r.size.y) * cos(LACET)
	var h := l * sin(TANGAGE) + 2.2
	largeur = maxf(l, h * libre.x / maxf(libre.y, 1.0)) * marge


func _process(delta: float) -> void:
	var k := 1.0 - exp(-delta * 7.0)
	if _doigts.is_empty() and _elan.length() > 6.0:
		_deplacer(_elan * delta)
		_elan *= exp(-delta * 5.5)
	_cible_lisse = _cible_lisse.lerp(cible, k)
	_largeur_lisse = lerpf(_largeur_lisse, largeur, k)
	_placer()


func _placer() -> void:
	var ecran := get_viewport().get_visible_rect().size
	par_pixel = _largeur_lisse / maxf(ecran.x * zone.size.x, 50.0)
	keep_aspect = KEEP_HEIGHT
	size = maxf(par_pixel * ecran.y, 1.0)
	var avant := Vector3(-sin(LACET) * cos(TANGAGE), -sin(TANGAGE), -cos(LACET) * cos(TANGAGE))
	basis = Basis.looking_at(avant)
	var recul := size * 0.66 + 30.0          # assez loin pour voir tout le sol et les immeubles de devant, assez près pour de belles ombres
	far = size * 1.4 + 90.0
	# La zone libre n'est pas au milieu de l'écran quand un menu est ouvert
	var centre := _centre() - ecran * 0.5
	position = _cible_lisse - basis.x * centre.x * par_pixel + basis.y * centre.y * par_pixel - avant * recul


## Milieu de la partie libre de l'écran, en pixels : c'est là que se trouve la cible.
func _centre() -> Vector2:
	return (zone.position + zone.size * 0.5) * get_viewport().get_visible_rect().size


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			if _doigts.is_empty():
				_parcours = 0.0
				_saisir()
			_doigts[e.index] = e.position
			_tenir()
		elif _doigts.has(e.index):      # l'appui a bien commencé sur le décor, pas sur un menu
			_doigts.erase(e.index)
			_tenir()
			if not _doigts.is_empty() or Time.get_ticks_msec() - _bouge > 70:
				_elan = Vector2.ZERO          # le doigt s'est arrêté avant de se lever
			if _doigts.is_empty() and _parcours < 12.0:
				_elan = Vector2.ZERO
				_toucher(e.position)
	elif e is InputEventScreenDrag and _doigts.has(e.index):
		_doigts[e.index] = e.position
		_parcours += e.relative.length()
		if _doigts.size() == 1:
			_glisser(e.position - _milieu)
			_milieu = e.position
		elif _doigts.size() == 2:
			_parcours = 99.0
			_pincer()
	elif e is InputEventMouseButton and e.device != -1:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			_molette(e.position, 0.9)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			_molette(e.position, 1.11)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_parcours = 0.0
				_souris = true
				_saisir()
			elif _souris:
				_souris = false
				if Time.get_ticks_msec() - _bouge > 70:
					_elan = Vector2.ZERO
				if _parcours < 8.0:
					_elan = Vector2.ZERO
					_toucher(e.position)
	elif e is InputEventMouseMotion and e.device != -1 and _souris and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_parcours += e.relative.length()
		_glisser(e.relative)


## Le doigt se pose : la vue s'arrête net, sous le doigt.
func _saisir() -> void:
	cible = _cible_lisse
	largeur = _largeur_lisse
	_elan = Vector2.ZERO
	_bouge = Time.get_ticks_msec()


## Repart de la position actuelle des doigts : rien ne saute quand un doigt se pose ou se lève.
func _tenir() -> void:
	var v := _doigts.values()
	if v.size() == 1:
		_milieu = v[0]
	elif v.size() >= 2:
		_milieu = ((v[0] as Vector2) + v[1]) * 0.5
		_ecart = (v[0] as Vector2).distance_to(v[1])


func _glisser(r: Vector2) -> void:
	var t := Time.get_ticks_msec()
	var duree := maxf(t - _bouge, 4.0) / 1000.0
	_bouge = t
	_elan = _elan.lerp((r / duree).limit_length(1800.0), 0.4)
	_deplacer(r)
	_cible_lisse = cible


## Deux doigts : le point du sol qui est entre eux reste entre eux.
func _pincer() -> void:
	var avant := _milieu
	var ecart := _ecart
	_tenir()
	_bouge = Time.get_ticks_msec()
	_elan = Vector2.ZERO
	if ecart > 1.0 and _ecart > 1.0:
		_zoomer(ecart / _ecart, avant, _milieu)


func _molette(p: Vector2, f: float) -> void:
	_saisir()
	_zoomer(f, p, p)


## Change la distance : ce qui était sous le point `avant` se retrouve sous le point `apres`.
func _zoomer(f: float, avant: Vector2, apres: Vector2) -> void:
	var c := _centre()
	var pp := _largeur_lisse / maxf(get_viewport().get_visible_rect().size.x * zone.size.x, 50.0)
	var l := clampf(_largeur_lisse * f, PRES, LOIN)
	var pp2 := pp * l / _largeur_lisse
	largeur = l
	_largeur_lisse = l
	_aller(cible + _au_sol(avant - c) * pp - _au_sol(apres - c) * pp2)
	_cible_lisse = cible
	par_pixel = pp2


## Déplacement sur l'écran (en pixels) -> déplacement au sol, pour un mètre par pixel.
func _au_sol(r: Vector2) -> Vector3:
	return Vector3(cos(LACET), 0, -sin(LACET)) * r.x + Vector3(sin(LACET), 0, cos(LACET)) * r.y / sin(TANGAGE)


func _deplacer(r: Vector2) -> void:
	_aller(cible - _au_sol(r) * par_pixel)


func _aller(p: Vector3) -> void:
	cible = Vector3(clampf(p.x, -10.0, 80.0), 0, clampf(p.z, -8.0, 66.0))


func _toucher(p: Vector2) -> void:
	if monde:
		var cle := monde.salle_sous(self, p)
		if salle != "":
			var id := monde.place_sous(self, p, salle)
			if id != "":
				place_touchee.emit(id)
				return
		if cle != "":
			salle_touchee.emit(cle)
