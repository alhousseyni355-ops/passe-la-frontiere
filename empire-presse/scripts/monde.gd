class_name Monde
extends Node3D
## Le décor 3D : l'immeuble en coupe (8 salles), la rue, la ville, le ciel, et l'équipe qui y vit.

const LARG := 6.0        # largeur d'une salle
const ETAGE := 3.5       # hauteur d'un étage
const PROF := 4.4        # profondeur
const COULOIR := 1.55    # les gens marchent devant les meubles, sur cette ligne
const CENTRE := 4.0      # distance entre le milieu de l'immeuble et le milieu d'une salle

const BLANC := Color("f6f4ee")
const BOIS := Color("b98252")
const BOIS_FONCE := Color("7d5232")
const NOIR := Color("20242e")
const GRIS := Color("8b93a1")
const VERT := Color("4e9b57")
const ROUGE := Color("d7263d")
const OR := Color("ffc93c")

var salles := {}              # cle -> Node3D
var lampes := {}              # cle -> OmniLight3D
var gens := {}                # cle ou id -> Personnage
var directeur: Personnage
var _soleil: DirectionalLight3D
var _env: Environment
var _ciel: ShaderMaterial
var _fenetres: StandardMaterial3D
var _reverberes: StandardMaterial3D
var _antenne: Label3D
var _antenne_fond: MeshInstance3D
var _en_direct := false
var _voitures := []
var _camion: Node3D
var _camion_t := -1.0
var _tour := 0.0
var _police: Font
var _travaux := {}


func _ready() -> void:
	_police = load("res://assets/polices/BarlowCondensed-Bold.woff2")
	_lumiere()
	_ville()
	_rue()
	_immeuble()
	Partie.evenement.connect(_sur_evenement)


## Appelé quand une partie commence ou se charge : place tout le monde.
func installer() -> void:
	for k in gens:
		gens[k].queue_free()
	gens = {}
	for cle in Donnees.SALLES:
		_construire_salle(cle)
	for k in Donnees.PERSONNEL:
		var o := {"femme": Donnees.PERSONNEL[k].femme}
		match k:
			"receptionniste": o.merge({"look": 21, "coiffure": 2, "habit": Color("2f6f9f"), "peau": Personnage.PEAUX[1]})
			"nettoyeur": o.merge({"look": 3, "coiffure": 0, "habit": Color("2fa39a"), "pantalon": Color("23766f"), "accessoire": "tablier", "peau": Personnage.PEAUX[0]})
			"technicien": o.merge({"look": 5, "coiffure": 4, "habit": Color("6b7486"), "accessoire": "casque", "peau": Personnage.PEAUX[4]})
			"chef": o.merge({"look": 9, "coiffure": 1, "habit": Color("6d3b8f"), "peau": Personnage.PEAUX[2]})
			"presentateur": o.merge({"look": 11, "coiffure": 4, "habit": ROUGE, "peau": Personnage.PEAUX[1]})
			"cadreur": o.merge({"look": 13, "coiffure": 0, "habit": Color("33363f"), "accessoire": "casquette", "peau": Personnage.PEAUX[3]})
		_ajouter(k, o)
	directeur = _ajouter("directeur", {"look": 2, "femme": false, "coiffure": 1, "habit": Color("1d2f5c"), "pantalon": Color("1d2f5c"), "accessoire": "costume", "peau": Personnage.PEAUX[1]})
	for j in Partie.d.journalistes:
		_ajouter_journaliste(j)
	var present: bool = Partie.d.minute >= Donnees.ARRIVEE and Partie.d.minute < Donnees.DESCENTE
	for k in gens:
		gens[k].placer(_poste(k) if present else _maison())
	for j in Partie.d.journalistes:
		if j.etat in ["mission", "mission_nuit", "maison"]:
			gens[j.id].placer(_maison())


func _ajouter(cle, o: Dictionary) -> Personnage:
	var p := Personnage.new().creer(o)
	add_child(p)
	gens[cle] = p
	return p


func _ajouter_journaliste(j: Dictionary) -> void:
	_ajouter(j.id, {"look": j.look, "femme": j.femme, "accessoire": "gilet"})


# ---------------------------------------------------------------- Où va chacun

func x_salle(cle: String) -> float:
	return Donnees.SALLES[cle].cote * CENTRE


func _en(cle: String, dx: float, z: float, regard := 0.0, assis := false, travail := false) -> Dictionary:
	return {"etage": Donnees.SALLES[cle].etage, "x": x_salle(cle) + dx, "z": z, "regard": regard, "assis": assis, "travail": travail}


func _maison() -> Dictionary:
	return {"etage": 0, "x": -17.0, "z": 3.4, "dehors": true}


func _bureau(rang: int) -> Dictionary:
	# 7 bureaux : 4 devant le mur, 3 au milieu
	if rang < 4:
		return _en("journalistes", -2.1 + rang * 1.4, -1.02, PI, true, true)
	return _en("journalistes", -1.4 + (rang - 4) * 1.4, 0.62, PI, true, true)


func _poste(cle) -> Dictionary:
	match cle:
		"receptionniste": return _en("accueil", 0.9, -1.0, 0.0, false, true)
		"nettoyeur": return _en("nettoyage", -0.4, 0.2, 0.3)
		"technicien": return _en("technique", -0.7, -0.35, PI, true, true)
		"chef": return _en("redaction", 1.2, -1.0, 0.0, true, true)
		"presentateur": return _en("redaction", -1.5, 0.5, 0.5)
		"cadreur": return _en("technique", 1.5, 0.3, -0.6)
		"directeur": return _en("accueil", -0.9, 0.9, 0.3)
	var rang := 0
	for j in Partie.d.journalistes:
		if j.id == cle:
			break
		rang += 1
	return _bureau(rang)


func _sur_evenement(nom: String, infos: Dictionary) -> void:
	match nom:
		"arrivee":
			var i := 0
			for k in gens:
				if _en_mission(k):
					continue
				_plus_tard(0.35 * i, k, _poste(k))
				i += 1
		"descente":
			var i := 0
			for k in gens:
				if gens[k].dehors and gens[k]._chemin.is_empty():
					continue
				_plus_tard(0.25 * i, k, _maison())
				i += 1
		"mission", "depart":
			if gens.has(infos.id):
				gens[infos.id].aller(_maison())
				if nom == "depart":
					var p: Personnage = gens[infos.id]
					gens.erase(infos.id)
					p.arrive.connect(p.queue_free)
		"retour", "libre":
			if gens.has(infos.id):
				gens[infos.id].aller(_poste(infos.id))
		"recrue":
			var j = Partie.journaliste(infos.id)
			_ajouter_journaliste(j)
			gens[j.id].placer(_maison())
			gens[j.id].aller(_poste(j.id))
		"pause":
			if gens.has(infos.id):
				var n: int = infos.id % 3
				gens[infos.id].aller([_en("pause", -1.75, -1.0, 0.0, true), _en("pause", -0.95, -1.0, 0.0, true), _en("pause", 0.55, 0.3, 0.9, true)][n])
		"reunion":
			var i := 0
			for j in Partie.d.journalistes:
				if j.etat == "reunion":
					var cote := -1.0 if i % 2 == 0 else 1.0
					gens[j.id].aller(_en("reunion", -1.2 + int(i / 2.0) * 0.9, 0.05 + 0.98 * (0.0 if cote > 0 else -1.0) + (0.75 if cote > 0 else 0.0), PI if cote > 0 else 0.0, true))
					i += 1
			gens.chef.aller(_en("reunion", 1.9, -0.3, -PI / 2))
			directeur.aller(_en("reunion", -2.2, -0.3, PI / 2))
		"reunion_fin":
			gens.chef.aller(_poste("chef"))
		"preparation":
			gens.presentateur.aller(_en("studio", -0.55, -0.95, 0.0, true))
			gens.cadreur.aller(_en("studio", 1.0, 0.95, PI + 0.55, false, true))
		"antenne_debut":
			_antenne_active(true)
			gens.presentateur.aller(_en("studio", -0.55, -0.95, 0.0, true, true))
		"antenne_fin":
			_antenne_active(false)
			gens.presentateur.aller(_poste("presentateur"))
			gens.cadreur.aller(_poste("cadreur"))
		"travaux":
			_construire_salle(infos.salle)
			_confettis(infos.salle)
		"livraison", "bouclage":
			_camion_t = 0.0


func _en_mission(k) -> bool:
	var j = Partie.journaliste(k) if typeof(k) == TYPE_INT else null
	return j != null and j.etat == "mission"


func _plus_tard(s: float, cle, poste: Dictionary) -> void:
	var t := create_tween()
	t.tween_interval(s)
	t.tween_callback(func():
		if gens.has(cle):
			gens[cle].aller(poste))


## Le directeur (toi) se rend dans la salle que tu touches.
func visiter(cle: String) -> void:
	if directeur and Partie.d.minute >= Donnees.ARRIVEE and Partie.d.minute < Donnees.DESCENTE:
		directeur.aller(_en(cle, -0.3 if cle != "studio" else 2.2, 1.2, 0.2))


func _antenne_active(oui: bool) -> void:
	_en_direct = oui


# ---------------------------------------------------------------- Lumière et temps qui passe

func _lumiere() -> void:
	_soleil = DirectionalLight3D.new()
	_soleil.rotation_degrees = Vector3(-42, 28, 0)
	_soleil.shadow_enabled = true
	_soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_soleil.directional_shadow_max_distance = 90.0
	_soleil.shadow_bias = 0.06
	_soleil.shadow_blur = 1.4
	add_child(_soleil)
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	# Ciel : un grand panneau dégradé, avec étoiles la nuit
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec3 haut; uniform vec3 bas; uniform float nuit;
float h(vec2 p){ return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec3 c = mix(haut, bas, smoothstep(0.36, 0.72, UV.y));
	vec2 g = UV * vec2(140.0, 80.0);
	vec2 i = floor(g);
	float e = step(0.985, h(i)) * smoothstep(0.16, 0.02, length(fract(g) - 0.5));
	ALBEDO = pow(c + e * nuit * 0.8, vec3(2.2));
}"""
	_ciel = ShaderMaterial.new()
	_ciel.shader = sh
	var q := QuadMesh.new()
	q.size = Vector2(260, 130)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = _ciel
	mi.position = Vector3(0, 30, -60)
	add_child(mi)


func _process(delta: float) -> void:
	if Partie.d.is_empty():
		_ambiance(10.5)
		return
	var h: float = Partie.d.minute / 60.0
	_ambiance(h)
	var bouge := Partie.vitesse > 0 and not Partie.en_attente
	# Enseigne EN DIRECT qui clignote
	if _antenne:
		var allume := _en_direct and fmod(Time.get_ticks_msec() / 1000.0, 1.0) < 0.7
		_antenne.modulate = Color("ffffff") if allume else Color(1, 1, 1, 0.25)
		(_antenne_fond.material_override as StandardMaterial3D).albedo_color = Color("ff2a3f") if allume else Color("4a1820")
	# Voitures
	if bouge:
		for v in _voitures:
			v.n.position.x += v.v * delta
			if absf(v.n.position.x) > 46.0:
				v.n.position.x = -signf(v.v) * 46.0
				v.n.visible = not Partie.est_nuit() or randf() < 0.35
		if _camion_t >= 0.0:
			_camion_t += delta
			_camion.visible = true
			_camion.position.x = lerpf(-44.0, -10.4, smoothstep(0.0, 2.6, _camion_t)) if _camion_t < 5.0 else lerpf(-10.4, 46.0, smoothstep(5.0, 8.5, _camion_t))
			if _camion_t > 8.6:
				_camion_t = -1.0
				_camion.visible = false
		# L'agent de nettoyage fait sa ronde
		_tour += delta
		if _tour > 7.0 and gens.has("nettoyeur") and Partie.d.minute > Donnees.ARRIVEE + 30 and Partie.d.minute < Donnees.DESCENTE:
			_tour = 0.0
			var cles: Array = Donnees.SALLES.keys()
			gens.nettoyeur.aller(_en(cles[randi() % cles.size()], randf_range(-1.8, 1.8), 1.35, 0.4, false, true) if randf() < 0.8 else _poste("nettoyeur"))


func _ambiance(h: float) -> void:
	# clef : heure, haut du ciel, bas du ciel, soleil, énergie, ambiance
	var clefs := [
		[0.0, Color("1a2560"), Color("4a5596"), Color("7f95ff"), 0.10, 0.34], [5.0, Color("232f70"), Color("8a6294"), Color("93a0ff"), 0.14, 0.36],
		[6.5, Color("5a86c8"), Color("ffc08a"), Color("ffc48e"), 0.55, 0.52], [8.5, Color("4fa3e3"), Color("cfeaf7"), Color("fff1d8"), 0.95, 0.62],
		[13.0, Color("3f97de"), Color("d5effa"), Color("fffaf0"), 1.05, 0.66], [17.0, Color("5299d4"), Color("ffe0ae"), Color("ffe2b4"), 0.95, 0.62],
		[18.8, Color("3d4c96"), Color("ff955f"), Color("ffa066"), 0.5, 0.5], [20.0, Color("222c6c"), Color("7d5c9c"), Color("8f9cff"), 0.16, 0.38],
		[24.0, Color("1a2560"), Color("4a5596"), Color("7f95ff"), 0.10, 0.34]]
	var a: Array = clefs[0]
	var b: Array = clefs[1]
	for i in clefs.size() - 1:
		if h >= clefs[i][0] and h <= clefs[i + 1][0]:
			a = clefs[i]
			b = clefs[i + 1]
	var t: float = (h - a[0]) / maxf(b[0] - a[0], 0.001)
	var haut: Color = a[1].lerp(b[1], t)
	var bas: Color = a[2].lerp(b[2], t)
	var nuit := clampf(maxf((6.6 - h) / 1.4, (h - 18.2) / 1.6), 0.0, 1.0)
	_ciel.set_shader_parameter("haut", Vector3(haut.r, haut.g, haut.b))
	_ciel.set_shader_parameter("bas", Vector3(bas.r, bas.g, bas.b))
	_ciel.set_shader_parameter("nuit", nuit)
	_env.background_color = bas
	_soleil.light_color = a[3].lerp(b[3], t)
	_soleil.light_energy = lerpf(a[4], b[4], t)
	_env.ambient_light_color = Color("dfe8ff").lerp(Color("8a94d8"), nuit)
	_env.ambient_light_energy = lerpf(a[5], b[5], t)
	_fenetres.albedo_color = Color("6d8fb4").lerp(Color("ffd27a"), nuit)
	_reverberes.albedo_color = Color("d9dde2").lerp(Color("ffe6a3"), nuit)
	# Les lampes des salles s'éteignent après la descente
	var ouvert := h >= 6.8 and h < 22.25
	for cle in lampes:
		var cible := lerpf(0.35, 1.5, nuit) if ouvert else 0.0
		if cle == "accueil" and not ouvert:
			cible = 0.7
		if _en_direct and cle == "studio":
			cible += 0.5
		lampes[cle].light_energy = lerpf(lampes[cle].light_energy, cible, 0.08)


# ---------------------------------------------------------------- Ville et rue

func _ville() -> void:
	var m := Maquette.new()
	var f := Maquette.new()
	var r := RandomNumberGenerator.new()
	r.seed = 12
	var tons := [Color("8fa3bd"), Color("a7b4c6"), Color("7c90ad"), Color("b7a99a"), Color("9a8f9f"), Color("c0b29c")]
	for rang in 3:
		var z := -17.0 - rang * 11.0
		var x := -58.0
		while x < 58.0:
			var l := r.randf_range(4.0, 7.5)
			var h := r.randf_range(4.0, 9.0) + rang * 4.0
			var c: Color = tons[r.randi() % tons.size()].lerp(Color("a9c3dc"), rang * 0.26)
			m.boite(Vector3(x + l / 2, h / 2, z), Vector3(l, h, 5), c, 0.0, 0.8)
			m.boite(Vector3(x + l / 2, h + 0.12, z), Vector3(l + 0.3, 0.24, 5.3), c.lightened(0.18))
			if r.randf() < 0.4:
				m.cylindre(Vector3(x + l * 0.7, h, z), 0.6, 0.6, 1.1, c.darkened(0.2), 10)
			var fx := x + 0.8
			while fx < x + l - 0.6:
				var fy := 1.4
				while fy < h - 0.7:
					if r.randf() < 0.66:
						f.boite(Vector3(fx, fy, z + 2.52), Vector3(0.6, 0.8, 0.05), Color.WHITE, 0.0, 1.0)
					fy += 1.6
				fx += 1.25
			x += l + r.randf_range(0.2, 1.4)
	m.poser(self).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mf := f.poser(self, true)
	_fenetres = StandardMaterial3D.new()
	_fenetres.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mf.material_override = _fenetres


func _rue() -> void:
	var m := Maquette.new()
	m.boite(Vector3(0, -0.3, -20), Vector3(130, 0.5, 40), Color("93b083"), 0.0, 1.0)     # pelouse
	m.boite(Vector3(0, -0.15, 2.4), Vector3(130, 0.3, 5.2), Color("cfc8bb"), 0.0, 0.9)    # trottoir
	for i in 44:
		m.boite(Vector3(-44 + i * 2.05, 0.003, 3.6), Vector3(0.03, 0.01, 2.6), Color("b5ad9f"))
	m.boite(Vector3(0, -0.12, 5.05), Vector3(130, 0.3, 0.16), Color("a59d90"))
	m.boite(Vector3(0, -0.3, 8.4), Vector3(130, 0.3, 6.6), Color("4b505c"), 0.0, 1.0)     # route
	for i in 26:
		m.boite(Vector3(-52 + i * 4.2, -0.142, 8.4), Vector3(2.0, 0.02, 0.16), Color("f1eee4"))
	m.boite(Vector3(0, -0.15, 14.0), Vector3(130, 0.3, 4.6), Color("c5beb1"), 0.0, 0.9)
	var lum := Maquette.new()
	for x in [-24.0, -12.5, 12.0, 23.5]:
		m.cylindre(Vector3(x, 0, 4.4), 0.09, 0.06, 4.6, Color("39404d"), 8)
		m.boite(Vector3(x, 4.6, 4.7), Vector3(0.12, 0.1, 0.9), Color("39404d"))
		lum.boite(Vector3(x, 4.52, 5.0), Vector3(0.24, 0.08, 0.4), Color.WHITE, 0.0, 1.0)
	for a in [[-18.5, 1.6, 1.15], [-28.0, 2.0, 1.3], [16.0, 1.4, 1.2], [20.0, -2.0, 1.45], [28.5, 1.8, 1.1], [-14.5, -3.5, 1.35], [12.5, -4.0, 1.1]]:
		var p := Vector3(a[0], 0, a[1])
		var s: float = a[2]
		m.cylindre(p, 0.2 * s, 0.13 * s, 1.9 * s, Color("7b5534"), 9)
		m.boule(p + Vector3(0, 2.7, 0) * s, Vector3(1.15, 1.05, 1.15) * s, Color("5c9a4a"), 14, 9)
		m.boule(p + Vector3(0.65, 2.25, 0.3) * s, Vector3(0.75, 0.65, 0.7) * s, Color("6aa956"), 12, 7)
		m.boule(p + Vector3(-0.7, 2.35, 0.1) * s, Vector3(0.7, 0.62, 0.7) * s, Color("51903f"), 12, 7)
	# Kiosque à journaux et banc
	m.boite(Vector3(10.6, 1.15, 2.4), Vector3(2.2, 2.3, 1.5), Color("2f6d5a"))
	m.boite(Vector3(10.6, 2.45, 2.55), Vector3(2.7, 0.22, 2.1), Color("e8b04a"))
	m.boite(Vector3(10.6, 0.95, 3.2), Vector3(1.9, 0.12, 0.5), BOIS)
	for i in 5:
		m.boite(Vector3(9.9 + i * 0.36, 1.04, 3.22), Vector3(0.28, 0.06, 0.36), [BLANC, Color("dfe6ee"), Color("f0dcae")][i % 3])
	for i in 4:
		m.boite(Vector3(9.95 + i * 0.44, 1.65, 3.16), Vector3(0.34, 0.46, 0.03), [ROUGE, Color("3457d5"), OR, BLANC][i])
	m.boite(Vector3(-10.0, 0.45, 1.6), Vector3(2.0, 0.1, 0.55), BOIS)
	m.boite(Vector3(-10.0, 0.8, 1.35), Vector3(2.0, 0.4, 0.08), BOIS)
	for dx in [-0.8, 0.8]:
		m.boite(Vector3(-10.0 + dx, 0.2, 1.6), Vector3(0.1, 0.4, 0.5), NOIR)
	m.poser(self)
	var l := lum.poser(self, true)
	_reverberes = StandardMaterial3D.new()
	_reverberes.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	l.material_override = _reverberes
	for v in [[-20.0, 6.9, 5.2, Color("e4572e")], [8.0, 6.9, 5.2, Color("f2f2f2")], [30.0, 9.9, -4.4, Color("2e86ab")], [-6.0, 9.9, -4.4, Color("f2b134")]]:
		var n := Node3D.new()
		n.position = Vector3(v[0], -0.15, v[1])
		_voiture(n, v[3])
		n.rotation.y = 0.0 if v[2] > 0 else PI
		add_child(n)
		_voitures.append({"n": n, "v": v[2]})
	_camion = Node3D.new()
	_camion.position = Vector3(-44, -0.15, 6.6)
	_camion.visible = false
	var c := Maquette.new()
	c.boite(Vector3(-0.6, 1.3, 0), Vector3(3.2, 1.9, 1.7), BLANC)
	c.boite(Vector3(1.65, 0.95, 0), Vector3(1.3, 1.2, 1.6), ROUGE)
	c.boite(Vector3(1.9, 1.3, 0), Vector3(0.86, 0.5, 1.64), Color("35465e"))
	_roues(c, [-1.4, 1.6], 0.86)
	c.poser(_camion)
	var t := _texte("EMPIRE PRESSE", 64, ROUGE, 0.0105)
	t.position = Vector3(-0.6, 1.35, 0.87)
	_camion.add_child(t)
	add_child(_camion)


func _roues(m: Maquette, xs: Array, z: float) -> void:
	for x in xs:
		for c in [-1, 1]:
			m.cylindre(Vector3(x, 0.32, z * c - 0.1), 0.32, 0.32, 0.2, Color("1b1d22"), 14, Basis(Vector3.RIGHT, PI / 2))
			m.cylindre(Vector3(x, 0.32, z * c - 0.115), 0.16, 0.16, 0.23, Color("c9ced6"), 10, Basis(Vector3.RIGHT, PI / 2))


func _voiture(n: Node3D, col: Color) -> void:
	var m := Maquette.new()
	m.boite(Vector3(0, 0.55, 0), Vector3(3.0, 0.55, 1.4), col)
	m.boite(Vector3(-0.15, 1.0, 0), Vector3(1.6, 0.5, 1.2), Color("35465e"))
	m.boite(Vector3(-0.15, 1.28, 0), Vector3(1.45, 0.09, 1.16), col)
	m.boite(Vector3(1.5, 0.6, 0), Vector3(0.05, 0.16, 1.1), Color("fff2c2"))
	m.boite(Vector3(-1.5, 0.6, 0), Vector3(0.05, 0.16, 1.1), Color("b3202e"))
	_roues(m, [-0.95, 0.95], 0.66)
	m.poser(n)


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


# ---------------------------------------------------------------- L'immeuble

func _immeuble() -> void:
	var m := Maquette.new()
	var mur := Color("e9e2d4")
	var beton := Color("c2b8a6")
	var haut := 4 * ETAGE
	# Mur du fond et murs de côté (avec la porte d'entrée à gauche)
	m.boite(Vector3(0, haut / 2, -PROF / 2 - 0.1), Vector3(14.4, haut, 0.2), mur)
	m.boite(Vector3(7.1, haut / 2, 0), Vector3(0.2, haut, PROF), mur)
	m.boite(Vector3(-7.1, (haut + 2.4) / 2, 0), Vector3(0.2, haut - 2.4, PROF), mur)
	m.boite(Vector3(-7.1, 1.2, -1.0), Vector3(0.2, 2.4, PROF - 2.0), mur)
	# Dalles
	for e in 5:
		m.boite(Vector3(0, e * ETAGE - 0.11, 0), Vector3(14.6, 0.22, PROF + 0.24), beton, 0.0, 0.88)
		m.boite(Vector3(0, e * ETAGE - 0.11, PROF / 2 + 0.13), Vector3(14.64, 0.26, 0.06), Color("f4efe4"), 0.0, 0.94)
	# Cage d'ascenseur au centre
	for c in [-1, 1]:
		m.boite(Vector3(0.95 * c, haut / 2, -1.0), Vector3(0.1, haut, PROF - 2.2), Color("d8d0c0"))
		m.cylindre(Vector3(0.62 * c, 0, -0.85), 0.045, 0.045, haut, Color("7d8794"), 8)
	m.boite(Vector3(0, haut / 2, -2.12), Vector3(1.85, haut, 0.05), Color("aebccc"))
	for e in 4:
		m.boite(Vector3(0, e * ETAGE + 2.95, -0.1), Vector3(1.8, 0.4, 0.08), Color("39465a"))
	# Toit : parapet, paraboles, antenne
	var y := haut
	m.boite(Vector3(0, y + 0.3, PROF / 2), Vector3(14.6, 0.6, 0.16), mur)
	m.boite(Vector3(0, y + 0.3, -PROF / 2), Vector3(14.6, 0.6, 0.16), mur)
	for c in [-1, 1]:
		m.boite(Vector3(7.2 * c, y + 0.3, 0), Vector3(0.16, 0.6, PROF), mur)
	m.boite(Vector3(0, y + 0.75, -0.9), Vector3(2.4, 1.5, 2.0), Color("d8d0c0"))
	m.boite(Vector3(-5.6, y + 0.35, -0.6), Vector3(1.5, 0.7, 1.1), GRIS)
	for k in [[4.2, 0.95, -0.6], [5.9, 0.7, 0.2]]:
		m.cylindre(Vector3(k[0], y, k[2]), 0.09, 0.09, 0.9, NOIR, 8)
		m.cylindre(Vector3(k[0], y + 0.95, k[2]), 0.1, k[1], 0.34, Color("eef1f5"), 20, Basis(Vector3.RIGHT, 0.8) * Basis(Vector3.BACK, -0.35))
	for i in 7:
		m.cylindre(Vector3(2.4, y + i * 0.62, -1.2), 0.16 - i * 0.018, 0.15 - i * 0.018, 0.6, ROUGE if i % 2 == 0 else BLANC, 8)
	m.boule(Vector3(2.4, y + 4.45, -1.2), Vector3(0.12, 0.12, 0.12), Color("ff4a4a"))
	# Enseigne
	m.boite(Vector3(-2.7, y + 1.55, 1.0), Vector3(7.0, 1.7, 0.16), Color("111826"))
	m.boite(Vector3(-2.7, y + 0.66, 1.03), Vector3(7.0, 0.12, 0.2), ROUGE)
	for dx in [-2.8, 2.8]:
		m.boite(Vector3(-2.7 + dx, y + 0.4, 0.9), Vector3(0.12, 0.8, 0.12), NOIR)
	# Auvent de l'entrée
	m.boite(Vector3(-7.75, 2.55, 1.1), Vector3(1.4, 0.12, 2.0), ROUGE)
	m.boite(Vector3(-7.9, 0.02, 1.2), Vector3(1.4, 0.04, 1.6), Color("8c2f39"))
	m.poser(self)
	var t := _texte("EMPIRE PRESSE", 150, Color("ffffff"), 0.0076)
	t.position = Vector3(-2.7, y + 1.55, 1.09)
	add_child(t)
	for cle in Donnees.SALLES:
		var l := OmniLight3D.new()
		l.position = Vector3(x_salle(cle), Donnees.SALLES[cle].etage * ETAGE + 2.7, 0.9)
		l.omni_range = 5.2
		l.light_color = Color("ffe9c4") if cle not in ["studio", "technique"] else Color("cfe0ff")
		l.light_energy = 0.4
		add_child(l)
		lampes[cle] = l
		_construire_salle(cle)


func _plante(m: Maquette, p: Vector3, s := 1.0) -> void:
	m.cylindre(p, 0.16 * s, 0.21 * s, 0.36 * s, Color("d98a5b"), 12)
	for i in 7:
		var a := i * 0.9
		m.boule(p + Vector3(cos(a) * 0.17, 0.62 + 0.12 * (i % 3), sin(a) * 0.17) * s, Vector3(0.11, 0.28, 0.11) * s, VERT.lightened(0.05 * (i % 3)), 8, 6, 0.0, 1.0, Basis(Vector3(-sin(a), 0, cos(a)), -0.5))


func _chaise(m: Maquette, p: Vector3, ry: float, col: Color) -> void:
	var b := Basis(Vector3.UP, ry)
	m.cylindre(p, 0.2, 0.05, 0.08, NOIR, 10)
	m.cylindre(p, 0.03, 0.03, 0.42, NOIR, 6)
	m.boite(p + Vector3(0, 0.45, 0), Vector3(0.46, 0.08, 0.44), col, ry)
	m.boite(p + b * Vector3(0, 0.76, -0.22), Vector3(0.42, 0.5, 0.07), col, ry)


func _ordi(m: Maquette, e: Maquette, p: Vector3, ry: float, ecran := Color("8fd3ff")) -> void:
	var b := Basis(Vector3.UP, ry)
	m.boite(p + Vector3(0, 0.03, 0), Vector3(0.24, 0.03, 0.16), NOIR, ry)
	m.boite(p + Vector3(0, 0.14, 0), Vector3(0.05, 0.2, 0.04), NOIR, ry)
	m.boite(p + Vector3(0, 0.36, 0), Vector3(0.56, 0.35, 0.05), NOIR, ry)
	e.boite(p + b * Vector3(0, 0.36, 0.028), Vector3(0.5, 0.29, 0.01), ecran, ry, 0.75)
	m.boite(p + b * Vector3(0, 0.02, 0.24), Vector3(0.42, 0.03, 0.14), Color("dfe3ea"), ry)


func _table(m: Maquette, p: Vector3, t: Vector3, col: Color, pied := NOIR) -> void:
	m.boite(p + Vector3(0, t.y - 0.04, 0), Vector3(t.x, 0.08, t.z), col)
	for i in [-1, 1]:
		for k in [-1, 1]:
			m.boite(p + Vector3((t.x / 2 - 0.07) * i, (t.y - 0.08) / 2, (t.z / 2 - 0.07) * k), Vector3(0.06, t.y - 0.08, 0.06), pied)


func _canape(m: Maquette, p: Vector3, l: float, col: Color) -> void:
	m.boite(p + Vector3(0, 0.25, 0), Vector3(l, 0.34, 0.8), col)
	m.boite(p + Vector3(0, 0.62, -0.32), Vector3(l, 0.6, 0.2), col.lightened(0.06))
	for c in [-1, 1]:
		m.boite(p + Vector3((l / 2 + 0.06) * c, 0.38, 0), Vector3(0.16, 0.6, 0.84), col.darkened(0.08))
	m.boite(p + Vector3(-l * 0.25, 0.46, 0.04), Vector3(l * 0.47, 0.1, 0.66), col.lightened(0.12))
	m.boite(p + Vector3(l * 0.25, 0.46, 0.04), Vector3(l * 0.47, 0.1, 0.66), col.lightened(0.12))


## Construit (ou reconstruit après travaux) une salle selon son niveau.
func _construire_salle(cle: String) -> void:
	if salles.has(cle):
		salles[cle].queue_free()
	var niv: int = Partie.d.niveaux[cle] if Partie.d.has("niveaux") else 1
	var s: Dictionary = Donnees.SALLES[cle]
	var n := Node3D.new()
	n.position = Vector3(x_salle(cle), s.etage * ETAGE, 0)
	add_child(n)
	salles[cle] = n
	var m := Maquette.new()
	var e := Maquette.new()
	var col: Color = s.couleur
	# Sol, mur du fond, plinthe, cloisons
	var sol: Color = {"accueil": Color("e3dccd"), "nettoyage": Color("c9dbe0"), "pause": Color("c99868"), "reunion": Color("8c93ad"),
		"journalistes": Color("b98f63"), "redaction": Color("a9784f"), "studio": Color("2d3350"), "technique": Color("4a5264")}[cle]
	m.boite(Vector3(0, 0.02, 0), Vector3(LARG, 0.04, PROF - 0.02), sol, 0.0, 0.95)
	if cle in ["accueil", "nettoyage"]:
		for i in 6:
			for k in 4:
				if (i + k) % 2 == 0:
					m.boite(Vector3(-2.5 + i, 0.043, -1.6 + k * 1.05), Vector3(0.98, 0.006, 1.02), sol.darkened(0.1))
	elif cle in ["pause", "journalistes", "redaction"]:
		for i in 7:
			m.boite(Vector3(0, 0.042, -1.85 + i * 0.62), Vector3(LARG, 0.005, 0.025), sol.darkened(0.2))
	var mur := col.lerp(BLANC, 0.35)
	if cle == "studio": mur = Color("1f2a4d")
	if cle == "technique": mur = Color("39435a")
	m.boite(Vector3(0, 1.62, -PROF / 2 + 0.04), Vector3(LARG, 3.24, 0.08), mur, 0.0, 0.86)
	m.boite(Vector3(0, 0.42, -PROF / 2 + 0.09), Vector3(LARG, 0.84, 0.05), mur.darkened(0.16))
	m.boite(Vector3(0, 0.86, -PROF / 2 + 0.1), Vector3(LARG, 0.06, 0.07), BLANC if cle not in ["studio", "technique"] else mur.lightened(0.15))
	var ext: float = 2.97 * s.cote
	if cle != "accueil":
		m.boite(Vector3(ext, 1.62, 0), Vector3(0.06, 3.24, PROF - 0.02), mur.darkened(0.08))
	var fond := -PROF / 2 + 0.1
	match cle:
		"accueil":
			m.boite(Vector3(0.9, 0.55, -0.45), Vector3(2.5, 1.1, 0.5), Color("5a7fa8"))
			m.boite(Vector3(0.9, 1.13, -0.42), Vector3(2.7, 0.08, 0.66), BOIS)
			m.boite(Vector3(0.9, 0.6, -0.19), Vector3(1.5, 0.5, 0.03), BLANC)
			_ordi(m, e, Vector3(1.55, 1.17, -0.5), PI)
			m.boite(Vector3(0.9, 2.2, fond + 0.05), Vector3(2.4, 0.95, 0.06), Color("111826"))
			_canape(m, Vector3(-1.7, 0.04, -1.55), 1.7, ROUGE)
			_table(m, Vector3(-1.7, 0.04, -0.5), Vector3(0.9, 0.4, 0.5), BOIS)
			for i in 3:
				m.boite(Vector3(-1.9 + i * 0.2, 0.47 + i * 0.02, -0.5), Vector3(0.3, 0.02, 0.22), [BLANC, OR, Color("dfe6ee")][i], 0.3 * i)
			_plante(m, Vector3(2.55, 0.04, 0.5), 1.25)
			_plante(m, Vector3(-2.6, 0.04, -1.8), 1.1)
			m.boite(Vector3(-2.2, 0.05, 1.2), Vector3(1.4, 0.02, 1.1), Color("8c2f39"))
			var t := _texte("EMPIRE\nPRESSE", 92, OR, 0.0042)
			t.position = Vector3(0.9, 2.2, fond + 0.09)
			t.line_spacing = -18
			n.add_child(t)
			if niv >= 2:
				e.boite(Vector3(-1.7, 2.15, fond + 0.06), Vector3(1.5, 0.85, 0.04), Color("4db5ff"), 0.0, 0.5)
				m.boite(Vector3(-1.7, 2.15, fond + 0.03), Vector3(1.62, 0.97, 0.05), NOIR)
			if niv >= 3:
				for i in 3:
					m.cylindre(Vector3(0.0 + i * 0.9, 1.17, -0.55 + 0.02 * i), 0.05, 0.12, 0.22, OR, 12)
				m.boite(Vector3(0.9, 1.1, -0.17), Vector3(2.55, 0.05, 0.04), OR)
		"nettoyage":
			for k in 2:
				var x := -1.9 + k * 1.75
				m.boite(Vector3(x, 1.1, fond + 0.25), Vector3(1.5, 2.1, 0.04), Color("dfe7ea"))
				for i in 3:
					m.boite(Vector3(x, 0.5 + i * 0.68, fond + 0.4), Vector3(1.55, 0.05, 0.42), GRIS)
					for b in 6:
						m.cylindre(Vector3(x - 0.6 + b * 0.24, 0.53 + i * 0.68, fond + 0.42), 0.075, 0.06, 0.24 + 0.08 * ((b + i) % 3), [Color("e4572e"), Color("2e86ab"), OR, VERT, BLANC, Color("a23b72")][(b + i * 2 + k) % 6], 9)
			for i in niv:
				var x := 1.05 + i * 0.86
				if x < 2.9:
					m.boite(Vector3(x, 0.52, fond + 0.45), Vector3(0.8, 0.96, 0.75), BLANC)
					m.cylindre(Vector3(x, 0.5, fond + 0.82), 0.27, 0.27, 0.03, GRIS, 18, Basis(Vector3.RIGHT, PI / 2))
					m.cylindre(Vector3(x, 0.5, fond + 0.835), 0.2, 0.2, 0.03, Color("35465e"), 18, Basis(Vector3.RIGHT, PI / 2))
			m.boite(Vector3(1.5, 0.42, -0.1), Vector3(1.0, 0.5, 0.6), OR)
			m.cylindre(Vector3(1.75, 0.67, -0.1), 0.17, 0.21, 0.3, Color("2e86ab"), 14)
			m.cylindre(Vector3(1.2, 0.6, -0.15), 0.025, 0.025, 1.3, BOIS, 6, Basis(Vector3.BACK, 0.12))
			for dx in [-0.4, 0.4]:
				m.cylindre(Vector3(1.5 + dx, 0.11, 0.17), 0.09, 0.09, 0.06, NOIR, 10, Basis(Vector3.RIGHT, PI / 2))
			m.cylindre(Vector3(-2.4, 0.04, -0.3), 0.2, 0.26, 0.38, ROUGE, 14)
			m.boite(Vector3(-0.9, 0.35, 0.75), Vector3(0.4, 0.62, 0.05), OR, 0.3)
		"pause":
			_canape(m, Vector3(-1.35, 0.04, -1.35), 2.0, Color("3f8f8a"))
			_table(m, Vector3(-1.35, 0.04, -0.3), Vector3(1.1, 0.4, 0.55), BOIS)
			m.cylindre(Vector3(-1.5, 0.44, -0.3), 0.06, 0.07, 0.1, BLANC, 10)
			m.boite(Vector3(1.6, 0.48, fond + 0.35), Vector3(2.4, 0.9, 0.6), BLANC)
			m.boite(Vector3(1.6, 0.95, fond + 0.36), Vector3(2.5, 0.07, 0.66), BOIS_FONCE)
			m.boite(Vector3(1.0, 1.24, fond + 0.36), Vector3(0.42, 0.52, 0.4), Color("c0272d"))
			m.boite(Vector3(1.0, 1.1, fond + 0.58), Vector3(0.26, 0.14, 0.1), NOIR)
			m.boite(Vector3(1.7, 1.12, fond + 0.36), Vector3(0.56, 0.3, 0.36), GRIS)
			m.boite(Vector3(2.55, 1.0, -0.95), Vector3(0.7, 1.95, 0.66), Color("e9eef2"))
			m.boite(Vector3(2.22, 1.2, -0.62), Vector3(0.05, 0.6, 0.05), GRIS)
			m.cylindre(Vector3(1.05, 0.04, 0.05), 0.06, 0.06, 0.7, NOIR, 8)
			m.cylindre(Vector3(1.05, 0.72, 0.05), 0.5, 0.5, 0.06, BLANC, 22)
			_chaise(m, Vector3(0.55, 0.04, 0.3), 0.9, OR)
			_chaise(m, Vector3(1.65, 0.04, 0.0), -1.3, OR)
			m.boite(Vector3(-1.35, 2.2, fond + 0.04), Vector3(1.7, 0.9, 0.05), BOIS_FONCE)
			m.boite(Vector3(-1.35, 2.2, fond + 0.07), Vector3(1.58, 0.78, 0.03), Color("f3c98b"))
			m.boule(Vector3(-1.0, 2.25, fond + 0.08), Vector3(0.2, 0.2, 0.03), ROUGE)
			_plante(m, Vector3(-2.65, 0.04, 0.2), 1.1)
			if niv >= 2:
				m.boite(Vector3(0.15, 1.05, fond + 0.3), Vector3(0.66, 2.0, 0.55), Color("2e5f9e"))
				e.boite(Vector3(0.15, 1.3, fond + 0.59), Vector3(0.5, 1.1, 0.02), Color("bfe6ff"), 0.0, 0.8)
			if niv >= 3:
				m.boite(Vector3(2.0, 0.62, 0.95), Vector3(1.4, 0.3, 0.7), BOIS_FONCE)
				m.boite(Vector3(2.0, 0.78, 0.95), Vector3(1.24, 0.03, 0.56), Color("3aa055"))
				for i in 4:
					m.boite(Vector3(1.55 + i * 0.3, 0.86, 0.95), Vector3(0.03, 0.03, 1.0), GRIS)
				for dx in [-0.6, 0.6]:
					m.boite(Vector3(2.0 + dx, 0.24, 0.95), Vector3(0.09, 0.45, 0.5), NOIR)
		"reunion":
			m.boite(Vector3(-0.3, 0.72, -0.3), Vector3(3.3, 0.09, 1.05), BOIS_FONCE)
			for dx in [-1.2, 1.2]:
				m.boite(Vector3(-0.3 + dx, 0.36, -0.3), Vector3(0.12, 0.66, 0.7), NOIR)
			for i in 4:
				_chaise(m, Vector3(-1.2 + i * 0.9, 0.04, -1.0), 0.0, Color("3d5a80"))
				_chaise(m, Vector3(-1.2 + i * 0.9, 0.04, 0.72), PI, Color("3d5a80"))
				m.boite(Vector3(-1.2 + i * 0.75, 0.78, -0.5), Vector3(0.24, 0.015, 0.32), BLANC, 0.15 * (i - 1))
			m.boite(Vector3(-0.3, 2.05, fond + 0.04), Vector3(2.8, 1.35, 0.06), BLANC)
			for i in 6:
				m.boite(Vector3(-1.35 + i * 0.32, 1.62 + 0.09 * i, fond + 0.08), Vector3(0.2, 0.22 + 0.18 * i, 0.02), [Color("3457d5"), ROUGE, OR, VERT, Color("16809c"), Color("8a4fc4")][i])
			m.boite(Vector3(0.75, 2.35, fond + 0.08), Vector3(0.55, 0.04, 0.02), NOIR)
			m.boite(Vector3(0.75, 2.2, fond + 0.08), Vector3(0.55, 0.04, 0.02), NOIR)
			_plante(m, Vector3(2.5, 0.04, -1.6), 1.35)
			if niv >= 2:
				e.boite(Vector3(2.3, 2.05, fond + 0.07), Vector3(1.0, 0.62, 0.03), Color("7be0a8"), 0.0, 0.5)
				m.boite(Vector3(2.3, 2.05, fond + 0.04), Vector3(1.12, 0.74, 0.05), NOIR)
			if niv >= 3:
				for i in 3:
					m.cylindre(Vector3(-1.1 + i * 0.8, 3.0, -0.3), 0.22, 0.04, 0.24, OR, 14)
					e.boule(Vector3(-1.1 + i * 0.8, 2.98, -0.3), Vector3(0.1, 0.08, 0.1), Color("fff3cf"))
		"journalistes":
			for i in Donnees.BUREAUX[niv - 1]:
				var b := _bureau(i)
				var x: float = b.x - x_salle(cle)
				var z: float = b.z - 0.62
				_table(m, Vector3(x, 0.04, z), Vector3(1.22, 0.72, 0.62), BOIS)
				_ordi(m, e, Vector3(x - 0.08, 0.76, z - 0.08), 0.0, [Color("8fd3ff"), Color("ffe08a"), Color("a5f0c5")][i % 3])
				_chaise(m, Vector3(x, 0.04, b.z + 0.02), PI, [Color("e4572e"), Color("2e86ab"), OR][i % 3])
				m.boite(Vector3(x + 0.44, 0.8, z + 0.05), Vector3(0.24, 0.07, 0.3), BLANC, 0.2)
			m.boite(Vector3(0.1, 2.25, fond + 0.04), Vector3(4.2, 1.15, 0.06), Color("b98a5a"))
			var r := RandomNumberGenerator.new()
			r.seed = 5
			for i in 15:
				m.boite(Vector3(-1.75 + (i % 8) * 0.52 + r.randf_range(-0.06, 0.06), 2.5 - int(i / 8.0) * 0.5, fond + 0.08), Vector3(0.32, 0.34, 0.015), [BLANC, OR, Color("bfe0ff"), Color("ffc7c7")][i % 4], 0.0)
			_plante(m, Vector3(-2.65, 0.04, 1.0), 1.0)
		"redaction":
			_table(m, Vector3(1.2, 0.04, -0.3), Vector3(2.0, 0.74, 0.8), BOIS_FONCE)
			_ordi(m, e, Vector3(1.85, 0.78, -0.35), PI - 0.4)
			_chaise(m, Vector3(1.2, 0.04, -1.02), 0.0, NOIR)
			m.boite(Vector3(0.75, 0.82, -0.2), Vector3(0.42, 0.1, 0.54), BLANC, 0.2)
			for i in 6:
				var x := -2.25 + (i % 3) * 0.86
				var y := 2.45 - int(i / 3.0) * 0.98
				m.boite(Vector3(x, y, fond + 0.05), Vector3(0.68, 0.86, 0.04), NOIR)
				m.boite(Vector3(x, y, fond + 0.08), Vector3(0.6, 0.78, 0.02), BLANC, 0.0, 1.0)
				m.boite(Vector3(x, y + 0.28, fond + 0.095), Vector3(0.5, 0.13, 0.01), [ROUGE, NOIR, Color("3457d5")][i % 3])
				m.boite(Vector3(x - 0.1, y - 0.02, fond + 0.095), Vector3(0.3, 0.3, 0.01), [Color("8fb4d8"), Color("e8b04a"), Color("9ccf9c")][(i + 1) % 3])
				for k in 3:
					m.boite(Vector3(x, y - 0.22 - k * 0.055, fond + 0.095), Vector3(0.48, 0.02, 0.01), GRIS)
			m.cylindre(Vector3(1.2, 2.45, fond + 0.02), 0.4, 0.4, 0.06, NOIR, 24, Basis(Vector3.RIGHT, PI / 2))
			m.cylindre(Vector3(1.2, 2.45, fond + 0.05), 0.34, 0.34, 0.05, BLANC, 24, Basis(Vector3.RIGHT, PI / 2))
			m.boite(Vector3(1.2, 2.56, fond + 0.12), Vector3(0.035, 0.24, 0.02), NOIR)
			m.boite(Vector3(1.29, 2.45, fond + 0.12), Vector3(0.18, 0.035, 0.02), NOIR)
			for p in [Vector3(-2.4, 0.04, -0.2), Vector3(-1.8, 0.04, -0.5), Vector3(2.6, 0.04, 0.7)]:
				for i in 5 + niv * 2:
					m.boite(p + Vector3(0.01 * (i % 3), 0.05 + i * 0.075, 0), Vector3(0.5, 0.065, 0.38), BLANC.darkened(0.05 * (i % 2)), 0.05 * (i % 3))
				m.boite(p + Vector3(0, 0.3, 0.195), Vector3(0.52, 0.04, 0.01), ROUGE)
			if niv >= 2:
				m.boite(Vector3(-0.7, 0.55, -0.9), Vector3(1.0, 1.05, 0.7), Color("dfe3ea"))
				m.boite(Vector3(-0.7, 1.1, -0.9), Vector3(0.9, 0.08, 0.6), NOIR)
				e.boite(Vector3(-0.42, 0.9, -0.54), Vector3(0.26, 0.13, 0.02), Color("7be0a8"))
			if niv >= 3:
				m.boite(Vector3(2.35, 1.5, fond + 0.2), Vector3(0.9, 0.05, 0.3), BOIS)
				for i in 3:
					m.cylindre(Vector3(2.1 + i * 0.27, 1.53, fond + 0.2), 0.05, 0.1, 0.26, OR, 12)
		"studio":
			# Fond du plateau avec carte du monde stylisée
			e.boite(Vector3(-0.55, 1.78, fond + 0.1), Vector3(3.5, 2.2, 0.05), Color("2467d6"), 0.0, 0.45)
			for q in [[-1.6, 2.3, 0.7, 0.4], [-1.35, 1.85, 0.35, 0.5], [-0.6, 2.35, 0.6, 0.32], [-0.5, 1.75, 0.42, 0.6], [0.35, 2.3, 0.9, 0.46], [0.75, 1.6, 0.36, 0.24]]:
				e.boule(Vector3(q[0], q[1], fond + 0.13), Vector3(q[2] * 0.5, q[3] * 0.5, 0.012), Color("7fb8ff"), 14, 7)
			m.boite(Vector3(-0.55, 0.1, -0.85), Vector3(3.6, 0.14, 1.9), Color("3b4a80"))
			m.boite(Vector3(-0.55, 0.55, -0.45), Vector3(2.3, 0.76, 0.5), BLANC)
			m.boite(Vector3(-0.55, 0.96, -0.45), Vector3(2.5, 0.07, 0.68), Color("dfe6f5"))
			e.boite(Vector3(-0.55, 0.55, -0.19), Vector3(2.32, 0.2, 0.02), ROUGE, 0.0, 0.9)
			_chaise(m, Vector3(-0.55, 0.17, -1.0), 0.0, NOIR)
			m.boite(Vector3(-0.25, 1.01, -0.5), Vector3(0.24, 0.02, 0.32), BLANC, 0.2)
			for k in 1 + niv:
				_camera(m, e, Vector3([1.05, -2.3, 2.35, 0.2][k], 0.04, [0.45, 0.75, -0.3, 1.0][k]), [PI + 0.65, PI - 0.6, PI + 1.0, PI][k])
			for i in 3 + niv:
				var x := -2.4 + i * (4.8 / (2.0 + niv))
				m.boite(Vector3(x, 3.02, 0.3), Vector3(0.05, 0.3, 0.05), NOIR)
				m.cylindre(Vector3(x, 2.68, 0.42), 0.17, 0.1, 0.3, NOIR, 12, Basis(Vector3.RIGHT, 0.5))
				e.cylindre(Vector3(x, 2.665, 0.415), 0.14, 0.14, 0.01, Color("fff6d8"), 12, Basis(Vector3.RIGHT, 0.5))
			m.boite(Vector3(0, 3.1, 0.3), Vector3(5.7, 0.06, 0.06), GRIS)
			_antenne_fond = MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(1.15, 0.4, 0.08)
			_antenne_fond.mesh = bm
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_antenne_fond.material_override = mat
			_antenne_fond.position = Vector3(2.2, 2.55, fond + 0.1)
			n.add_child(_antenne_fond)
			_antenne = _texte("EN DIRECT", 60, Color.WHITE, 0.0046)
			_antenne.position = Vector3(2.2, 2.55, fond + 0.15)
			n.add_child(_antenne)
			var tj := _texte("LE JOURNAL", 92, Color.WHITE, 0.0052)
			tj.position = Vector3(-0.55, 2.3, fond + 0.16)
			n.add_child(tj)
		"technique":
			for i in 3 + niv:
				for k in 2:
					var x := -2.1 + i * 0.86
					if x > 1.4: continue
					m.boite(Vector3(x, 1.75 + k * 0.66, fond + 0.08), Vector3(0.8, 0.58, 0.08), NOIR)
					e.boite(Vector3(x, 1.75 + k * 0.66, fond + 0.13), Vector3(0.7, 0.48, 0.01), [Color("49a5ff"), Color("ff7b6b"), Color("67d99a"), OR, Color("b08bff")][(i * 2 + k) % 5], 0.0, 0.45)
			m.boite(Vector3(-0.75, 0.62, -1.25), Vector3(3.3, 0.1, 0.9), Color("2a3040"))
			m.boite(Vector3(-0.75, 0.32, -1.4), Vector3(3.1, 0.56, 0.5), Color("353d50"))
			for i in 16:
				e.boite(Vector3(-2.2 + i * 0.19, 0.69, -1.15 + 0.18 * (i % 3)), Vector3(0.07, 0.04, 0.07), [ROUGE, OR, Color("67d99a"), Color("49a5ff")][i % 4], 0.0, 1.0)
			_chaise(m, Vector3(-0.7, 0.04, -0.33), PI, ROUGE)
			for i in 1 + niv:
				var x := 1.75 + (i % 2) * 0.8
				var z := -1.6 if i < 2 else -0.6
				m.boite(Vector3(x, 1.1, z), Vector3(0.68, 2.1, 0.7), Color("1c212d"))
				for k in 7:
					m.boite(Vector3(x, 0.35 + k * 0.27, z + 0.36), Vector3(0.58, 0.2, 0.02), Color("2f3748"))
					e.boite(Vector3(x - 0.2, 0.35 + k * 0.27, z + 0.375), Vector3(0.05, 0.05, 0.01), Color("67d99a") if (k + i) % 3 else OR, 0.0, 1.0)
					e.boite(Vector3(x - 0.1, 0.35 + k * 0.27, z + 0.375), Vector3(0.05, 0.05, 0.01), Color("49a5ff"), 0.0, 1.0)
			for i in 3:
				m.cylindre(Vector3(-2.4, 0.06 + i * 0.09, 0.4), 0.26, 0.26, 0.07, [ROUGE, NOIR, OR][i], 16)
	m.poser(n)
	e.poser(n, true)
	# Nom de la salle et étoiles de niveau sur le bord de la dalle
	var nom := _texte(s.nom.to_upper(), 40, Color("2a3142"), 0.0058)
	nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	nom.position = Vector3(-2.85, ETAGE - 0.11, PROF / 2 + 0.17)
	n.add_child(nom)
	var pt := Maquette.new()
	for i in 3:
		pt.boite(Vector3(2.35 + i * 0.22, ETAGE - 0.11, PROF / 2 + 0.17), Vector3(0.15, 0.13, 0.02), ROUGE if i < niv else Color("cfc6b5"), 0.0, 1.0)
	pt.poser(n, true)


func _camera(m: Maquette, e: Maquette, p: Vector3, ry: float) -> void:
	var b := Basis(Vector3.UP, ry)
	for i in 3:
		var a := TAU * i / 3.0
		m.cylindre(p + Vector3(cos(a) * 0.3, 0, sin(a) * 0.3), 0.025, 0.025, 1.0, NOIR, 6, Basis(Vector3(-sin(a), 0, cos(a)), 0.3))
	m.boite(p + Vector3(0, 1.15, 0), Vector3(0.28, 0.3, 0.56), Color("2c313d"), ry)
	m.cylindre(p + b * Vector3(0, 1.15, 0.26), 0.12, 0.14, 0.24, NOIR, 14, b * Basis(Vector3.RIGHT, PI / 2))
	m.boite(p + b * Vector3(0, 1.38, -0.1), Vector3(0.08, 0.12, 0.3), NOIR, ry)
	e.boite(p + b * Vector3(0.08, 1.33, 0.2), Vector3(0.05, 0.05, 0.05), Color("ff2a3f"), ry, 1.0)


func _confettis(cle: String) -> void:
	var p := CPUParticles3D.new()
	p.position = Vector3(x_salle(cle), Donnees.SALLES[cle].etage * ETAGE + 2.6, 1.2)
	p.one_shot = true
	p.amount = 60
	p.lifetime = 1.8
	p.explosiveness = 0.9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(2.6, 0.2, 0.6)
	p.gravity = Vector3(0, -3.0, 0)
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.8
	var q := BoxMesh.new()
	q.size = Vector3(0.1, 0.1, 0.02)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	q.material = mat
	p.mesh = q
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.33, 0.66, 1.0])
	g.colors = PackedColorArray([ROUGE, OR, Color("2e86ab"), VERT])
	p.color_initial_ramp = g
	p.emitting = true
	add_child(p)
	get_tree().create_timer(2.5).timeout.connect(p.queue_free)


## Quelle salle se trouve sous ce point de l'écran ? "" si aucune.
func salle_sous(camera: Camera3D, ecran: Vector2) -> String:
	var o := camera.project_ray_origin(ecran)
	var v := camera.project_ray_normal(ecran)
	for z in [PROF / 2, 0.0]:
		if absf(v.z) < 0.001:
			return ""
		var p: Vector3 = o + v * ((z - o.z) / v.z)
		if absf(p.x) > 7.1 or absf(p.x) < 0.9 or p.y < 0.0 or p.y > 4 * ETAGE:
			continue
		for cle in Donnees.SALLES:
			var s: Dictionary = Donnees.SALLES[cle]
			if s.etage == int(p.y / ETAGE) and s.cote == int(signf(p.x)):
				return cle
	return ""
