class_name Personnage
extends Node3D
## Un membre de l'équipe : son corps, sa marche, l'ascenseur, les chaises.

signal arrive

const VITESSE := 4.6
const PEAUX := [Color("5b3a29"), Color("7a4b32"), Color("96603f"), Color("4a2e21"), Color("c98f6b"), Color("e6b894")]
const HABITS := [Color("e4572e"), Color("2e86ab"), Color("f2b134"), Color("5d9c59"), Color("a23b72"), Color("eeeeee"), Color("3d5a80"), Color("ee8b60")]

var corps: Node3D
var _jambes: Array[Node3D] = []
var _bras: Array[Node3D] = []
var _socle: MeshInstance3D
var _chemin: Array = []
var _phase := 0.0
var _assis := false
var _regard := 0.0
var _travail := false
var _dans_ascenseur := false
var marche := false
var dehors := false


## options : femme, peau, habit, pantalon, coiffure, accessoire
func creer(o: Dictionary) -> Personnage:
	var graine: int = o.get("look", 0)
	var peau: Color = o.get("peau", PEAUX[graine % PEAUX.size()])
	var habit: Color = o.get("habit", HABITS[int(graine / 7.0) % HABITS.size()])
	var pantalon: Color = o.get("pantalon", [Color("26324a"), Color("3c3c46"), Color("5a4632"), Color("1f2a30")][int(graine / 3.0) % 4])
	var femme: bool = o.get("femme", false)
	var acc: String = o.get("accessoire", "")
	corps = Node3D.new()
	add_child(corps)
	var m := Maquette.new()
	# Buste
	m.cylindre(Vector3(0, 0.62, 0), 0.185, 0.235, 0.36, habit, 14)
	m.boule(Vector3(0, 0.98, 0), Vector3(0.235, 0.13, 0.2), habit)
	if femme and graine % 2 == 0 and acc != "gilet":
		m.cylindre(Vector3(0, 0.36, 0), 0.29, 0.185, 0.3, pantalon, 14)
	else:
		m.cylindre(Vector3(0, 0.54, 0), 0.18, 0.19, 0.1, pantalon, 14)
	m.cylindre(Vector3(0, 1.04, 0), 0.075, 0.075, 0.12, peau, 10)
	# Tête
	var t := Vector3(0, 1.34, 0)
	m.boule(t, Vector3(0.235, 0.26, 0.23), peau, 18, 12)
	m.boule(t + Vector3(0, -0.03, 0.225), Vector3(0.035, 0.03, 0.035), peau.darkened(0.12), 8, 6)
	for c in [-1, 1]:
		m.boule(t + Vector3(0.085 * c, 0.03, 0.196), Vector3(0.036, 0.044, 0.022), Color("ffffff"), 10, 6)
		m.boule(t + Vector3(0.083 * c, 0.028, 0.213), Vector3(0.02, 0.026, 0.014), Color("16161a"), 8, 6)
		m.boite(t + Vector3(0.085 * c, 0.098, 0.2), Vector3(0.075, 0.016, 0.02), Color("1d1512"))
		m.boule(t + Vector3(0.235 * c, 0, 0), Vector3(0.035, 0.055, 0.04), peau.darkened(0.06), 8, 6)
	m.boite(t + Vector3(0, -0.105, 0.2), Vector3(0.085, 0.018, 0.02), Color("9c3d3d") if femme else peau.darkened(0.35))
	_coiffure(m, t, femme, o.get("coiffure", graine % 5), graine)
	match acc:
		"gilet":
			m.cylindre(Vector3(0, 0.66, 0), 0.21, 0.25, 0.3, Color("2b3550"), 14)
			m.boite(Vector3(0, 0.82, 0.235), Vector3(0.24, 0.075, 0.02), Color("ffffff"))
			m.boite(Vector3(0, 0.82, 0.247), Vector3(0.2, 0.025, 0.01), Color("d7263d"))
		"costume":
			m.boite(Vector3(0, 0.86, 0.215), Vector3(0.12, 0.26, 0.03), Color("ffffff"))
			m.boite(Vector3(0, 0.84, 0.234), Vector3(0.04, 0.24, 0.02), Color("d7263d"))
		"casquette":
			m.boule(t + Vector3(0, 0.05, -0.005), Vector3(0.25, 0.235, 0.245), habit.darkened(0.25), 16, 6, 0.0, 0.48)
			m.boite(t + Vector3(0, 0.075, 0.26), Vector3(0.24, 0.025, 0.2), habit.darkened(0.35))
		"tablier":
			m.boite(Vector3(0, 0.7, 0.2), Vector3(0.26, 0.4, 0.06), Color("f4f6f8"))
		"casque":
			m.boule(t + Vector3(-0.25, 0, 0), Vector3(0.05, 0.08, 0.08), Color("22252b"), 10, 6)
			m.boule(t + Vector3(0.25, 0, 0), Vector3(0.05, 0.08, 0.08), Color("22252b"), 10, 6)
	m.poser(corps)
	for c in [-1, 1]:
		var j := _membre(Vector3(0.095 * c, 0.6, 0), 0.078, 0.53, peau if femme and graine % 2 == 0 and acc != "gilet" else pantalon, Color("1c1c22"), true)
		_jambes.append(j)
		var b := _membre(Vector3(0.265 * c, 0.98, 0), 0.06, 0.42, habit, peau, false)
		b.rotation.z = 0.13 * c
		_bras.append(b)
	# Ombre au sol et plateforme d'ascenseur
	var o1 := Maquette.new()
	o1.cylindre(Vector3(0, 0.012, 0), 0.27, 0.27, 0.004, Color(0, 0, 0, 0.28), 16)
	var ombre := o1.poser(self, true)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0, 0, 0, 0.22)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ombre.material_override = mat
	var o2 := Maquette.new()
	o2.cylindre(Vector3(0, -0.07, 0), 0.5, 0.5, 0.07, Color("ffc93c"), 20)
	_socle = o2.poser(self)
	_socle.visible = false
	return self


func _membre(p: Vector3, r: float, l: float, col: Color, bout: Color, jambe: bool) -> Node3D:
	var n := Node3D.new()
	n.position = p
	corps.add_child(n)
	var m := Maquette.new()
	m.cylindre(Vector3(0, -l, 0), r * 0.85, r, l, col, 10)
	if jambe:
		m.boite(Vector3(0, -l - 0.035, 0.045), Vector3(0.13, 0.08, 0.24), bout)
	else:
		m.boule(Vector3(0, -l - 0.03, 0), Vector3(0.062, 0.07, 0.062), bout, 10, 6)
	m.poser(n)
	return n


func _coiffure(m: Maquette, t: Vector3, femme: bool, style: int, graine: int) -> void:
	var noir: Color = [Color("17110f"), Color("241813"), Color("3a2418"), Color("101014")][graine % 4]
	var arriere := Basis(Vector3.RIGHT, -0.42)
	if femme:
		match style % 5:
			0:  # chignon
				m.boule(t + Vector3(0, 0.02, -0.01), Vector3(0.255, 0.275, 0.25), noir, 16, 7, 0.0, 0.52, arriere)
				m.boule(t + Vector3(0, 0.3, -0.08), Vector3(0.115, 0.11, 0.115), noir)
			1:  # afro
				m.boule(t + Vector3(0, 0.1, -0.06), Vector3(0.35, 0.32, 0.31), noir, 16, 9, 0.0, 0.66, arriere)
			2:  # foulard
				var f: Color = [Color("e4572e"), Color("2f9c95"), Color("7b4fa3"), Color("f2b134")][graine % 4]
				m.boule(t + Vector3(0, 0.02, -0.012), Vector3(0.262, 0.29, 0.262), f, 16, 8, 0.0, 0.6, arriere)
				m.boule(t + Vector3(0, -0.2, -0.05), Vector3(0.21, 0.12, 0.19), f)
			3:  # tresses longues
				m.boule(t + Vector3(0, 0.02, -0.01), Vector3(0.258, 0.278, 0.255), noir, 16, 8, 0.0, 0.56, arriere)
				for k in 5:
					var a := lerpf(-1.1, 1.1, k / 4.0)
					m.cylindre(t + Vector3(sin(a) * 0.21, -0.38, -cos(a) * 0.17 - 0.03), 0.028, 0.045, 0.42, noir, 7)
			4:  # carré
				m.boule(t + Vector3(0, 0.0, -0.03), Vector3(0.275, 0.29, 0.255), noir, 16, 9, 0.0, 0.68, arriere)
	else:
		match style % 5:
			0, 3:  # court
				m.boule(t + Vector3(0, 0.02, -0.012), Vector3(0.246, 0.262, 0.243), noir, 16, 7, 0.0, 0.47, arriere)
			1:  # haut
				m.boule(t + Vector3(0, 0.02, -0.012), Vector3(0.246, 0.262, 0.243), noir, 16, 7, 0.0, 0.47, arriere)
				m.cylindre(t + Vector3(0, 0.16, -0.02), 0.2, 0.19, 0.15, noir, 14)
			2:  # rasé, barbe
				m.boule(t + Vector3(0, -0.1, 0.02), Vector3(0.222, 0.19, 0.216), noir, 16, 5, 0.62, 1.0)
			4:  # afro court
				m.boule(t + Vector3(0, 0.06, -0.03), Vector3(0.285, 0.275, 0.265), noir, 16, 8, 0.0, 0.55, arriere)


# ---------------------------------------------------------------- Déplacements

func etage() -> int:
	return clampi(int(round(position.y / Monde.ETAGE)), 0, 3)


## Va à un poste : {x, z, etage, assis, regard, travail, dehors}
func aller(poste: Dictionary) -> void:
	_chemin = []
	_assis = false
	_travail = false
	visible = true
	dehors = false
	var p := position
	if _dans_ascenseur:
		p.y = etage() * Monde.ETAGE
	var y2: float = poste.etage * Monde.ETAGE
	if absf(p.y - y2) > 0.1 or _dans_ascenseur:
		if not _dans_ascenseur:
			_chemin.append({"p": Vector3(p.x, p.y, Monde.COULOIR)})
			_chemin.append({"p": Vector3(0, p.y, Monde.COULOIR)})
			_chemin.append({"p": Vector3(0, p.y, -0.3)})
		_chemin.append({"p": Vector3(0, y2, -0.3), "ascenseur": true})
		_chemin.append({"p": Vector3(0, y2, Monde.COULOIR)})
	else:
		_chemin.append({"p": Vector3(p.x, p.y, Monde.COULOIR)})
	_chemin.append({"p": Vector3(poste.x, y2, Monde.COULOIR)})
	_chemin.append({"p": Vector3(poste.x, y2, poste.z), "fin": poste})


## Se place tout de suite, sans marcher (chargement d'une partie).
func placer(poste: Dictionary) -> void:
	_chemin = []
	position = Vector3(poste.x, poste.etage * Monde.ETAGE, poste.z)
	_installer(poste)


func _installer(poste: Dictionary) -> void:
	_assis = poste.get("assis", false)
	_travail = poste.get("travail", false)
	_regard = poste.get("regard", 0.0)
	dehors = poste.get("dehors", false)
	visible = not dehors
	marche = false
	_dans_ascenseur = false
	arrive.emit()


func _process(delta: float) -> void:
	var v := 0.0 if Partie.vitesse == 0 or Partie.en_attente else (1.0 + 0.6 * (Partie.vitesse - 1))
	if Partie.active and Partie.est_nuit():
		v *= 3.0
	var pas := VITESSE * v * delta
	marche = _chemin.size() > 0
	while pas > 0.0 and _chemin.size() > 0:
		var c: Dictionary = _chemin[0]
		_dans_ascenseur = c.get("ascenseur", false)
		var ecart: Vector3 = c.p - position
		var dist := ecart.length()
		if dist > 0.02 and not _dans_ascenseur:
			_regard = atan2(ecart.x, ecart.z)
		elif _dans_ascenseur:
			_regard = 0.0
		if dist <= pas:
			position = c.p
			pas -= dist
			_chemin.pop_front()
			_dans_ascenseur = false
			if c.has("fin"):
				_installer(c.fin)
		else:
			position += ecart / dist * pas
			pas = 0.0
	_socle.visible = _dans_ascenseur
	corps.rotation.y = lerp_angle(corps.rotation.y, _regard, minf(1.0, delta * 12.0))
	_animer(delta, maxf(v, 0.0))


func _animer(delta: float, v: float) -> void:
	var a_pied := marche and not _dans_ascenseur
	_phase += delta * (11.0 if a_pied else 2.2) * maxf(v, 0.0 if a_pied else 0.6)
	var k := minf(1.0, delta * 12.0)
	var balance := sin(_phase) * 0.75 if a_pied else 0.0
	corps.position.y = lerpf(corps.position.y, (absf(cos(_phase)) * 0.045 if a_pied else (-0.17 if _assis else sin(_phase) * 0.008)), k)
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		_jambes[i].rotation.x = lerp_angle(_jambes[i].rotation.x, -1.45 if _assis else balance * s, k)
		var bras := -balance * s * 0.8
		if _travail:
			bras = -1.05 + sin(_phase * 3.0 + i * 1.7) * 0.12
		elif _assis:
			bras = -0.55
		_bras[i].rotation.x = lerp_angle(_bras[i].rotation.x, bras, k)
