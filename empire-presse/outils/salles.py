"""La décoration complète de chaque salle (version 5) : un grand tapis moderne et tout un décor, différents dans chaque pièce
et à chaque niveau ; et les meubles nouveaux : météo, salon d'interview, loges, cuisine, rotatives, armoires d'archives…
Même atelier que objets.py : +Z vers nous, tailles en mètres. Les décors sont dessinés à la taille de la salle (1 unité = 1 mètre)."""
import math, os, random
import bmesh
from mathutils import Vector
from atelier import hexa, ton

NOIR, ACIER, BLANC, NUIT, MARINE, ORANGE = "22252d", "c3c9d2", "f4f3ee", "1a2233", "1f3a6d", "ff7a1a"
OR, BOIS, ROUGE, CIEL, CHENE, GRIS = "ffc42e", "b57f4e", "d7352f", "5fb8ff", "d3a870", "8d95a3"
VERT, SAUGE, CORAIL, SARCELLE, SABLE, LILAS, ANTHRA, BRUME = "4c9a55", "8fb39a", "ef7e66", "1f8a8c", "e8dcc4", "8e7cc3", "3a4150", "dfe5ec"
POLICE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "Lilita.ttf")
MUR = .092                                        # les objets accrochés commencent là : l'épaisseur du mur
K = 1.2                                           # les meubles sont agrandis dans le jeu


# ---------------------------------------------------------------- Dessiner à plat (tapis, marques au sol, affiches)
def coupe_rect(pts, x0, z0, x1, z1):
    """Coupe un polygone convexe par un rectangle."""
    for axe, lim, signe in ((0, x0, 1), (0, x1, -1), (1, z0, 1), (1, z1, -1)):
        r = []
        for i, a in enumerate(pts):
            b = pts[(i + 1) % len(pts)]; da, db = (a[axe] - lim) * signe, (b[axe] - lim) * signe
            if da >= 0: r.append(a)
            if da * db < 0: t = da / (da - db); r.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
        pts = r
        if len(pts) < 3: return []
    return pts


def plat(o, pts, y, col, brille=False):
    """Un polygone posé à plat, vu d'en haut."""
    if len(pts) < 3: return
    aire = sum(pts[i][0] * pts[(i + 1) % len(pts)][1] - pts[(i + 1) % len(pts)][0] * pts[i][1] for i in range(len(pts)))
    if aire > 0: pts = pts[::-1]
    bm = bmesh.new(); bm.faces.new([bm.verts.new((x, y, z)) for x, z in pts]); o._ajoute(bm, col, brille)


def rect(cx, cz, l, p, a=0.0):
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
    return [(cx + u * c - v * s, cz + u * s + v * c) for u, v in ((-l / 2, -p / 2), (l / 2, -p / 2), (l / 2, p / 2), (-l / 2, p / 2))]


def arrondi(cx, cz, l, p, r, n=5):
    r = min(r, l / 2, p / 2); P = []
    for sx, sz, a in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        for i in range(n + 1): A = math.radians(a + 90 * i / n); P.append((cx + sx * (l / 2 - r) + math.cos(A) * r, cz + sz * (p / 2 - r) + math.sin(A) * r))
    return P


def rond(cx, cz, r, n=32, r2=None): return [(cx + math.cos(2 * math.pi * i / n) * r, cz + math.sin(2 * math.pi * i / n) * (r2 or r)) for i in range(n)]


class Tapis:
    """Un grand tapis moderne : une base épaisse aux coins ronds, puis des formes posées l'une sur l'autre."""
    def __init__(s, o, l, p, bord, fond, r=.12, marge=.07):
        s.o, s.l, s.p, s.k = o, l, p, 0; o.prisme(arrondi(0, 0, l, p, r), .002, .020, bord, "y")
        s.dl, s.dp = l - 2 * marge, p - 2 * marge; s.mets(arrondi(0, 0, s.dl, s.dp, max(.02, r - marge * .6)), fond)

    def mets(s, pts, col, brille=False, coupe=True):
        s.k += 1; q = coupe_rect(pts, -s.dl / 2, -s.dp / 2, s.dl / 2, s.dp / 2) if coupe else pts; plat(s.o, q, .020 + .0022 * min(s.k, 14), col, brille); return s


def tapis_accueil(o, n):
    l, p = [0, (4.2, 2.8), (5.2, 3.4), (6.0, 3.9), (6.7, 4.3)][n]; T = Tapis(o, l, p, [0, "41526e", MARINE, "24344f", "16243f"][n], [0, "6d82a3", "e9e4d8", "e8ecf1", "f2efe8"][n], .5, .10)
    if n == 1: T.mets(arrondi(0, 0, l * .62, p * .55, .4), "8096b6")
    elif n == 2: [T.mets(rect(x, 0, .34, 9, 24), c) for x, c in ((-1.5, SAUGE), (-.9, "c9d8cd"), (1.0, ORANGE), (1.5, "f3b98a"))]
    elif n == 3: [T.mets(rond(-1.5, .1, r, 34), c) for r, c in ((1.55, "c7d6e8"), (1.18, "8fb0d6"), (.80, "4f7fbf"), (.42, MARINE))]; [T.mets(rond(1.75, -.3, r, 34), c) for r, c in ((1.25, "f6d9bf"), (.88, "f3a469"), (.50, ORANGE))]
    else:
        T.mets(rect(0, 0, .9, 9, 32), "dbe4ee"); [T.mets(rond(0, 0, r, 44), c) for r, c in ((2.02, "cddbeb"), (1.72, "f2efe8"), (1.60, MARINE), (1.18, "2f6fd6"), (1.06, "f2efe8"))]
        [T.mets(rect(x, z, 1.5, .20, 0), c) for x, z, c in ((-2.45, -1.2, ORANGE), (2.45, 1.2, ORANGE), (-2.6, -.85, "8fb0d6"), (2.6, .85, "8fb0d6"))]; T.mets(rond(0, 0, .86, 40), ORANGE).mets(rond(0, 0, .62, 34), "ffb27a")


def tapis_redaction(o, n):
    l, p = [0, (6.6, 3.4), (8.2, 4.1), (9.2, 4.5), (9.8, 4.8)][n]; T = Tapis(o, l, p, [0, "4b566b", "33415c", "2c3a55", "22304c"][n], [0, "7f8da6", "8797b3", "b9c4d6", "c9d3e2"][n], .15, .08); al = random.Random(4)
    if n == 1: T.mets(rect(0, 0, l, .16), "9aa8bf").mets(rect(0, .6, l, .08), "9aa8bf").mets(rect(0, -.6, l, .08), "9aa8bf")
    elif n == 2: [T.mets(rect(-l / 2 + .7 + i * 1.4, 0, .7, p), "9dacc5") for i in range(6)]; T.mets(rect(0, 1.3, l, .10), ORANGE)
    else:                              # de grands blocs de couleur, comme une page de journal
        C = ["e7ecf3", "93a7c6", "5d7cab", "e7ecf3", "d9b48c", "93a7c6", "e7ecf3"] if n == 3 else ["f4f2ec", "7fa0d0", "3a63a8", "f0b27c", "e3e9f2", "a8bcd9", ORANGE, "f4f2ec"]
        x = -l / 2 + .1; i = 0
        while x < l / 2 - .2:
            w = [1.5, .9, 1.9, 1.2, .7, 1.6, 1.1][i % 7]; z0 = [-.9, .8, 0, 1.2, -1.3, .5, -.4][i % 7]; T.mets(rect(x + w / 2, (z0 - p / 2) / 2, w - .07, z0 + p / 2 - .07), C[i % len(C)]); T.mets(rect(x + w / 2, (z0 + p / 2) / 2, w - .07, p / 2 - z0 - .07), C[(i + 3) % len(C)]); x += w; i += 1


def tapis_studio(o, n):
    r = [0, 1.5, 1.9, 2.3, 2.6][n]; q = .72; T = Tapis(o, r * 2.5, r * 2 * q, [0, "2c3a55", "22304c", "1a2744", "131d38"][n], [0, "3f5277", "35507f", "2f4d85", "26427a"][n], 9, .10); T.dl = T.dp = 99
    if n > 1: T.mets(rond(0, 0, r * .92, 40, r * .62), [0, 0, "5f82ba", "4a75bd", "3f6fc4"][n]).mets(rond(0, 0, r * .74, 40, r * .50), [0, 0, "35507f", "2f4d85", "26427a"][n])
    if n > 2: T.mets(rond(0, 0, r * .56, 36, r * .38), ORANGE).mets(rond(0, 0, r * .50, 36, r * .34), "1a2744")
    if n > 3: [T.mets(rect(math.cos(a) * r * .83, math.sin(a) * r * .56, .30, .07, math.degrees(math.atan2(math.cos(a) * .67, -math.sin(a)))), "bcd4ff", True) for a in [i * math.pi / 6 for i in range(12)]]


def tapis_emissions(o, n):
    l, p = [0, (4.0, 2.6), (4.8, 3.0), (5.6, 3.4), (6.2, 3.7)][n]; T = Tapis(o, l, p, [0, "3f3a5c", "4b3f78", "3a2f66", "2a2150"][n], [0, "6a6391", "7c6fb0", "6b5cab", "5b4ba3"][n], .25, .09); C = ["8a7dc4", "f0a35e", "a598d8", "4c4090", "c9c0ee", ORANGE]
    if n == 1: T.mets(arrondi(0, 0, l * .7, p * .6, .3), "7d76a6")
    else:                              # nid d'abeilles
        r = .42
        for i in range(-6, 7):
            for j in range(-4, 5):
                h = (i * 7 + j * 13) % 11
                if h < [0, 0, 4, 6, 8][n]: cx, cz = i * r * 1.5 * 1.06, (j + (i % 2) * .5) * r * 1.732 * 1.06; T.k = 1; T.mets([(cx + math.cos(math.radians(60 * k)) * r, cz + math.sin(math.radians(60 * k)) * r) for k in range(6)], C[h % (3 if n == 2 else 6)])


def tapis_quiz(o, n):
    l, p = [0, (4.0, 2.6), (4.8, 3.0), (5.6, 3.4), (6.2, 3.7)][n]; T = Tapis(o, l, p, [0, "1d5a5e", "15494f", "0f3d47", "0b303a"][n], [0, "3f8d90", "2f9a9a", "1f8a8c", "177a80"][n], .25, .09)
    if n == 1: T.mets(rond(0, 0, .95, 34), "56a3a5")
    else:                              # des rayons qui partent du milieu
        m = [0, 0, 12, 16, 20][n]; R = 6
        for i in range(m):
            a, b = 2 * math.pi * i / m, 2 * math.pi * (i + .5) / m; T.k = 1; T.mets([(0, 0), (math.cos(a) * R, math.sin(a) * R), (math.cos(b) * R, math.sin(b) * R)], [("46b3b0", "46b3b0"), ("ffd23f", "46b3b0"), ("ffd23f", "ff5d8f")][n - 2][i % 2])
        T.k = 3; [T.mets(rond(0, 0, r, 38), c) for r, c in ((1.15, "0f3d47"), (1.0, "f4f3ee"), (.86, "177a80"))[: n]]; T.mets(rond(0, 0, .5, 30), "ffd23f")


def tapis_loges(o, n):
    l, p = [0, (3.4, 2.0), (4.2, 2.4), (4.8, 2.7), (5.4, 3.0)][n]; T = Tapis(o, l, p, [0, "2f2a30", "2a2430", "231d29", "1b1622"][n], [0, "4a4149", "473a46", "3a2d3b", "2f2331"][n], .10, .06)
    if n > 1: T.mets(arrondi(0, 0, l - .5, p - .5, .06), [0, 0, "8a6f7c", "c9a27e", "d9b56a"][n]).mets(arrondi(0, 0, l - .58, p - .58, .05), [0, 0, "473a46", "3a2d3b", "2f2331"][n])
    if n > 2: [T.mets(rect(x, 0, .62, .62, 45), c) for x, c in ((-1.2, "7c5566"), (0, "a56f7f"), (1.2, "7c5566"))]; [T.mets(rect(x, 0, .30, .30, 45), "f0d6c4") for x in (-1.2, 0, 1.2)]
    if n > 3: [T.mets(rect(x, z, .24, .24, 45), "d9b56a") for x in (-1.8, -.6, .6, 1.8) for z in (-.62, .62)]


def tapis_regie(o, n):
    l, p = [0, (4.6, 3.4), (5.6, 4.2), (6.2, 4.7), (6.6, 5.0)][n]; T = Tapis(o, l, p, [0, "2a3346", "232c42", "1b243a", "141c30"][n], [0, "46536f", "3f4d70", "36456b", "2d3b63"][n], .12, .08); al = random.Random(7)
    if n == 1: T.mets(rect(0, 0, l, .12), "5d6c8c")
    else:                              # des ondes, comme un signal
        for i in range([0, 0, 5, 8, 11][n]):
            z = -p / 2 + (i + .7) * p / ([0, 0, 5, 8, 11][n] + .4); x = -l / 2
            while x < l / 2: w = al.uniform(.5, 1.6); T.k = 1; T.mets(arrondi(x + w / 2, z, w - .14, .15, .07, 3), al.choice(["5f7bb0", "4b6397", "7d9ad0"] + (["35c4d8", ORANGE] if n > 2 else [])) ); x += w


def tapis_montage(o, n):
    l, p = [0, (4.6, 2.2), (6.0, 2.8), (6.8, 3.2), (7.2, 3.5)][n]; T = Tapis(o, l, p, [0, "2b2f45", "24283d", "1d2136", "161a2d"][n], [0, "565d80", "4c5686", "434e86", "39457f"][n], .10, .08)
    if n > 1:                          # une pellicule de cinéma
        T.mets(rect(0, 0, l, p * .72), [0, 0, "2a2f49", "232843", "1d2239"][n]); m = int(l / .34)
        for i in range(m):
            for s in (-1, 1): T.k = 2; T.mets(arrondi(-l / 2 + .2 + i * .34, s * p * .29, .17, .17, .04, 2), "e9ebf2")
        for i in range(-2, 3): T.k = 2; T.mets(arrondi(i * 1.36, 0, 1.2, p * .40, .06, 3), [["8d7fd0", "b3a8e6"], ["f0a35e", "8d7fd0", "4fb0c6"], ["f0a35e", "8d7fd0", "4fb0c6", "ef7e66", "e6c04f"]][n - 2][(i + 2) % len([["8d7fd0", "b3a8e6"], ["f0a35e", "8d7fd0", "4fb0c6"], ["f0a35e", "8d7fd0", "4fb0c6", "ef7e66", "e6c04f"]][n - 2])])


def tapis_archives(o, n):
    l, p = [0, (4.0, 1.9), (5.2, 2.4), (5.9, 2.8), (6.3, 3.1)][n]; T = Tapis(o, l, p, [0, "5b6a5e", "4d6455", "3f5a4c", "2f4a3d"][n], [0, "93a596", "e7e2d2", "ebe5d4", "f0ead9"][n], .10, .08); C = [["93a596"], ["7fa08a", "b9ccbd"], ["4f8468", "b9ccbd", "e0b46a"], ["2f6b50", "8fb39a", "e0a24a", "c7d8cb"]][n - 1]
    if n > 1:                          # chevrons
        for i in range(-7, 8):
            c = C[i % len(C)]
            for s in (-1, 1): T.k = 1; z0, z1 = (0, s * p); T.mets([(i * .62, z0), (i * .62 + .34, z0), (i * .62 + .34 - abs(z1) * .7, z1), (i * .62 - abs(z1) * .7, z1)], c)


def tapis_technique(o, n):
    """Un grand tapis d'atelier, bordé de hachures de sécurité."""
    l, p = [0, (5.0, 1.9), (6.6, 2.2), (7.6, 2.5), (8.0, 2.7)][n]; T = Tapis(o, l, p, "20242d", "20242d" if n > 1 else "4a515e", .08, .05 if n > 1 else .1)
    if n > 1:
        i = -l
        while i < l: T.k = 1; T.mets([(i, -p / 2), (i + .16, -p / 2), (i + .16 + p * .5, p / 2), (i + p * .5, p / 2)], OR); i += .34
        T.k = 3; T.mets(arrondi(0, 0, l - .42, p - .42, .05), ["", "", "4a515e", "434b5a", "3a4251"][n])
        if n > 2: [T.mets(rect(x, 0, .05, p - .42), "5d6676") for x in [-l / 2 + .7 + i * .7 for i in range(int((l - .9) / .7))]]
        if n > 3: [T.mets(rond(x, 0, .40, 26), "ff7a1a").mets(rond(x, 0, .31, 26), "3a4251") for x in (-2.6, 0, 2.6)]


def tapis_reunion(o, n):
    l, p = [0, (3.4, 2.6), (4.2, 3.1), (5.0, 3.5), (5.7, 3.8)][n]; T = Tapis(o, l, p, [0, "5a5552", "4b4a52", "3b4152", "2b3550"][n], [0, "8b8580", "a39c94", "8d95a8", "76829c"][n], .10, .08)
    if n > 1: [T.mets(rect(0, z, l, .05), "c9c3ba" if n < 4 else "a9b5cd") for z in [-p / 2 + .3 + i * .3 for i in range(int(p / .3))]]
    if n > 2: T.mets(arrondi(0, 0, l - .7, p - .7, .1), "5f6a84" if n == 3 else "4b5878")
    if n > 3: [T.mets(rect(s * (l / 2 - .62), 0, .10, p - .9), ORANGE) for s in (-1, 1)]


def tapis_pause(o, n):
    l, p = [0, (4.2, 3.2), (5.0, 4.0), (5.8, 4.7), (6.2, 5.0)][n]; T = Tapis(o, l, p, [0, "7a5a44", "c26a4a", "b85b3f", "2f5a4c"][n], [0, "b08a6c", "f1e2c8", "f3e4cb", "f5ead4"][n], .3, .10)
    if n == 1: T.mets(arrondi(0, 0, l - .8, p - .8, .2), "c19b7c")
    else:                              # arcs-en-ciel rétro
        for cx, cz, s in [(-l / 2 + .1, p / 2 - .1, 1), (l / 2 - .1, -p / 2 + .1, 1)][: 1 if n == 2 else 2]:
            for r, c in ((2.5, "e6a15c"), (2.12, "d9704a"), (1.74, "5e8f79"), (1.36, "f0c86a"), (.98, "f3e4cb" if n < 4 else "2f5a4c"))[0 if n > 2 else 1:]: T.mets(rond(cx, cz, r, 40), c)
        if n > 3: T.mets(rond(0, 0, .55, 30), "e6a15c").mets(rond(0, 0, .36, 30), "f5ead4")


TAPIS = {k[6:]: f for k, f in list(globals().items()) if k.startswith("tapis_")}


# ---------------------------------------------------------------- Accessoires (en taille de meuble : agrandis dans le jeu)
def feuillage(o, x, y, z, h, e, nb, graine, larg=.075, col="3f8f55", seg=4):
    al = random.Random(graine)
    for i in range(nb):
        a = i * 2.4 + al.uniform(-.2, .2); r = al.uniform(.65, 1.0) * e; q = .60 + .40 * ((i * 5) % nb) / max(1, nb - 1)
        o.feuille([(x + math.cos(a) * r * t ** 1.5, y + h * q * math.sin(min(1.75, t * 1.65)), z + math.sin(a) * r * t ** 1.5) for t in [.06 + 1.02 * k / (seg - 1) for k in range(seg)]], larg, ton(col, al.uniform(-.20, .22)))


def plante(o, h=1.45, pot=BLANC, g=1, carre=True, e=.42, nb=11, col="3f8f55"):
    r = .17
    if carre: o.b(0, 0, 0, .36, .36, .36, pot, .02, haut=1.12).b(0, .345, 0, .34, .02, .34, "4a3424", 0)
    else: o.c(0, 0, 0, .15, .36, pot, .20, 14).c(0, .345, 0, .18, .02, "4a3424", n=14)
    feuillage(o, 0, .34, 0, h - .34, e, nb, g, .085, col)


def bac(o, l=1.3, h=.75, pot=BLANC, g=1, filet=None):
    """Une longue jardinière."""
    o.b(0, 0, 0, l, .42, .34, pot, .02).b(0, .41, 0, l - .06, .02, .28, "4a3424", 0)
    if filet: o.b(0, .06, .172, l - .08, .03, .006, filet, 0, brille=True)
    for i in range(int(l / .30)): feuillage(o, -l / 2 + .18 + i * .30, .40, 0, h * (1 + .18 * (i % 2)), .24, 6, g + i, .06, ["3f8f55", "5aa35f"][i % 2], 3)


def sansevieria(o, h=.9, pot=ANTHRA, g=1):
    o.c(0, 0, 0, .13, .28, pot, .16, 12).c(0, .27, 0, .145, .015, "4a3424", n=12); al = random.Random(g)
    for i in range(8): a = i * 2.4; x, z = math.cos(a) * .06, math.sin(a) * .06; o.b(x, .27, z, .055, h * al.uniform(.55, .85), .014, ["4f8f58", "79b06b"][i % 2], 0, ry=al.uniform(0, 180), rz=al.uniform(-9, 9), haut=.35)


def lampadaire(o, genre=0, col=NOIR, abat="ffe9b8"):
    if genre == 0: o.c(0, 0, 0, .15, .03, col, n=16).c(0, .03, 0, .014, 1.28, col, n=6).c(0, 1.24, 0, .20, .26, abat, .13, 18, brille=True)
    elif genre == 1: o.c(0, 0, 0, .17, .04, col, n=16).tige([(0, .04, 0), (0, 1.25, 0), (.10, 1.55, 0), (.38, 1.66, 0), (.58, 1.50, 0)], .016, col, 6).c(.58, 1.32, 0, .19, .16, col, .06, 18).s_(.58, 1.33, 0, .10, .06, .10, abat, 12, 6, True)
    else: [o.tige([(math.cos(a) * .24, 0, math.sin(a) * .24), (0, 1.12, 0)], .015, CHENE, 5) for a in (.5, 2.6, 4.7)]; o.c(0, 1.08, 0, .21, .27, abat, .17, 18, brille=True)


def table_basse(o, l=.95, p=.55, col=CHENE, pied=NOIR, g=1, ronde=False):
    if ronde: o.c(0, 0, 0, .22, .03, pied, n=18).c(0, .03, 0, .035, .33, pied, n=8).c(0, .36, 0, l / 2, .04, col, n=28)
    else: o.b(0, .34, 0, l, .045, p, col, .015); [o.b(a * (l / 2 - .06), 0, b * (p / 2 - .06), .04, .34, .04, pied, 0) for a in (-1, 1) for b in (-1, 1)]
    magazine(o, -.16, .385, .04, 14, ROUGE); magazine(o, -.13, .397, .02, -8, MARINE); o.c(.20, .385, -.06, .045, .10, BLANC, .035, 10); feuillage(o, .20, .47, -.06, .20, .11, 6, g, .028, "5aa35f", 3)


def magazine(o, x, y, z, ry=0, une=ROUGE):
    with o.en(x, y, z, ry): o.b(0, 0, 0, .21, .012, .28, BLANC, 0).b(0, .012, -.09, .17, .002, .05, une, 0).b(-.04, .012, .03, .09, .002, .11, "8fb4d8", 0)


def cadre(o, x, y, l, h, sujet="formes", bois=NOIR, g=0, z=MUR):
    """Un tableau moderne accroché au mur (x au milieu, y dessous)."""
    o.b(x, y, z + .018, l, h, .036, bois, .006); u = z + .038; a, b = l - .07, h - .07; y += .035; al = random.Random(g); q = lambda px, py, w, k, c, e=0, **kw: o.b(x + px * a, y + py * b, u + e, w * a, k * b, .003, c, 0, **kw)
    if sujet == "formes":
        F = [("f3efe6", ORANGE, MARINE, "f0b27c"), ("eaf0f6", "2f6fd6", CORAIL, "9fc0ea"), ("f6e9da", SARCELLE, OR, "8fb39a"), ("ece8f5", LILAS, "f0a35e", "4c4090")][g % 4]; q(0, 0, 1, 1, F[0])
        o.c(x - a * .14, y + b * .60, u + .002, min(a, b) * .27, .003, F[1], n=24, axe="z"); q(.18, .12, .34, .46, F[2], .003); q(-.22, .10, .30, .16, F[3], .004); q(.10, .74, .50, .035, F[2], .004)
    elif sujet == "ville":
        for i, c in enumerate(("f7c98b", "f19a6b", "c96a72", "6a5590") if g % 2 == 0 else ("cfe6f7", "9fcdf0", "6fb0e4", "4a8fd0")): q(0, i * .25, 1, .25, c)
        for i in range(9): w = al.uniform(.07, .12); q(-.44 + i * .11, 0, w, al.uniform(.25, .72), ["2b2f55", "343a68", "23274a"][i % 3], .003)
        for i in range(12): q(al.uniform(-.44, .44), al.uniform(.05, .28), .014, .022, "ffe08a", .006, brille=True)
    elif sujet == "micro":
        q(0, 0, 1, 1, [ROUGE, MARINE, SARCELLE][g % 3]); o.s_(x, y + b * .66, u + .004, a * .17, b * .20, .006, BLANC, 14, 8); q(0, .20, .05, .30, BLANC, .003); q(0, .16, .34, .045, BLANC, .003); [q(0, .56 + i * .07, .30, .016, [ROUGE, MARINE, SARCELLE][g % 3], .010) for i in range(4)]
    elif sujet == "globe":
        q(0, 0, 1, 1, "eaf1f8"); o.c(x, y + b * .5, u + .002, min(a, b) * .38, .003, "3f8fd0", n=30, axe="z"); [q(px, py, w, k, "6fbf73", .004) for px, py, w, k in ((-.16, .55, .20, .16), (.06, .40, .16, .26), (.17, .62, .12, .10), (-.10, .32, .10, .12))]
    elif sujet == "une":
        q(0, 0, 1, 1, "fbf8ee"); q(0, .80, .84, .13, [ROUGE, MARINE, ORANGE][g % 3]); q(-.14, .38, .54, .36, ["7fa8c9", "e0a24a", "7fb58c"][g % 3]); q(.29, .38, .26, .36, "d5d9e0"); [q(0, .27 - i * .08, .84 - .2 * (i == 2), .035, "a9afbb") for i in range(3)]
    elif sujet == "film":
        q(0, 0, 1, 1, "1d2239"); [q(-.40 + i * .16, e, .08, .07, "e9ebf2") for i in range(6) for e in (.05, .88)]; [q(-.32 + i * .32, .20, .27, .60, ["f0a35e", "4fb0c6", "ef7e66"][i]) for i in range(3)]
    elif sujet == "etoile":
        q(0, 0, 1, 1, "2b2340"); P = [(x + math.cos(math.radians(90 + k * 36)) * (.38 if k % 2 == 0 else .16) * min(a, b), y + b * .5 + math.sin(math.radians(90 + k * 36)) * (.38 if k % 2 == 0 else .16) * min(a, b)) for k in range(10)]; o.prisme(P, u + .001, u + .004, OR, "z")


def neon(o, x, y, t, h, col, fond=NUIT, larg=None, z=MUR):
    """Un nom lumineux sur le mur."""
    l = larg or len(t) * h * .62; o.b(x, y - h * .45, z + .02, l + h * .8, h * 1.9, .04, fond, .02); k = len(o.col); o.texte(x, y, z + .045, t, h, col, POLICE, larg=l); o.col[k:] = [c[:3] + (0.0,) for c in o.col[k:]]
    for s in (-1, 1): o.b(x, y + s * h * .82 + h * .42, z + .042, l + h * .5, .018, .010, col, 0, brille=True)


def ecran_mur(o, x, y, l, h, c="2360c4", bord=NOIR, z=MUR, dessin=True, g=0):
    o.b(x, y, z + .03, l, h, .06, bord, .008).b(x, y + .03, z + .062, l - .06, h - .06, .006, c, 0, brille=True); al = random.Random(g)
    if dessin: o.b(x - l * .14, y + h * .30, z + .068, l * .55, h * .52, .003, ton(c, .35), 0, brille=True).b(x + l * .30, y + h * .30, z + .068, l * .24, h * .52, .003, ton(c, .55), 0, brille=True).b(x, y + h * .12, z + .068, l * .86, h * .12, .003, ORANGE, 0, brille=True)


def fenetre(o, x, y=.62, l=1.3, h=.98, store=.35, cadre_c=BLANC, rideau=None):
    """Une fenêtre qui donne sur la ville, avec son store."""
    z = MUR; o.b(x, y, z + .02, l, h, .05, cadre_c, .006); ciel = ("bfe0f7", "a9d3f2"); o.b(x, y + .05, z + .046, l - .10, h - .10, .004, ciel[0], 0, brille=True)
    al = random.Random(int(x * 10)); q = -l / 2 + .07
    while q < l / 2 - .14: w = al.uniform(.10, .18); o.b(x + q + w / 2, y + .05, z + .050, w - .01, al.uniform(.14, .38), .003, ["8fb3d0", "9fbfd8", "7fa6c6"][int(q * 50) % 3], 0, brille=True); q += w
    o.b(x, y + .05, z + .054, .035, h - .10, .010, cadre_c, 0)
    for i in range(int((h - .1) * store / .055)): o.b(x, y + h - .10 - i * .055, z + .060, l - .12, .034, .012, "f3f1ea", 0)
    o.b(x, y - .03, z + .06, l + .10, .035, .13, cadre_c, .006)
    if rideau: [o.b(x + s * (l / 2 + .02), y - .30, z + .06, .20, h + .42, .07, rideau, .02) for s in (-1, 1)]; o.b(x, y + h + .10, z + .07, l + .42, .03, .03, NOIR, 0)


def mousse(o, x, y, nx, ny, c1="3a4150", c2="4c5568", t=.40):
    """Panneaux de mousse acoustique, en petites pyramides."""
    for i in range(nx):
        for j in range(ny): o.b(x + (i - (nx - 1) / 2) * t, y + j * t, MUR + .03, t - .02, t - .02, .06, c1 if (i + j) % 2 else c2, 0, haut=1).b(x + (i - (nx - 1) / 2) * t, y + j * t + .06, MUR + .075, t - .14, t - .14, .035, ton(c1 if (i + j) % 2 else c2, .10), 0)


def buffet(o, l=1.6, col=CHENE, objets="livres", g=1, porte=BLANC):
    """Un meuble bas, avec de jolies choses dessus."""
    o.b(0, .10, 0, l, .56, .42, col, .01); [o.b(a * (l / 2 - .08), 0, 0, .05, .10, .36, NOIR, 0) for a in (-1, 1)]; m = max(2, int(l / .5)); al = random.Random(g)
    for i in range(m): o.b(-l / 2 + l / m * (i + .5), .13, .215, l / m - .04, .50, .012, porte if i % 2 == 0 else ton(col, -.12), 0).b(-l / 2 + l / m * (i + .5) + l / m * .32, .38, .226, .02, .10, .012, NOIR, 0)
    y = .66
    if objets == "livres":
        x = -l / 2 + .12
        for i in range(9): w = al.uniform(.035, .06); o.b(x, y, 0, w, al.uniform(.19, .27), .18, al.choice([MARINE, ORANGE, SAUGE, ROUGE, OR, "e6e9ee", LILAS]), 0); x += w + .004
        sansev_petit(o, l / 2 - .22, y, 0, g); o.b(l * .08, y, .02, .20, .17, .02, NOIR, 0, rx=-10).b(l * .08, y + .012, .034, .17, .14, .004, "f0b27c", 0, rx=-10)
    elif objets == "coupes": [coupe_or(o, -l / 2 + .22 + i * .34, y, 0, [1.0, 1.35, .9, 1.15][i % 4], [OR, OR, "c9d2dc", OR][i % 4]) for i in range(int((l - .2) / .34))]
    elif objets == "cafe": o.b(-l / 2 + .28, y, 0, .30, .34, .28, NOIR, .01).b(-l / 2 + .28, y + .05, .10, .20, .16, .10, ANTHRA, 0).b(-l / 2 + .28, y + .27, .145, .20, .03, .006, "ffd27a", 0, brille=True); [o.c(-.05 + i * .10, y, .05, .032, .08, [ORANGE, BLANC, MARINE, SAUGE][i], .036, 9) for i in range(4)]; sansev_petit(o, l / 2 - .18, y, 0, g)
    elif objets == "tele": o.b(0, y, 0, .30, .02, .16, NOIR, 0).b(0, y + .02, 0, .05, .08, .03, NOIR, 0).b(0, y + .09, 0, .86, .50, .04, NOIR, .006).b(0, y + .11, .022, .82, .46, .004, "2360c4", 0, brille=True)


def sansev_petit(o, x, y, z, g=1, pot=BLANC): o.c(x, y, z, .06, .11, pot, .075, 10); feuillage(o, x, y + .10, z, .22, .13, 7, g, .032, "5aa35f", 3)
def coupe_or(o, x, y, z, k=1.0, c=OR): o.b(x, y, z, .11 * k, .05 * k, .11 * k, NUIT, 0).c(x, y + .05 * k, z, .016 * k, .07 * k, c, n=8).c(x, y + .12 * k, z, .030 * k, .11 * k, c, .065 * k, 12)


def affiche_pied(o, col=ORANGE, t="EN DIRECT"):
    """Un grand panneau sur pied."""
    o.b(0, 0, 0, .52, .03, .34, NOIR, 0).b(0, .03, 0, .62, 1.25, .04, NUIT, .01).b(0, .08, .021, .56, 1.15, .004, col, 0).b(0, .62, .024, .40, .40, .004, BLANC, 0).texte(0, .30, .026, t, .10, BLANC, POLICE, larg=.48).texte(0, .72, .029, "EP", .20, MARINE, POLICE)


def potelets(o, nb=5, pas=.85, corde=ROUGE):
    """La file d'attente : des poteaux et leur ruban."""
    for i in range(nb):
        x = (i - (nb - 1) / 2) * pas; o.c(x, 0, 0, .12, .025, NOIR, n=14).c(x, .025, 0, .020, .72, ACIER, n=8).c(x, .73, 0, .032, .05, NOIR, n=10)
        if i < nb - 1: o.b(x + pas / 2, .66, 0, pas - .04, .055, .010, corde, 0)


def globe(o, n):
    """Le globe d'Empire Presse, au milieu du hall."""
    r = .42 if n < 4 else .56; h = .42; o.c(0, 0, 0, r * 1.45, .10, MARINE, n=30).c(0, .10, 0, r * 1.30, .02, ORANGE if n < 4 else "ffd9a8", n=30, brille=n > 3).c(0, .12, 0, r * .60, h - .02, BLANC, r * .42, 20)
    y = .10 + h + r; o.s_(0, y, 0, r, r, r, "2f7fd0", 22, 14)
    for a, e, l, k in ((20, .5, .62, .34), (48, .1, .42, .50), (62, -.4, .30, .34), (100, .45, .40, .26), (130, -.2, .34, .40), (165, .35, .50, .30), (210, .1, .44, .46), (250, .5, .56, .28), (300, -.3, .36, .40), (335, .2, .30, .36), (80, .85, .50, .18)):
        A = math.radians(a); o.s_(math.cos(A) * math.cos(e) * r * .80, y + math.sin(e) * r * .80, math.sin(A) * math.cos(e) * r * .80, r * l * .72, r * k * .72, r * l * .72, "58b368", 9, 6)
    with o.en(0, y, 0, 0, 0, 20): o.arc(0, -.03, 0, r * 1.20, r * 1.40, .06, 0, 360, ORANGE, 34)
    if n > 3: o.arc(0, .02, 0, r * 1.75, r * 1.82, .012, 0, 360, "ffd9a8", 34, brille=True)


def presentoir(o, col=NOIR):
    """Présentoir à journaux."""
    for j in range(4): o.b(0, .16 + j * .27, -.10 + .05 * (3 - j) * .8, .92, .02, .16, col, 0, rx=8).b(0, .16 + j * .27, -.02 + .05 * (3 - j) * .8, .92, .07, .012, col, 0); [magazine_droit(o, -.30 + i * .30, .18 + j * .27, -.09 + .05 * (3 - j) * .8, [ROUGE, MARINE, ORANGE, SARCELLE, OR][(i + j) % 5]) for i in range(3)]
    for a in (-1, 1): o.b(a * .47, 0, -.03, .025, 1.24, .34, col, 0)
def magazine_droit(o, x, y, z, une): o.b(x, y, z, .22, .25, .014, BLANC, 0, rx=-12).b(x, y + .18, z - .012, .18, .05, .012, une, 0, rx=-12).b(x - .03, y + .05, z + .013, .10, .10, .010, "8fb4d8", 0, rx=-12)


def fontaine(o): o.b(0, 0, 0, .32, .92, .32, BLANC, .015).c(0, .92, 0, .10, .04, "bfe6ff", .13, 14).c(0, .96, 0, .13, .30, "a9dcfb", n=14).b(0, .60, .162, .20, .14, .012, ANTHRA, 0).b(-.05, .72, .172, .03, .03, .02, ROUGE, 0).b(.05, .72, .172, .03, .03, .02, "2f6fd6", 0)
def poubelle(o, col=ANTHRA, h=.42): o.c(0, 0, 0, .12, h, col, .15, 14).c(0, h - .02, 0, .14, .01, NOIR, n=14)
def tri(o): [o.b((i - 1) * .30, 0, 0, .28, .62, .30, c, .01).b((i - 1) * .30, .62, 0, .28, .03, .30, ton(c, .25), 0).b((i - 1) * .30, .36, .152, .14, .12, .004, BLANC, 0) for i, c in enumerate(("2f7f5a", "2f6fd6", OR))]
def portemanteau(o): o.c(0, 0, 0, .16, .03, NOIR, n=14).c(0, .03, 0, .018, 1.45, NOIR, n=6); [o.tige([(0, 1.36, 0), (math.cos(a) * .15, 1.46, math.sin(a) * .15)], .010, NOIR, 4) for a in (0, 1.57, 3.14, 4.71)]; o.b(.12, .82, .02, .24, .58, .12, "7a8aa6", .04).b(-.11, .90, -.03, .20, .48, .10, ORANGE, .04)


# --- Accessoires de tournage
def touret(o, col=ORANGE, fil=NOIR):
    """Un touret de câble."""
    o.c(-.13, .24, 0, .24, .03, col, n=18, axe="x").c(.10, .24, 0, .24, .03, col, n=18, axe="x").c(-.10, .24, 0, .17, .20, fil, n=16, axe="x"); [o.c(-.095 + i * .05, .24, 0, .178, .02, ton(fil, .16), n=16, axe="x") for i in range(4)]; o.tige([(-.16, .02, -.14), (-.16, .50, -.14), (.16, .50, -.14), (.16, .02, -.14)], .016, ACIER, 5)


def cable(o, pts, col=NOIR, r=.016):
    """Un câble qui serpente au sol."""
    P = []
    for i in range(len(pts) - 1):
        a, b, c, d = pts[max(0, i - 1)], pts[i], pts[i + 1], pts[min(len(pts) - 1, i + 2)]
        for k in range(4): t = k / 4; P.append(tuple(.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t ** 3) for j in (0, 1)))
    P.append(pts[-1]); L, R = [], []
    for i, p in enumerate(P):
        a, b = P[max(0, i - 1)], P[min(len(P) - 1, i + 1)]; dx, dz = b[0] - a[0], b[1] - a[1]; m = math.hypot(dx, dz) or 1; L.append((p[0] - dz / m * r, p[1] + dx / m * r)); R.append((p[0] + dz / m * r, p[1] - dx / m * r))
    for i in range(len(P) - 1): plat(o, [L[i], R[i], R[i + 1], L[i + 1]], .030, col)


def escabeau(o, h=1.25, col=ACIER, m=4):
    for s in (-1, 1): o.tige([(s * .22, 0, .30), (s * .15, h, 0)], .018, col, 4).tige([(s * .20, 0, -.30), (s * .15, h, -.02)], .014, ORANGE, 4)
    for i in range(m): t = (i + .8) / (m + .2); o.b(0, h * t - .015, .30 * (1 - t), .42 - .10 * t, .025, .10, ton(col, .1), 0)
    o.b(0, h - .02, -.01, .34, .03, .20, ORANGE, 0)


def softbox(o, h=1.55, rot=0):
    """Une grande boîte à lumière sur pied."""
    for i in range(3): a = math.radians(30 + i * 120); o.tige([(math.cos(a) * .32, .02, math.sin(a) * .32), (0, .50, 0)], .014, NOIR, 4)
    o.c(0, .36, 0, .018, h - .36, GRIS, n=6)
    with o.en(0, h, 0, rot, 18): o.prisme([(-.16, -.16), (.16, -.16), (.16, .16), (-.16, .16)], -.12, .02, NOIR, "z"); o.b(0, -.36, .10, .74, .72, .16, NOIR, .02).b(0, -.33, .182, .68, .66, .008, "fff6e0", 0, brille=True)


def perche(o):
    """Le micro au bout de sa perche."""
    for i in range(3): a = math.radians(30 + i * 120); o.tige([(math.cos(a) * .30, .02, math.sin(a) * .30), (0, .45, 0)], .013, NOIR, 4)
    o.c(0, .34, 0, .016, 1.2, GRIS, n=6).tige([(.62, 1.10, .1), (0, 1.54, 0), (-1.15, 1.92, -.18)], .013, NOIR, 5).c(-1.42, 1.90, -.20, .055, .32, "5a6377", n=10, axe="x")


def malle(o, l=.8, h=.5, p=.5, col="2b3040", t="EP"):
    """Une malle de matériel, à coins d'acier."""
    o.b(0, .05, 0, l, h, p, col, .01).b(0, .05 + h * .66, 0, l + .012, .025, p + .012, ACIER, 0)
    for a in (-1, 1):
        for b in (-1, 1): o.b(a * (l / 2 - .03), .045, b * (p / 2 - .03), .07, h + .012, .07, ACIER, 0); o.c(a * (l / 2 - .08), .03, b * (p / 2 - .08) - .02, .03, .04, NOIR, n=8, axe="z")
    o.b(0, .05 + h * .20, p / 2 + .004, .30, .16, .006, ORANGE, 0)


def fauteuil_real(o, col=ORANGE, t=None):
    """Le fauteuil de toile du réalisateur."""
    for s in (-1, 1): o.tige([(s * .24, 0, .20), (-s * .20, .46, .20)], .014, NOIR, 4).tige([(s * .24, 0, -.18), (-s * .20, .46, -.18)], .014, NOIR, 4).b(s * .23, .44, 0, .025, .22, .42, NOIR, 0).b(s * .23, .92 - .26, -.19, .025, .28, .03, NOIR, 0).b(s * .23, .65, 0, .05, .025, .44, CHENE, 0)
    o.b(0, .45, 0, .44, .025, .38, col, 0).b(0, .72, -.20, .46, .20, .02, col, 0)


def retour(o, h=1.15, l=.62):
    """L'écran de contrôle sur roulettes."""
    o.b(0, .05, 0, .55, .04, .46, NOIR, 0); [o.c(a * .23, .03, b * .18 - .015, .03, .03, "14161b", n=8, axe="z") for a in (-1, 1) for b in (-1, 1)]; o.b(0, .08, -.04, .06, h - .3, .06, ACIER, 0).b(0, .34, 0, .46, .03, .36, NOIR, 0).b(0, .37, 0, .34, .12, .26, ANTHRA, .01); o.b(0, h - .22, 0, l, l * .60, .06, NOIR, .01).b(0, h - .195, .032, l - .05, l * .60 - .05, .004, "1d4f8f", 0, brille=True).b(-l * .1, h - .1, .036, l * .5, l * .24, .003, "7fb0ea", 0, brille=True).b(0, h - .17, .036, l * .8, .035, .003, ORANGE, 0, brille=True)


def prompteur(o):
    """Le texte défile devant l'objectif."""
    o.c(0, 0, 0, .20, .03, NOIR, n=14).c(0, .03, 0, .02, .95, GRIS, n=6).b(0, .96, 0, .46, .34, .03, NOIR, 0, rx=-18); [o.b(0, 1.20 - i * .055, -.052 - i * .016 + .03, .34 - .06 * (i % 2), .02, .006, BLANC, 0, rx=-18, brille=True) for i in range(4)]


def rouleaux(o):
    """Des fonds de couleur, en rouleaux, prêts pour le prochain tournage."""
    o.b(0, 0, 0, .70, .34, .34, "3a4150", .01); [o.tige([(-.24 + i * .12, .06, (i % 2) * .10 - .05), (-.28 + i * .14, 1.25 + .12 * (i % 3), (i % 2) * .08 - .10)], .045, c, 8) for i, c in enumerate(("35c46a", "2f6fd6", CORAIL, "f4f3ee", LILAS))]


def clap(o, x, y, z, ry=0):
    with o.en(x, y, z, ry): o.b(0, 0, 0, .28, .20, .02, NUIT, 0, rx=-14).b(0, .19, -.05, .28, .045, .02, BLANC, 0, rx=-14, rz=10); [o.b(-.10 + i * .07, .195 + i * .012, -.045, .03, .04, .024, NUIT, 0, rx=-14, rz=30) for i in range(4)]


def poutre(o, l, y, nb, coul=("fff1c4",), z=0.0):
    """Une poutre d'acier et ses projecteurs, au-dessus du décor."""
    for d in ((-.08, 0), (.08, 0), (0, .13)): o.b(0, y + d[1], z + d[0], l, .03, .03, "39435c", 0)
    m = int(l / .45)
    for i in range(m): a = -l / 2 + (i + .5) * l / m; o.tige([(a - l / m / 2, y + .01, z - .08), (a, y + .13, z), (a + l / m / 2, y + .01, z + .08)], .010, "39435c", 3)
    for i in range(nb):
        with o.en(-l / 2 + l / nb * (i + .5), y - .04, z + .06, 0, 40): o.c(0, -.05, -.06, .075, .18, NOIR, .095, 10, "z").c(0, -.05, .121, .082, .008, coul[i % len(coul)], n=10, axe="z", brille=True)


# --- Accessoires d'atelier, de bureau et de détente
def outils_mur(o, l=1.8, g=2):
    """Le mur d'outils des techniciens."""
    o.b(0, .72, MUR + .015, l, .92, .03, "39465e", .006); [o.b(-l / 2 + .10 + i * .2, .76, MUR + .031, .012, .84, .002, "4c5b78", 0) for i in range(int(l / .2))]; al = random.Random(g); u = MUR + .05
    for i in range(int(l / .26)):
        x = -l / 2 + .18 + i * .26; c = [ROUGE, OR, "2f6fd6", ORANGE][i % 4]
        [lambda: o.b(x, 1.30, u, .035, .26, .02, ACIER, 0).b(x, 1.18, u, .05, .14, .03, c, 0), lambda: o.b(x, 1.18, u, .03, .30, .02, CHENE, 0).b(x, 1.44, u, .15, .06, .04, ANTHRA, 0), lambda: (o.arc(x, 0, 0, 0, .001, .001, 0, 360, c, 3), o.b(x, 1.16, u, .05, .34, .02, ACIER, 0, rz=8), o.b(x, 1.16, u, .05, .20, .03, c, 0, rz=8)), lambda: o.b(x - .02, 1.20, u, .16, .10, .05, c, .01).b(x + .03, 1.12, u, .05, .12, .04, NOIR, 0)][i % 4]()
        o.b(x, .84, u, .16, .12, .06, [ANTHRA, c][i % 2], 0)


def bobines_mur(o, nb=4, y=1.25):
    """Des câbles enroulés, accrochés au mur."""
    for i in range(nb):
        x = (i - (nb - 1) / 2) * .40; c = [ORANGE, "2f6fd6", NOIR, "43a05f", ROUGE][i % 5]; o.b(x, y + .13, MUR + .04, .04, .05, .08, ACIER, 0)
        for k in range(2): o.tige([(x + math.cos(a) * (.13 - k * .02), y + math.sin(a) * (.15 - k * .02), MUR + .03 + k * .03) for a in [i2 * math.tau / 10 for i2 in range(11)]], .016, ton(c, .12 * k), 4)


def armoire_elec(o): o.b(0, 0, 0, .72, 1.55, .36, "c9d0d8", .015).b(0, .08, .181, .64, 1.38, .008, "dfe4ea", 0).b(.24, .74, .19, .03, .16, .02, NOIR, 0).prisme([(-.10, 1.02), (.10, 1.02), (0, 1.20)], .186, .192, OR, "z").b(0, 1.055, .193, .02, .08, .002, NOIR, 0); [o.b(-.20 + i * .10, .30, .19, .05, .05, .01, ["43d17e", ORANGE, "43d17e"][i], 0, brille=True) for i in range(3)]
def etabli(o, l=1.3): o.b(0, .74, 0, l, .06, .56, CHENE, .01).b(0, 0, 0, l - .1, .74, .48, MARINE, .01); [o.b(-l / 2 + .25 + (i % 3) * (l - .3) / 3, .10 + (i // 3) * .30, .245, (l - .3) / 3 - .04, .26, .01, ["2f6fd6", "2a5fc0"][i % 2], 0) for i in range(6)]; o.b(-l * .28, .80, 0, .22, .14, .16, ROUGE, .01).b(.10, .80, .05, .30, .03, .20, ANTHRA, 0).c(l * .32, .80, 0, .07, .16, ACIER, n=12)
def fut(o, col="2f6fd6", x=0, z=0): o.c(x, 0, z, .20, .62, col, n=16).c(x, .62, z, .185, .012, ton(col, -.25), n=16); [o.c(x, y, z, .208, .025, ton(col, -.15), n=16) for y in (.18, .40)]; o.c(x + .08, .63, z, .03, .03, ACIER, n=8)
def cartons(o, nb=5, g=1):
    al = random.Random(g); y = [0, 0, 0]
    for i in range(nb): c = i % 3 if i < 3 else (0 if i < 5 else 1); h = al.uniform(.26, .36); w = .44; o.b((c - 1) * .47 + al.uniform(-.02, .02), y[c], al.uniform(-.04, .04), w, h, .40, ["c99a62", "b98752", "d8ae78"][i % 3], 0, ry=al.uniform(-7, 7)).b((c - 1) * .47, y[c] + h, 0, .07, .004, .40, "e6cfa6", 0); y[c] += h
def diable(o): o.b(0, .04, .14, .46, .03, .30, ANTHRA, 0); [o.b(a * .18, .04, 0, .035, 1.15, .035, ORANGE, 0) for a in (-1, 1)]; [o.b(0, .35 + i * .30, 0, .36, .03, .03, ORANGE, 0) for i in range(3)]; [o.c(a * .25 - .03, .12, -.06, .12, .06, "1b1d22", n=12, axe="x") for a in (-1, 1)]; o.b(0, .07, .15, .38, .30, .28, "c99a62", 0).b(0, .37, .14, .34, .24, .26, "d8ae78", 0)
def transpalette(o, plein=True):
    [o.b(.18, .05, a * .16, 1.05, .06, .15, ORANGE, 0) for a in (-1, 1)]; o.b(-.42, .05, 0, .20, .30, .46, ORANGE, .02).tige([(-.46, .34, 0), (-.72, 1.02, 0)], .022, NOIR, 6).b(-.73, 1.0, 0, .05, .10, .26, NOIR, 0)
    if plein: [o.b(.20, .12, -.28 + i * .28, .95, .03, .12, BOIS, 0) for i in range(3)]; [o.b(-.06 + (i % 2) * .50, .15 + (i // 4) * .24, -.20 + ((i // 2) % 2) * .40, .46, .23, .36, [BLANC, "ebe6d8"][i % 2], 0).b(-.06 + (i % 2) * .50, .15 + (i // 4) * .24, -.20 + ((i // 2) % 2) * .40, .06, .235, .365, ORANGE, 0) for i in range(8)]
def cone(o): o.b(0, 0, 0, .30, .03, .30, "e8590c", 0).c(0, .03, 0, .11, .42, "ff7a1a", .03, 12).c(0, .17, 0, .088, .09, BLANC, .066, 12)
def ventilateur(o): o.c(0, 0, 0, .18, .03, NOIR, n=14).c(0, .03, 0, .018, .95, ACIER, n=6).c(0, 1.05, -.03, .24, .06, ANTHRA, n=20, axe="z").c(0, 1.05, .035, .20, .01, BRUME, n=20, axe="z"); [o.b(math.cos(a) * .09, 1.05 + math.sin(a) * .09 - .03, .05, .16, .06, .008, "8fb4d8", 0, rz=math.degrees(a)) for a in (.3, 2.4, 4.5)]
def baby(o):
    """Le baby-foot de la salle de pause."""
    o.b(0, .52, 0, 1.25, .24, .72, "3a5f9e", .015).b(0, .765, 0, 1.12, .004, .60, "3fae5a", 0).b(0, .77, 0, .012, .003, .60, BLANC, 0); [o.b(a * .54, 0, b * .28, .09, .52, .09, NOIR, 0) for a in (-1, 1) for b in (-1, 1)]
    for i in range(6): x = -.46 + i * .184; o.tige([(x, .84, -.56), (x, .84, .56)], .010, ACIER, 5).c(x, .84, .46 if i % 2 else -.62, .022, .14, NOIR, n=7, axe="z"); [o.b(x, .775, z, .04, .10, .035, ROUGE if i % 2 else BLANC, 0) for z in ((-.18, 0, .18) if i not in (0, 5) else (0,))]
def arcade(o, col="7a45c8"): o.prisme([(-.32, 0), (.30, 0), (.30, .72), (.42, .80), (.42, .88), (.12, .98), (.02, 1.36), (.20, 1.42), (.20, 1.62), (-.32, 1.62)], -.30, .30, col, "x", .01).b(0, 1.0, .10, .48, .34, .02, "0f2a5a", 0, rx=-14, brille=True).b(-.06, 1.16, .072, .12, .10, .02, OR, 0, rx=-14, brille=True).b(.12, 1.08, .092, .10, .08, .02, ROUGE, 0, rx=-14, brille=True).b(0, 1.44, .206, .52, .15, .008, OR, 0, brille=True).c(-.12, .89, .30, .012, .08, NOIR, n=6).s_(-.12, .98, .30, .03, .03, .03, ROUGE, 8, 5); [o.c(.04 + i * .08, .89, .30, .022, .015, [ROUGE, OR, "43d17e"][i], n=8) for i in range(3)]
def liege(o, x, y, l=1.0, h=.62, g=3): o.b(x, y, MUR + .015, l, h, .03, CHENE, 0).b(x, y + .03, MUR + .031, l - .06, h - .06, .004, "c98f5c", 0); al = random.Random(g); [o.b(x - l * .36 + (i % 4) * l * .24, y + .08 + (i // 4) * h * .44, MUR + .037, al.uniform(.12, .18), al.uniform(.14, .20), .003, al.choice(["fff3b0", BLANC, "ffd0c0", "cfe6ff", "d8f0c8"]), 0, rz=al.uniform(-6, 6)) for i in range(8)]
def grande_plante(o, h=2.0, pot=BLANC, g=1): o.c(0, 0, 0, .20, .46, pot, .25, 16).c(0, .44, 0, .23, .02, "4a3424", n=16).tige([(0, .44, 0), (.03, .95, .02), (-.02, 1.25, 0)], .028, "8a6a48", 6); feuillage(o, 0, .95, 0, h - .95, .62, 13, g, .12, "3f8f55"); feuillage(o, 0, .44, 0, .5, .34, 6, g + 3, .08, "5aa35f", 3)
def paravent(o, col=SARCELLE): [o.b(-.48 + i * .48, .04, .10 * (-1) ** i, .50, 1.50, .035, [col, ton(col, .18), col][i], .006, ry=(-1) ** i * 22) for i in range(3)]
def miroir_pied(o, bois="c99a3a"): o.b(0, .06, 0, .56, 1.45, .05, bois, .02, rx=-6).b(0, .12, .028, .46, 1.32, .006, "cfe6f2", 0, rx=-6).b(.08, .50, .018, .06, .80, .006, "eaf6fc", 0, rx=-6, rz=-12); [o.b(a * .22, 0, -.10, .05, .06, .40, bois, 0) for a in (-1, 1)]
def chaussures(o): o.b(0, 0, 0, .90, .04, .32, CHENE, 0).b(0, .30, 0, .90, .03, .32, CHENE, 0).b(0, .58, 0, .90, .03, .32, CHENE, 0); [o.b(a * .45, 0, 0, .03, .60, .32, ton(CHENE, -.15), 0) for a in (-1, 1)]; [o.b(-.34 + i * .17, y, .02, .055, .07, .20, [NOIR, ROUGE, "7a4427", BLANC, MARINE][(i + int(y * 9)) % 5], .012) for y in (.04, .33) for i in range(5)]
def bras_lampe(o, x, y): o.b(x, y, MUR + .03, .06, .14, .06, OR, 0).s_(x, y + .10, MUR + .14, .07, .07, .07, "fff1c8", 12, 8, True)
def extincteur(o, x): o.c(x, .28, .19, .055, .34, ROUGE, n=10).c(x, .62, .19, .055, .05, ton(ROUGE, -.1), .02, 10).b(x, .70, MUR + .01, .16, .16, .012, ROUGE, 0)
def horloge(o, x, y, r=.20, c=NOIR): o.c(x, y, MUR, r, .04, c, n=22, axe="z").c(x, y, MUR + .04, r * .86, .006, "fbfaf6", n=22, axe="z").b(x, y, MUR + .048, r * .09, r * .62, .004, NUIT, 0).b(x + r * .22, y - r * .04, MUR + .048, r * .46, r * .10, .004, NUIT, 0)
def banderole(o, x, y, l, h, t, fond, col=BLANC): o.b(x, y, MUR + .012, l, h, .024, fond, 0).texte(x, y + h * .26, MUR + .026, t, h * .48, col, POLICE, larg=l * .9)
def aquarium(o, l=1.2): o.b(0, 0, 0, l, .58, .40, NUIT, .01).b(0, .58, 0, l - .02, .46, .38, "4fb7dc", 0, brille=True).b(0, 1.04, 0, l, .05, .40, NUIT, .01).b(0, .58, .192, l - .06, .05, .004, "e6cf9a", 0, brille=True); al = random.Random(3); [o.s_(al.uniform(-l * .4, l * .4), al.uniform(.70, .96), .194, .045, .025, .006, al.choice([ORANGE, OR, ROUGE]), 8, 5, True) for _ in range(6)]; [o.b(-l * .36 + i * l * .18, .62, .194, .02, .10 + .05 * (i % 3), .004, "3f9a55", 0, brille=True) for i in range(5)]
def colonne_led(o, h=2.0, col=CIEL): o.b(0, 0, 0, .26, h, .26, NUIT, .015); [o.b(0, .12, .131, .05, h - .24, .004, col, 0, brille=True), o.b(.131, .12, 0, .004, h - .24, .05, col, 0, brille=True)]


# ---------------------------------------------------------------- Le décor des salles (coordonnées de la salle, en mètres)
class Salle:
    def __init__(s, o): s.o = o; o.solides = []
    def p(s, f, x, z, ry=0, solide=None, y=0, **kw):
        """Pose un accessoire au sol ; solide = (largeur, profondeur) que les gens contournent."""
        with s.o.en(x, y, z, ry, k=K): f(s.o, **kw)
        if solide: a, b = solide if ry % 180 == 0 else solide[::-1]; s.o.solides.append([round(x - a / 2, 2), round(z - b / 2, 2), a, b])
        return s
    def nord(s, x, f, *a, **kw):
        with s.o.en(x, 0, 0, 0, k=K): f(s.o, *a, **kw)
        return s
    def ouest(s, z, f, *a, **kw):
        with s.o.en(0, 0, z, 90, k=K): f(s.o, *a, **kw)
        return s
    def sol(s, pts, col, y=.012, brille=False): plat(s.o, pts, y, col, brille); return s


def deco_accueil(s, n):
    W = [0, TERRE_, BLANC, BLANC, MARINE][n]
    for i, (x, z) in enumerate(((.7, 5.9), (14.25, 3.2))): s.p(plante if n < 4 else grande_plante, x, z, i * 70, (.6, .6), h=[0, 1.1, 1.5, 1.8, 2.0][n], pot=W, g=i + 2)
    for z, a, g in ((6.4, "une", 0), (8.6, "globe", 1), (14.4, "micro", 1)): s.ouest(z, cadre, 0, .85, .66, .86, a, CHENE if n < 3 else NOIR, g)
    s.p(poubelle, 1.0, 15.2)
    if n > 1: s.p(table_basse, 3.9, 11.1, 0, (1.1, .7), g=1, col=CHENE if n < 4 else BLANC).p(table_basse, 11.1, 11.1, 0, (1.1, .7), g=4, col=CHENE if n < 4 else BLANC); s.p(potelets, 7.5, 8.0, 0, None, nb=3, pas=.8, corde=ROUGE if n < 4 else ORANGE); s.p(presentoir, 2.35, 15.3, 180, (1.1, .5))
    if n > 2: s.p(globe, 7.5, 10.6, 0, (1.5, 1.5), n=n); s.p(lampadaire, .5, 14.5, 0, (.4, .4), genre=1, col=NOIR); s.p(lampadaire, 14.4, 11.1, 180, (.4, .4), genre=1, col=NOIR); s.p(affiche_pied, 5.2, 14.9, 20, (.7, .4), t="BIENVENUE")
    if n > 3: s.p(bac, 9.6, 15.1, 0, (1.6, .45), l=1.3, pot=BLANC, g=5, filet=ORANGE).p(aquarium, 14.55, 6.3, -90, (1.5, .5)); s.p(colonne_led, 3.35, 3.8, 0, (.35, .35), h=1.95, col=ORANGE).p(colonne_led, 11.65, 3.8, 0, (.35, .35), h=1.95, col=ORANGE)


TERRE_ = "b9694a"


def deco_redaction(s, n):
    s.nord(2.3, fenetre, 0, l=1.4, store=.3).nord(10.9, fenetre, 0, l=1.4, store=.45).p(plante, .95, 1.0, 0, (.5, .5), h=[0, 1.2, 1.5, 1.8, 1.9][n], pot=[0, TERRE_, BLANC, ANTHRA, MARINE][n]); s.p(poubelle, 13.1, 5.0).p(poubelle, 9.7, 3.9); s.ouest(1.9, cadre, 0, .85, .62, .84, "une", NOIR, 1)
    if n > 1: s.nord(9.2, cadre, 0, .82, .62, .84, "globe", NOIR, 0); s.p(buffet, 12.7, .55, 0, (1.7, .6), l=1.35, g=2); s.p(portemanteau, 16.3, 7.6, 0, (.4, .4)); s.p(fontaine, 16.45, 1.0, -90, (.45, .45))
    if n > 2: s.nord(4.3, neon, 0, 1.22, "INFO", .22, "ff5a3c"); s.p(lampadaire, 1.0, 7.2, 0, (.3, .3), genre=2); s.p(presentoir, 7.4, 8.2, 180, (1.1, .5)); s.p(sansevieria, 9.7, 5.35, 0, None, y=0, g=2)
    if n > 3: s.nord(2.3, neon, 0, 1.74, "EN DIRECT DU MONDE", .12, CIEL, larg=1.5); s.p(grande_plante, 16.2, 5.6, 0, (.6, .6), h=2.0, pot=BLANC, g=6).p(bac, 10.4, 8.1, 0, (1.6, .45), pot=ANTHRA, g=2, filet=CIEL).p(lampadaire, 12.9, 6.7, 160, (.4, .4), genre=1); s.p(affiche_pied, 1.0, 5.4 + .3, 60, (.5, .6), col="2f6fd6", t="LA UNE")


def tournage(s, n, x0, x1, cams, teinte):
    """Ce qui traîne dans un vrai studio : câbles, malles, touret, escabeau, micros, retours."""
    cam = cams[0][0]
    for x, z in cams:                                      # la marque au sol de chaque caméra
        for a in (45, -45): s.sol(rect(x, z, .95, .075, a), "ffe08a", .014 if a > 0 else .016)
    cable(s.o, [(x0 + .6, 8.6), (x0 + 2.2, 8.1), (cam - 1.6, 9.0), (cam - .2, 8.3)], NOIR, .028); cable(s.o, [(x0 + .6, 8.7), (x0 + 1.6, 9.3), (cam + 1.0, 9.35), (cam + 2.6, 8.6)], "2b3040", .024)
    s.p(malle, x0 + .75, 8.5, 90, (1.1, .7)); s.p(touret, x0 + .8, 7.2, 20, (.5, .6), col=teinte)
    if n > 1: s.p(escabeau, x0 + .9, 5.4, 90, (.8, .6)); s.p(retour, x1 - 1.0, 6.2, -120, (.7, .7)); s.ouest(6.4, mousse, 0, .55, 6 if n < 4 else 9, 3); cable(s.o, [(x1 - 1.0, 6.4), (x1 - 2.4, 7.4), (cam + 2.4, 8.2)], ORANGE, .022)
    if n > 2: s.p(malle, x0 + .75, 8.5, 90, None, y=.66, l=.6, h=.34, p=.42, col=MARINE); s.p(perche, x1 - 1.6, 4.6, 0, (.6, .6)); s.p(fauteuil_real, x1 - 1.0, 8.4, -110, (.6, .6), col=ORANGE)
    if n > 3: s.p(rouleaux, x0 + .7, 3.9 if x0 > 0 else 4.1, 90, (.9, .5)); s.p(fauteuil_real, x1 - 2.0, 8.9, -160, (.6, .6), col="2f6fd6"); s.p(prompteur, cam + .75, 7.0, 180, None)


def deco_studio(s, n):
    tournage(s, n, 0, 20, ((9.6, 7.9), (7.2, 7.5), (12.0, 7.5), (2.6, 6.2), (16.7, 6.6)), ORANGE); s.ouest(11.4, cadre, 0, .85, .66, .86, "micro", NOIR, 0)
    if n > 1: s.p(softbox, 19.0, 5.0, 0, (.7, .7), rot=-140)
    if n > 2:
        with s.o.en(9.6, 0, .32, 0, k=K): poutre(s.o, 7.4, 2.12, 7, ("fff1c4", "cfe2ff"))
        s.p(plante, 5.1, .9, 0, (.5, .5), h=1.6, pot=BLANC, g=2).p(plante, 14.1, .9, 0, (.5, .5), h=1.6, pot=BLANC, g=5)
    if n > 3: s.p(colonne_led, .45, 2.9, 0, (.35, .35), h=1.9, col=CIEL).p(softbox, .95, 5.4 + 1.0, 0, (.7, .7), rot=140, h=1.7)


def deco_emissions(s, n):
    tournage(s, n, 0, 15, ((7.6, 8.1), (5.0, 7.6), (10.2, 7.6)), LILAS); s.p(plante, 1.0, 1.0, 0, (.5, .5), h=[0, 1.2, 1.5, 1.8, 2.0][n], pot=[0, TERRE_, BLANC, "4c4090", BLANC][n], g=3); s.p(plante, 13.9, 1.0, 0, (.5, .5), h=[0, 1.2, 1.5, 1.8, 2.0][n], pot=[0, TERRE_, BLANC, "4c4090", BLANC][n], g=6)
    if n > 1: s.nord(13.1, cadre, 0, .85, .62, .84, "etoile", NOIR, 0); s.p(table_basse, 13.6, 3.0, 0, (.8, .8), ronde=True, l=.62, col=BLANC)
    if n > 2:
        with s.o.en(7.6, 0, .32, 0, k=K): poutre(s.o, 6.6, 2.12, 6, ("e6d2ff", "fff1c4"))
        s.p(lampadaire, 1.3, 2.9, 0, (.3, .3), genre=2, abat="ffd9b0")
    if n > 3: s.p(colonne_led, 2.3, .55, 0, (.35, .35), h=1.9, col="c9a3ff").p(colonne_led, 12.8, .55, 0, (.35, .35), h=1.9, col="c9a3ff")


def deco_quiz(s, n):
    tournage(s, n, 0, 15, ((7.4, 8.1), (4.8, 7.6), (10.0, 7.6)), "ff5d8f"); s.p(plante, 13.9, 1.0, 0, (.5, .5), h=[0, 1.1, 1.4, 1.7, 1.9][n], pot=[0, TERRE_, BLANC, "ffd23f", BLANC][n], g=3)
    for i, (x, h, c) in enumerate(((12.0, .5, "ff5d8f"), (12.75, .75, "ffd23f"), (13.5, .35, CIEL))[: max(1, n - 1)]):          # des cubes de couleur
        with s.o.en(x, 0, 2.5 + .3 * (i % 2), i * 14, k=K): s.o.b(0, 0, 0, .52, h, .52, c, .02); coupe_or(s.o, 0, h, 0, 1.3) if n > 1 else None
        s.o.solides.append([x - .35, 2.2 + .3 * (i % 2), .7, .7])
    if n > 2:
        with s.o.en(7.4, 0, .32, 0, k=K): poutre(s.o, 6.6, 2.12, 6, ("ffd23f", "ff9dbf", "9fe8ff"))
    if n > 3: s.p(colonne_led, .5, .6, 0, (.35, .35), h=1.9, col="ff5d8f").p(colonne_led, 12.6, .55, 0, (.35, .35), h=1.9, col="ffd23f"); s.p(affiche_pied, 1.0, 10.4 - .4, 70, (.5, .7), col="ff5d8f", t="GAGNEZ !")


def deco_loges(s, n):
    s.ouest(1.4, cadre, 0, .90, .56, .72, "etoile", OR if n > 2 else NOIR, 0); s.p(poubelle, 8.4, .6); s.p(sansevieria if n < 3 else plante, 10.2, 5.9 if n < 3 else 5.7, 0, (.5, .5))
    if n > 1: s.p(miroir_pied, 9.9, 3.3, -60, (.5, .8)); s.p(chaussures, 8.2, 6.2, 180, (1.1, .45)); s.p(fauteuil_real, 2.3, 5.6, 150, (.6, .6), col=CORAIL)
    if n > 2: s.p(paravent, 2.35, 6.35, 0, (1.8, .4), col="a5566f"); [s.nord(x, bras_lampe, 0, 1.45) for x in (.55, 3.1, 5.7, 8.3)]; s.p(lampadaire, 7.1, 5.9, 0, (.3, .3), genre=0, abat="ffe0c0")
    if n > 3: s.ouest(4.5, neon, 0, 1.45, "STAR", .20, "ff8fb0", "3a2230"); s.p(bac, 9.0, 6.3, 0, None, l=.6, h=.5, pot="c99a3a", g=3)


def deco_regie(s, n):
    s.p(poubelle, 8.4, 5.5); s.ouest(1.5, cadre, 0, .85, .56, .72, "micro", NOIR, 1); s.p(sansevieria, 8.4, 8.0, 0, None, g=1)
    if n > 1: s.ouest(4.6, neon, 0, 1.45, "ON AIR", .17, "ff4a3a"); s.p(baie, .55, 2.2, 90, (.7, .8), n=n); [s.ouest(z, horloge, 0, 1.75, .13) for z in (6.0, 6.55)]
    if n > 2: s.p(baie, .55, 3.05, 90, (.7, .8), n=n); s.p(plante, 8.4, 1.1, 0, (.5, .5), h=1.6, pot=ANTHRA, g=4); cable(s.o, [(.9, 2.4), (1.4, 3.0), (1.6, 3.6)], ORANGE, .02)
    if n > 3: s.p(colonne_led, 8.55, .55, 0, None, h=1.95, col=CIEL).p(lampadaire, 8.3, 6.9, 0, None, genre=0, abat="cfe2ff")


def baie(o, n=2):
    """Une baie de matériel, pleine de voyants."""
    o.b(0, 0, 0, .56, 1.60, .56, NOIR, .012); al = random.Random(5)
    for i in range(10): o.b(0, .10 + i * .145, .282, .48, .125, .012, ["2b3345", "39465e"][i % 2], 0); [o.b(-.18 + q * .07, .145 + i * .145, .290, .03, .022, .004, al.choice(["43d17e", CIEL, ORANGE, "43d17e", ROUGE]), 0, brille=True) for q in range(4)]; o.b(.15, .135 + i * .145, .290, .10, .045, .004, "1d4f8f" if i % 3 else "0f8f6a", 0, brille=True)


def deco_montage(s, n):
    s.ouest(2.4, cadre, 0, .82, .86, .62, "film", NOIR, 0); s.p(poubelle, 8.9, 5.4); s.p(sansevieria, .6, 7.4, 0, None, g=4)
    if n > 1: s.ouest(4.4, cadre, 0, .82, .60, .84, "formes", NOIR, 3); s.p(buffet, .55, 6.0, 90, (1.7, .55), l=1.3, objets="coupes" if n > 2 else "livres", g=3, col="4a5364"); s.p(plante, 12.3, 7.6, 0, (.5, .5), h=1.6, pot=ANTHRA, g=4)
    if n > 2: s.nord(9.4, neon, 0, 1.72, "ACTION", .13, "b99bff"); s.p(lampadaire, 12.4, 4.2, 180, (.3, .3), genre=0, abat="e6dcff"); s.p(malle, 9.6, 8.1, 0, (.9, .6)); clap_pos(s, 9.6, 8.1)
    if n > 3: s.ouest(7.6, neon, 0, 1.30, "MONTAGE", .15, CIEL, larg=.95); s.p(fauteuil_real, 11.0, 6.6, -150, (.6, .6), col=LILAS).p(grande_plante, .8, 8.0 - .1, 0, (.5, .5), h=1.9, pot=BLANC, g=3); [s.nord(x, ecran_mur, 0, 1.32, .62, .38, "3a2a7a", NOIR, MUR, True, i) for i, x in enumerate((3.1, 5.9))]
def clap_pos(s, x, z):
    with s.o.en(x, 0, z, 0, k=K): clap(s.o, .05, .56, 0, 160)


def deco_archives(s, n):
    s.p(cartons, 1.9, 8.2, 0, (1.7, .6), nb=[0, 3, 4, 5, 5][n], g=2); s.p(plante, 9.3, .9, 0, (.5, .5), h=[0, 1.1, 1.4, 1.7, 1.9][n], pot=[0, TERRE_, SAUGE, BLANC, ANTHRA][n], g=2); s.p(poubelle, 7.3, 5.3)
    if n > 1: s.p(escabeau, 9.1, 2.4, -70, (.6, .7), h=1.4, col=CHENE); s.nord(8.95, cadre, 0, 1.05, .40, .54, "globe", CHENE, 0); s.p(chariot, 2.2, 6.4, 90, (1.0, .6), n=n)
    if n > 2: s.p(lampadaire, 9.4, 6.6, 180, (.3, .3), genre=2); s.p(buffet, 5.6, 8.35, 180, (1.9, .5), l=1.5, objets="livres", g=5)
    if n > 3: s.ouest(5.0, neon, 0, 1.78, "MEMOIRE", .13, "7fe3b0", larg=.9); s.p(globe_bureau, 9.3, 4.2 - .8, 0, None); s.p(bac, 5.8, 6.6, 0, (1.6, .45), pot=SAUGE, g=4)
def chariot(o, n=2): [o.b(0, y, 0, .80, .03, .44, ACIER, 0) for y in (.14, .56)]; [o.b(a * .38, .06, b * .20, .03, .80, .03, ANTHRA, 0) for a in (-1, 1) for b in (-1, 1)]; [o.c(a * .36, .03, b * .19 - .015, .035, .03, NOIR, n=8, axe="z") for a in (-1, 1) for b in (-1, 1)]; [o.b(-.28 + i * .14, y, 0, .10, .24, .32, [MARINE, ORANGE, SAUGE, ROUGE, OR][(i + j) % 5], 0) for j, y in enumerate((.17, .59)) for i in range(5)]
def globe_bureau(o): o.c(0, 0, 0, .15, .03, CHENE, n=14).c(0, .03, 0, .02, .60, CHENE, n=6).s_(0, .82, 0, .21, .21, .21, "3f8fd0", 16, 10).s_(.10, .90, .10, .12, .10, .12, "6fbf73", 8, 6).s_(-.08, .74, .13, .10, .12, .08, "6fbf73", 8, 6)


def deco_technique(s, n):
    s.ouest(2.6, outils_mur, l=[0, 1.1, 1.5, 1.9, 2.3][n]); s.p(armoire_elec, 11.6, .52, 0, (.9, .5)); s.p(poubelle, 10.5, 5.2, 0, None, col=ORANGE); s.p(fut, .8, 7.6, 0, (.5, .5), col="2f6fd6")
    if n > 1: s.ouest(5.3, bobines_mur, 4); s.p(escabeau, 12.2, 3.0, -90, (.8, .6), h=1.5); s.p(cartons, 3.2, 8.2, 0, (1.7, .6), nb=4, g=4); s.p(fut, 1.4, 8.0, 0, None, col=ORANGE)
    if n > 2: s.p(etabli, 7.0, 8.1, 180, (1.7, .8), l=1.3); s.p(ventilateur, 12.2, 5.0, -60, (.45, .45)); s.p(malle, 4.2, 3.0, 0, (1.0, .6), col=ORANGE); s.nord(10.6, neon, 0, 1.72, "TECHNIQUE", .13, "7fe3ff", larg=.95)
    if n > 3: s.p(malle, 4.2, 3.0, 0, None, y=.66, l=.6, h=.34, p=.42, col=MARINE); s.p(plante, 12.3, 7.4, 0, (.5, .5), h=1.5, pot=ORANGE, g=7); s.p(retour, .9, 4.4 + 2.0, 90, (.6, .6)); s.p(colonne_led, 8.2, .5, 0, None, h=1.8, col=CIEL)


def deco_reunion(s, n):
    s.nord(1.3, fenetre, 0, l=1.2, store=.3, rideau=None if n < 3 else "8a96ad").nord(6.9, fenetre, 0, l=1.2, store=.3, rideau=None if n < 3 else "8a96ad"); s.p(plante, .8, 7.8, 0, (.5, .5), h=[0, 1.2, 1.5, 1.8, 2.0][n], pot=[0, TERRE_, BLANC, MARINE, BLANC][n]); s.p(poubelle, 11.2, 3.3)
    if n > 1: s.p(buffet, .55, 3.9, 90, (2.0, .55), l=1.6, objets="cafe", g=3); s.ouest(1.6, cadre, 0, .85, .62, .84, "formes", NOIR, 1); s.p(sansevieria, 11.3, .8, 0, None, pot=BLANC)
    if n > 2: s.ouest(6.0, cadre, 0, .82, 1.0, .72, "ville", CHENE, 0); s.p(lampadaire, 7.6, 1.6, 0, (.3, .3), genre=1); s.p(buffet, 3.4, 8.35, 180, (1.9, .5), l=1.5, objets="coupes", g=5, col=MARINE, porte="2a4a86")
    if n > 3: s.p(grande_plante, 7.5, 7.0, 0, (.6, .6), h=2.0, g=8).p(affiche_pied, 7.6, 3.4, 70, None, t="SPONSORS"); s.ouest(3.9, neon, 0, 1.55, "IDEES", .18, OR)


def deco_stockage(s, n):
    s.p(cartons, 6.4, 3.9, 0, None, nb=[0, 3, 5, 5, 5][n], g=1) if n < 3 else s.p(diable, 6.2, 3.6, 30, (.6, .6)); s.ouest(3.2, extincteur, 0)
    if n > 1: s.p(diable, 8.45, 2.3, -90, None) if n < 3 else s.p(cartons, 8.3, 2.6, 90, None, nb=5, g=2); s.p(cone, 2.9, 4.1)
    if n > 2: s.ouest(2.0, bobines_mur, 3); s.p(fut, .6, 4.3, 0, None, col=ORANGE); s.p(escabeau, 3.0, 2.2, 0, None, h=1.2)
    if n > 3: s.p(transpalette, 5.6, 2.3, 0, None); s.p(tri, 3.0, 4.3, 180, None)


def deco_pause(s, n):
    s.p(tri, 7.85, 3.2, 0, None) if n < 3 else s.p(tri, 8.15, 2.35 - .2, 0, None); s.ouest(3.4, liege, 0, .82); s.p(plante, .85, 8.3, 0, (.5, .5), h=[0, 1.1, 1.4, 1.7, 1.9][n], pot=[0, TERRE_, SAUGE, BLANC, CORAIL][n], g=2)
    if n > 1: s.ouest(7.6, cadre, 0, .85, .62, .84, "formes", CHENE, 2); s.p(plante, 10.45, 6.7, 0, (.5, .5), h=1.4, pot=BLANC, g=5); s.nord(9.3, horloge, 0, 1.78, .16) if n < 3 else None
    if n > 2: s.p(baby, 8.7, 5.0, 0, (1.6, 1.0)); s.ouest(1.9, fenetre, 0, l=1.0, store=.3); s.p(lampadaire, 7.4, 8.2, 0, (.3, .3), genre=1, col=NOIR)
    if n > 3: s.p(arcade, 10.35, 4.75, 0, (.8, .7)).p(bac, 3.95, 5.55, 0, None, l=.5, h=.5, pot=BLANC, g=2); s.ouest(5.6, neon, 0, 1.76, "CAFE", .16, "ffb347")


def deco_imprimerie(s, n):
    for x, z, l, p in ((13.35, 6.0, .10, 11.4), (15.75, 11.0, .10, 7.2)): s.sol(rect(x, z, l, p), OR)
    i = 0
    while i < 9: s.sol(rect(13.6 + i * .26, 4.25, .12, .34, 30), OR); s.sol(rect(13.6 + i * .26, 6.95, .12, .34, 30), OR); i += 1
    for x, z in ((14.7, 9.7),): s.sol(arrondi(x, z - 1.1, 1.9, 1.7, .1), "d9c06a", .011).sol(arrondi(x, z - 1.1, 1.7, 1.5, .08), "aeb3b5", .013)
    for k, (x, c) in enumerate(((14.0, CIEL), (14.65, "e0457b"), (15.3, OR), (14.35, NOIR))): s.p(fut, x, .75 if k < 3 else 1.35, 0, (.5, .5), col=c)          # les encres
    s.ouest(2.5, cadre, 0, .85, .66, .86, "une", NOIR, 0); s.p(cone, 13.1, 3.9).p(cone, 13.1, 7.3)
    if n > 1: s.p(transpalette, 14.8, 11.7, 90, (.6, 1.4)); s.nord(6.1, banderole, 0, 1.36, 1.9, .34, "IMPRIMERIE", MARINE); s.p(armoire_elec, 5.3, .5, 0, (.9, .5)); s.p(poubelle, 12.0, 11.4, 0, None, col=ORANGE)
    if n > 2: s.ouest(13.6, bobines_mur, 3); s.p(diable, 12.6, 13.0, 150, (.6, .6)); s.p(ventilateur, .7, 2.0, 60, (.45, .45)); s.p(retour, 4.6, 10.9, 160, (.7, .6)); s.nord(10.2, neon, 0, 1.45, "EDITION DU JOUR", .16, "ffb347", larg=1.7)
    if n > 3: s.p(transpalette, 12.7, 12.0 + .2, 40, None); s.p(plante, 15.3, 2.6, 0, None, h=1.5, pot=ORANGE, g=2); [s.p(colonne_led, x, .45, 0, None, h=1.8, col=ORANGE) for x in (13.2,)]; s.ouest(5.9, banderole, 0, 1.40, 1.5, .30, "ZERO RETARD", ORANGE)


DECOS = {k[5:]: f for k, f in list(globals().items()) if k.startswith("deco_")}


def deco(cle):
    def f(o, n):
        with o.en(k=1 / K): DECOS[cle](Salle(o), n)
    return f
