class_name Decor
extends RefCounted
## Le plan de l'immeuble et tous les meubles. Une unité = un mètre.
## Chaque salle est construite dans son coin (x vers la droite, z vers la rue).

const L := 40.0                # largeur de l'immeuble
const P := 28.0                # profondeur
const COULOIR := Rect2(0, 12, 40, 4)
const PLAN := {
	"studio": Rect2(0, 0, 14, 12), "technique": Rect2(14, 0, 7, 12), "reunion": Rect2(21, 0, 9, 12), "pause": Rect2(30, 0, 10, 12),
	"journalistes": Rect2(0, 16, 13, 12), "redaction": Rect2(13, 16, 9, 12), "accueil": Rect2(22, 16, 12, 12), "nettoyage": Rect2(34, 16, 6, 12),
}
## Portes dans les murs du couloir : milieu de la porte (x) et largeur
const PORTES := {"studio": [12.2, 1.8], "technique": [15.6, 1.6], "reunion": [22.6, 1.6], "pause": [34.0, 3.0],
	"journalistes": [10.8, 1.8], "redaction": [14.6, 1.6], "nettoyage": [38.4, 1.6]}
const ENTREE := [28.0, 3.2]
const RUE := -0.6              # niveau du sol dehors
const HAUT := 1.55             # hauteur des cloisons
const HAUT_FOND := 2.5         # hauteur des murs du fond

const BLANC := Color("f6f4ee")
const CREME := Color("efe6d3")
const BOIS := Color("b98252")
const BOIS_FONCE := Color("7d5232")
const NOIR := Color("20242e")
const GRIS := Color("8b93a1")
const VERT := Color("4e9b57")
const ROUGE := Color("d7263d")
const OR := Color("ffc93c")
const BLEU := Color("2f5fa8")
const VITRE := Color(0.55, 0.8, 0.95, 0.3)

var m := Maquette.new()        # objets opaques
var e := Maquette.new()        # écrans et lumières
var v := Maquette.new()        # vitres et ombres au sol
var blocs := []                # Rect2 des meubles, pour les contourner
var postes := []               # places de travail {p, regard, assis, pose}
var pauses := []               # places où l'on flâne
var textes := []               # [texte, taille, couleur, position, rotation, échelle]
var o := Vector3.ZERO          # coin de la salle


# ---------------------------------------------------------------- Outils

func bloc(x: float, z: float, lx: float, lz: float, ombre := true) -> void:
	blocs.append(Rect2(o.x + x - lx / 2, o.z + z - lz / 2, lx, lz))
	if ombre:
		var a := x - lx / 2 - 0.05
		var b := x + lx / 2 + 0.16
		var c := z - lz / 2 - 0.05
		var d := z + lz / 2 + 0.16
		v.quad(Vector3(a, 0.03, c), Vector3(b, 0.03, c), Vector3(b, 0.03, d), Vector3(a, 0.03, d), Color(0.06, 0.05, 0.12, 0.2))


func poste(x: float, z: float, regard: float, assis := true, pose := "tape") -> void:
	postes.append({"p": o + Vector3(x, 0, z), "regard": regard, "assis": assis, "pose": pose})


func pause(x: float, z: float, regard: float, assis := false, pose := "") -> void:
	pauses.append({"p": o + Vector3(x, 0, z), "regard": regard, "assis": assis, "pose": pose})


func texte(t: String, taille: int, col: Color, p: Vector3, ry := 0.0, px := 0.006) -> void:
	textes.append([t, taille, col, p, ry, px])


func chaise(p: Vector3, ry: float, col := NOIR) -> void:
	var b := Basis(Vector3.UP, ry)
	for i in 5:
		var a := TAU * i / 5.0
		m.boite(p + Vector3(cos(a) * 0.13, 0.05, sin(a) * 0.13), Vector3(0.26, 0.04, 0.04), NOIR, -a)
	m.cylindre(p + Vector3(0, 0.05, 0), 0.03, 0.03, 0.36, GRIS, 6)
	m.boite(p + Vector3(0, 0.44, 0), Vector3(0.48, 0.08, 0.46), col, ry)
	m.boite(p + b * Vector3(0, 0.78, -0.25), Vector3(0.44, 0.52, 0.06), col.lightened(0.05), ry)


func chaise_simple(p: Vector3, ry: float, col: Color) -> void:
	var b := Basis(Vector3.UP, ry)
	for i in 4:
		m.boite(p + b * Vector3(0.18 * (1 if i % 2 else -1), 0.22, 0.17 * (1 if i < 2 else -1)), Vector3(0.035, 0.44, 0.035), GRIS, ry)
	m.boite(p + Vector3(0, 0.45, 0), Vector3(0.44, 0.05, 0.42), col, ry)
	m.boite(p + b * Vector3(0, 0.72, -0.2), Vector3(0.44, 0.36, 0.04), col, ry)


func ecran(p: Vector3, ry: float, col := Color("8fd3ff"), l := 0.62) -> void:
	var b := Basis(Vector3.UP, ry)
	m.boite(p + Vector3(0, 0.015, 0), Vector3(0.24, 0.03, 0.18), NOIR, ry)
	m.boite(p + Vector3(0, 0.12, 0), Vector3(0.05, 0.2, 0.04), NOIR, ry)
	m.boite(p + Vector3(0, 0.36, 0), Vector3(l, l * 0.6, 0.045), NOIR, ry)
	e.boite(p + b * Vector3(0, 0.36, 0.026), Vector3(l - 0.06, l * 0.6 - 0.06, 0.01), col, ry, 0.72)
	e.boite(p + b * Vector3(-l * 0.12, 0.42, 0.033), Vector3(l * 0.5, 0.03, 0.004), Color.WHITE, ry, 1.0)
	e.boite(p + b * Vector3(-l * 0.18, 0.35, 0.033), Vector3(l * 0.38, 0.025, 0.004), Color("dfeaf5"), ry, 1.0)


## Bureau complet. L'employé est assis du côté +z du bureau (avant rotation).
func bureau(x: float, z: float, ry: float, col := BOIS, l := 1.5, siege := BLEU, graine := 0) -> void:
	var b := Basis(Vector3.UP, ry)
	var p := Vector3(x, 0, z)
	m.boite(p + Vector3(0, 0.72, 0), Vector3(l, 0.05, 0.72), col, ry)
	for c in [-1, 1]:
		m.boite(p + b * Vector3((l / 2 - 0.04) * c, 0.35, 0), Vector3(0.05, 0.7, 0.66), col.darkened(0.25), ry)
	m.boite(p + b * Vector3(0, 0.45, -0.32), Vector3(l - 0.1, 0.46, 0.04), col.darkened(0.15), ry)
	m.boite(p + b * Vector3(l / 2 - 0.25, 0.44, 0.02), Vector3(0.36, 0.5, 0.56), Color("d8dde5"), ry)
	ecran(p + b * Vector3(-0.08, 0.745, -0.14), ry, [Color("8fd3ff"), Color("ffe08a"), Color("a5f0c5"), Color("bcd0ff")][graine % 4])
	m.boite(p + b * Vector3(-0.08, 0.755, 0.17), Vector3(0.44, 0.02, 0.15), Color("e6e9ee"), ry)
	m.boite(p + b * Vector3(0.24, 0.755, 0.17), Vector3(0.06, 0.025, 0.09), NOIR, ry)
	m.boite(p + b * Vector3(l / 2 - 0.2, 0.755 + 0.02 * (graine % 3), 0.05), Vector3(0.24, 0.03 + 0.04 * (graine % 3), 0.32), BLANC, ry + 0.15)
	m.boite(p + b * Vector3(-l / 2 + 0.2, 0.755, 0.12), Vector3(0.22, 0.02, 0.3), [OR, Color("ffb3a7"), Color("bfe0ff")][graine % 3], ry - 0.2)
	m.cylindre(p + b * Vector3(-l / 2 + 0.16, 0.745, -0.2), 0.04, 0.045, 0.1, [ROUGE, BLANC, BLEU][graine % 3], 8)
	var s := p + b * Vector3(-0.08, 0, 0.66)
	chaise(s, ry + PI, siege)
	postes.append({"p": o + s, "regard": ry + PI, "assis": true, "pose": "tape"})
	if absf(sin(ry)) < 0.1:
		bloc(x, z + 0.18 * cos(ry), l, 1.1)
	else:
		bloc(x + 0.18 * sin(ry), z, 1.1, l)


func plante(x: float, z: float, s := 1.0) -> void:
	var p := Vector3(x, 0, z)
	m.cylindre(p, 0.17 * s, 0.23 * s, 0.4 * s, Color("d98a5b"), 10)
	for i in 8:
		var a := i * 0.8
		m.boule(p + Vector3(cos(a) * 0.2, 0.72 + 0.13 * (i % 3), sin(a) * 0.2) * s, Vector3(0.1, 0.36, 0.1) * s, VERT.lightened(0.06 * (i % 3)), 6, 5, 0.0, 1.0, Basis(Vector3(-sin(a), 0, cos(a)), -0.55))
	bloc(x, z, 0.5 * s, 0.5 * s)


func canape(x: float, z: float, l: float, ry: float, col: Color) -> void:
	var b := Basis(Vector3.UP, ry)
	var p := Vector3(x, 0, z)
	m.boite(p + Vector3(0, 0.22, 0), Vector3(l, 0.28, 0.85), col.darkened(0.12), ry)
	m.boite(p + b * Vector3(0, 0.6, -0.34), Vector3(l, 0.55, 0.2), col.lightened(0.04), ry)
	for c in [-1, 1]:
		m.boite(p + b * Vector3((l / 2 + 0.07) * c, 0.36, 0), Vector3(0.18, 0.56, 0.88), col.darkened(0.06), ry)
	var n := int(l / 0.75)
	for i in n:
		var dx := -l / 2 + l / n * (i + 0.5)
		m.boite(p + b * Vector3(dx, 0.41, 0.06), Vector3(l / n - 0.04, 0.12, 0.68), col.lightened(0.1), ry)
		var q := p + b * Vector3(dx, 0, 0.12)
		pause(q.x, q.z, ry, true)
	if absf(sin(ry)) < 0.1: bloc(x, z, l + 0.3, 0.9)
	else: bloc(x, z, 0.9, l + 0.3)


func table_ronde(x: float, z: float, r: float, col: Color, sieges: int, cs: Color, ecart := 0.42) -> void:
	m.cylindre(Vector3(x, 0, z), r * 0.45, r * 0.4, 0.04, NOIR, 12)
	m.cylindre(Vector3(x, 0, z), 0.05, 0.05, 0.72, NOIR, 8)
	m.cylindre(Vector3(x, 0.71, z), r, r, 0.05, col, 20)
	bloc(x, z, r * 2, r * 2)
	for i in sieges:
		var a := TAU * i / sieges + 0.4
		var d := Vector3(sin(a), 0, cos(a))
		var q := Vector3(x, 0, z) + d * (r + ecart)
		chaise_simple(q, a + PI, cs)
		pause(q.x, q.z, a + PI, true)
		bloc(q.x, q.z, 0.4, 0.4)


func fontaine(x: float, z: float) -> void:
	m.boite(Vector3(x, 0.5, z), Vector3(0.36, 1.0, 0.36), BLANC)
	m.cylindre(Vector3(x, 1.0, z), 0.15, 0.15, 0.36, Color("7cc4ee"), 12)
	m.boite(Vector3(x, 0.78, z + 0.19), Vector3(0.2, 0.12, 0.03), GRIS)
	bloc(x, z, 0.5, 0.5)
	pause(x, z + 0.75, PI, false, "parle")


func distributeur(x: float, z: float, col: Color) -> void:
	m.boite(Vector3(x, 0.95, z), Vector3(0.95, 1.9, 0.8), col)
	e.boite(Vector3(x - 0.12, 1.12, z + 0.41), Vector3(0.6, 1.2, 0.02), Color("d6efff"), 0.0, 0.8)
	for i in 4:
		for k in 4:
			m.boite(Vector3(x - 0.34 + k * 0.15, 0.66 + i * 0.29, z + 0.43), Vector3(0.09, 0.17, 0.03), [ROUGE, OR, VERT, BLEU][(i + k) % 4])
	m.boite(Vector3(x + 0.34, 1.2, z + 0.42), Vector3(0.14, 0.34, 0.03), NOIR)
	bloc(x, z, 1.0, 0.9)
	pause(x, z + 0.95, PI)


func etagere(x: float, z: float, l: float, ry := 0.0, col := BOIS, contenu := "livres") -> void:
	var b := Basis(Vector3.UP, ry)
	var p := Vector3(x, 0, z)
	m.boite(p + b * Vector3(0, 0.95, -0.17), Vector3(l, 1.9, 0.04), col.darkened(0.2), ry)
	for c in [-1, 1]:
		m.boite(p + b * Vector3((l / 2 - 0.02) * c, 0.95, 0), Vector3(0.05, 1.9, 0.38), col, ry)
	for i in 5:
		m.boite(p + b * Vector3(0, 0.05 + i * 0.46, 0), Vector3(l, 0.04, 0.38), col, ry)
	var n := int(l / 0.13)
	for i in 4:
		for k in n:
			var h := 0.2 + 0.05 * ((k * 7 + i * 3) % 4)
			var cc: Color = [ROUGE, BLEU, OR, VERT, BLANC, Color("7b4fa3"), Color("e58f65")][(k * 3 + i * 5) % 7]
			var q := p + b * Vector3(-l / 2 + 0.1 + k * (l - 0.14) / n, 0.07 + i * 0.46, 0.04)
			if contenu == "livres":
				m.boite(q + Vector3(0, h / 2, 0), Vector3(0.09, h, 0.24), cc, ry)
			elif k % 2 == 0:
				m.cylindre(q, 0.07, 0.055, h, cc, 7)
	if absf(sin(ry)) < 0.1: bloc(x, z, l, 0.45)
	else: bloc(x, z, 0.45, l)


## Tableau au mur du fond (z petit) : cadre et contenu
func cadre(x: float, y: float, l: float, h: float, z := 0.14, genre := 0) -> void:
	m.boite(Vector3(x, y, z), Vector3(l + 0.08, h + 0.08, 0.04), NOIR if genre != 1 else BOIS_FONCE)
	m.boite(Vector3(x, y, z + 0.025), Vector3(l, h, 0.02), BLANC, 0.0, 1.0)
	if genre == 0:   # une de journal
		m.boite(Vector3(x, y + h * 0.34, z + 0.04), Vector3(l * 0.86, h * 0.14, 0.01), [ROUGE, NOIR, BLEU][int(x * 3.0) % 3])
		m.boite(Vector3(x - l * 0.14, y, z + 0.04), Vector3(l * 0.5, h * 0.36, 0.01), [Color("8fb4d8"), Color("e8b04a"), Color("9ccf9c")][int(x * 5.0) % 3])
		for k in 3:
			m.boite(Vector3(x, y - h * (0.27 + 0.08 * k), z + 0.04), Vector3(l * 0.84, h * 0.03, 0.01), GRIS)
	elif genre == 1:  # peinture
		m.boite(Vector3(x, y - h * 0.2, z + 0.04), Vector3(l * 0.96, h * 0.5, 0.01), Color("e8a15a"))
		m.boite(Vector3(x, y + h * 0.24, z + 0.04), Vector3(l * 0.96, h * 0.42, 0.01), Color("8fd0e8"))
		m.boule(Vector3(x + l * 0.2, y + h * 0.12, z + 0.05), Vector3(h * 0.13, h * 0.13, 0.01), ROUGE, 10, 6)


func camera_tv(x: float, z: float, ry: float) -> void:
	var b := Basis(Vector3.UP, ry)
	var p := Vector3(x, 0, z)
	for i in 3:
		var a := TAU * i / 3.0
		m.cylindre(p + Vector3(cos(a) * 0.36, 0, sin(a) * 0.36), 0.03, 0.025, 1.12, NOIR, 6, Basis(Vector3(-sin(a), 0, cos(a)), 0.32))
	m.boite(p + Vector3(0, 1.32, 0), Vector3(0.3, 0.34, 0.66), Color("2c313d"), ry)
	m.boite(p + b * Vector3(0, 1.32, 0.02), Vector3(0.31, 0.06, 0.5), ROUGE, ry)
	m.cylindre(p + b * Vector3(0, 1.32, 0.32), 0.11, 0.14, 0.26, NOIR, 12, b * Basis(Vector3.RIGHT, PI / 2))
	m.boite(p + b * Vector3(0, 1.58, -0.12), Vector3(0.09, 0.14, 0.34), NOIR, ry)
	m.boite(p + b * Vector3(0.24, 1.4, -0.3), Vector3(0.2, 0.15, 0.03), NOIR, ry)
	e.boite(p + b * Vector3(0.1, 1.53, 0.26), Vector3(0.05, 0.05, 0.05), Color("ff2a3f"), ry, 1.0)
	bloc(x, z, 0.7, 0.7)
	var s := p + b * Vector3(0, 0, -0.72)
	postes.append({"p": o + s, "regard": ry, "assis": false, "pose": "tape"})


func projecteur(x: float, z: float, ry: float) -> void:
	var b := Basis(Vector3.UP, ry)
	var p := Vector3(x, 0, z)
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		m.cylindre(p + Vector3(cos(a) * 0.3, 0, sin(a) * 0.3), 0.02, 0.02, 0.8, NOIR, 5, Basis(Vector3(-sin(a), 0, cos(a)), 0.36))
	m.cylindre(p, 0.025, 0.025, 2.1, NOIR, 6)
	m.boite(p + Vector3(0, 2.2, 0), Vector3(0.6, 0.46, 0.16), NOIR, ry)
	e.boite(p + b * Vector3(0, 2.2, 0.085), Vector3(0.52, 0.38, 0.01), Color("fff4cf"), ry, 1.0)
	bloc(x, z, 0.4, 0.4)


func carton(p: Vector3, t: Vector3, ry := 0.0) -> void:
	m.boite(p + Vector3(0, t.y / 2, 0), t, Color("c99868"), ry)
	m.boite(p + Vector3(0, t.y + 0.002, 0), Vector3(t.x * 0.98, 0.006, 0.06), Color("e8d2a8"), ry)


func journaux(x: float, z: float, n: int) -> void:
	for i in n:
		m.boite(Vector3(x + 0.01 * (i % 3), 0.05 + i * 0.08, z), Vector3(0.5, 0.07, 0.38), BLANC.darkened(0.06 * (i % 2)), 0.05 * (i % 3))
	m.boite(Vector3(x, n * 0.04, z + 0.2), Vector3(0.06, n * 0.08, 0.01), BLEU)
	bloc(x, z, 0.55, 0.42)


func sol(t: Vector2, col: Color, genre: String) -> void:
	m.boite(Vector3(t.x / 2, -0.02, t.y / 2), Vector3(t.x, 0.04, t.y), col, 0.0, 1.0)
	match genre:
		"damier":
			for i in int(t.x):
				for k in int(t.y):
					if (i + k) % 2 == 0:
						m.boite(Vector3(i + 0.5, 0.002, k + 0.5), Vector3(1.0, 0.005, 1.0), col.darkened(0.1), 0.0, 1.0)
		"parquet":
			for k in int(t.y / 0.5):
				m.boite(Vector3(t.x / 2, 0.002, k * 0.5), Vector3(t.x, 0.004, 0.025), col.darkened(0.16), 0.0, 1.0)
				for i in int(t.x / 2.5) + 1:
					m.boite(Vector3(i * 2.5 + (k % 3) * 0.8, 0.002, k * 0.5 + 0.25), Vector3(0.025, 0.004, 0.5), col.darkened(0.16), 0.0, 1.0)
		"moquette":
			for i in int(t.x / 2) + 1:
				for k in int(t.y / 2) + 1:
					if (i + k) % 2 == 0 and i * 2 + 1.9 <= t.x and k * 2 + 1.9 <= t.y + 0.1:
						m.boite(Vector3(i * 2 + 1, 0.002, k * 2 + 1), Vector3(1.96, 0.004, 1.96), col.lightened(0.05), 0.0, 1.0)


## Morceau de cloison entre deux points (le long de x ou de z), visible côté rue ou côté droit.
func cloison(a: Vector2, b: Vector2, h: float, col: Color, vitre := false) -> void:
	var d := b - a
	var l := d.length()
	if l < 0.05:
		return
	var c := (a + b) / 2
	var sur_x := absf(d.x) > absf(d.y)
	var t := func(ep: float, haut: float, lg := 0.0) -> Vector3: return Vector3(l + lg, haut, ep) if sur_x else Vector3(ep, haut, l + lg)
	var bas := 0.75 if vitre else h
	m.boite(Vector3(c.x, bas / 2, c.y), t.call(0.18, bas), col, 0.0, 0.9)
	m.boite(Vector3(c.x, 0.3, c.y), t.call(0.23, 0.6), col.darkened(0.24), 0.0, 0.92)
	m.boite(Vector3(c.x, 0.62, c.y), t.call(0.25, 0.05), CREME, 0.0, 1.0)
	m.boite(Vector3(c.x, bas + 0.03, c.y), t.call(0.26, 0.07, 0.08), CREME, 0.0, 0.95)
	if vitre:
		var n := maxi(1, int(round(l / 1.6)))
		for i in n + 1:
			var q := a.lerp(b, float(i) / n)
			m.boite(Vector3(q.x, (bas + h) / 2, q.y), Vector3(0.07, h - bas, 0.07), Color("c8a06a"))
		m.boite(Vector3(c.x, h, c.y), t.call(0.09, 0.07, 0.07), Color("c8a06a"))
		var p1 := Vector3(a.x, bas, a.y)
		var p2 := Vector3(b.x, bas, b.y)
		v.quad(p1, p2, p2 + Vector3(0, h - bas, 0), p1 + Vector3(0, h - bas, 0), VITRE)
	blocs.append(Rect2(o.x + minf(a.x, b.x) - 0.1, o.z + minf(a.y, b.y) - 0.1, absf(d.x) + 0.2, absf(d.y) + 0.2))
	# Ombre au pied du mur, côté visible
	if sur_x:
		v.quad(Vector3(a.x, 0.02, a.y), Vector3(b.x, 0.02, a.y), Vector3(b.x, 0.02, a.y + 0.55), Vector3(a.x, 0.02, a.y + 0.55), Color(0.06, 0.05, 0.12, 0.17))
	else:
		v.quad(Vector3(a.x, 0.02, a.y), Vector3(a.x + 0.55, 0.02, a.y), Vector3(a.x + 0.55, 0.02, b.y), Vector3(a.x, 0.02, b.y), Color(0.06, 0.05, 0.12, 0.17))


func porte(x: float, z: float, l: float) -> void:
	for c in [-1, 1]:
		m.boite(Vector3(x + (l / 2 + 0.04) * c, 0.85, z), Vector3(0.12, 1.7, 0.3), Color("c47a45"))
	if l < 2.0:   # battant ouvert contre le mur
		m.boite(Vector3(x - l / 2 - 0.04, 0.8, z + l / 2 + 0.1), Vector3(0.07, 1.6, l - 0.1), Color("d88b52"))
		m.boite(Vector3(x - l / 2 + 0.01, 0.8, z + l - 0.25), Vector3(0.05, 0.06, 0.14), OR)


# ---------------------------------------------------------------- Les salles

const SOLS := {"studio": [Color("2b3358"), "moquette"], "technique": [Color("454f66"), "moquette"], "reunion": [Color("7d8fbd"), "moquette"],
	"pause": [Color("c79a69"), "parquet"], "journalistes": [Color("4f8f8b"), "moquette"], "redaction": [Color("b07a4c"), "parquet"],
	"accueil": [Color("e4ddcf"), "damier"], "nettoyage": [Color("c5d9de"), "damier"]}
const MURS := {"studio": Color("34406f"), "technique": Color("5a6684"), "reunion": Color("c3cbe4"), "pause": Color("f0bd98"),
	"journalistes": Color("cfe3cd"), "redaction": Color("e9c4b8"), "accueil": Color("efd9a6"), "nettoyage": Color("cfe7ec")}


func construire(cle: String, niv: int) -> void:
	var r: Rect2 = PLAN[cle]
	o = Vector3(r.position.x, 0, r.position.y)
	var t := r.size
	var c: Color = MURS[cle]
	sol(t, SOLS[cle][0], SOLS[cle][1])
	# Mur du fond : mur extérieur pour les salles du haut, cloison du couloir pour celles du bas
	if r.position.y == 0.0:
		cloison(Vector2(0, 0), Vector2(t.x, 0), HAUT_FOND, c)
	elif cle != "accueil":
		var po: Array = PORTES[cle]
		var x: float = po[0] - o.x
		cloison(Vector2(0, 0), Vector2(x - po[1] / 2, 0), HAUT, c)
		cloison(Vector2(x + po[1] / 2, 0), Vector2(t.x, 0), HAUT, c)
		porte(x, 0, po[1])
	# Mur de gauche
	if cle == "journalistes" or cle == "studio":
		cloison(Vector2(0, 0), Vector2(0, t.y), HAUT_FOND, c)
	elif cle == "technique" or cle == "accueil":
		cloison(Vector2(0, 0), Vector2(0, t.y), HAUT, c, true)
	else:
		cloison(Vector2(0, 0), Vector2(0, t.y), HAUT, c)
	# Nom de la salle, comme une enseigne sur le mur
	if cle != "accueil":
		var nx: float = {"studio": 1.9, "technique": 3.5, "reunion": 7.0, "pause": 1.9, "journalistes": 4.6, "redaction": 3.9, "nettoyage": 1.9}[cle]
		var ny := 2.18 if r.position.y == 0.0 else 1.12
		var court: String = {"studio": "STUDIO", "technique": "RÉGIE TECHNIQUE", "reunion": "RÉUNION", "pause": "PAUSE", "journalistes": "JOURNALISTES", "redaction": "RÉDACTION", "nettoyage": "NETTOYAGE"}[cle]
		texte(court, 64, Color("ffffff") if cle in ["studio", "technique"] else Color("2a3557"), Vector3(nx, ny, 0.16), 0.0, 0.0062)
		for i in 3:
			(e if i < niv else m).boite(Vector3(nx - 0.3 + i * 0.3, ny - 0.36, 0.14), Vector3(0.2, 0.09, 0.03), OR if i < niv else Color("9aa0ad"), 0.0, 1.0)
	call("_" + cle, niv, t)


func _studio(niv: int, t: Vector2) -> void:
	# Plateau et mur d'écrans
	m.cylindre(Vector3(7.2, 0, 3.1), 3.4, 3.3, 0.12, Color("48579a"), 32, Basis().scaled(Vector3(1.15, 1, 0.75)))
	e.cylindre(Vector3(7.2, 0.0, 3.1), 3.46, 3.46, 0.05, Color("6fa8ff"), 32, Basis().scaled(Vector3(1.15, 1, 0.75)))
	m.boite(Vector3(7.2, 1.3, 0.35), Vector3(6.6, 2.6, 0.2), NOIR)
	e.boite(Vector3(7.2, 1.36, 0.47), Vector3(6.3, 2.3, 0.02), Color("2a6fe0"), 0.0, 0.4)
	for q in [[5.4, 1.75, 1.3, 0.6], [5.75, 1.05, 0.6, 0.9], [7.1, 1.85, 1.0, 0.5], [7.25, 1.05, 0.7, 0.95], [8.7, 1.75, 1.6, 0.75], [9.4, 0.8, 0.6, 0.36]]:
		e.boule(Vector3(q[0], q[1], 0.49), Vector3(q[2] * 0.5, q[3] * 0.5, 0.012), Color("7fb8ff"), 12, 7)
	texte("LE JOURNAL", 120, Color.WHITE, Vector3(7.2, 1.45, 0.53), 0.0, 0.0072)
	# Bureau des présentateurs
	m.boite(Vector3(7.2, 0.5, 3.7), Vector3(3.0, 0.78, 0.6), BLANC)
	m.boite(Vector3(7.2, 0.92, 3.66), Vector3(3.3, 0.06, 0.85), Color("dfe6f5"))
	e.boite(Vector3(7.2, 0.5, 4.01), Vector3(3.0, 0.24, 0.02), ROUGE, 0.0, 0.9)
	for c in [-1, 1]:
		var b: float = 0.6 * c
		m.boite(Vector3(7.2 + 1.72 * c, 0.5, 3.42), Vector3(0.6, 0.78, 0.5), BLANC, b)
		m.boite(Vector3(7.2 + 0.7 * c, 0.96, 3.55), Vector3(0.24, 0.02, 0.32), Color("fff9e6"), 0.15 * c)
		m.cylindre(Vector3(7.2 + 0.32 * c, 0.95, 3.8), 0.04, 0.045, 0.1, BLEU, 8)
		chaise(Vector3(7.2 + 0.7 * c, 0.12, 2.75), 0.0, NOIR)
	bloc(7.2, 3.3, 4.0, 1.5, false)
	postes.append({"p": o + Vector3(6.5, 0.12, 2.78), "regard": 0.0, "assis": true, "pose": ""})
	postes.append({"p": o + Vector3(7.9, 0.12, 2.78), "regard": 0.0, "assis": true, "pose": "parle"})
	# Caméras : une par niveau, plus une au centre
	camera_tv(7.2, 7.4, PI)
	if niv >= 2: camera_tv(4.2, 6.8, PI - 0.5)
	if niv >= 3: camera_tv(10.2, 6.8, PI + 0.5)
	projecteur(3.2, 4.6, 2.3)
	projecteur(11.2, 4.4, -2.3)
	# Panneau EN DIRECT près de la porte
	m.boite(Vector3(11.9, 1.75, 0.2), Vector3(1.9, 0.66, 0.1), NOIR)
	# Coin météo : fond vert
	m.boite(Vector3(0.45, 1.05, 7.4), Vector3(0.08, 2.1, 3.0), Color("3fbf57"), 0.0, 1.0)
	m.boite(Vector3(1.3, 0.01, 7.4), Vector3(1.7, 0.02, 3.0), Color("38ad4e"), 0.0, 1.0)
	bloc(0.45, 7.4, 0.3, 3.0, false)
	pause(1.5, 7.4, PI / 2, false, "parle")
	projecteur(3.0, 9.4, -2.2)
	# Table de maquillage
	m.boite(Vector3(1.2, 0.74, 1.0), Vector3(1.8, 0.06, 0.5), BLANC)
	m.boite(Vector3(1.2, 0.37, 0.86), Vector3(1.7, 0.7, 0.06), Color("dfe3ea"))
	m.boite(Vector3(1.2, 1.15, 0.72), Vector3(1.3, 0.72, 0.04), Color("cfe4f2"))
	for i in 5:
		e.boule(Vector3(0.7 + i * 0.25, 1.56, 0.76), Vector3(0.05, 0.05, 0.05), Color("fff3c4"), 6, 5)
	chaise_simple(Vector3(1.2, 0, 1.75), PI, Color("c93a86"))
	bloc(1.2, 1.1, 1.9, 0.9)
	pause(1.2, 1.78, PI, true)
	# Le public
	var rangs := 1 + niv
	for k in rangs:
		for i in 5:
			var x := 4.8 + i * 0.72
			var z := 9.1 + k * 0.72
			if z < t.y - 0.4:
				chaise_simple(Vector3(x, 0, z), PI, ROUGE)
				pause(x, z, PI, true)
	bloc(6.24, 9.1 + 0.36 * (rangs - 1), 3.6, 0.5 + 0.72 * (rangs - 1))
	# Caisses de matériel
	for q in [[13.1, 2.2, 0.8], [13.1, 3.2, 0.6], [12.9, 6.6, 0.9]]:
		m.boite(Vector3(q[0], q[2] / 2, q[1]), Vector3(0.9, q[2], 0.8), Color("2a2f3d"))
		m.boite(Vector3(q[0], q[2] / 2, q[1] + 0.41), Vector3(0.9, 0.06, 0.02), GRIS)
		bloc(q[0], q[1], 0.95, 0.85)


func _technique(niv: int, t: Vector2) -> void:
	# Mur d'écrans de contrôle
	m.boite(Vector3(3.5, 1.15, 0.4), Vector3(6.2, 1.6, 0.24), NOIR)
	for i in 6:
		for k in 2:
			e.boite(Vector3(1.0 + i * 1.0, 0.78 + k * 0.74, 0.53), Vector3(0.9, 0.62, 0.01), [Color("49a5ff"), Color("ff7b6b"), Color("67d99a"), OR, Color("b08bff"), Color("7fd6e8")][(i * 2 + k * 3) % 6], 0.0, 0.42)
	bloc(3.5, 0.45, 6.2, 0.6, false)
	# Longue console de mixage
	for r in (2 if niv >= 2 else 1):
		var z := 2.1 + r * 2.5
		m.boite(Vector3(3.75, 0.4, z), Vector3(4.6, 0.7, 0.6), Color("353d50"))
		m.boite(Vector3(3.75, 0.78, z + 0.08), Vector3(4.8, 0.07, 0.95), Color("20273a"))
		for i in 20:
			e.boite(Vector3(1.65 + i * 0.22, 0.83, z + 0.02 + 0.16 * (i % 3)), Vector3(0.08, 0.03, 0.08), [ROUGE, OR, Color("67d99a"), Color("49a5ff")][(i * 3) % 4], 0.0, 1.0)
		for i in 4:
			ecran(Vector3(1.95 + i * 1.2, 0.81, z - 0.2), 0.0, [Color("8fd3ff"), Color("a5f0c5")][i % 2], 0.56)
		for x in [2.5, 4.9]:
			chaise(Vector3(x, 0, z + 0.95), PI, ROUGE if r == 0 else BLEU)
			poste(x, z + 0.95, PI)
		bloc(3.75, z + 0.3, 4.8, 1.4)
	# Baies de serveurs
	for i in 2 + niv:
		var x := 2.7 + i * 0.86
		m.boite(Vector3(x, 1.0, 8.0), Vector3(0.8, 2.0, 0.9), Color("1c212d"))
		for k in 7:
			m.boite(Vector3(x, 0.24 + k * 0.26, 8.46), Vector3(0.7, 0.2, 0.02), Color("2f3748"))
			e.boite(Vector3(x - 0.24, 0.24 + k * 0.26, 8.475), Vector3(0.06, 0.06, 0.01), Color("67d99a") if (k + i) % 3 else OR, 0.0, 1.0)
			e.boite(Vector3(x - 0.12, 0.24 + k * 0.26, 8.475), Vector3(0.06, 0.06, 0.01), Color("49a5ff"), 0.0, 1.0)
		bloc(x, 8.0, 0.86, 0.95)
	pause(3.6, 9.2, PI, false, "tape")
	# Établi de réparation
	m.boite(Vector3(5.9, 0.78, 10.4), Vector3(1.6, 0.07, 0.8), BOIS)
	m.boite(Vector3(5.9, 0.38, 10.4), Vector3(1.4, 0.7, 0.6), GRIS)
	m.boite(Vector3(5.6, 0.92, 10.4), Vector3(0.4, 0.22, 0.4), Color("2c313d"), 0.3)
	m.cylindre(Vector3(6.3, 0.81, 10.3), 0.12, 0.12, 0.05, OR, 12)
	bloc(5.9, 10.4, 1.7, 0.9)
	for i in 3:
		m.cylindre(Vector3(4.4, 0.04 + i * 0.1, 10.8), 0.26, 0.26, 0.08, [ROUGE, NOIR, OR][i], 14)
	bloc(4.4, 10.8, 0.6, 0.6)


func _reunion(niv: int, t: Vector2) -> void:
	# Grande table ovale
	m.cylindre(Vector3(4.4, 0.7, 4.0), 1.0, 1.0, 0.07, BOIS_FONCE, 28, Basis().scaled(Vector3(2.1, 1, 1)))
	m.cylindre(Vector3(4.4, 0.775, 4.0), 0.86, 0.86, 0.004, BOIS_FONCE.lightened(0.12), 28, Basis().scaled(Vector3(2.1, 1, 1)))
	for dx in [-1.1, 1.1]:
		m.boite(Vector3(4.4 + dx, 0.35, 4.0), Vector3(0.16, 0.7, 0.9), NOIR)
	bloc(4.4, 4.0, 4.0, 1.8)
	for i in 4:
		for c in [-1, 1]:
			var x := 3.05 + i * 0.9
			var z: float = 4.0 + 1.35 * c
			chaise(Vector3(x, 0, z), 0.0 if c < 0 else PI, Color("3d5a80"))
			pause(x, z, 0.0 if c < 0 else PI, true, "parle" if i % 3 == 0 else "")
			bloc(x, z, 0.5, 0.5)
			m.boite(Vector3(x, 0.785, 4.0 + 0.62 * c), Vector3(0.24, 0.01, 0.32), BLANC, 0.1 * (i - 1))
	pause(1.4, 4.0, PI / 2, false, "parle")
	# Écran et graphiques
	m.boite(Vector3(3.4, 1.35, 0.2), Vector3(3.2, 1.6, 0.08), NOIR)
	e.boite(Vector3(3.4, 1.35, 0.25), Vector3(3.05, 1.45, 0.01), Color("f4f8ff"), 0.0, 1.0)
	for i in 6:
		e.boite(Vector3(2.2 + i * 0.36, 0.85 + 0.09 * i, 0.265), Vector3(0.24, 0.25 + 0.18 * i, 0.01), [BLEU, ROUGE, OR, VERT, Color("16809c"), Color("8a4fc4")][i], 0.0, 1.0)
	for i in 3:
		e.boite(Vector3(4.55, 1.75 - i * 0.16, 0.265), Vector3(0.5, 0.05, 0.01), GRIS, 0.0, 1.0)
	plante(8.4, 0.8, 1.2)
	plante(0.7, 0.8, 1.0)
	# Commerciaux
	for i in Donnees.SALLES.reunion.places[niv - 1]:
		bureau(2.7 + i * 2.35, 8.6, 0.0, Color("d9c7a8"), 1.5, Color("6d3b8f"), i + 1)
	m.boite(Vector3(0.22, 1.05, 8.0), Vector3(0.05, 0.8, 1.8), BLANC, 0.0, 1.0)
	for i in 4:
		m.boite(Vector3(0.26, 0.85 + 0.12 * i, 7.4 + i * 0.4), Vector3(0.02, 0.05, 0.36), [ROUGE, BLEU, VERT, OR][i], 0.0, 1.0)
	if niv >= 2:
		fontaine(8.3, 6.0)
	if niv >= 3:
		m.boite(Vector3(8.3, 0.45, 2.6), Vector3(0.6, 0.9, 1.6), BOIS_FONCE)
		for i in 3:
			m.cylindre(Vector3(8.3, 0.9, 2.1 + i * 0.5), 0.06, 0.12, 0.3, OR, 10)
		bloc(8.3, 2.6, 0.7, 1.7)


func _pause(niv: int, t: Vector2) -> void:
	# Cuisine ouverte au fond, avec le comptoir devant
	m.boite(Vector3(6.3, 0.45, 0.5), Vector3(4.6, 0.9, 0.62), BLANC)
	m.boite(Vector3(6.3, 0.93, 0.5), Vector3(4.7, 0.06, 0.68), BOIS_FONCE)
	m.boite(Vector3(4.6, 1.2, 0.45), Vector3(0.5, 0.5, 0.42), ROUGE)
	m.boite(Vector3(4.6, 1.06, 0.68), Vector3(0.3, 0.14, 0.1), NOIR)
	m.boite(Vector3(5.5, 1.1, 0.45), Vector3(0.62, 0.3, 0.4), GRIS)
	m.cylindre(Vector3(7.2, 0.96, 0.5), 0.2, 0.18, 0.2, GRIS, 12)
	e.cylindre(Vector3(7.8, 0.965, 0.5), 0.15, 0.15, 0.01, Color("ff7043"), 12)
	m.boite(Vector3(9.1, 0.98, 0.55), Vector3(0.85, 1.96, 0.75), Color("e9eef2"))
	m.boite(Vector3(8.75, 1.2, 0.94), Vector3(0.05, 0.6, 0.05), GRIS)
	bloc(6.3, 0.55, 4.7, 0.8)
	bloc(9.1, 0.55, 0.9, 0.85)
	m.boite(Vector3(6.6, 0.52, 2.5), Vector3(4.0, 1.04, 0.5), Color("d9764a"))
	m.boite(Vector3(6.6, 1.07, 2.5), Vector3(4.2, 0.06, 0.7), BOIS)
	for i in 4:
		m.cylindre(Vector3(5.2 + i * 0.95, 0, 3.25), 0.18, 0.05, 0.05, GRIS, 10)
		m.cylindre(Vector3(5.2 + i * 0.95, 0, 3.25), 0.03, 0.03, 0.68, GRIS, 6)
		m.cylindre(Vector3(5.2 + i * 0.95, 0.68, 3.25), 0.18, 0.18, 0.07, OR, 12)
		pause(5.2 + i * 0.95, 3.75, PI, false, "")
	for i in 3:
		m.cylindre(Vector3(5.4 + i * 0.9, 1.1, 2.5), 0.14, 0.17, 0.06, BLANC, 12)
		m.boule(Vector3(5.4 + i * 0.9, 1.17, 2.5), Vector3(0.11, 0.05, 0.11), [OR, VERT, Color("d98a5b")][i], 8, 5)
	bloc(6.6, 2.75, 4.2, 1.2)
	poste(6.3, 1.45, 0.0, false)
	poste(7.6, 1.45, 0.0, false)
	# Coin salon
	canape(1.0, 4.6, 2.3, PI / 2, Color("3f8f8a"))
	canape(3.1, 2.2, 2.3, 0.0, Color("3f8f8a"))
	m.boite(Vector3(3.0, 0.2, 4.6), Vector3(1.2, 0.36, 0.8), BOIS)
	m.cylindre(Vector3(2.8, 0.38, 4.5), 0.05, 0.06, 0.1, BLANC, 8)
	m.boite(Vector3(3.3, 0.39, 4.7), Vector3(0.36, 0.02, 0.28), OR, 0.3)
	bloc(3.0, 4.6, 1.3, 0.9)
	m.boite(Vector3(2.9, 0.008, 4.4), Vector3(3.6, 0.012, 3.4), Color("e2574c"), 0.0, 1.0)
	m.boite(Vector3(2.9, 0.012, 4.4), Vector3(3.2, 0.012, 3.0), Color("f0ddc0"), 0.0, 1.0)
	# Tables
	table_ronde(7.4, 6.2, 0.62, BLANC, 4, OR)
	table_ronde(7.6, 9.3, 0.62, BLANC, 4, Color("3f8f8a"))
	if niv >= 2:
		table_ronde(5.0, 8.8, 0.62, BLANC, 4, ROUGE)
	distributeur(0.8, 0.7, BLEU)
	if niv >= 2: distributeur(1.85, 0.7, ROUGE)
	cadre(3.3, 1.55, 1.3, 0.8, 0.14, 1)
	plante(9.4, 4.4, 1.1)
	plante(0.6, 7.0, 1.0)
	fontaine(9.4, 11.0)
	if niv >= 3:   # baby-foot
		m.boite(Vector3(1.9, 0.72, 9.4), Vector3(1.5, 0.3, 0.85), BOIS_FONCE)
		m.boite(Vector3(1.9, 0.88, 9.4), Vector3(1.34, 0.03, 0.7), Color("3aa055"), 0.0, 1.0)
		for i in 5:
			m.boite(Vector3(1.4 + i * 0.25, 0.95, 9.4), Vector3(0.03, 0.03, 1.25), GRIS)
			m.boite(Vector3(1.4 + i * 0.25, 0.92, 9.3), Vector3(0.05, 0.1, 0.06), [ROUGE, BLEU][i % 2])
		for c in [-0.65, 0.65]:
			m.boite(Vector3(1.9 + c, 0.3, 9.4), Vector3(0.09, 0.6, 0.6), NOIR)
		bloc(1.9, 9.4, 1.6, 1.0)
		pause(1.9, 10.3, PI, false, "tape")
		pause(1.9, 8.5, 0.0, false, "tape")


func _journalistes(niv: int, t: Vector2) -> void:
	# Îlots de bureaux face à face
	var places := [[2.4, 3.6, 0.0], [2.4, 2.86, PI], [5.4, 3.6, 0.0], [5.4, 2.86, PI], [2.4, 8.2, 0.0], [5.4, 8.2, 0.0], [2.4, 7.46, PI]]
	for i in Donnees.BUREAUX[niv - 1]:
		var q: Array = places[i]
		bureau(q[0], q[1], q[2], Color("dcd3c2"), 1.7, [Color("e4572e"), Color("2e86ab"), OR, Color("5d9c59")][i % 4], i)
	# Cloisons vitrées basses entre îlots
	if niv >= 2:
		cloison(Vector2(7.6, 1.6), Vector2(7.6, 5.0), 1.35, Color("d5dfe6"), true)
	# Tables des stagiaires
	bureau(9.6, 4.4, 0.0, Color("e8dcc0"), 1.4, GRIS, 3)
	bureau(11.6, 4.4, 0.0, Color("e8dcc0"), 1.4, GRIS, 5)
	# Panneau de liège et horloges
	m.boite(Vector3(0.16, 1.45, 5.2), Vector3(0.05, 1.3, 4.6), Color("b98a5a"), 0.0, 1.0)
	for i in 16:
		m.boite(Vector3(0.2, 1.75 - 0.52 * int(i / 8.0) + 0.05 * (i % 3), 3.25 + (i % 8) * 0.56), Vector3(0.02, 0.36, 0.34), [BLANC, OR, Color("bfe0ff"), Color("ffc7c7")][i % 4], 0.0, 1.0)
	for i in 3:
		m.cylindre(Vector3(0.13, 1.7, 8.7 + i * 0.95), 0.32, 0.32, 0.05, NOIR, 18, Basis(Vector3.BACK, -PI / 2))
		m.cylindre(Vector3(0.17, 1.7, 8.7 + i * 0.95), 0.27, 0.27, 0.03, BLANC, 18, Basis(Vector3.BACK, -PI / 2))
		m.boite(Vector3(0.21, 1.78, 8.7 + i * 0.95), Vector3(0.01, 0.17, 0.03), NOIR)
		m.boite(Vector3(0.21, 1.7, 8.77 + i * 0.95), Vector3(0.01, 0.03, 0.14), NOIR)
	etagere(2.2, 0.35, 1.8, 0.0, BOIS)
	# Imprimante, fontaine, plantes
	m.boite(Vector3(8.7, 0.5, 8.4), Vector3(0.9, 1.0, 0.7), Color("dfe3ea"))
	m.boite(Vector3(8.7, 1.03, 8.4), Vector3(0.8, 0.08, 0.6), NOIR)
	e.boite(Vector3(8.95, 0.92, 8.76), Vector3(0.24, 0.12, 0.02), Color("7be0a8"), 0.0, 1.0)
	m.boite(Vector3(8.7, 0.62, 8.8), Vector3(0.5, 0.04, 0.24), BLANC)
	bloc(8.7, 8.4, 1.0, 0.8)
	pause(8.7, 9.35, PI, false, "tape")
	fontaine(7.4, 0.55)
	plante(0.7, 0.8, 1.2)
	plante(12.4, 11.2, 1.1)
	plante(0.7, 11.3, 1.0)
	table_ronde(10.6, 9.4, 0.6, BLANC, 3, Color("4f8f8b"))


func _redaction(niv: int, t: Vector2) -> void:
	# Bureau de la rédactrice en chef
	m.boite(Vector3(3.0, 0.008, 3.2), Vector3(4.4, 0.012, 3.6), Color("8c2f39"), 0.0, 1.0)
	m.boite(Vector3(3.0, 0.012, 3.2), Vector3(4.0, 0.012, 3.2), Color("b5525c"), 0.0, 1.0)
	bureau(3.0, 3.2, PI, BOIS_FONCE, 2.1, NOIR, 2)
	chaise_simple(Vector3(2.5, 0, 4.3), PI, ROUGE)
	chaise_simple(Vector3(3.5, 0, 4.3), PI, ROUGE)
	pause(2.5, 4.3, PI, true, "parle")
	pause(3.5, 4.3, PI, true)
	# Unes encadrées
	for i in 5:
		var z := 1.4 + i * 1.05
		m.boite(Vector3(0.15, 1.02, z), Vector3(0.05, 0.86, 0.7), NOIR, 0.0, 1.0)
		m.boite(Vector3(0.18, 1.02, z), Vector3(0.03, 0.78, 0.62), BLANC, 0.0, 1.0)
		m.boite(Vector3(0.2, 1.3, z), Vector3(0.02, 0.13, 0.54), [ROUGE, NOIR, BLEU][i % 3], 0.0, 1.0)
		m.boite(Vector3(0.2, 1.0, z + 0.08), Vector3(0.02, 0.3, 0.34), [Color("8fb4d8"), Color("e8b04a"), Color("9ccf9c")][i % 3], 0.0, 1.0)
		for k in 2:
			m.boite(Vector3(0.2, 0.77 - k * 0.07, z), Vector3(0.02, 0.025, 0.52), GRIS)
	etagere(7.0, 0.35, 2.6, 0.0, BOIS_FONCE)
	# Correcteurs
	for i in Donnees.SALLES.redaction.places[niv - 1]:
		bureau(6.9, 3.2 + i * 1.9, PI, BOIS, 1.6, Color("a23b72"), i)
	# Table de mise en page
	m.boite(Vector3(2.6, 0.86, 7.6), Vector3(2.8, 0.07, 1.3), BOIS)
	for c in [-1, 1]:
		m.boite(Vector3(2.6 + 1.2 * c, 0.42, 7.6), Vector3(0.1, 0.84, 1.1), BOIS_FONCE)
	for i in 3:
		m.boite(Vector3(1.75 + i * 0.85, 0.905, 7.6), Vector3(0.7, 0.015, 0.95), BLANC, 0.06 * (i - 1), 1.0)
		m.boite(Vector3(1.75 + i * 0.85, 0.918, 7.28), Vector3(0.6, 0.01, 0.16), [ROUGE, NOIR, BLEU][i], 0.06 * (i - 1), 1.0)
		m.boite(Vector3(1.65 + i * 0.85, 0.918, 7.62), Vector3(0.34, 0.01, 0.34), [Color("8fb4d8"), Color("e8b04a"), Color("9ccf9c")][i], 0.06 * (i - 1), 1.0)
	bloc(2.6, 7.6, 2.9, 1.4)
	pause(2.0, 8.7, PI, false, "tape")
	pause(3.2, 8.7, PI, false, "parle")
	# Presse et piles de journaux
	m.boite(Vector3(6.6, 0.65, 9.9), Vector3(3.0, 1.3, 1.1), Color("56708f"))
	m.boite(Vector3(5.6, 1.4, 9.9), Vector3(0.7, 0.3, 0.9), Color("3f5470"))
	for i in 3:
		m.cylindre(Vector3(6.3 + i * 0.5, 1.32, 9.5), 0.17, 0.17, 0.8, [GRIS, BLANC, GRIS][i], 14, Basis(Vector3.RIGHT, PI / 2))
	m.boite(Vector3(6.6, 0.55, 10.47), Vector3(2.0, 0.5, 0.02), BLANC)
	e.boite(Vector3(7.8, 0.95, 10.47), Vector3(0.3, 0.2, 0.02), Color("7be0a8"), 0.0, 1.0)
	bloc(6.6, 9.9, 3.1, 1.2)
	for i in 2 + niv:
		journaux(1.0 + i * 0.75, 10.9, 4 + (i * 3) % 5)
	plante(0.7, 0.7, 1.0)


func _accueil(niv: int, t: Vector2) -> void:
	# Mur de l'enseigne derrière le comptoir (deux passages sur les côtés)
	cloison(Vector2(2.2, 0), Vector2(9.8, 0), 2.1, Color("27355f"))
	m.boite(Vector3(6.0, 1.35, 0.13), Vector3(5.2, 1.0, 0.05), Color("111826"))
	texte("EMPIRE PRESSE", 120, OR, Vector3(6.0, 1.36, 0.18), 0.0, 0.0064)
	# Tapis rouge
	m.boite(Vector3(6.0, 0.006, 8.6), Vector3(2.6, 0.012, 6.8), Color("a8323f"), 0.0, 1.0)
	for c in [-1, 1]:
		m.boite(Vector3(6.0 + 1.2 * c, 0.01, 8.6), Vector3(0.08, 0.012, 6.8), OR, 0.0, 1.0)
	# Comptoir à guichets
	m.boite(Vector3(6.0, 0.5, 3.6), Vector3(7.2, 1.0, 0.6), BLEU)
	m.boite(Vector3(6.0, 0.5, 3.92), Vector3(7.2, 0.7, 0.03), BLEU.lightened(0.15))
	m.boite(Vector3(6.0, 1.03, 3.62), Vector3(7.4, 0.07, 0.85), BOIS)
	m.boite(Vector3(6.0, 0.08, 3.94), Vector3(7.2, 0.16, 0.04), OR)
	bloc(6.0, 3.6, 7.4, 0.9)
	for i in 4:
		var x := 3.3 + i * 1.8
		ecran(Vector3(x + 0.35, 1.065, 3.5), PI, Color("8fd3ff"), 0.46)
		m.boite(Vector3(x - 0.35, 1.08, 3.6), Vector3(0.24, 0.02, 0.32), BLANC, 0.2)
		if i < Donnees.SALLES.accueil.places[niv - 1]:
			poste(x, 2.75, 0.0, false)
			m.boite(Vector3(x, 1.62, 3.9), Vector3(0.36, 0.26, 0.04), ROUGE)
			texte(str(i + 1), 44, Color.WHITE, Vector3(x, 1.62, 3.93), 0.0, 0.005)
	for i in 5:
		m.boite(Vector3(2.4 + i * 1.8, 1.45, 3.9), Vector3(0.06, 0.8, 0.06), Color("c8a06a"))
	m.boite(Vector3(6.0, 1.84, 3.9), Vector3(7.26, 0.06, 0.08), Color("c8a06a"))
	v.quad(Vector3(2.4, 1.2, 3.9), Vector3(9.6, 1.2, 3.9), Vector3(9.6, 1.82, 3.9), Vector3(2.4, 1.82, 3.9), VITRE)
	# Salle d'attente : rangées de sièges
	for r in 2 + mini(niv, 2):
		var gauche := r % 2 == 0
		var x0 := 0.9 if gauche else 8.3
		var z := 7.4 + int(r / 2.0) * 2.0
		m.boite(Vector3(x0 + 1.35, 0.3, z), Vector3(2.9, 0.06, 0.1), GRIS)
		for i in 4:
			var x := x0 + i * 0.72 + 0.27
			m.boite(Vector3(x, 0.43, z), Vector3(0.6, 0.07, 0.5), ROUGE)
			m.boite(Vector3(x, 0.74, z + 0.26), Vector3(0.6, 0.55, 0.06), ROUGE.lightened(0.05))
			pause(x, z - 0.02, PI, true)
		for c in [0.35, 2.35]:
			m.boite(Vector3(x0 + c, 0.14, z), Vector3(0.06, 0.28, 0.46), GRIS)
		bloc(x0 + 1.35, z, 2.9, 0.6)
	plante(0.7, 5.4, 1.2)
	plante(11.3, 5.4, 1.2)
	plante(3.6, 11.2, 1.1)
	plante(8.4, 11.2, 1.1)
	# Présentoir à journaux
	m.boite(Vector3(1.2, 0.5, 11.0), Vector3(1.4, 1.0, 0.5), BOIS)
	for i in 3:
		m.boite(Vector3(0.75 + i * 0.44, 1.03, 11.0), Vector3(0.34, 0.05, 0.42), BLANC, 0.0, 1.0)
		m.boite(Vector3(0.75 + i * 0.44, 1.06, 10.9), Vector3(0.3, 0.01, 0.1), [ROUGE, BLEU, NOIR][i], 0.0, 1.0)
	bloc(1.2, 11.0, 1.5, 0.6)
	if niv >= 2:   # écran d'information
		m.boite(Vector3(0.9, 0.5, 3.4), Vector3(0.14, 1.0, 0.14), NOIR, 0.7)
		m.boite(Vector3(0.9, 1.35, 3.4), Vector3(1.5, 0.95, 0.1), NOIR, 0.7)
		var bb := Basis(Vector3.UP, 0.7)
		e.boite(Vector3(0.9, 1.35, 3.4) + bb * Vector3(0, 0, 0.055), Vector3(1.38, 0.83, 0.01), Color("2a6fe0"), 0.7, 0.6)
		e.boite(Vector3(0.9, 1.05, 3.4) + bb * Vector3(0, 0, 0.065), Vector3(1.38, 0.14, 0.01), ROUGE, 0.7, 1.0)
		e.boite(Vector3(0.9, 1.45, 3.4) + bb * Vector3(-0.25, 0, 0.065), Vector3(0.6, 0.36, 0.01), Color("9fd0ff"), 0.7, 1.0)
		bloc(0.9, 3.4, 1.2, 1.1)
	if niv >= 3:   # vitrine de trophées
		m.boite(Vector3(10.9, 0.45, 1.4), Vector3(1.4, 0.9, 0.6), BOIS_FONCE)
		for i in 3:
			m.cylindre(Vector3(10.5 + i * 0.4, 0.9, 1.4), 0.06, 0.13, 0.32, OR, 10)
		bloc(10.9, 1.4, 1.5, 0.7)


func _nettoyage(niv: int, t: Vector2) -> void:
	etagere(2.0, 0.4, 2.6, 0.0, GRIS, "flacons")
	for i in niv + 1:
		var z := 2.6 + i * 1.0
		m.boite(Vector3(0.62, 0.5, z), Vector3(0.8, 1.0, 0.9), BLANC)
		m.cylindre(Vector3(1.0, 0.5, z), 0.3, 0.3, 0.04, GRIS, 16, Basis(Vector3.BACK, -PI / 2))
		m.cylindre(Vector3(1.02, 0.5, z), 0.22, 0.22, 0.04, Color("35465e"), 16, Basis(Vector3.BACK, -PI / 2))
		e.boite(Vector3(1.03, 0.88, z + 0.25), Vector3(0.01, 0.06, 0.2), Color("7be0a8"), 0.0, 1.0)
		bloc(0.62, z, 0.9, 0.95)
	poste(1.75, 3.1, -PI / 2, false, "tape")
	poste(1.75, 4.6, -PI / 2, false, "tape")
	poste(3.4, 6.6, 0.4, false, "")
	# Chariot, balais, seaux
	m.boite(Vector3(4.6, 0.45, 3.4), Vector3(0.7, 0.55, 1.1), OR)
	m.cylindre(Vector3(4.6, 0.72, 3.1), 0.2, 0.24, 0.3, BLEU, 12)
	m.cylindre(Vector3(4.6, 0.6, 3.8), 0.025, 0.025, 1.3, BOIS, 6, Basis(Vector3.RIGHT, 0.12))
	for dz in [-0.4, 0.4]:
		m.cylindre(Vector3(4.92, 0.1, 3.4 + dz), 0.1, 0.1, 0.06, NOIR, 10, Basis(Vector3.BACK, PI / 2))
	bloc(4.6, 3.4, 0.8, 1.2)
	for i in 3:
		m.cylindre(Vector3(0.5 + i * 0.55, 0, 7.2), 0.18, 0.23, 0.34, [ROUGE, BLEU, VERT][i], 12)
	bloc(1.05, 7.2, 1.6, 0.5)
	m.boite(Vector3(3.6, 0.35, 5.2), Vector3(0.42, 0.66, 0.05), OR, 0.5)
	# Casiers de l'équipe
	for i in 6:
		m.boite(Vector3(0.45, 0.9, 8.6 + i * 0.5), Vector3(0.6, 1.8, 0.48), Color("4c6fa5") if i % 2 == 0 else Color("5f82b8"))
		m.boite(Vector3(0.77, 1.3, 8.6 + i * 0.5), Vector3(0.02, 0.2, 0.26), Color("33507d"))
		m.boite(Vector3(0.77, 0.9, 8.76 + i * 0.5), Vector3(0.03, 0.12, 0.04), OR)
	bloc(0.45, 9.85, 0.7, 3.1)
	m.boite(Vector3(2.3, 0.44, 9.8), Vector3(0.4, 0.07, 2.2), BOIS)
	for dz in [-0.9, 0.9]:
		m.boite(Vector3(2.3, 0.2, 9.8 + dz), Vector3(0.3, 0.4, 0.07), GRIS)
	pause(2.3, 9.4, PI / 2, true)
	bloc(2.3, 9.8, 0.5, 2.3)
	for q in [Vector3(5.2, 0, 9.4), Vector3(5.1, 0, 10.5), Vector3(5.2, 0.62, 9.45)]:
		carton(q, Vector3(0.8, 0.6, 0.7), 0.1 * q.z)
	bloc(5.15, 9.95, 1.0, 2.0)


## Le couloir, les murs extérieurs, la façade et l'entrée.
func batiment() -> void:
	o = Vector3.ZERO
	var c := Color("d9c9a8")
	m.boite(Vector3(20, -0.02, 14), Vector3(40, 0.04, 4), Color("7f4a50"), 0.0, 1.0)
	for i in 20:
		for k in 2:
			if (i + k) % 2 == 0:
				m.boite(Vector3(i * 2 + 1, 0.002, 13 + k * 2), Vector3(1.94, 0.005, 1.94), Color("874f55"), 0.0, 1.0)
	m.boite(Vector3(20, 0.006, 12.35), Vector3(40, 0.01, 0.1), OR.darkened(0.15), 0.0, 1.0)
	m.boite(Vector3(20, 0.006, 15.65), Vector3(40, 0.01, 0.1), OR.darkened(0.15), 0.0, 1.0)
	# Cloison entre les salles du haut et le couloir (vue depuis le couloir)
	var x := 0.0
	for cle in ["studio", "technique", "reunion", "pause"]:
		var po: Array = PORTES[cle]
		cloison(Vector2(x, 12), Vector2(po[0] - po[1] / 2, 12), HAUT, c, cle == "reunion")
		porte(po[0], 12, po[1])
		x = po[0] + po[1] / 2
	cloison(Vector2(x, 12), Vector2(L, 12), HAUT, c)
	cloison(Vector2(0, 12), Vector2(0, 16), HAUT_FOND, c)
	for i in 7:
		cadre(1.2 + i * 1.35, 1.08, 0.62, 0.76, 12.12, 0)
	m.boite(Vector3(18.8, 0.42, 12.6), Vector3(2.0, 0.07, 0.45), BOIS)
	for dx in [-0.8, 0.8]:
		m.boite(Vector3(18.8 + dx, 0.2, 12.6), Vector3(0.07, 0.4, 0.4), NOIR)
	bloc(18.8, 12.6, 2.1, 0.5)
	pause(18.4, 12.7, 0.0, true)
	pause(19.2, 12.7, 0.0, true, "parle")
	fontaine(29.0, 12.45)
	plante(27.6, 12.6, 0.9)
	plante(38.9, 12.7, 1.0)
	plante(0.7, 15.2, 1.0)
	# Murs de façade : rue (z = 28) et côté parking (x = 40)
	var pierre := Color("ddd2bb")
	var hf := 1.05
	var ent: float = ENTREE[0]
	var le: float = ENTREE[1] / 2
	for s in [[0.0, ent - le], [ent + le, L]]:
		var l: float = s[1] - s[0]
		var cx: float = (s[0] + s[1]) / 2
		m.boite(Vector3(cx, (hf + RUE) / 2, P), Vector3(l, hf - RUE, 0.24), pierre, 0.0, 0.92)
		m.boite(Vector3(cx, hf + 0.04, P), Vector3(l + 0.1, 0.1, 0.36), CREME)
		m.boite(Vector3(cx, RUE + 0.2, P + 0.05), Vector3(l, 0.4, 0.28), pierre.darkened(0.2))
		blocs.append(Rect2(s[0], P - 0.12, l, 0.24))
	m.boite(Vector3(L, (hf + RUE) / 2, P / 2), Vector3(0.24, hf - RUE, P), pierre, 0.0, 0.92)
	m.boite(Vector3(L, hf + 0.04, P / 2), Vector3(0.36, 0.1, P + 0.1), CREME)
	m.boite(Vector3(L + 0.05, RUE + 0.2, P / 2), Vector3(0.28, 0.4, P), pierre.darkened(0.2))
	blocs.append(Rect2(L - 0.12, 0, 0.24, P))
	for i in 15:
		var fx := 1.4 + i * 2.75
		if absf(fx - ent) > le + 0.7 and fx < L:
			_fenetre(Vector3(fx, 0.22, P + 0.13), 0.0)
	for i in 10:
		_fenetre(Vector3(L + 0.13, 0.22, 1.5 + i * 2.75), PI / 2)
	for q in [Vector2(0, P), Vector2(L, P), Vector2(L, 0), Vector2(13, P), Vector2(22, P), Vector2(34, P), Vector2(L, 12), Vector2(L, 16)]:
		m.boite(Vector3(q.x, (hf + RUE) / 2 + 0.05, q.y), Vector3(0.5, hf - RUE + 0.1, 0.5), CREME)
	# Entrée : marches, piliers, portes vitrées ouvertes
	for i in 4:
		m.boite(Vector3(ent, -0.075 - i * 0.15, P + 0.35 + i * 0.4), Vector3(le * 2 + 1.0 + i * 0.3, 0.15, 0.7), Color("e9e2d2").darkened(0.03 * i))
	for s in [-1, 1]:
		m.cylindre(Vector3(ent + (le + 0.2) * s, RUE, P + 0.35), 0.24, 0.2, 2.7, CREME, 12)
		m.boite(Vector3(ent + (le + 0.2) * s, 2.15, P + 0.35), Vector3(0.6, 0.16, 0.6), CREME)
		e.boule(Vector3(ent + (le + 0.2) * s, 2.42, P + 0.35), Vector3(0.2, 0.2, 0.2), Color("fff1c4"), 10, 7)
		m.boite(Vector3(ent + (le - 0.04) * s, 1.0, P - 0.75), Vector3(0.07, 2.0, 0.08), Color("c8a06a"))
		v.quad(Vector3(ent + le * s, 0.1, P), Vector3(ent + le * s, 0.1, P - 0.75), Vector3(ent + le * s, 2.0, P - 0.75), Vector3(ent + le * s, 2.0, P), VITRE)


func _fenetre(p: Vector3, ry: float) -> void:
	var b := Basis(Vector3.UP, ry)
	m.boite(p, Vector3(1.12, 0.92, 0.06), CREME, ry)
	e.boite(p + b * Vector3(0, 0, 0.035), Vector3(0.94, 0.74, 0.02), Color("3f5f86"), ry, 0.8)
	m.boite(p + b * Vector3(0, 0, 0.05), Vector3(0.05, 0.74, 0.02), CREME, ry)
	m.boite(p + b * Vector3(0, -0.5, 0.06), Vector3(1.2, 0.07, 0.18), CREME, ry)
