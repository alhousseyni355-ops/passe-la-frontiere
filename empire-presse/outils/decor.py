"""Le décor des salles (tapis, tableaux d'art, télévisions, petites tables), le studio des quiz, les camions du journal
et la Tour de l'Afrique de Bamako. Même atelier que objets.py : +Z vers nous, tailles en mètres."""
import math, os, random
import bmesh
from mathutils import Vector
from atelier import hexa, ton

NOIR, ACIER, BLANC, NUIT, MARINE, ORANGE = "22252d", "c3c9d2", "f4f3ee", "1a2233", "1f3a6d", "ff7a1a"
OR, BOIS, ACAJOU, ROUGE, CIEL, CHENE = "ffc42e", "b57f4e", "7a4427", "d7352f", "5fb8ff", "d3a870"
TERRE, SABLE, BOGOLAN, IVOIRE = "8a4b2a", "e8c98f", "3a2418", "f1e3c4"
POLICE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "Lilita.ttf")
MUR = .10                                         # les objets accrochés commencent là : l'épaisseur du mur


# ---------------------------------------------------------------- Tapis
def tapis(o, n):
    l, p = [None, (1.9, 1.3), (2.3, 1.6), (2.7, 1.85), (3.1, 2.15)][n]
    bord, fond, motif = [None, ("7f93b8", "a9bbdb", "c7d5ec"), ("9c3f2c", "c8644a", "f1d9b8"), (BOGOLAN, "6b4128", IVOIRE), ("8f1f2c", "b92f3b", OR)][n]
    h = .004; e = lambda x, z, a, b, c, k: o.b(x, h + .0022 * k, z, a, .004, b, c, 0)
    e(0, 0, l, p, bord, 0); e(0, 0, l - .14, p - .14, fond, 1)
    if n == 1: e(0, 0, l - .5, p - .5, motif, 2); e(0, 0, l - .58, p - .58, fond, 3)
    elif n == 2:
        for i in range(5): e(-l / 2 + .28 + i * (l - .56) / 4, 0, .11, p - .30, motif if i % 2 else bord, 2)
    elif n == 3:                                  # motifs du bogolan : losanges et chevrons
        for i in range(5):
            x = -l / 2 + .34 + i * (l - .68) / 4
            o.b(x, h + .0044, 0, .30, .004, .30, motif, 0, ry=45); o.b(x, h + .0066, 0, .16, .004, .16, bord, 0, ry=45)
            for z in (-1, 1): e(x, z * (p / 2 - .26), .34, .045, motif, 2); e(x, z * (p / 2 - .37), .20, .035, motif, 2)
    else:
        e(0, 0, l - .30, p - .30, motif, 2); e(0, 0, l - .36, p - .36, fond, 3); o.c(0, h + .0088, 0, .62, .004, MARINE, n=28); o.c(0, h + .011, 0, .52, .004, motif, n=28); o.c(0, h + .0132, 0, .44, .004, fond, n=8); o.c(0, h + .0154, 0, .20, .004, IVOIRE, n=8)
        for a in (-1, 1):
            for b in (-1, 1): o.b(a * (l / 2 - .52), h + .0088, b * (p / 2 - .42), .26, .004, .26, IVOIRE, 0, ry=45); o.b(a * (l / 2 - .52), h + .011, b * (p / 2 - .42), .15, .004, .15, MARINE, 0, ry=45)
        for i in range(25):
            for a in (-1, 1): o.b(a * (l / 2 + .04), h, -p / 2 + .06 + i * (p - .12) / 24, .09, .004, .022, IVOIRE, 0)


# ---------------------------------------------------------------- Tableaux d'art
def cadre_(o, y, l, h, bois, passe=IVOIRE, ep=.045, b=.05, x=0):
    """Un cadre : renvoie la profondeur où peindre."""
    o.b(x, y, MUR + ep / 2, l, h, ep, bois, .012).b(x, y + b, MUR + ep, l - 2 * b, h - 2 * b, .008, passe, 0)
    return MUR + ep + .005


def soleil(o, x, y, z, l, h):
    """Un baobab devant le soleil couchant."""
    for i, c in enumerate(("7a2f4f", "b8433f", "e0703a", "f3a24a", "f8c868")): o.b(x, y + h - (i + 1) * h / 5, z, l, h / 5, .004, c, 0)
    o.c(x + l * .20, y + h * .42, z, h * .17, .006, "fff0b8", n=20, axe="z"); o.b(x, y, z + .003, l, h * .20, .004, "3a1f1c", 0)
    u = x - l * .16; o.b(u, y + h * .16, z + .006, l * .10, h * .40, .004, "2a1512", 0, haut=.7)
    for dx, dy, r in ((-.16, .60, .10), (-.05, .70, .12), (.08, .68, .11), (.17, .58, .09)): o.s_(u + dx * l, y + dy * h, z + .008, r * l, r * h * .62, .004, "2a1512", 10, 5)


def masque(o, x, y, z, k):
    """Un masque de bois peint."""
    o.s_(x, y, z, .17 * k, .30 * k, .05 * k, TERRE, 12, 8); o.b(x, y - .10 * k, z + .035 * k, .035 * k, .22 * k, .03 * k, ton(TERRE, .15), .006)
    for a in (-1, 1): o.s_(x + a * .07 * k, y + .06 * k, z + .042 * k, .036 * k, .016 * k, .014 * k, IVOIRE, 8, 5); o.b(x + a * .115 * k, y + .24 * k, z, .035 * k, .20 * k, .03 * k, ton(TERRE, -.2), .006, rz=-a * 14)
    o.b(x, y - .185 * k, z + .036 * k, .085 * k, .03 * k, .02 * k, ROUGE, .004); [o.b(x + (i - 1) * .055 * k, y + .13 * k, z + .040 * k, .02 * k, .05 * k, .012, OR, 0) for i in range(3)]


def art(o, n):
    if n == 1:
        z = cadre_(o, .92, .72, .54, NOIR); o.b(-.13, 1.04, z, .20, .30, .004, "2f6fd6", 0).b(.10, 1.02, z, .24, .16, .004, ORANGE, 0).c(.12, 1.28, z, .075, .004, OR, n=16, axe="z").b(-.02, 1.20, z + .004, .30, .035, .004, NUIT, 0, rz=22)
    elif n == 2:
        z = cadre_(o, .88, 1.02, .66, ACAJOU, "f6ead2"); [o.b(-.33 + i * .11, .99, z, .075, .44, .004, ["c8644a", "1f7a6d", OR, BOGOLAN, "c8644a", "1f7a6d", OR][i], 0) for i in range(7)]
        masque(o, 0, 1.22, z + .02, .82)
    elif n == 3:
        for i, x in enumerate((-.52, 0, .52)):
            z = cadre_(o, .86 - (.03 if i == 1 else 0), .47, .74 + (.06 if i == 1 else 0), "c99a3a", ep=.05, b=.035, x=x)
        for i, x in enumerate((-.52, 0, .52)):    # trois panneaux, un seul paysage
            for k, c in enumerate(("2b4f8f", "5f7fb8", "e0986a", "f3c06a")): o.b(x, .90 + (3 - k) * .165, z, .39, .165, .004, c, 0)
            o.b(x, .90, z + .003, .39, .12, .004, "3a5a34", 0)
        o.c(.0, 1.18, z + .004, .12, .004, "fff0b8", n=20, axe="z")
        for x, k in ((-.60, 1.0), (.50, .75)): o.tige([(x, .96, z + .008), (x + .05 * k, 1.12, z + .008), (x + .06 * k, 1.12 + .22 * k, z + .008)], .012, "2a1512", 4); [o.s_(x + .06 * k + math.cos(a) * .07, 1.13 + .22 * k + math.sin(a) * .03, z + .010, .055, .016, .003, "24402a", 8, 4) for a in (0, 1.0, 2.1, 3.14)]
    else:
        z = cadre_(o, .80, 1.72, .86, "d9a92f", ep=.075, b=.07); o.b(0, .835, MUR + .04, 1.64, .79, .075, "b98a1f", .006); z = MUR + .085
        soleil(o, 0, .875, z, 1.56, .71)
        for x, k in ((.42, 1.0), (.60, .72)):     # deux girafes
            o.b(x, .98, z + .010, .11 * k, .09 * k, .005, "2a1512", 0).b(x + .06 * k, 1.05, z + .010, .022 * k, .22 * k, .005, "2a1512", 0, rz=-14).b(x + .10 * k, 1.05 + .20 * k, z + .010, .06 * k, .03 * k, .005, "2a1512", 0); [o.b(x + q * .045 * k, .915, z + .010, .012, .08, .005, "2a1512", 0) for q in (-1, -.4, .4, 1)]
        for a in (-.42, .42): o.tige([(a, 1.62, MUR), (a, 1.74, MUR + .10), (a, 1.72, MUR + .20)], .012, "c99a3a", 5).b(a, 1.68, MUR + .20, .26, .045, .06, "c99a3a", .012).b(a, 1.672, MUR + .20, .22, .010, .045, "fff3cf", 0, brille=True)


# ---------------------------------------------------------------- Télévisions (l'image est posée par le jeu, voir ECRAN_TELE dans monde.gd)
def tele(o, n):
    l, h, y = [None, (.74, .46, 1.00), (1.04, .60, .92), (1.34, .77, .84), (1.62, .92, .76)][n]
    o.b(0, y + h * .3, MUR + .03, .24, .20, .06, NOIR, .006)
    if n == 4: o.b(0, y - .02, MUR + .045, l + .10, h + .04, .02, CIEL, .02, brille=True)
    o.b(0, y, MUR + .085, l, h, .05 if n > 1 else .11, "e8e6df" if n == 1 else NOIR, .012, seg=2).b(0, y + .035, MUR + (.112 if n > 1 else .142), l - .07, h - .07, .006, "1d4f8f", 0, brille=True)
    if n == 1: o.tige([(-.12, y + h, MUR + .06), (-.24, y + h + .22, MUR + .06)], .008, ACIER, 4).tige([(-.08, y + h, MUR + .06), (.06, y + h + .20, MUR + .06)], .008, ACIER, 4)
    if n > 2: o.b(0, y - .13, MUR + .07, l * .72, .075, .09, NOIR, .02).b(0, y - .115, MUR + .117, l * .66, .045, .004, "3a3f4b", 0)
    if n > 1: o.b(l / 2 - .06, y + .010, MUR + .112, .03, .012, .006, "43d17e", 0, brille=True)


# ---------------------------------------------------------------- Petites tables
def bouquet(o, x, y, z, k=1.0, vase=BLANC, g=0):
    al = random.Random(g); o.c(x, y, z, .040 * k, .13 * k, vase, .058 * k, 12, bis=.006)
    for i in range(7):
        a = i * 2.4; r = (.03 + .055 * al.random()) * k; h = (.24 + .10 * al.random()) * k; X, Z = x + math.cos(a) * r, z + math.sin(a) * r
        o.tige([(x, y + .12 * k, z), (X, y + h, Z)], .004, "4c9a55", 4).s_(X, y + h, Z, .030 * k, .024 * k, .030 * k, al.choice([ORANGE, "e0457b", OR, "f4f3ee", "c93a86"]), 7, 5)


def journal(o, x, y, z, ry=0, une=ROUGE):
    with o.en(x, y, z, ry): o.b(0, 0, 0, .22, .012, .30, BLANC, .002).b(0, .012, -.10, .18, .003, .05, une, 0).b(-.045, .012, .02, .09, .003, .12, "8fb4d8", 0).b(.055, .012, .02, .07, .003, .12, "c3c7cf", 0)


def gueridon(o, n):
    if n == 1:
        o.b(0, .36, 0, .74, .045, .50, BOIS, .012); [o.b(a * .31, 0, b * .19, .05, .36, .05, ton(BOIS, -.2), .008) for a in (-1, 1) for b in (-1, 1)]; o.b(0, .14, 0, .64, .025, .40, ton(BOIS, -.1), .006); journal(o, -.14, .405, .02, 12); o.c(.20, .405, .02, .04, .085, ORANGE, .046, 10)
    elif n == 2:
        for a in (30, 150, 270): A = math.radians(a); o.tige([(math.cos(A) * .30, 0, math.sin(A) * .30), (math.cos(A) * .16, .40, math.sin(A) * .16)], .022, ton(CHENE, -.15), 6)
        o.c(0, .40, 0, .44, .045, CHENE, n=26, bis=.012); bouquet(o, .06, .445, -.06, .95, "2f7f79", 1); journal(o, -.16, .445, .12, 24)
    elif n == 3:
        [o.b(a * .44, 0, b * .24, .045, .40, .045, "c99a3a", .008) for a in (-1, 1) for b in (-1, 1)]; o.b(0, .40, 0, 1.02, .035, .60, "bfe0ee", .012).b(0, .12, 0, .94, .025, .52, "e6f1f5", .008)
        bouquet(o, .26, .435, -.04, 1.15, MARINE, 2); journal(o, -.22, .435, .04, -10); journal(o, -.24, .447, .02, 8, MARINE); o.c(.02, .435, .14, .10, .02, BLANC, n=16).s_(.02, .47, .14, .05, .045, .05, "f2a33a", 8, 5)
    else:
        o.c(0, 0, 0, .34, .05, "c99a3a", n=28, bis=.012).c(0, .05, 0, .07, .36, "c99a3a", .10, 14).c(0, .40, 0, .62, .055, "f7f4ee", n=34, bis=.015).c(0, .392, 0, .625, .012, "c99a3a", n=34)
        bouquet(o, -.10, .455, -.12, 1.55, "d9a92f", 4); journal(o, .26, .455, .16, -24, ORANGE); o.c(.30, .455, -.18, .06, .03, "c99a3a", n=12).c(.30, .485, -.18, .012, .20, "c99a3a", n=6).c(.30, .64, -.18, .115, .15, "ffe9b8", .075, 16, brille=True); o.c(-.30, .455, .20, .10, .015, BLANC, n=16); [o.s_(-.30 + a, .49, .20 + b, .028, .022, .028, c, 7, 5) for a, b, c in ((-.03, 0, "d99a4e"), (.03, .02, "8a4b2a"), (0, -.035, "e0457b"))]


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
    if n > 1: o.b(0, 0, -.25, 6.5, .10, 4.4, ["", "", "2b6f73", "164f57", "0f3d47"][n], .03)
    if n > 2: o.arc(0, .10, .30, 2.05, 2.14, .012, 0, 360, jaune, 44, brille=True).arc(0, .10, .30, 1.62, 1.66, .012, 0, 360, rose, 40, brille=True)
    # l'animateur, à gauche
    with o.en(-1.95, y, .15, 28):
        if n == 1: o.b(0, 0, 0, .80, .96, .36, MARINE, .02).b(0, .96, 0, .92, .05, .48, BLANC, .012)
        else: o.arc(0, 0, -.42, .34, .62, .92, 30, 150, BLANC if n < 4 else fonce, 14, .015).arc(0, .92, -.42, .28, .72, .05, 26, 154, rose if n < 4 else BLANC, 16, .012).arc(0, .12, -.42, .615, .64, .10, 34, 146, jaune, 14, brille=n > 2)
        journal(o, -.12, 1.01 if n == 1 else .97, .06 if n == 1 else .10, 6, rose)
        if n > 2: interrogation(o, 0, .30, .235, .55, jaune)
    for i, (x, z, a) in enumerate(((.10, .35, -6), (1.30, .15, -14), (2.45, -.20, -24))): pupitre(o, x, y, z, a, n, [rose, jaune, "5fb8ff"][i], i)
    # décor du fond
    z = -2.35
    if n == 1:
        for a in (-1.6, 0, 1.6): o.b(a, 0, z, 1.56, 2.3, .07, fond if a else ton(fond, -.12), .012)
        o.b(0, .86, z + .05, 2.9, 1.36, .05, NUIT, .012).b(0, .93, z + .08, 2.74, 1.22, .012, "0f8f94", 0, brille=True)
        for a in (-2.0, 2.0): interrogation(o, a, .95, z + .08, 1.15, jaune if a < 0 else rose)
    else:
        o.b(0, y, z, 6.2, 2.55, .12, fonce, .02); [o.b(-2.9 + i * .58, y + .02, z + .065, .05, 2.5, .02, ton(fonce, .16), 0) for i in range(11)]
        L, H, Y = [None, None, (3.6, 1.55, .72), (3.9, 1.85, .50), (4.1, 1.95, .44)][n]
        o.b(0, y + Y - .06, z + .07, L + .12, H + .12, .03, NUIT, .012).b(0, y + Y, z + .09, L, H, .012, "0f8f94", 0, brille=True)
        for a in (-1, 1): interrogation(o, a * 2.58, y + .72, z + .10, 1.5 if n < 4 else 1.7, jaune if a < 0 else rose)
        if n > 2: [o.c(-3.0 + i * .5, y + 2.46, z + .07, .045, .03, "fff3cf", n=10, axe="z", brille=True) for i in range(13)]
        if n == 4:
            for a in (-1, 1):
                with o.en(a * 3.36, y, z + .52, -a * 52): o.b(0, 0, 0, 1.3, 2.55, .10, fonce, .02).b(0, .20, .055, 1.12, 2.2, .02, rose if a < 0 else jaune, .004, brille=True); interrogation(o, 0, .60, .08, 1.7, NUIT)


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


SALLES = {"tapis": tapis, "art": art, "tele": tele, "gueridon": gueridon, "quiz": quiz, "roue": roue, "camion": camion}
DECOR = {"repas": repas, "paquet": paquet, "afrique": tour_afrique}
DECOR.update({"pile%d" % k: pile(k) for k in range(6)})
