class_name CameraJeu
extends Camera3D
## Caméra vue d'en haut, en biais : glisser pour se déplacer, pincer ou molette pour zoomer,
## toucher une salle pour y aller.

signal salle_touchee(cle: String)
signal place_touchee(id: String)      # un meuble (ou une place vide) de la salle dont le menu est ouvert

const LACET := PI / 4
const TANGAGE := deg_to_rad(38.0)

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
var _ecart := 0.0
var _elan := Vector2.ZERO


func _ready() -> void:
	projection = PROJECTION_ORTHOGONAL
	near = 0.5


## Tout l'immeuble.
func vue_generale() -> void:
	_cadrer(Rect2(0, 0, 62, 46), 0.92)


## Au début d'une partie : l'accueil, le studio et la rédaction.
func vue_depart() -> void:
	cible = Vector3(23.0, 0, 29.0)
	var libre := zone.size * get_viewport().get_visible_rect().size
	largeur = 49.0 if libre.x < libre.y else 70.0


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
	if _doigts.is_empty() and _elan.length() > 4.0:
		_deplacer(_elan * delta)
		_elan *= exp(-delta * 5.0)
	_cible_lisse = _cible_lisse.lerp(cible, k)
	_largeur_lisse = lerpf(_largeur_lisse, largeur, k)
	var ecran := get_viewport().get_visible_rect().size
	par_pixel = _largeur_lisse / maxf(ecran.x * zone.size.x, 50.0)
	keep_aspect = KEEP_HEIGHT
	size = maxf(par_pixel * ecran.y, 1.0)
	var avant := Vector3(-sin(LACET) * cos(TANGAGE), -sin(TANGAGE), -cos(LACET) * cos(TANGAGE))
	basis = Basis.looking_at(avant)
	var recul := size * 0.66 + 30.0          # assez loin pour voir tout le sol et les immeubles de devant, assez près pour de belles ombres
	far = size * 1.4 + 90.0
	if monde:
		monde.portee_ombres(size * 1.32 + 44.0)
	# La zone libre n'est pas au milieu de l'écran quand un menu est ouvert
	var centre := (zone.position + zone.size * 0.5) * ecran - ecran * 0.5
	position = _cible_lisse - basis.x * centre.x * par_pixel + basis.y * centre.y * par_pixel - avant * recul


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			if _doigts.is_empty():
				_parcours = 0.0
			_elan = Vector2.ZERO
			_doigts[e.index] = e.position
			_ecart = _distance()
		elif _doigts.has(e.index):      # l'appui a bien commencé sur le décor, pas sur un menu
			_doigts.erase(e.index)
			if _doigts.is_empty() and _parcours < 12.0:
				_elan = Vector2.ZERO
				_toucher(e.position)
	elif e is InputEventScreenDrag and _doigts.has(e.index):
		_doigts[e.index] = e.position
		_parcours += e.relative.length()
		if _doigts.size() == 1:
			_deplacer(e.relative)
			_elan = e.velocity.limit_length(1600.0)
		elif _doigts.size() == 2:
			var d := _distance()
			if _ecart > 0.0 and d > 0.0:
				_zoomer(_ecart / d)
			_ecart = d
			_parcours = 99.0
			_elan = Vector2.ZERO
	elif e is InputEventMouseButton and e.device != -1:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			_zoomer(0.9)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			_zoomer(1.11)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_parcours = 0.0
				_souris = true
			elif _souris:
				_souris = false
				if _parcours < 8.0:
					_toucher(e.position)
	elif e is InputEventMouseMotion and e.device != -1 and _souris and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_parcours += e.relative.length()
		_deplacer(e.relative)


func _distance() -> float:
	if _doigts.size() < 2:
		return 0.0
	var v := _doigts.values()
	return (v[0] as Vector2).distance_to(v[1])


func _zoomer(f: float) -> void:
	largeur = clampf(largeur * f, 7.0, 110.0)
	_largeur_lisse = lerpf(_largeur_lisse, largeur, 0.5)


## Déplacement du doigt (en pixels) -> déplacement au sol.
func _deplacer(r: Vector2) -> void:
	var droite := Vector3(cos(LACET), 0, -sin(LACET))
	var vers_nous := Vector3(sin(LACET), 0, cos(LACET))
	var d := (droite * -r.x - vers_nous * r.y / sin(TANGAGE)) * par_pixel
	cible.x = clampf(cible.x + d.x, -10.0, 80.0)
	cible.z = clampf(cible.z + d.z, -8.0, 66.0)
	_cible_lisse = _cible_lisse.lerp(cible, 0.6)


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
