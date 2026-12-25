"""Le décor des salles (tapis, tableaux d'art, télévisions, petites tables), le studio des quiz, les camions du journal
et la Tour de l'Afrique de Bamako. Même atelier que objets.py : +Z vers nous, tailles en mètres."""
import math, os, random
import bmesh
from mathutils import Vector
from atelier import hexa, ton
from nouveaux import fond as fond_, estrade

NOIR, ACIER, BLANC, NUIT, MARINE, ORANGE = "22252d", "c3c9d2", "f4f3ee", "1a2233", "1f3a6d", "ff7a1a"
OR, BOIS, ACAJOU, ROUGE, CIEL, CHENE = "ffc42e", "b57f4e", "7a4427", "d7352f", "5fb8ff", "d3a870"
TERRE, SABLE, BOGOLAN, IVOIRE = "8a4b2a", "e8c98f", "3a2418", "f1e3c4"
POLICE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "Lilita.ttf")
MUR = .10                                         # les objets accrochés commencent là : l'épaisseur du mur


# ---------------------------------------------------------------- Télévisions (l'image est posée par le jeu, voir ECRAN_TELE dans monde.gd)
def tele(o, n):
    l, h, y = [None, (.74, .46, 1.00), (1.04, .60, .92), (1.34, .77, .84), (1.62, .92, .76)][n]
    o.b(0, y + h * .3, MUR + .03, .24, .20, .06, NOIR, .006)
    if n == 4: o.b(0, y - .02, MUR + .045, l + .10, h + .04, .02, CIEL, .02, brille=True)
    o.b(0, y, MUR + .085, l, h, .05 if n > 1 else .11, "e8e6df" if n == 1 else NOIR, .012, seg=2).b(0, y + .035, MUR + (.112 if n > 1 else .142), l - .07, h - .07, .006, "1d4f8f", 0, brille=True)
    if n == 1: o.tige([(-.12, y + h, MUR + .06), (-.24, y + h + .22, MUR + .06)], .008, ACIER, 4).tige([(-.08, y + h, MUR + .06), (.06, y + h + .20, MUR + .06)], .008, ACIER, 4)
    if n > 2: o.b(0, y - .13, MUR + .07, l * .72, .075, .09, NOIR, .02).b(0, y - .115, MUR + .117, l * .66, .045, .004, "3a3f4b", 0)
    if n > 1: o.b(l / 2 - .06, y + .010, MUR + .112, .03, .012, .006, "43d17e", 0, brille=True)


# ---------------------------------------------------------------- Le journal, posé partout
def journal(o, x, y, z, ry=0, une=ROUGE):
    with o.en(x, y, z, ry): o.b(0, 0, 0, .22, .012, .30, BLANC, .002).b(0, .012, -.10, .18, .003, .05, une, 0).b(-.045, .012, .02, .09, .003, .12, "8fb4d8", 0).b(.055, .012, .02, .07, .003, .12, "c3c7cf", 0)


# ---------------------------------------------------------------- Le studio des quiz
QUIZ = ("12837f", "0c5f66", "ff5d8f", "ffd23f")    # sarcelle, sarcelle foncé, rose, jaune


def interrogation(o, x, y, z, k, col, brille=True):
    """Un grand point d'interrogation."""
    pts = [(math.cos(a) * .22 * k + x, y + .62 * k + math.sin(a) * .22 * k, z) for a in [math.radians(200 - i * 25) for i in range(10)]] + [(x + .02 * k, y + .34 * k, z), (x, y + .20 * k, z)]
    for a, b in zip(pts, pts[1:]):
        m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2); d = math.hypot(b[0] - a[0], b[1] - a[1]); o.b(m[0], m[1] - .055 * k, z, d + .05 * k, .11 * k, .05 * k, col, 0, rz=math.degrees(math.atan2(b[1] - a[1], b[0] - a[0])), brille=brille)
    o.c(x, y + .05 * k, z - .025 * k, .075 * k, .05 * k, col, n=16, axe="z", brille=brille)


def pupitre(o, x, y, z, ry, n, col, i):
    """Le pupitre d'un candidat, avec son buzzer et son score."""
    with o.en(x, y, z, ry):
        if n == 1: o.b(0, 0, 0, .74, .92, .34, col, .02).b(0, .92, 0, .84, .05, .46, BLANC, .012)
        else:
            o.prisme([(-.40, 0), (.40, 0), (.33, .92), (-.33, .92)], -.18, .20, QUIZ[1] if n > 2 else BLANC, "z", .02).b(0, .92, 0, .86, .055, .50, col if n == 2 else BLANC, .015)
            for a in (-1, 1): o.b(a * .37, .02, .21, .035, .90, .02, col, 0, rz=a * 4.2, brille=n > 2)
        o.b(0, .46, .185 if n == 1 else .215, .44, .24, .012, NUIT, .006); w = [3, 2, 4][i]; [o.b(-.13 + k * .13, .50 + 0, .195 if n == 1 else .226, .075, .16, .004, QUIZ[3] if k < w - 1 else "3f7f7c", 0, brille=True) for k in range(3)]
        o.c(0, .97, .08, .095, .03, NOIR, n=16).s_(0, 1.0, .08, .075, .055, .075, ROUGE if i != 1 else "43d17e", 12, 6, brille=n > 1, coupe=0)
        o.tige([(.26, .97, .0), (.22, 1.14, -.08)], .008, NOIR, 4).s_(.22, 1.15, -.085, .018, .026, .018, NOIR, 8, 5)
        if n == 4: o.c(0, .0, 0, .62, .012, col, n=26, brille=True)


def quiz(o, n):
    y = 0 if n == 1 else .10; fond, fonce, rose, jaune = QUIZ
    estrade(o, n, -.25, 6.5, 4.4, ["", "", "3f8d90", "1f7a80", "17626c"][n], jaune)
    if n > 2: o.arc(0, .10, .30, 2.05, 2.14, .012, 0, 360, jaune, 44, brille=True).arc(0, .10, .30, 1.62, 1.66, .012, 0, 360, rose, 40, brille=True)
    # l'animateur, à gauche
    with o.en(-1.95, y, .15, 28):
        if n == 1: o.b(0, 0, 0, .80, .96, .36, MARINE, .02).b(0, .96, 0, .92, .05, .48, BLANC, .012)
        else: o.arc(0, 0, -.42, .34, .62, .92, 30, 150, BLANC if n < 4 else fonce, 14, .015).arc(0, .92, -.42, .28, .72, .05, 26, 154, rose if n < 4 else BLANC, 16, .012).arc(0, .12, -.42, .615, .64, .10, 34, 146, jaune, 14, brille=n > 2)
        journal(o, -.12, 1.01 if n == 1 else .97, .06 if n == 1 else .10, 6, rose)
        if n > 2: interrogation(o, 0, .30, .235, .55, jaune)
    for i, (x, z, a) in enumerate(((.10, .35, -6), (1.30, .15, -14), (2.45, -.20, -24))): pupitre(o, x, y, z, a, n, [rose, jaune, "5fb8ff"][i], i)
    fond_(o, n, y, -2.35, ["", "12837f", "12837f", "0f7276", "0c5f66"][n], jaune if n > 2 else rose, "quiz", "e0a24a"); z = -2.35
    for a in (-1, 1):
        if n > 1: interrogation(o, a * 2.52, y + .50, z + .17, 1.25, jaune if a < 0 else rose)
        else: interrogation(o, a * 1.98, .60, z + .08, 1.10, jaune if a < 0 else rose)
    if n > 3: [o.c(-2.7 + i * .45, y + 1.86, z + .10, .045, .03, "fff3cf", n=10, axe="z", brille=True) for i in range(13)]


def roue(o, n):
    """La roue des questions : huit thèmes."""
    r = [0, .52, .66, .80, .94][n]; y = r + [0, .34, .32, .28, .26][n]; C = ["e4572e", "2f6fd6", OR, "2f9c6a", "c93a86", "16a0a6", "f4f3ee", "7340a8"]
    o.b(0, 0, -.10, .70 + n * .12, .07, .56, NUIT, .015); [o.tige([(a * (.24 + n * .05), .06, -.16), (0, y, -.12)], .035, ACIER if n < 4 else "c99a3a", 6) for a in (-1, 1)]
    o.c(0, y, -.09, r + .06, .07, NOIR if n < 3 else "c99a3a", n=36, axe="z", bis=.01)
    for i in range(8):
        a0 = math.pi / 4 * i; bm = bmesh.new(); m = 5; c = bm.verts.new((0, y, .0)); P = [bm.verts.new((math.cos(a0 + math.pi / 4 * k / m) * r, y + math.sin(a0 + math.pi / 4 * k / m) * r, .0)) for k in range(m + 1)]
        for k in range(m): bm.faces.new((c, P[k], P[k + 1]))
        o._ajoute(bm, C[i], False); A = a0 + math.pi / 8; o.c(math.cos(A) * r * .68, y + math.sin(A) * r * .68, .0, r * .10, .012, BLANC if C[i] != "f4f3ee" else ROUGE, n=12, axe="z")
        o.c(math.cos(a0) * (r + .02), y + math.sin(a0) * (r + .02), -.02, .026, .06, "fff3cf" if n > 2 else ACIER, n=8, axe="z", brille=n > 2)
    o.c(0, y, .0, r * .17, .05, OR if n > 1 else ACIER, n=18, axe="z", bis=.01)
    o.prisme([(-.07, y + r + .16), (.07, y + r + .16), (0, y + r - .06)], .0, .05, ROUGE, "z")
    if n > 1: o.b(0, .07, .16, .62, .20, .04, QUIZ[1], .01).b(0, .12, .183, .46, .09, .006, QUIZ[3], 0, brille=n > 2)
    if n == 4: [o.b(a * .62, 0, -.10, .16, 1.7, .16, QUIZ[1], .02).b(a * .62, .10, -.018, .05, 1.5, .006, QUIZ[2], 0, brille=True) for a in (-1, 1)]


# ---------------------------------------------------------------- Les camions du journal (avant vers +X)
def pneu(o, x, z, r, l):
    s = 1 if z > 0 else -1; o.c(x, r, z - l / 2, r, l, "1b1d22", n=16, axe="z", bis=.03).c(x, r, z - l / 2 - .006, r * .58, l + .012, ACIER, n=12, axe="z").c(x, r, z - l / 2 - .012, r * .18, l + .024, "5a6377", n=8, axe="z")


def paquet(o, x=0, y=0, z=0, ry=0):
    """Un paquet de journaux ficelé."""
    with o.en(x, y, z, ry): [o.b(0, i * .062, 0, .36 - .006 * (i % 2), .058, .27, [BLANC, "ebe6d8", "f7f4ea", "e3e6ea"][i], .003) for i in range(4)]; o.b(0, .247, 0, .30, .004, .06, ROUGE, 0).b(0, -.002, 0, .05, .256, .278, ORANGE, 0).b(0, -.002, 0, .368, .254, .035, ORANGE, 0)


def camion(o, n):
    L = [0, 3.9, 4.5, 5.0, 5.6][n]; H = [0, 1.62, 2.15, 2.45, 2.75][n]; a = L / 2; w = [0, .86, .95, 1.02, 1.08][n]; cab = [0, 1.25, 1.35, 1.45, 1.55][n]; col = [None, "3f7f6a", MARINE, "b3202c", ORANGE][n]; b = a - cab; hc = [0, 1.55, 1.85, 2.05, 2.25][n]
    o.b(-.05, .34, 0, L - .25, .14, w * 1.5, NOIR, .02)
    # la cabine
    o.prisme([(b + .02, .36), (a - .04, .36), (a, .62), (a - .05, hc * .56), (a - .34, hc - .06), (a - .50, hc), (b + .02, hc)], -w + .03, w - .03, col, "z", .06)
    for z in (-1, 1): o.prisme([(a - .16, hc * .60), (a - .42, hc - .14), (b + .22, hc - .14), (b + .22, hc * .60)], z * (w - .028) - .005, z * (w - .028) + .005, "27364d", "z").b(a - .10, hc * .60, z * (w + .07), .10, .26, .12, NOIR, .02).b(a - .03, .60, z * w * .68, .06, .16, .28, "fff6da", .02, brille=True).b(-a + .01, .62, z * w * .82, .04, .20, .12, "e02828", .01, brille=True)
    o.prisme([(a - .055, hc * .60), (a - .33, hc - .10), (a - .37, hc - .10), (a - .10, hc * .60)], -w + .16, w - .16, "27364d", "z").b(a - .02, .36, 0, .07, .18, w * 1.6, NOIR, .02)
    # la caisse
    x0, x1 = -a, b - .04; c = (x0 + x1) / 2; l = x1 - x0
    if n == 1:                                    # plateau ouvert, avec des paquets
        o.b(c, .50, 0, l, .08, w * 2, "8a5a34", .01); [o.b(c, .56, z * (w - .03), l, .36, .05, col, .01) for z in (-1, 1)]; [o.b(x, .56, 0, .05, .36, w * 1.94, col, .01) for x in (x0 + .03, x1 - .03)]
        [paquet(o, x0 + .40 + i * .46, .58 + .25 * k, z, 90 * ((i + k) % 2)) for i in range(4) for z in (-.38, 0, .38) for k in range(2) if not (k and i in (0, 3))]
    else:
        o.b(c, .50, 0, l, H - .50, w * 2, BLANC, .05, seg=2).b(c, .56, 0, l + .01, .16, w * 2 + .012, col, .02)
        for z in (-1, 1):
            o.b(c, .56 + (H - .5) * .22, z * (w + .003), l * .86, (H - .5) * .58, .010, col, .004)
            with o.en(c, .56 + (H - .5) * .28, z * (w + .010), 0 if z > 0 else 180): o.b(0, 0, 0, l * .78, (H - .5) * .44, .008, "fffdf6", 0).texte(0, (H - .5) * .25, .006, "EMPIRE", (H - .5) * .13, MARINE, POLICE, larg=l * .66).texte(0, (H - .5) * .06, .006, "PRESSE", (H - .5) * .13, ORANGE, POLICE, larg=l * .66)
        for z in (-.5, .5): o.b(x0 - .012, .58, z * w * .98, .02, H - .70, w * .94, ton(BLANC, -.05), .006).b(x0 - .026, H * .5, z * w * .16, .02, .34, .04, ACIER, 0)
        if n > 2: o.b(b + .30, hc, 0, .70, .16, w * 1.5, ton(col, -.08), .05, haut=.8)
        if n == 4: o.b(b + .30, H - .36, 0, .70, .30, w * 1.5, ton(col, .12), .08, haut=.7); [o.b(a - .30, hc + .02, z, .10, .06, .16, "ffb347", .01, brille=True) for z in (-.5, 0, .5)]
    r = [0, .33, .37, .40, .42][n]
    for x in [a - .72] + ([-a + .72] if n < 4 else [-a + .62, -a + 1.55]):
        for z in (-1, 1): o.c(x, r + .03, z * (w - .10) - .11, r + .08, .22, "14161b", n=16, axe="z"); pneu(o, x, z * (w - .09), r, .24)


def pile(k):
    """Les paquets qui s'entassent sur la palette, pendant la nuit : k = 0 (vide) à 5."""
    def f(o):
        [o.b(x, .07, 0, .13, .025, .96, BOIS, .003) for x in (-.5, -.25, 0, .25, .5)]; [o.b(0, 0, z, 1.10, .07, .10, ton(BOIS, -.2), .003) for z in (-.40, 0, .40)]
        for i in range(k * 5): c, q = divmod(i, 6); paquet(o, -.36 + (q % 3) * .37, .097 + c * .25, -.20 + (q // 3) * .42, (c + q) % 2 * 4 - 2)
    return f


# ---------------------------------------------------------------- Les repas de la salle de pause
def repas(o):
    """Midi et soir : assiettes de riz, sauce, carafe et verres."""
    for a in (45, 135, 225, 315):
        A = math.radians(a); x, z = math.cos(A) * .27, math.sin(A) * .27; o.c(x, 0, z, .085, .010, BLANC, .095, 14).s_(x, .014, z, .055, .026, .055, "fff6dd", 9, 5, coupe=0).s_(x + .028, .024, z + .01, .024, .016, .024, "b8432c", 7, 4)
        o.c(math.cos(A + .5) * .30, 0, math.sin(A + .5) * .30, .020, .065, "bfe0ee", .024, 8)
    o.c(0, 0, 0, .045, .11, "9fd0e6", .035, 12).c(0, .11, 0, .035, .035, "9fd0e6", .042, 12).c(.10, 0, -.04, .055, .035, "d9953f", .065, 12)


# ---------------------------------------------------------------- La Tour de l'Afrique, à Bamako
AFRIQUE = [(-.95, 1.55), (-.35, 1.80), (.20, 1.72), (.55, 1.50), (1.05, 1.45), (1.22, .92), (1.45, .55), (1.95, .60), (1.62, .10), (1.18, -.45), (1.22, -.95), (.92, -1.30), (.80, -1.75), (.42, -2.15), (.10, -2.10), (-.05, -1.55), (-.28, -.95), (-.12, -.40), (-.42, .02), (-1.02, .0), (-1.52, .22), (-1.78, .62), (-1.55, 1.12), (-1.20, 1.30)]


def anneaux(o, profil, col, plis=0, creux=.0, n=36, brille=False):
    """Corps de révolution : profil = [(hauteur, rayon)], avec des plis verticaux si on veut."""
    bm = bmesh.new(); R = []
    for y, r in profil: R.append([bm.verts.new((math.cos(2 * math.pi * k / n) * r * (1 - (creux if plis and k % plis == 0 else 0)), y, math.sin(2 * math.pi * k / n) * r * (1 - (creux if plis and k % plis == 0 else 0)))) for k in range(n)])
    for A, B in zip(R, R[1:]):
        for k in range(n): bm.faces.new((A[k], B[k], B[(k + 1) % n], A[(k + 1) % n]))
    bm.faces.new(R[-1][::-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); o._ajoute(bm, col, brille)


def tour_afrique(o):
    c, clair, brun, brique = "d8bd96", "ecd9ae", "a86a3e", "b98352"
    base = lambda y: 3.55 + 5.2 * (1 - y / 16.5) ** 2.1
    for r, h in ((10.8, .22), (10.2, .44)): o.c(0, 0, 0, r, h, "cbb28c", n=40)
    anneaux(o, [(y, base(y)) for y in (.3, 1.5, 3, 5, 7.5, 10, 13, 16.5)], c, 3, .15, 36)
    for i in range(4):                             # fenêtres du bas, une par palier
        for k in range(4):
            y = 3.4 + i * 3.4; r = base(y) + .02; A = math.radians(k * 90 + 20)
            with o.en(math.cos(A) * r, y, math.sin(A) * r, 90 - math.degrees(A), -12): o.b(0, 0, 0, .72, 1.05, .5, "2c2f36", 0)
    anneaux(o, [(16.0, 3.7), (16.2, 4.75), (17.5, 4.85), (17.8, 4.2)], clair, n=32); anneaux(o, [(17.6, 3.45), (23.2, 3.35)], "a9a18b", n=30)
    al = random.Random(7)                          # la frise sculptée
    for i in range(20):
        A = i * 2.399; y = 18.4 + (i % 5) * 1.0; r = 3.36; q = 90 - math.degrees(A)
        with o.en(math.cos(A) * r, y, math.sin(A) * r, q, 0, 8 - i % 3 * 9): o.s_(0, 0, 0, 1.7, .50, .32, ["7f9a82", "f0e9d6", brun, "93a7a0"][i % 4], 12, 6)
    for a in (30, 75, 215, 260):
        A = math.radians(a); o.tige([(math.cos(A) * 3.45, 23.3, math.sin(A) * 3.45), (math.cos(A + .20) * 3.62, 20.6, math.sin(A + .20) * 3.62), (math.cos(A - .05) * 3.55, 18.0, math.sin(A - .05) * 3.55)], .42, brun, 8)
    anneaux(o, [(22.9, 3.4), (23.05, 4.05), (24.2, 4.05), (24.4, 3.3)], clair, n=32); anneaux(o, [(24.2, 2.95), (33.8, 2.75)], "b9b1a0", n=28)
    for k in range(2):
        for i in range(4):
            A = math.radians(i * 90); 
            with o.en(math.cos(A) * 2.9, 26 + k * 3.6, math.sin(A) * 2.9, 90 - math.degrees(A)): o.b(0, 0, 0, .9, .95, .25, "2c2f36", 0)
    # la sphère, et les bras qui la portent
    o.s_(0, 36.2, 0, 4.35, 3.55, 4.35, "c08a55", 26, 14)
    for i in range(26): A = i * 2.399; e = -.75 + (i % 9) * .15; r = 4.36 * math.cos(e * .95); o.s_(math.cos(A) * r, 36.2 + 3.55 * math.sin(e * .95), math.sin(A) * r, .40 + .16 * (i % 3), .34 + .10 * (i % 2), .40 + .16 * (i % 3), "33302c", 8, 5)
    for i in range(8): A = math.radians(i * 45 + 22); o.tige([(math.cos(A - .28) * 4.05, 37.9, math.sin(A - .28) * 4.05), (math.cos(A) * 4.2, 37.9, math.sin(A) * 4.2), (math.cos(A + .28) * 4.05, 37.9, math.sin(A + .28) * 4.05)], .40, "2c2f36", 4)
    for a in (45, 135, 225, 315):
        A = math.radians(a); u = lambda r, y, d=0.0: (math.cos(A + d) * r, y, math.sin(A + d) * r)
        o.tige([u(2.75, 24.0), u(2.85, 29.0), u(3.15, 32.4), u(4.05, 34.2)], .95, "cfa27a", 10); o.s_(*u(4.35, 34.6), .95, 1.0, .95, "dcb78f", 10, 6)
        for d, h in ((-.24, 37.2), (-.08, 37.8), (.08, 37.7), (.23, 37.0)): o.tige([u(4.40, 34.8, d * .7), u(4.78, 36.2, d), u(4.45, h, d)], .27, "dcb78f", 6)
        o.tige([u(4.3, 34.4, -.22), u(4.62, 35.6, -.42)], .28, "dcb78f", 6)
    anneaux(o, [(39.0, 3.0), (39.6, 3.55), (40.9, 4.35), (41.2, 4.35), (41.2, 3.9)], brun, n=30); o.b(0, 41.0, 0, 3.0, .75, 3.0, "f0ece0", .05).b(0, 41.7, 0, 2.0, .5, 2.0, "f0ece0", .05)
    # la carte de l'Afrique, tout en haut
    P = [(x * 1.35, 45.2 + y * 1.35, 0) for x, y in AFRIQUE]; o.tige(P + [P[0]], .17, "ffc42e", 6)
    for i in range(7): x = -1.75 + i * .62; o.tige([(x, 44.6 + (i % 2) * .3, 0), (x + .2, 47.0 - abs(i - 2.5) * .18, 0)], .045, "4b63c9", 3)
    for i in range(6): y = 43.0 + i * .72; o.tige([(-.1 - (.9 if i > 2 else 0) * 1.1, y, 0), (1.3 + (.5 if i in (3, 4) else 0), y, 0)], .045, "4b63c9", 3)
    o.tige([(.2, 42.0, 0), (.2, 43.0, 0)], .16, ACIER, 6)
    # le portail de terre, devant
    z = 11.6; ogive = lambda x, l, h: [(x - l / 2, 0), (x - l / 2, h * .5), (x - l * .38, h * .74), (x, h), (x + l * .38, h * .74), (x + l / 2, h * .5), (x + l / 2, 0)]
    pts = [(-11.5, 0)] + ogive(-8.2, 1.7, 3.0) + ogive(0, 4.4, 6.6) + ogive(8.2, 1.7, 3.0) + [(11.5, 0), (11.5, 3.6)] + [(4.2 + 7.3 * (1 - math.sin(t)), 3.6 + 7.2 * (1 - math.cos(t))) for t in [math.pi / 2 * i / 7 for i in range(1, 8)]] + [(4.2, 12.4), (3.0, 12.4), (3.0, 9.9), (-3.0, 9.9), (-3.0, 12.4), (-4.2, 12.4)] + [(-4.2 - 7.3 * (1 - math.sin(t)), 3.6 + 7.2 * (1 - math.cos(t))) for t in [math.pi / 2 * i / 7 for i in range(7, 0, -1)]] + [(-11.5, 3.6)]
    o.prisme(pts, z - .55, z + .55, brun, "z")
    for x in (-1.6, 0, 1.6): o.s_(x, 9.9, z, .75, 1.5 if x == 0 else 1.05, .5, brun, 10, 6, coupe=0)
    bord = ogive(0, 4.9, 7.0)[1:-1]; o.tige([(x, y, z + .5) for x, y in bord], .24, brique, 4); o.tige([(4.2 + 7.3 * (1 - math.sin(t)), 3.6 + 7.2 * (1 - math.cos(t)), z + .2) for t in [math.pi / 2 * i / 8 for i in range(9)]], .30, brique, 4); o.tige([(-4.2 - 7.3 * (1 - math.sin(t)), 3.6 + 7.2 * (1 - math.cos(t)), z + .2) for t in [math.pi / 2 * i / 8 for i in range(9)]], .30, brique, 4)
    for i in range(3): o.b(0, i * .12, z + 2.0 - i * .4, 24 - i * .8, .12, 2.4, "b88b63", .02)


def tour_verre(o):
    """La tour de la deuxième ville : du verre bleu, un étage après l'autre, qui tourne en montant."""
    verre, reflet, dalle = "3d7f9e", "7fc3da", "eef4f6"
    for r, h in ((14.5, .20), (13.8, .40)): o.c(0, 0, 0, r, h, "c9d3d8", n=40)
    o.b(0, .4, 0, 17, 3.6, 17, "dfe8ec", .25).b(0, .7, 0, 17.3, 2.5, 15.4, verre, .05).b(0, .7, 0, 15.4, 2.5, 17.3, verre, .05); o.b(0, 4.0, 0, 18, .5, 18, "0f8f94", .12)
    for i in range(16):
        k = 1 - .018 * i; L = 11.4 * k
        with o.en(0, 4.5 + i * 2.7, 0, i * 4.5):
            o.b(0, 0, 0, L, 2.25, L, verre, .06).b(0, 2.25, 0, L + .55, .45, L + .55, dalle, .05)
            for a in range(4):
                with o.en(0, 0, 0, a * 90):
                    for j in range(5): o.b((j - 2) * L / 5, .10, L / 2 + .02, L / 5 - .35, 2.05, .05, reflet if (i * 3 + j * 2 + a) % 7 < 2 else "4f97b5", 0, brille=(i * 5 + j * 3 + a) % 11 == 0)
    with o.en(0, 4.5 + 16 * 2.7, 0, 72): o.b(0, 0, 0, 7.4, 1.6, 7.4, dalle, .1).b(0, 1.6, 0, 5.2, 1.3, 5.2, "0f8f94", .1); o.c(0, 2.9, 0, .30, 7.5, "d7dee2", .10, 8); o.s_(0, 10.6, 0, .34, .34, .34, "ff4a3a", 8, 6)
    # une petite tour ronde, à côté, et son jardin
    for i in range(8): o.c(-13.5, .4 + i * 2.6, 9.5, 4.2, 2.15, "5aa3bd", n=28).c(-13.5, 2.55 + i * 2.6, 9.5, 4.5, .45, dalle, n=28)
    o.c(-13.5, 21.2, 9.5, 2.6, 1.2, "0f8f94", n=24)
    for x, z in ((9.5, 11.5), (12, 8), (-6, 12.6), (3.5, 13.0), (12.4, -4)): o.c(x, .35, z, .9, .55, "c9d3d8", n=14); o.s_(x, 1.6, z, 1.15, 1.25, 1.15, "4f9a52", 10, 7)


SALLES = {"tele": tele, "quiz": quiz, "roue": roue, "camion": camion}
DECOR = {"repas": repas, "paquet": paquet, "afrique": tour_afrique, "tour": tour_verre}
DECOR.update({"pile%d" % k: pile(k) for k in range(6)})
