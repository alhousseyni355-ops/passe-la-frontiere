class_name CameraJeu
extends Camera3D
## Caméra : glisser pour se déplacer, pincer ou molette pour zoomer, toucher une salle pour y aller.

signal salle_touchee(cle: String)

var cible := Vector3(0, 7.4, 0)
var largeur := 17.0            # nombre d'unités visibles en largeur dans la zone libre
var zone := Rect2(0, 0, 1, 1)  # partie de l'écran non couverte par les menus (de 0 à 1)
var _cible_lisse := Vector3(0, 7.4, 0)
var _largeur_lisse := 26.0
var _doigts := {}
var _parcours := 0.0
var _ecart := 0.0
var monde: Monde


func vue_generale() -> void:
	cible = Vector3(0, 8.1, 0)
	largeur = 16.6


func montrer(cle: String) -> void:
	var s: Dictionary = Donnees.SALLES[cle]
	cible = Vector3(s.cote * Monde.CENTRE * 0.82, s.etage * Monde.ETAGE + 1.75, 0)
	largeur = 10.0


func _process(delta: float) -> void:
	var k := 1.0 - exp(-delta * 6.0)
	_cible_lisse = _cible_lisse.lerp(cible, k)
	_largeur_lisse = lerpf(_largeur_lisse, largeur, k)
	var ecran := get_viewport().get_visible_rect().size
	var libre := Vector2(maxf(ecran.x * zone.size.x, 50.0), maxf(ecran.y * zone.size.y, 50.0))
	# On garde à la fois la largeur demandée et une hauteur correcte
	var unites_larg := maxf(_largeur_lisse, _largeur_lisse * 1.02 * libre.x / libre.y)
	if libre.x > libre.y:
		unites_larg = _largeur_lisse * 1.08 * libre.x / libre.y
	var par_pixel := unites_larg / libre.x
	var hauteur := par_pixel * ecran.y
	var dist := hauteur * 0.5 / tan(deg_to_rad(fov) * 0.5)
	var centre := (zone.position + zone.size * 0.5) * ecran - ecran * 0.5
	var vise := _cible_lisse + Vector3(-centre.x, centre.y, 0) * par_pixel
	var lacet := -0.2 + _cible_lisse.x * 0.012
	var tangage := 0.13
	position = vise + Vector3(sin(lacet) * cos(tangage), sin(tangage), cos(lacet) * cos(tangage)) * dist
	look_at(vise)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			if _doigts.is_empty():
				_parcours = 0.0
			_doigts[e.index] = e.position
			_ecart = _distance()
		else:
			_doigts.erase(e.index)
			if _doigts.is_empty() and _parcours < 12.0:
				_toucher(e.position)
	elif e is InputEventScreenDrag:
		_doigts[e.index] = e.position
		_parcours += e.relative.length()
		if _doigts.size() == 1:
			_glisser(e.relative)
		elif _doigts.size() == 2:
			var d := _distance()
			if _ecart > 0.0 and d > 0.0:
				_zoomer(_ecart / d)
			_ecart = d
			_parcours = 99.0
	elif e is InputEventMouseButton and e.device != -1:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			_zoomer(0.9)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			_zoomer(1.11)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_parcours = 0.0
			elif _parcours < 8.0:
				_toucher(e.position)
	elif e is InputEventMouseMotion and e.device != -1 and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_parcours += e.relative.length()
		_glisser(e.relative)


func _distance() -> float:
	if _doigts.size() < 2:
		return 0.0
	var v := _doigts.values()
	return (v[0] as Vector2).distance_to(v[1])


func _zoomer(f: float) -> void:
	largeur = clampf(largeur * f, 6.0, 30.0)


func _glisser(r: Vector2) -> void:
	var px := _largeur_lisse / maxf(get_viewport().get_visible_rect().size.x * zone.size.x, 1.0)
	cible.x = clampf(cible.x - r.x * px, -11.0, 11.0)
	cible.y = clampf(cible.y + r.y * px, 0.5, 16.0)


func _toucher(p: Vector2) -> void:
	if monde:
		var cle := monde.salle_sous(self, p)
		if cle != "":
			salle_touchee.emit(cle)
