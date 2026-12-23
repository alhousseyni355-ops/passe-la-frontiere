class_name CameraJeu
extends Camera3D
## Caméra vue d'en haut, en biais : glisser pour se déplacer, pincer ou molette pour zoomer,
## toucher une salle pour y aller.

signal salle_touchee(cle: String)

const LACET := PI / 4
const TANGAGE := deg_to_rad(38.0)

var cible := Vector3(24.5, 0, 17)
var largeur := 34.0            # nombre de mètres visibles en largeur dans la zone libre
var zone := Rect2(0, 0, 1, 1)  # partie de l'écran non couverte par les menus (de 0 à 1)
var par_pixel := 0.05
var monde: Monde
var _cible_lisse := Vector3(20, 0, 14)
var _largeur_lisse := 60.0
var _doigts := {}
var _souris := false
var _parcours := 0.0
var _ecart := 0.0
var _elan := Vector2.ZERO


func _ready() -> void:
	projection = PROJECTION_ORTHOGONAL
	near = 0.5
	far = 220.0


func _large() -> bool:
	return zone.size.x * get_viewport().get_visible_rect().size.x > zone.size.y * get_viewport().get_visible_rect().size.y


func vue_generale() -> void:
	cible = Vector3(20.5, 0, 15.0)
	largeur = 62.0 if _large() else 47.0


## Au début d'une partie : l'accueil et les salles autour, d'assez près.
func vue_depart() -> void:
	cible = Vector3(24.5, 0, 17.0)
	largeur = 46.0 if _large() else 27.0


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
	var r: Rect2 = Decor.PLAN[cle]
	cible = Vector3(r.get_center().x, 0, r.get_center().y)
	largeur = 26.0 if _large() else 17.0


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
	# La zone libre n'est pas au milieu de l'écran quand un menu est ouvert
	var centre := (zone.position + zone.size * 0.5) * ecran - ecran * 0.5
	position = _cible_lisse - basis.x * centre.x * par_pixel + basis.y * centre.y * par_pixel - avant * 70.0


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
	largeur = clampf(largeur * f, 8.0, 80.0)
	_largeur_lisse = lerpf(_largeur_lisse, largeur, 0.5)


## Déplacement du doigt (en pixels) -> déplacement au sol.
func _deplacer(r: Vector2) -> void:
	var droite := Vector3(cos(LACET), 0, -sin(LACET))
	var vers_nous := Vector3(sin(LACET), 0, cos(LACET))
	var d := (droite * -r.x - vers_nous * r.y / sin(TANGAGE)) * par_pixel
	cible.x = clampf(cible.x + d.x, -4.0, 54.0)
	cible.z = clampf(cible.z + d.z, -3.0, 38.0)
	_cible_lisse = _cible_lisse.lerp(cible, 0.6)


func _toucher(p: Vector2) -> void:
	if monde:
		var cle := monde.salle_sous(self, p)
		if cle != "":
			salle_touchee.emit(cle)
