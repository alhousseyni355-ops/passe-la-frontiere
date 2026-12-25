class_name Public
extends Node3D
## Ceux qui viennent de la ville : les clients de l'accueil, les spectateurs des tribunes, les invités des débats et des quiz,
## et les personnalités de l'interview. Tout le monde passe par l'accueil ; quand une émission commence, plus personne n'entre.

const NOMBRE := 56                 # personnes qui marchent en même temps (celles qui sont assises dans les tribunes ne comptent pas)
const CLIENTS := 9
const ARRIVEE := 150               # minutes avant l'émission : les premiers spectateurs entrent à l'accueil
const PORTES := 105                # minutes avant l'émission : on les fait entrer dans le studio
const TABLES := {"emissions": "debat", "quiz": "quiz"}

var monde: Monde
var tribunes: Tribunes
var gens: Array[Personnage] = []
var politiques := []               # personnalités de l'interview : {p, h, etape, reste}
var _file := {}                    # comptoir -> celui qui y est reçu
var _prochain := 1.0
var _cadence := {}                 # studio -> temps avant la prochaine entrée ou sortie
var _partants := {}                # studio -> spectateurs qui doivent encore sortir
var _bravo := {}                   # studio -> secondes d'applaudissements
var _temps := 0.0


func _init(m: Monde) -> void:
	monde = m
	tribunes = Tribunes.new()
	add_child(tribunes)


func installer() -> void:
	_file = {}
	_partants = {}
	_cadence = {}
	for q in politiques:
		q.p.queue_free()
	politiques = []
	if gens.is_empty():
		for i in NOMBRE:
			var v := Personnage.new().creer(monde, {"look": i * 37 + 5, "femme": i % 2 == 0})
			add_child(v)
			gens.append(v)
	for v in gens:
		v.placer(monde._maison())
		v.etat = "dehors"
		v.role = {}
	tribunes.vider()
	tribunes.relever()
	for cle in tribunes.places:
		_cadence[cle] = 0.0
		var st := Partie.etat_studio(cle)
		if Partie.en_direct() == cle:
			var n := _cible(cle)
			for i in tribunes.places[cle].size():
				if n > 0 and (i * 7) % 10 < 9:
					tribunes.prendre(cle, i, i * 3 % NOMBRE)
					n -= 1
			for i in _tables(cle).size():
				var v := _libre()
				if v:
					v.etat = "invite"
					v.role = {"salle": cle, "rang": i}
					v.placer(_tables(cle)[i])
		elif st == "prepare":
			for i in mini(12, _cible(cle)):
				var v := _libre()
				if v:
					_attendre(v, cle, true)
	var inv: Dictionary = Partie.d.invite
	if inv.has("h") and Partie.en_direct() == "studio" and Partie.d.antenne.h == inv.h and monde.sieges_de("studio", ["salon"]).size() > 0:
		var p := _creer_invite(inv)                 # le journal est déjà commencé : l'invité est assis
		politiques.append({"p": p, "h": inv.h, "etape": 4, "reste": 0.0, "nom": inv.nom})
		p.placer(monde.sieges_de("studio", ["salon"])[0])
	if Partie.est_ouvert() and Partie.d.minute < 1230:
		for i in 3:
			var v := _libre()
			if v:
				_attendre(v, "", true)


## Quelqu'un de disponible, dehors.
func _libre(prefere := -1) -> Personnage:
	if prefere >= 0 and gens[prefere].etat == "dehors":
		return gens[prefere]
	for i in gens.size():
		if gens[(i * 5 + int(_temps)) % gens.size()].etat == "dehors":
			return gens[(i * 5 + int(_temps)) % gens.size()]
	return null


func _compter(cle: String, etats: Array) -> int:
	var n := 0
	for v in gens:
		if v.etat in etats and v.role.get("salle", "") == cle:
			n += 1
	return n


## Combien de spectateurs viennent : plus la chaîne est aimée, plus les tribunes sont pleines.
func _cible(cle: String) -> int:
	return ceili(tribunes.places[cle].size() * clampf(0.55 + Partie.d.rep / 160.0, 0.0, 0.96))


func _tables(cle: String) -> Array:
	return monde.sieges_de(cle, [TABLES[cle]]) if TABLES.has(cle) else []


## Il entre par la porte vitrée et s'assoit à l'accueil. cle : le studio qu'il vient voir ("" : un client).
func _attendre(v: Personnage, cle: String, vite := false) -> void:
	v.etat = "public" if cle != "" else "attend"
	v.role = {"salle": cle}
	var q := monde.siege(v, ["sieges"])
	if q.is_empty():
		q = monde.debout("accueil")
	if vite:
		v.placer(q)
	else:
		v.position = monde.sortie_metro()
		v.aller(q)


func partir(v: Personnage) -> void:
	if v.etat in ["dehors", "part"]:
		return
	monde.liberer(v)
	for k in _file.keys():
		if _file[k] == v:
			_file.erase(k)
	v.etat = "part"
	v.role = {}
	v.aller(monde._maison())


func tous_partent() -> void:
	for v in gens:
		partir(v)
	for cle in tribunes.places:
		_partants[cle] = tribunes.assis(cle)
	for q in politiques:
		q.etape = 5


func client_servi() -> void:
	for k in _file:
		var v: Personnage = _file[k]
		if not v.occupe():
			_file.erase(k)
			if v.role.get("salle", "") != "":            # un spectateur : il a son billet, il retourne attendre
				_attendre_encore(v)
			else:
				partir(v)
			return


func _attendre_encore(v: Personnage) -> void:
	v.etat = "public"
	v.role.billet = true
	var q := monde.siege(v, ["sieges"])
	v.aller(q if not q.is_empty() else monde.debout("accueil"))


# ---------------------------------------------------------------- Le début et la fin des émissions

## Qui manque encore dans ce studio, du côté du public ? "" si l'on peut commencer.
func manque(cle: String, retard: int) -> String:
	for q in politiques:
		if cle == "studio" and q.h == Partie.d.minute - retard and q.etape in [2, 3] and retard < 7:
			return "l'invité arrive"
	for v in gens:
		if v.role.get("salle", "") == cle and v.occupe():
			if v.etat == "invite" and retard < 8:
				return "les invités s'installent"
			if v.etat == "vers" and retard < 5 and Batiment.salle_en(v.position.x, v.position.z) == cle:
				return "le public s'installe"          # les derniers entrés rejoignent leur siège ; les autres resteront dehors
	return ""


## La porte se ferme : ceux qui sont encore dehors ne peuvent plus entrer.
func commence(cle: String) -> void:
	_partants[cle] = 0
	_bravo[cle] = 5.0
	for v in gens:
		if v.role.get("salle", "") == cle and v.etat in ["public", "vers", "invite"] and Batiment.salle_en(v.position.x, v.position.z) != cle:
			partir(v)
	if cle == "studio":
		for q in politiques:
			if q.etape < 4 and q.h <= Partie.d.minute and Batiment.salle_en(q.p.position.x, q.p.position.z) != cle:
				q.etape = 5


## Après l'émission, on applaudit, puis on sort. Si une autre émission suit dans ce studio, une partie du public reste.
func finit(cle: String) -> void:
	_bravo[cle] = 6.0
	_cadence[cle] = 3.0
	var p := Partie.a_venir(cle, Partie.d.minute + 1)
	var suite: bool = not p.is_empty() and p.debut - Partie.d.minute < 65 and Partie.d.greve == 0
	_partants[cle] = int(tribunes.assis(cle) * (0.2 if suite else 1.0))
	for v in gens:
		if v.role.get("salle", "") == cle and v.etat in ["invite", "vers", "public"] and v.role.get("pour", 0) <= Partie.d.minute:
			partir(v)


func _studio(cle: String, delta: float) -> void:
	_bravo[cle] = maxf(0.0, _bravo.get(cle, 0.0) - delta)
	_cadence[cle] = _cadence.get(cle, 0.0) - delta
	for v in gens:              # il est arrivé à sa place : il s'assoit avec les autres
		if v.etat == "vers" and v.role.salle == cle and not v.occupe():
			tribunes.prendre(cle, v.role.siege, gens.find(v))
			v.placer(monde._maison())
			v.etat = "dehors"
			v.role = {}
	if _cadence[cle] > 0.0:
		return
	if _partants.get(cle, 0) > 0:
		_cadence[cle] = 0.32
		var l: Array = tribunes.places[cle]
		var d := randi() % 6                       # les premiers rangs sortent d'abord
		for i in l.size():
			var q: Dictionary = l[(d + i) % l.size()]
			if q.pris:
				var v := _libre(q.qui)
				if v:
					tribunes.prendre(cle, (d + i) % l.size(), -1, false)
					_partants[cle] -= 1
					v.etat = "public"
					v.placer({"p": q.p, "regard": q.a})
					partir(v)
				return
		_partants[cle] = 0
		return
	_cadence[cle] = 0.34
	var direct := Partie.en_direct() == cle
	var p := Partie.a_venir(cle, Partie.d.antenne.fin if direct else Partie.d.minute)      # pendant le direct, ceux de l'émission suivante attendent à l'accueil
	if p.is_empty() or Partie.d.greve > 0:
		return
	var avant: int = p.debut - Partie.d.minute
	var loin: int = maxi(0, Partie.avance(cle) - 41)          # un studio loin de l'entrée : on part plus tôt
	if avant > ARRIVEE + loin or avant < -30:
		return
	var invites := _tables(cle).size()
	if avant <= PORTES + loin and not direct:                        # les portes sont ouvertes : un par un, ils quittent l'accueil
		for v in gens:
			if v.etat == "public" and v.role.salle == cle and not _file.values().has(v):
				if _entrer(v, cle):
					return
	if avant < 34:                              # trop tard pour arriver à temps depuis le métro
		return
	var venus := gens.filter(func(v): return v.etat == "invite" and v.role.get("salle", "") == cle and v.role.get("pour", 0) == p.debut).size()
	if venus < invites and avant <= ARRIVEE - 12:         # d'abord ceux qui passent sur le plateau
		var v := _libre()
		if v:
			_attendre(v, cle)
			v.role.rang = venus
			v.role.pour = p.debut
			v.etat = "invite"
		return
	var assis := int(tribunes.assis(cle) * 0.2) if direct else tribunes.assis(cle)      # après le direct, un sur cinq reste
	if assis + _compter(cle, ["public", "vers"]) < (mini(14, _cible(cle)) if direct else _cible(cle)):
		var v := _libre()
		if v and gens.filter(func(x): return x.etat == "dehors").size() > CLIENTS:
			if avant <= 70 and not direct:                # il passe par l'accueil sans s'arrêter
				v.position = monde.sortie_metro()
				v.role = {"salle": cle}
				if not _entrer(v, cle):
					v.role = {}
			else:
				_attendre(v, cle)
				v.role.pour = p.debut


## Il quitte l'accueil pour son siège dans la tribune.
func _entrer(v: Personnage, cle: String) -> bool:
	var pris := {}
	for x in gens:
		if x.etat == "vers" and x.role.salle == cle:
			pris[x.role.siege] = true
	var l: Array = tribunes.places[cle]
	var mieux := -1
	for i in mini(l.size(), _cible(cle)):          # on remplit les premiers rangs, en commençant par le fond : personne n'est dérangé
		if not l[i].pris and not pris.has(i) and (mieux < 0 or l[i].p.z + randf() * 0.3 > l[mieux].p.z + 0.15):
			mieux = i
	if mieux < 0:
		return false
	var trajet: float = v.position.distance_to(l[mieux].p) * 1.3 / Personnage.VITESSE * Donnees.RYTHME
	if trajet > Partie.a_venir(cle, Partie.d.minute).debut - Partie.d.minute + 4:
		return false                               # il arriverait après la fermeture de la porte
	monde.liberer(v)
	v.etat = "vers"
	v.role = {"salle": cle, "siege": mieux}
	v.aller({"p": l[mieux].p, "regard": l[mieux].a, "clip": "assis"})
	return true


# ---------------------------------------------------------------- Les clients et le comptoir

func _accueil(delta: float) -> void:
	for v in gens:
		if v.etat == "part" and v.dehors:
			v.etat = "dehors"
	var m: int = Partie.d.minute
	if m < 440 or m > 1235:
		if m > 1235:
			for v in gens:
				if v.etat in ["attend", "guichet"]:
					partir(v)
		return
	for e in Partie.d.equipe:       # un guichet libre appelle quelqu'un, assis ou debout
		if e.metier == "hote" and not _file.has(e.poste) and monde.gens.has(e.id) and not monde.gens[e.id].occupe() and monde.gens[e.id].etat == "":
			for v in gens:
				if not v.occupe() and (v.etat == "attend" or v.etat == "public" and not v.role.has("billet")):
					monde.liberer(v)
					_file[e.poste] = v
					v.etat = "guichet"
					var q := Monde.point(e.poste, Vector3(0.1, 0, -1.05), 0.0)
					q.clip = "parle"
					v.aller(q)
					break
	_prochain -= delta
	if _prochain <= 0.0:
		_prochain = randf_range(6.0, 12.0)
		var n := 0
		for v in gens:
			if v.etat in ["attend", "guichet"]:
				n += 1
		var v := _libre()
		if v and n < mini(2 + int(Partie.d.rep / 14.0), CLIENTS):
			_attendre(v, "")


# ---------------------------------------------------------------- Les personnalités de l'interview

func _creer_invite(i: Dictionary) -> Personnage:
	var p := Personnage.new().creer(monde, {"look": i.look, "femme": i.femme, "metier": "invite"})
	add_child(p)
	return p


func _personnalites(delta: float) -> void:
	var i: Dictionary = Partie.d.invite
	var m: int = Partie.d.minute
	if i.has("h") and i.h > m and i.h - m <= ARRIVEE + 40 and not politiques.any(func(q): return q.h == i.h):
		var p := _creer_invite(i)
		p.position = monde.sortie_metro()
		politiques.append({"p": p, "h": i.h, "etape": 0, "reste": 2.5, "nom": i.nom})
		var q := monde.debout("accueil")
		p.aller(q)
	for q in politiques.duplicate():
		var p: Personnage = q.p
		if p.occupe():
			if q.etape == 5 and not q.get("sort", false):
				q.sort = true
				monde.liberer(p)
				p.aller(monde._maison())
			continue
		q.reste -= delta
		if q.etape < 4 and m > q.h + Partie.INTERVIEW[1]:
			q.etape = 5
		match q.etape:
			0:                                  # accueilli, il passe au maquillage
				if q.reste <= 0.0 and q.h - m < Partie.avance("studio") + 28:      # pressé : il va droit au studio
					q.etape = 2
				elif q.reste <= 0.0:
					q.etape = 1
					q.reste = 6.0
					var s := monde.siege(p, ["coiffeuse"])
					if not s.is_empty():
						p.aller(s)
			1:
				if q.reste <= 0.0 or q.h - m < Partie.avance("studio"):
					q.etape = 2
			2:                                  # le journal d'avant n'est pas fini : il attend devant la porte fermée
				var s := monde.sieges_de("studio", ["salon"])
				if Partie.en_direct() != "studio" and s.size() > 0:
					q.etape = 3
					monde.liberer(p)
					p.aller(s[0])
				elif s.is_empty():
					q.etape = 5
				elif not q.get("porte", false):
					q.porte = true
					var d: Array = Donnees.SALLES.studio.porte
					monde.liberer(p)
					p.aller({"p": Vector3(d[0] - 2.0, 0, d[1] + 0.75), "regard": 0.0, "clip": "debout"})
			3:
				q.etape = 4
			4:
				if m >= q.h + Donnees.DUREE_JT or Partie.en_direct() != "studio" and m > q.h + 60:
					q.etape = 5
				else:
					p.jouer(("parle_assis" if int(_temps / 8.0) % 3 < 2 else "ecoute") if Partie.moment_jt() == "interview" else "assis")
			5:
				if not q.get("sort", false):
					q.sort = true
					monde.liberer(p)
					p.aller(monde._maison())
				elif p.dehors:
					politiques.erase(q)
					p.queue_free()


# ---------------------------------------------------------------- Chaque image

func vivre(delta: float) -> void:
	_temps += delta
	_accueil(delta)
	for cle in tribunes.places:
		_studio(cle, delta)
	_personnalites(delta)
	for v in gens:                                     # sur le plateau, chacun parle à son tour
		if v.etat != "invite" or v.occupe():
			continue
		var cle: String = v.role.salle
		var rang: int = v.role.get("rang", 0)
		if Batiment.salle_en(v.position.x, v.position.z) != cle:
			var p := Partie.a_venir(cle, Partie.d.minute)
			var l := _tables(cle)
			if p.is_empty() or rang >= l.size():
				partir(v)
			elif p.debut - Partie.d.minute <= PORTES and Partie.en_direct() != cle:
				monde.liberer(v)
				v.aller(l[rang])
		elif Partie.en_direct() != cle:
			v.jouer(_tables(cle)[rang].clip if rang < _tables(cle).size() else "debout")
		elif cle == "quiz":
			var tour := int(_temps / 7.0) % 4
			v.jouer("parle" if tour == rang else ("applaudit" if tour == 3 and fmod(_temps, 7.0) < 3.0 else "pense"))
		else:
			v.jouer("parle_assis" if int(_temps / 9.0) % 4 == rang else "ecoute")
	for cle in tribunes.mat:
		var b: float = 1.0 if _bravo.get(cle, 0.0) > 0.0 else 0.0
		if Partie.en_direct() == cle:
			var tour := {"studio": 60.0, "emissions": 26.0, "quiz": 14.0}[cle] as float
			b = maxf(b, 1.0 if fmod(_temps, tour) < 3.0 else 0.0)
		tribunes.mat[cle].set_shader_parameter("bravo", b)
