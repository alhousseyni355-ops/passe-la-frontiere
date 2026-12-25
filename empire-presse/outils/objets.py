#!/usr/bin/env python3
"""Tous les objets 3D du jeu, faits dans Blender (python du module bpy). Chaque meuble a 4 niveaux.
  python objets.py export            -> ../assets/3d/objets.bin
  python objets.py vignettes i n     -> vignettes/*.png (partie i sur n), à ranger ensuite avec images.py
  python objets.py planche f.png a b -> image de contrôle"""
import json, math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode = True
import bpy
from atelier import Objet, hexa, ton, triangles
from mathutils import Vector
from ville import VILLE
from decor import DECOR, SALLES
from salles import TAPIS, DECOS, deco
from nouveaux import NOUVEAUX, FIXES5, fond, estrade
from reperes import reperes

ICI = os.path.dirname(os.path.abspath(__file__))
MARINE, NUIT, ORANGE, BLANC, CREME = "1f3a6d", "1a2233", "ff7a1a", "f4f3ee", "ebe2d0"
BOIS, CHENE, ACAJOU, NOIR, GRIS, ACIER = "b57f4e", "d3a870", "7a4427", "22252d", "8d95a3", "c3c9d2"
VERT, TERRE, ROUGE, OR, CIEL = "4c9a55", "c9703f", "d7352f", "ffc42e", "5fb8ff"

# ---------------------------------------------------------------- Petits objets
def ecran(o, x, y, z, l=.56, h=.34, ry=0, fond="1d4f8f", graine=0, pied=True, cadre=NOIR, ep=.03):
    with o.en(x, y, z, ry):
        if pied: o.b(0, 0, -.02, .20, .014, .15, cadre, .004).b(0, .01, -.035, .045, .13, .02, cadre, .004)
        b = .10 if pied else 0
        o.b(0, b, 0, l, h, ep, cadre, .008).b(0, b + .012, ep / 2, l - .024, h - .024, .006, fond, 0, brille=True)
        al = random.Random(graine); z1 = ep / 2 + .004; w, k = l - .05, h - .05; y0 = b + .025; t = al.choice(["texte", "image", "piste", "carte"])
        c = ton(fond, .75)
        if t == "texte":
            o.b(-w * .02, y0 + k * .84, z1, w * .92, k * .10, .003, ORANGE, 0, brille=True)
            for i in range(5): o.b(-w * .5 + w * (.30 + .05 * (i % 3)), y0 + k * (.66 - i * .14), z1, w * (.60 - .10 * (i % 3)), k * .055, .003, c, 0, brille=True)
        elif t == "image":
            o.b(-w * .22, y0 + k * .30, z1, w * .48, k * .62, .003, al.choice(["6fd3a8", "ffd27a", "ff9d7a", "9fd0ff"]), 0, brille=True)
            for i in range(4): o.b(w * .26, y0 + k * (.80 - i * .17), z1, w * .38, k * .07, .003, c, 0, brille=True)
            o.b(0, y0 + k * .06, z1, w * .92, k * .12, .003, "17305c", 0, brille=True)
        elif t == "piste":
            o.b(-w * .2, y0 + k * .52, z1, w * .54, k * .42, .003, al.choice(["ffb27a", "8fd3ff", "b6e08a"]), 0, brille=True)
            for i in range(3):
                d = 0
                while d < w * .8:
                    q = al.uniform(.08, .24) * w; o.b(-w * .46 + d + q / 2, y0 + k * (.36 - i * .15), z1, q * .9, k * .10, .003, al.choice([ORANGE, "43d17e", "5fb8ff", "c58bff"]), 0, brille=True); d += q
        else:
            for a, b2, q, m in ((-.30, .55, .20, .26), (-.24, .22, .10, .30), (.02, .50, .16, .34), (.05, .26, .10, .24), (.28, .58, .26, .24), (.36, .22, .12, .14)): o.b(w * a, y0 + k * (b2 - .12), z1, w * q, k * m, .003, c, 0, brille=True)


def clavier(o, x, y, z, ry=0, col="e3e6ea"):
    with o.en(x, y, z, ry): o.b(0, 0, 0, .42, .016, .14, col, .004).b(0, .016, -.005, .39, .006, .105, ton(col, -.16), 0).b(.28, 0, .01, .055, .024, .09, col, .008)


def papiers(o, x, y, z, ry=0, n=3, graine=0):
    al = random.Random(graine)
    for i in range(n): o.b(x + al.uniform(-.012, .012), y + i * .013, z, .21, .012, .29, al.choice([BLANC, "e6eef7", "f3e6c8", BLANC]), 0, ry + al.uniform(-9, 9))


def tasse(o, x, y, z, col=ORANGE): o.c(x, y, z, .032, .085, col, .038, 9).c(x, y + .078, z, .033, .008, "4a2c1c", n=9)


def lampe(o, x, y, z, ry=0, col=NOIR):
    with o.en(x, y, z, ry):
        o.c(0, 0, 0, .075, .02, col, n=12).tige([(0, .02, 0), (0, .24, -.05), (.0, .42, .10)], .010, col).c(0, .37, .14, .075, .075, col, .035, 12).c(0, .366, .14, .058, .006, "fff1c4", n=12, brille=True)


def pot(o, x, y, z, k=1.0, graine=0, col=BLANC, n=9):
    al = random.Random(graine)
    with o.en(x, y, z, al.uniform(0, 360), k=k):
        o.c(0, 0, 0, .11, .20, col, .145, 12, bis=.01).c(0, .185, 0, .128, .012, "4a3424", n=12)
        for i in range(n):
            a = i * 2.4 + al.uniform(-.2, .2); r = .10 + .19 * ((i % 3) / 2); h = .52 - .15 * (i % 3) + al.uniform(-.04, .04)
            o.feuille([(math.cos(a) * r * t ** 1.3, .19 + h * math.sin(t * 1.9) * .95, math.sin(a) * r * t ** 1.3) for t in (.05, .4, .7, 1.0, 1.25)], .050, ton(VERT, al.uniform(-.18, .22)))


def fauteuil(o, x, z, ry=0, niv=1, col=MARINE):
    """Siège de bureau : la personne regarde vers +Z (avant rotation)."""
    with o.en(x, 0, z, ry):
        if niv == 5:      # fauteuil de réunion : pied central
            o.c(0, 0, 0, .24, .03, NOIR, n=12).c(0, .03, 0, .03, .36, ACIER, n=6).b(0, .39, .01, .50, .10, .48, col, .03).b(0, .47, -.22, .50, .52, .09, col, .035, rx=-8)
            return
        if niv == 1:
            for a in (-.18, .18):
                for b in (-.17, .17): o.c(a, 0, b, .016, .43, GRIS, n=6)
            o.b(0, .43, 0, .44, .05, .42, col, .015).b(0, .62, -.20, .42, .30, .035, col, .012, rx=-6).c(-.18, .43, -.19, .014, .30, GRIS, n=6).c(.18, .43, -.19, .014, .30, GRIS, n=6)
            return
        for i in range(5):
            with o.en(0, 0, 0, i * 72 + 20): o.b(.15, .055, 0, .29, .035, .05, NOIR, .008).c(.28, .032, -.02, .032, .04, NOIR, n=8, axe="z")
        o.c(0, .07, 0, .028, .34, ACIER, n=8).b(0, .38, 0, .30, .03, .26, NOIR, .008).b(0, .41, .01, .50, .09, .48, col, .032, seg=2)
        o.b(0, .52, -.235, .06, .16, .035, NOIR, .006)
        if niv == 2: o.b(0, .60, -.235, .44, .42, .07, col, .030, rx=-7, seg=2)
        elif niv == 3: o.b(0, .56, -.24, .47, .56, .075, col, .034, rx=-8, seg=2).b(0, .72, -.20, .30, .10, .03, ton(col, .16), .012, rx=-8)
        else: o.b(0, .55, -.24, .50, .66, .085, col, .038, rx=-8, seg=2).b(0, 1.12, -.315, .30, .16, .07, col, .030, rx=-4, seg=2).b(0, .78, -.19, .34, .05, .02, ORANGE, .006, rx=-8)
        if niv > 1:
            for c in (-1, 1): o.b(.27 * c, .47, -.04, .03, .20, .05, NOIR, .006).b(.27 * c, .665, .02, .065, .03, .26, NOIR, .010)


def tiroirs(o, x, z, col, n=3, l=.40, p=.58, h=.66):
    o.b(x, .04, z, l, h - .04, p, col, .008)
    for i in range(n):
        k = (h - .08) / n; o.b(x, .06 + i * k, z + p / 2, l - .03, k - .02, .016, ton(col, .14), .005).b(x, .06 + i * k + k * .55, z + p / 2 + .016, .12, .016, .014, ACIER, .003)


def plante_haute(o, x, z, h=1.5, k=1.0, graine=0, col=BLANC):
    al = random.Random(graine)
    o.c(x, 0, z, .18 * k, .38 * k, col, .23 * k, 14, bis=.015).c(x, .355 * k, z, .205 * k, .012, "4a3424", n=14)
    for i in range(12):
        a = i * 2.4; e = al.uniform(.30, .52) * k; t0 = .36 * k; hh = h - .36 * k; q = .62 + .38 * ((i * 5) % 12) / 11
        o.feuille([(x + math.cos(a) * e * t ** 1.6, t0 + hh * q * math.sin(min(1.75, t * 1.65)), z + math.sin(a) * e * t ** 1.6) for t in (.06, .35, .6, .85, 1.1)], .085 * k, ton(VERT, al.uniform(-.22, .20)))


# ---------------------------------------------------------------- Meubles à 4 niveaux (l'employé est assis du côté +Z)
def bureau(o, n):
    T = [None, BOIS, CHENE, "c98f58", BLANC][n]; l = [0, 1.5, 1.6, 1.7, 1.8][n]
    o.b(0, .72, 0, l, .045, .75, T, .012)
    if n == 1:
        for a in (-1, 1): o.b(a * (l / 2 - .05), 0, 0, .05, .72, .66, ton(T, -.25), .008)
        o.b(0, .42, -.30, l - .12, .28, .03, ton(T, -.15), .006)
        with o.en(-.05, .765, -.16): o.b(0, .02, -.03, .40, .34, .30, "d9d3c4", .025, haut=.94).b(0, .065, .115, .32, .25, .02, "1f5a4e", .0, brille=True).b(-.03, .22, .127, .20, .02, .004, "9fe8c8", 0, brille=True).b(-.05, .16, .127, .16, .02, .004, "9fe8c8", 0, brille=True).b(0, 0, -.02, .26, .03, .22, "c9c2b2", .006)
        clavier(o, -.05, .765, .16, 0, "d9d3c4"); papiers(o, .50, .765, .02, 8, 5, 1); tasse(o, -.58, .765, -.10, ROUGE)
    else:
        tiroirs(o, l / 2 - .24, .02, ton(T, -.10) if n < 4 else MARINE)
        o.b(-l / 2 + .05, 0, 0, .05, .72, .68, ton(T, -.2) if n < 4 else MARINE, .008).b(-.18, .38, -.33, l - .55, .34, .025, ton(T, -.12) if n < 4 else ORANGE, .006)
        clavier(o, -.12, .765, .14, 0, "e9ebee" if n < 4 else NOIR)
        if n == 2: ecran(o, -.12, .765, -.18, .58, .35, 0, graine=1); pot(o, l / 2 - .16, .765, -.20, .62, 3); papiers(o, .46, .765, .08, -8, 3, 2); tasse(o, -.62, .765, .02)
        if n == 3: ecran(o, -.42, .765, -.17, .56, .34, 12, graine=2); ecran(o, .17, .765, -.17, .56, .34, -12, graine=5); lampe(o, .68, .765, -.20, -30, MARINE); papiers(o, .60, .765, .12, -8, 4, 3); tasse(o, -.74, .765, .10)
        if n == 4:
            ecran(o, -.60, .765, -.10, .54, .34, 26, graine=2); ecran(o, -.03, .765, -.20, .58, .36, 0, graine=4); ecran(o, .54, .765, -.10, .54, .34, -26, graine=5)
            pot(o, .80, .765, .20, .55, 5, ORANGE); papiers(o, -.68, .765, .20, 14, 2, 3); tasse(o, .42, .765, .20, BLANC); o.b(0, .70, .374, l - .06, .012, .008, CIEL, 0, brille=True); o.tige([(-.80, .77, .16), (-.80, .98, .16)], .010, ACIER).c(-.80, .95, .16, .07, .02, NOIR, n=12)
    fauteuil(o, -.10, .66, 180, n, [None, "8a5a34", MARINE, MARINE, NOIR][n])


def bureauchef(o, n):
    T = [None, BOIS, ACAJOU, ACAJOU, "3a2a22"][n]; l = [0, 1.7, 1.9, 2.1, 2.3][n]
    o.b(0, .72, 0, l, .06, .90, T, .016).b(0, .10, -.34, l - .16, .60, .04, ton(T, -.1), .010)
    for a in (-1, 1): tiroirs(o, a * (l / 2 - .25), .02, ton(T, -.18 if n < 4 else .10), 3, .42, .74, .70)
    if n > 2: o.b(0, .782, .08, .80, .006, .50, "2f4a3c" if n == 3 else "21304a", .002)
    ecran(o, -.40, .78, -.16, .56, .34, 14, graine=n); clavier(o, -.28, .788, .18); papiers(o, .34, .788, .06, -6, 4, n); lampe(o, l / 2 - .22, .78, -.20, -30, OR if n > 2 else NOIR)
    if n > 1: o.b(.05, .78, -.36, .44, .09, .05, OR if n > 2 else ACIER, .008).b(.05, .80, -.386, .36, .05, .006, NUIT, 0)
    if n > 2: pot(o, -l / 2 + .18, .78, -.22, .6, 4)
    if n == 4: ecran(o, .22, .78, -.18, .56, .34, -12, graine=9); o.b(l / 2 - .22, .78, .24, .16, .05, .22, ROUGE, .010)
    fauteuil(o, 0, .78, 180, min(4, n + 1), [None, "5a3a26", "3a2a22", NOIR, "7a2f22"][n])
    if n > 1:
        for a in (-.45, .45): fauteuil(o, a, -.95, 0, 1, MARINE)


def camera(o, n):
    k = [0, .82, .95, 1.05, 1.15][n]
    if n < 3:
        for i in range(3):
            a = math.radians(90 + i * 120); o.tige([(math.cos(a) * .42, .02, math.sin(a) * .42), (0, 1.05, 0)], .020, NOIR).s_(math.cos(a) * .42, .025, math.sin(a) * .42, .035, .025, .035, NOIR, 8, 4)
        o.c(0, .95, 0, .05, .20, GRIS, n=10)
    else:
        for i in range(3):
            with o.en(0, 0, 0, 90 + i * 120): o.b(.24, .10, 0, .50, .07, .11, NOIR, .014).c(.44, .07, -.03, .07, .06, GRIS, n=10, axe="z")
        o.c(0, .12, 0, .13, .55, NOIR, .11, 14, bis=.02).c(0, .67, 0, .07, .45, ACIER, n=12)
        o.arc(0, .82, 0, .22, .255, .035, 0, 360, NOIR, 20)
    with o.en(0, 1.14, 0, 180, k=k):        # l'objectif regarde vers -Z, le cadreur est du côté +Z
        o.b(0, 0, 0, .20, .05, .30, GRIS, .010).b(0, .05, -.02, .21, .24, .46, NOIR, .022).b(0, .29, -.02, .06, .05, .30, NOIR, .012)
        o.c(0, .17, .21, .075, .16, "31353f", .085, 14, "z").c(0, .17, .37, .105, .10, NOIR, .115, 14, "z", bis=.01).c(0, .17, .465, .085, .01, "3b6fb8", n=14, axe="z")
        o.b(.115, .12, 0, .02, .10, .22, ORANGE, .005).b(-.17, .22, -.12, .13, .10, .15, NOIR, .012)
        o.tige([(.09, .02, -.20), (.13, -.06, -.52)], .014, NOIR).tige([(-.09, .02, -.20), (-.13, -.06, -.52)], .014, NOIR)
        if n > 1: ecran(o, 0, .33, -.16, .26, .17, 180, graine=1, pied=False)
        if n > 2: o.b(0, .335, .16, .08, .07, .20, ACIER, .010).s_(0, .30, .30, .025, .02, .02, "ff3b30", 8, 5, True)
        if n == 4: o.b(0, .02, .62, .46, .02, .30, NOIR, .006).b(0, .05, .60, .44, .40, .015, "9cc7ff", .003, rx=38).b(0, .05, .76, .46, .36, .02, NOIR, .006).b(-.17, .05, .02, .12, .22, .30, "31353f", .02)


def plateau(o, n):
    """Le plateau du journal : estrade, bureau (présentateurs côté -Z, face à la caméra) et décor derrière."""
    estrade(o, n, .25, 6.4, 3.9, ["", "", "5a6a90", "33497f", "243a70"][n], CIEL)
    if n > 2: o.arc(0, .10, .40, 1.96, 2.04, .012, 0, 360, CIEL if n == 4 else "8fb8ff", 36, brille=True)
    y = 0 if n == 1 else .10
    # bureau
    if n == 1:
        o.b(0, 0, .35, 2.2, .70, .60, MARINE, .02).b(0, .70, .35, 2.4, .05, .78, BLANC, .012).b(0, .26, .66, 1.1, .22, .02, ORANGE, .006)
    else:
        r = [0, 0, 1.75, 1.85, 1.95][n]; c = BLANC if n != 3 else MARINE
        o.arc(0, y, -1.0, r - .42, r, .68, 38, 142, c, 18, .02).arc(0, y + .68, -1.0, r - .56, r + .12, .05, 34, 146, ["", "", "2f6fd6", BLANC, "dfeaff"][n], 20, .012)
        o.arc(0, y + .28, -1.0, r - .01, r + .02, .16, 42, 138, ORANGE if n < 4 else CIEL, 18, brille=n == 4)
        o.arc(0, y, -1.0, r - .40, r + .015, .07, 38, 142, CIEL if n > 2 else NUIT, 18, brille=n > 2)
    yb = y + .74
    for a in (-.52, .52): papiers(o, a, yb - .01, .50 if n > 1 else .38, 0, 2, 3); o.tige([(a * 1.42, yb, .42), (a * 1.36, yb + .16, .34)], .008, NOIR).s_(a * 1.36, yb + .17, .335, .018, .026, .018, NOIR, 8, 5)
    if n > 1: tasse(o, 0, yb, .52, ORANGE)
    for a in ([0] if n == 1 else [-.52, .52]): fauteuil_y(o, a, y, -.42, 0, min(4, n + 1))
    fond(o, n, y, -1.62, ["", "2f6fd6", "2360c4", "1a55c0", "1549b0"][n], CIEL, "jt")


def fauteuil_y(o, x, y, z, ry, n):
    with o.en(0, y, 0): fauteuil(o, x, z, ry, n, NOIR)


def debat(o, n):
    """La table des débats : un fer à cheval ouvert vers les caméras, l'animateur au fond, les invités autour."""
    P, S = "4b2a78", "2a1a48"; y = 0 if n == 1 else .10; zc = .45
    estrade(o, n, -.30, 6.4, 4.4, ["", "", "5a4a80", "46327a", "35236a"][n], "c9a3ff")
    if n > 2: o.arc(0, .10, zc, 2.62, 2.70, .012, 0, 360, ORANGE if n == 4 else "c9a3ff", 40, brille=True)
    if n == 1: o.c(0, 0, 0 + zc, .62, .05, NOIR, n=18).c(0, .05, zc, .10, .62, ACIER, n=10).c(0, .68, zc, 1.15, .06, CHENE, n=28, bis=.012)
    else:
        c = [None, None, BLANC, S, NOIR][n]
        o.arc(0, y, zc, 1.08, 1.46, .64, 172, 368, c, 26, .015).arc(0, y + .64, zc, .98, 1.62, .06, 168, 372, ["", "", P, BLANC, "efe6ff"][n], 28, .012)
        o.arc(0, y + .26, zc, 1.44, 1.49, .16, 174, 366, ORANGE, 24, brille=n == 4).arc(0, y, zc, 1.04, 1.10, .06, 172, 368, "c9a3ff" if n > 2 else NUIT, 24, brille=n > 2)
    r = 1.62 if n == 1 else 2.05
    for i, a in enumerate(debat_places(n)):
        A = math.radians(a); x, z = math.cos(A) * r, zc + math.sin(A) * r
        with o.en(0, y, 0): fauteuil(o, x, z, -a - 90, min(4, n + 1), ORANGE if i == 0 else [None, MARINE, P, P, "6d3fb0"][n])
        k = .82 if n == 1 else 1.28; papiers(o, math.cos(A) * k, y + (.74 if n == 1 else .70), zc + math.sin(A) * k, -a, 1, i); tasse(o, math.cos(A + .25) * k, y + (.74 if n == 1 else .70), zc + math.sin(A + .25) * k, BLANC)
    fond(o, n, y, -2.35, ["", "7a4fb8", "6a3ab0", "5a2fa0", "4c2590"][n], "c9a3ff", "debat", "8a5a3a")


def debat_places(n):
    """Angles des sièges autour de la table (270 = au fond) : l'animateur d'abord, puis les invités. Les mêmes que dans monde.gd."""
    return [270, 200, 340] if n < 3 else [270, 222, 318, 180, 0]


def console(o, n):
    l = [0, 1.7, 1.9, 2.1, 2.2][n]; T = [None, BOIS, "4a5364", "333b4c", "262c3a"][n]
    o.b(0, .70, .02, l, .05, .80, T, .012)
    for a in (-1, 1): o.b(a * (l / 2 - .05), 0, 0, .07, .70, .72, ton(T, -.2), .01)
    o.b(0, .30, -.32, l - .12, .40, .03, ton(T, .08), .006)
    with o.en(0, .75, .14):      # table de mixage inclinée
        w = [0, .60, .95, 1.35, 1.75][n]
        o.prisme([(-.24, 0), (.22, 0), (.22, .03), (-.24, .14)], -w / 2, w / 2, NOIR, "x")
        al = random.Random(n); k = int(w / .085)
        for i in range(k):
            a = -w / 2 + .06 + i * (w - .10) / max(1, k - 1)
            for j in range(3): t = -.15 + j * .12; o.b(a, .138 - (t + .24) * .239, t, .038, .016, .050, al.choice([ORANGE, "43d17e", CIEL, "e9edf5", "e9edf5", "ff5a4f"]), 0, brille=True, rx=13)
    E = {1: [(0, 0)], 2: [(-.36, 9), (.36, -9)], 3: [(-.66, 14), (0, 0), (.66, -14)], 4: [(-.74, 16), (0, 0), (.74, -16)]}[n]
    for i, (a, r) in enumerate(E): ecran(o, a, .75, -.22 + abs(a) * .10, .62, .37, r, graine=n * 3 + i, fond="17407c")
    if n == 4: [ecran(o, a, 1.24, -.26 + abs(a) * .10, .62, .34, r, graine=20 + i, fond="17407c", pied=False) for i, (a, r) in enumerate(E)]
    tasse(o, l / 2 - .14, .75, .22, ORANGE)
    fauteuil(o, 0, .78, 180, n, [None, "8a5a34", MARINE, NOIR, NOIR][n])


def serveur(o, n):
    H = [0, 1.05, 1.75, 2.05, 2.05][n]; X = [0] if n < 4 else [-.36, .36]; c = [None, "c9ced6", "3a4354", NOIR, NOIR][n]
    for x in X:
        o.b(x, .04, 0, .68, H, .86, c, .015).b(x, .10, .425, .58, H - .12, .02, ton(NUIT, -.2), .004)
        al = random.Random(n); m = int((H - .2) / .13)
        for i in range(m):
            y = .15 + i * .13; o.b(x, y, .436, .54, .105, .012, "39465e" if n > 1 else "6a7486", .003)
            for q in range(5 if n > 1 else 2): o.b(x - .20 + q * .055, y + .045, .444, .025, .02, .004, al.choice(["43d17e", "43d17e", CIEL, ORANGE]), 0, brille=True)
            if n > 2: o.b(x + .16, y + .04, .444, .14, .03, .004, CIEL if n == 4 else "2f6fd6", 0, brille=True)
        for a in (-.27, .27):
            for b in (-.34, .34): o.c(x + a, 0, b, .03, .045, NOIR, n=8)
    if n == 4: o.b(0, .06, .435, .03, H - .06, .02, CIEL, 0, brille=True); o.tige([(-.3, H + .04, -.2), (-.3, H + .25, -.25), (.3, H + .25, -.25), (.3, H + .04, -.2)], .03, ORANGE)


def reseau(o, n):
    """Onduleur, routeurs et émetteur."""
    o.b(0, 0, 0, 1.1, [0, .55, .85, 1.05, 1.25][n], .55, [None, "c9ced6", ACIER, "e6e9ee", MARINE][n], .015); H = [0, .55, .85, 1.05, 1.25][n]
    for i in range(n): o.b(-.36 + i * .24, H * .35, .275, .19, H * .45, .014, NUIT, .004).b(-.36 + i * .24, H * .60, .283, .11, .04, .006, ["43d17e", CIEL, ORANGE, "43d17e"][i], 0, brille=True)
    for i in range(min(n, 3)):
        x = -.34 + i * .34; o.b(x, H, 0, .28, .05, .20, NOIR, .008).b(x, H + .02, .10, .16, .012, .004, "43d17e", 0, brille=True); [o.c(x + a, H + .04, -.07, .008, .24, NOIR, n=6) for a in (-.10, .10)]
    if n == 4: o.c(.36, H, 0, .03, .75, ACIER, n=8).c(.36, H + .55, .03, .20, .05, BLANC, .06, 16, "z")
    for i in range(n): o.tige([(-.45 + i * .1, H * .3, -.27), (-.45 + i * .1, .03, -.36), (-.2 + i * .15, .02, -.5)], .012, [ORANGE, CIEL, ROUGE, OR][i], 5)


def atelier_(o, n):
    T = [None, BOIS, CHENE, "4a5364", MARINE][n]; l = [0, 1.6, 1.7, 1.8, 1.9][n]
    o.b(0, .76, 0, l, .05, .75, CHENE if n > 2 else T, .012)
    for a in (-1, 1): o.b(a * (l / 2 - .06), 0, 0, .08, .76, .65, ton(T, -.15), .01)
    if n > 1: tiroirs(o, l / 2 - .30, .02, T if n > 2 else ton(T, -.1), 3, .40, .60, .72)
    if n > 1:
        o.b(0, .81, -.34, l, .75, .04, ton(T, .15) if n > 2 else ton(T, -.12), .01)
        for i, c in enumerate([ROUGE, ACIER, OR, ACIER, ORANGE, ACIER][: n + 2]): o.b(-l / 2 + .20 + i * .24, 1.10 + .05 * (i % 2), -.31, .05, .24, .025, c, .006, rz=(-1) ** i * 8)
    o.b(-.48, .81, -.10, .34, .22, .26, "d9dde4", .015).b(-.52, .85, .032, .20, .14, .01, "1f5a4e", 0, brille=True).b(-.52, .91, .038, .16, .02, .004, "8dffb9", 0, brille=True)
    o.b(.05, .81, .04, .34, .04, .24, "2f6b45", .004)
    for i in range(6): o.b(-.05 + (i % 3) * .09, .85, -.02 + (i // 3) * .10, .05, .025, .05, [NOIR, ACIER, ORANGE][i % 3], .003)
    if n > 2: ecran(o, .50, .81, -.14, .52, .32, -10, graine=n + 3)
    if n > 3: lampe(o, .22, .81, -.18, 10, ORANGE); o.b(-.10, 1.45, -.30, l * .8, .03, .06, "fff6df", 0, brille=True)
    o.b(-.62, 0, .55, .42, .22, .26, ROUGE, .012).b(-.62, .22, .55, .22, .05, .04, NOIR, .01)
    fauteuil(o, .05, .72, 180, max(1, n - 1), "5a6377")


def montage(o, n):
    T = [None, BOIS, CHENE, "3f4860", "262c3a"][n]; l = [0, 1.5, 1.7, 1.8, 2.0][n]
    o.b(0, .72, 0, l, .045, .78, T, .012)
    for a in (-1, 1): o.b(a * (l / 2 - .05), 0, 0, .05, .72, .70, ton(T, -.2), .008)
    o.b(0, .36, -.32, l - .12, .34, .03, ton(T, -.1), .006)
    if n == 1: ecran(o, -.05, .765, -.14, .56, .34, 0, graine=11, fond="241a4a")
    elif n < 4: [ecran(o, a, .765, -.14, .62, .38, r, "241a4a", g) for a, r, g in ((-.34, 9, 11), (.34, -9, 14))]
    else: ecran(o, -.18, .765, -.16, 1.10, .46, 4, "241a4a", 14); ecran(o, .66, .765, -.08, .50, .34, -24, "241a4a", 11)
    clavier(o, -.10, .765, .18, 0, "3a4154" if n > 2 else "e3e6ea")
    if n > 1: o.b(.38, .765, .18, .24, .03, .22, NOIR, .008).c(.38, .795, .18, .05, .03, ORANGE, n=14)
    if n > 2:
        for a in (-1, 1): o.b(a * (l / 2 - .13), .765, -.18, .18, .32, .20, NOIR, .015).c(a * (l / 2 - .13), .86, -.08, .06, .012, GRIS, n=12, axe="z").c(a * (l / 2 - .13), .99, -.08, .035, .012, GRIS, n=12, axe="z")
    if n == 4: o.b(-.72, .765, .14, .34, .04, .26, NOIR, .008); [o.c(-.82 + i * .10, .805, .14, .035, .035, [ORANGE, CIEL, "43d17e"][i], n=12) for i in range(3)]; o.b(0, .70, .388, l - .08, .012, .008, "a77bff", 0, brille=True)
    o.arc(-.62 if n < 4 else .62, .90, .20, .075, .095, .022, 0, 180, NOIR, 10); tasse(o, .62 if n < 4 else .92, .765, .22)
    fauteuil(o, -.05, .68, 180, n, [None, "8a5a34", "5a3f8f", NOIR, NOIR][n])


def cabine(o, n):
    """Cabine d'enregistrement de la voix."""
    c = [None, "8a6a4a", "4a5364", MARINE, NUIT][n]; L, P, H = 2.0, 1.7, 1.9
    o.b(0, 0, 0, L, .07, P, ton(c, -.25), .012).b(0, .07, 0, L - .16, .01, P - .16, "5a3f38" if n < 3 else "2b3a63", 0)
    o.b(0, 0, -P / 2 + .05, L, H, .10, c, .014).b(-L / 2 + .05, 0, 0, .10, H, P, c, .014)
    for i in range(6):
        for j in range(4): o.b(-L / 2 + .28 + i * .29, .35 + j * .38, -P / 2 + .12, .25, .33, .05, ton(c, .16 + .08 * ((i + j) % 2)), .02)
    o.b(L / 2 - .05, 0, 0, .10, .75, P, c, .014).b(L / 2 - .05, H - .1, 0, .10, .10, P, c, .01).b(L / 2 - .05, 0, P / 2 - .05, .10, H, .10, c, .01)
    o.b(-.25, .62, -.36, 1.2, .045, .5, CHENE if n < 4 else BLANC, .01).b(-.80, .07, -.36, .05, .55, .45, ton(c, -.2), .006).b(.30, .07, -.36, .05, .55, .45, ton(c, -.2), .006)
    o.tige([(-.55, .66, -.5), (-.55, 1.02, -.45), (-.28, 1.06, -.22)], .012, ACIER).s_(-.24, 1.06, -.20, .05, .07, .05, NOIR if n < 4 else OR, 10, 6)
    if n > 1: ecran(o, .08, .665, -.44, .42, .27, -8, graine=4)
    if n > 2: o.b(.62, 1.55, -P / 2 + .13, .42, .16, .05, "e02828", .008, brille=True)
    if n == 4: o.b(0, H, -P / 2 + .05, L - .1, .03, .04, CIEL, 0, brille=True).b(-L / 2 + .05, H, 0, .04, .03, P - .1, CIEL, 0, brille=True)
    fauteuil(o, -.25, .22, 180, min(4, n + 1), ORANGE)


def table(o, n):
    k = [0, 4, 6, 8, 10][n]; l = [0, 1.9, 2.7, 3.5, 4.3][n]; T = [None, BOIS, CHENE, ACAJOU, BLANC][n]; c = [None, "8a5a34", MARINE, MARINE, NOIR][n]
    o.b(0, .70, 0, l, .06, 1.25, T, .03, seg=2)
    for a in (-1, 1): o.b(a * l * .30, .04, 0, .16, .66, .70, ton(T, -.25) if n < 4 else MARINE, .02).b(a * l * .30, 0, 0, .40, .05, .90, NOIR, .01)
    if n > 2: o.b(0, .758, 0, l * .5, .008, .22, NOIR, .002); [o.b(a, .764, 0, .10, .02, .08, ACIER, .004) for a in (-.5, 0, .5)]
    m = k // 2
    for i in range(m):
        x = -l / 2 + l / m * (i + .5)
        for s in (-1, 1): fauteuil(o, x, s * .92, 180 if s > 0 else 0, 1 if n < 3 else 5, c)
        papiers(o, x, .76, .34 if i % 2 else -.34, 0, 1, i)
    for i in range(n): tasse(o, -l / 2 + .4 + i * .7, .76, .12 * (-1) ** i, [ORANGE, BLANC, MARINE, ROUGE][i])
    if n == 4: ecran(o, 0, .76, 0, .0 + .4, .24, 90, graine=2)


def tableau(o, n):
    if n == 1:
        for a, b in ((-.35, .15), (.35, .15), (0, -.35)): o.tige([(a, .02, b), (0 if a == 0 else a * .3, 1.75, 0)], .018, BOIS)
        o.b(0, .85, .06, .80, 1.0, .02, BLANC, .004, rx=-6); [o.b(-.12 + .06 * i, 1.55 - i * .16, .085 - i * .016, .42, .03, .006, [MARINE, ORANGE, MARINE, GRIS][i], 0, rx=-6) for i in range(4)]
    elif n == 2:
        for a in (-.75, .75): o.b(a, 0, 0, .05, 1.85, .05, ACIER, .006).b(a, 0, 0, .06, .05, .60, ACIER, .008)
        o.b(0, .75, 0, 1.6, 1.05, .04, ACIER, .01).b(0, .79, .022, 1.52, .97, .008, "fbfcff", 0)
        for i, (x, y, l, c) in enumerate(((-.4, 1.55, .5, MARINE), (-.35, 1.42, .6, GRIS), (-.42, 1.29, .45, GRIS), (.4, 1.2, .30, ORANGE), (.4, 1.0, .5, "43a05f"))): o.b(x, y, .03, l, .035 if i < 3 else .16, .004, c, 0)
    else:
        L, H = (1.7, 1.0) if n == 3 else (2.6, 1.4)
        if n == 3: o.b(0, 0, 0, 1.0, .05, .60, NOIR, .012).b(0, .05, -.05, .12, 1.0, .08, NOIR, .01)
        else: o.b(0, 0, -.06, L + .3, 2.3, .10, "39435c", .015)
        y = .85 if n == 3 else .72
        o.b(0, y, 0, L, H, .06, NOIR, .012).b(0, y + .03, .032, L - .06, H - .06, .006, "14386e", 0, brille=True)
        for i in range(6): o.b(-L * .36 + i * L * .10, y + .12, .037, L * .07, H * (.18 + .10 * i), .005, ORANGE if i == 5 else CIEL, 0, brille=True)
        for i in range(3): o.b(L * .32, y + H * (.70 - i * .16), .037, L * .24, .05, .005, "dfeaff", 0, brille=True)


def canape(o, n):
    c = [None, "a8693f", "2f7f79", MARINE, "e07b2e"][n]; l = [0, 1.5, 1.9, 2.2, 2.4][n]; m = 2 if n < 3 else 3
    o.b(0, .08, 0, l, .26, .82, ton(c, -.18), .04, seg=2).b(0, .30, -.34, l, .50, .20, c, .055, rx=-6, seg=2)
    for a in (-1, 1): o.b(a * (l / 2 - .02), .10, .01, .18, .48, .84, c, .05, seg=2); [o.b(a * (l / 2 - .12), 0, b, .06, .08, .06, ACAJOU, .01) for b in (-.32, .32)]
    w = (l - .22) / m
    for i in range(m): x = -l / 2 + .11 + w * (i + .5); o.b(x, .32, .06, w - .02, .14, .66, ton(c, .10), .045, seg=2).b(x, .45, -.22, w - .03, .34, .15, ton(c, .06), .055, rx=-14, seg=2)
    if n > 1: o.b(-l / 2 + .32, .47, -.06, .34, .32, .12, ORANGE if n != 4 else MARINE, .05, 18, -18, seg=2)
    if n > 2: o.b(l / 2 - .34, .47, -.06, .34, .32, .12, OR, .05, -18, -18, seg=2)
    if n > 1: z = .95; o.b(0, .34, z, .95 if n < 4 else 1.15, .045, .50, CHENE if n < 4 else BLANC, .015); [o.b(a * .40, 0, z + b, .045, .34, .045, NOIR, .006) for a in (-1, 1) for b in (-.18, .18)]; papiers(o, .18, .385, z, 12, 2, n); tasse(o, -.22, .385, z)


def distrib(o, n):
    if n == 1: o.b(0, 0, 0, .34, .95, .34, BLANC, .02).c(0, .95, 0, .14, .36, "9fd8ff", .15, 14).b(0, .62, .165, .22, .14, .03, GRIS, .008).b(-.05, .74, .18, .03, .03, .02, ROUGE, 0).b(.05, .74, .18, .03, .03, .02, "2f6fd6", 0); return
    X = [0] if n == 2 else [-.48, .48]
    for q, x in enumerate(X):
        c = [ROUGE, MARINE][q] if n < 4 else [NUIT, "123a7c"][q]
        o.b(x, .04, 0, .90, 1.82, .76, c, .025).b(x - .10, .62, .375, .60, 1.08, .02, "dff0ff", 0, brille=True)
        for j in range(4):
            o.b(x - .10, .66 + j * .26, .388, .58, .015, .01, GRIS, 0)
            for i in range(5): o.b(x - .34 + i * .12, .68 + j * .26, .388, .075, .16, .014, [ORANGE, OR, "43a05f", ROUGE, "2f6fd6", "a77bff"][(i + j * 2 + q) % 6], .004)
        o.b(x + .32, .95, .385, .14, .34, .01, NUIT, .003).b(x + .32, 1.18, .392, .10, .07, .004, "43d17e", 0, brille=True).b(x - .10, .22, .385, .56, .18, .02, NUIT, .006)
        if n == 4: o.b(x, 1.72, .385, .80, .10, .01, CIEL, 0, brille=True)


def rayonnage(o, n):
    H = [0, 1.3, 1.9, 2.3, 2.4][n]; L = 2.3; P = .80; c = [None, BOIS, "2f6fd6", ORANGE, MARINE][n]; k = [0, 2, 3, 3, 4][n]; al = random.Random(n + 3)
    for a in (-1, 1):
        for b in (-1, 1): o.b(a * (L / 2 - .04), 0, b * (P / 2 - .04), .07, H, .07, c, .006)
        if n > 1: [o.tige([(a * (L / 2 - .04), .15 + i * .55, -P / 2 + .05), (a * (L / 2 - .04), .60 + i * .55, P / 2 - .05)], .014, ACIER, 4) for i in range(int(H / .6))]
    for j in range(k):
        y = .10 + j * (H - .15) / k
        for b in (-1, 1): o.b(0, y, b * (P / 2 - .04), L - .06, .08, .05, ORANGE if n in (2, 4) else ton(c, -.1), .005)
        o.b(0, y + .07, 0, L - .08, .025, P - .06, CHENE, .004); x = -L / 2 + .12; hh = (H - .15) / k - .15
        while x < L / 2 - .38:
            w = min(al.uniform(.34, .60), L / 2 - .08 - x); q = al.choice(["c99a62", "b98752", "d8ae78", "2f6fd6" if n > 2 else "c99a62", "9aa3b2" if n > 1 else "b98752"]); h = hh * al.uniform(.6, .95)
            o.b(x + w / 2, y + .095, 0, w - .03, h, .56, q, .012).b(x + w / 2, y + .095 + h, 0, .06, .004, .56, ton(q, .25), 0).b(x + w / 2, y + .13, .282, .16, .10, .004, BLANC, 0); x += w


def menage(o, n):
    def seau(x, z, c): o.c(x, 0, z, .13, .28, c, .17, 14, bis=.01).c(x, .24, z, .145, .01, "bfe6ff", n=14).tige([(x - .16, .27, z), (x, .40, z + .08), (x + .16, .27, z)], .007, ACIER, 5)
    def balai(x, z, c): o.tige([(x, .06, z), (x + .10, 1.35, z - .22)], .014, BOIS).b(x, 0, z, .28, .09, .10, c, .02)
    if n == 1: seau(0, 0, OR); balai(.24, .05, ORANGE); return
    if n < 4:
        o.b(0, .12, 0, .95, .05, .50, GRIS, .01); [o.c(a * .40, .06, b * .2 - .02, .06, .04, NOIR, n=10, axe="z") for a in (-1, 1) for b in (-1, 1)]
        for a in (-.42, .10): o.b(a, .17, 0, .03, .70, .44, ACIER, .006)
        o.b(-.16, .52, 0, .50, .03, .44, GRIS, .006).b(-.16, .85, 0, .54, .03, .46, GRIS, .006); o.b(.32, .20, 0, .34, .55, .44, OR if n == 2 else "2f9c95", .03)
        al = random.Random(n); [o.c(-.34 + i * .11, y, .06 * (-1) ** i, .038, .20, al.choice([ORANGE, CIEL, "43a05f", BLANC, ROUGE]), .028, 9) for y in (.55, .88) for i in range(4)]; balai(-.62, .05, "2f6fd6")
        if n == 3: seau(.05, .55, ROUGE); [o.b(-.30 + i * .01, .20 + i * .07, 0, .22, .06, .30, BLANC, .015) for i in range(4)]
    else:
        o.b(0, .14, 0, 1.15, .48, .62, ORANGE, .06, seg=2).b(-.10, .60, 0, .70, .22, .50, NUIT, .05, seg=2).b(.50, .06, 0, .22, .12, .80, NOIR, .02).c(-.35, .13, -.36, .13, .72, NOIR, n=14, axe="z").tige([(-.45, .7, -.22), (-.72, 1.02, -.22), (-.72, 1.02, .22), (-.45, .7, .22)], .022, NOIR); o.b(-.30, .82, 0, .26, .03, .20, CIEL, 0, brille=True)
        with o.en(0, 0, .95): seau(-.2, 0, ROUGE); balai(.15, 0, "2f6fd6")


def papier(o, n):
    def palette(x, z): [o.b(x, .07, z - .42 + i * .21, 1.05, .025, .15, BOIS, .003) for i in range(5)]; [o.b(x + a, 0, z, .10, .07, .95, ton(BOIS, -.2), .003) for a in (-.45, 0, .45)]
    if n < 3:
        palette(0, 0)
        for i in range(4 if n == 1 else 9): o.b(-.25 + (i % 2) * .50, .095 + (i // 4 if n == 2 else 0) * .22 + .0, -.22 + ((i // 2) % 2) * .44, .46, .21, .40, [BLANC, "f3e6c8", "e6eef7"][i % 3], .008); 
        return
    palette(0, 0)
    for i in range(3 if n == 3 else 5):
        x = [-.28, .28, 0, -.28, .28][i]; y = [.095, .095, .62, .62, 1.14][i]; z = 0
        o.c(x, .095, [-.24, -.24, .26][i], .26, .85, BLANC, n=20, bis=.01).c(x, .945, [-.24, -.24, .26][i], .06, .006, "8a5a34", n=10) if n == 3 else (o.c([-.28, .28, 0][i % 3] if i < 3 else [-.28, .28][i - 3], .095 + (.80 if i > 2 else 0), [-.24, -.24, .26][i % 3], .26, .78, BLANC, n=20, bis=.01), o.b([-.28, .28, 0][i % 3], .40, [-.24, -.24, .26][i % 3], .53, .06, .53, ORANGE, .02) if i < 3 else None)


def roue(o, x, z, r=.33, l=.22):
    o.c(x, r, z - l / 2, r, l, "1b1d22", n=16, axe="z", bis=.03).c(x, r, z - l / 2 - .006, r * .58, l + .012, ACIER, n=12, axe="z").c(x, r, z - l / 2 - .012, r * .18, l + .024, "5a6377", n=8, axe="z")


def carrosserie(o, prof, l, col, vitres=(), z0=0, bis=.05):
    o.prisme(prof, -l / 2, l / 2, col, "z", bis)


def voiture(o, col, taxi=False):
    """Berline, avant vers +X."""
    o.prisme([(-2.05, .32), (2.02, .32), (2.10, .52), (2.06, .74), (1.20, .90), (-1.45, .94), (-2.08, .84)], -.84, .84, col, "z", .055)
    o.prisme([(1.02, .86), (.42, 1.36), (-.95, 1.40), (-1.62, .90)], -.72, .72, "27364d", "z", .05)
    o.prisme([(.36, 1.33), (-.92, 1.37), (-.95, 1.44), (.32, 1.41)], -.70, .70, col, "z", .03)
    for z in (-.725, .725): o.b(-.22, .90, z, .07, .48, .02, col, 0).b(0, .62, z * 1.165, 3.2, .03, .01, ton(hexa(col), -.25), 0)
    for z in (-.58, .58): o.b(2.05, .60, z, .08, .13, .32, "fff6da", .02, brille=True).b(-2.07, .66, z, .06, .13, .30, "e02828", .02, brille=True).b(.95, .92, z * 1.55, .10, .10, .16, col, .02)
    o.b(2.08, .40, 0, .06, .16, 1.0, NOIR, .02).b(-2.06, .40, 0, .06, .14, 1.0, NOIR, .02).b(2.115, .44, 0, .01, .09, .36, BLANC, 0)
    for x in (-1.28, 1.30):
        for z in (-.74, .74): o.c(x, .36, z - .11 + (.05 if z < 0 else -.05), .42, .22, "14161b", n=16, axe="z"); roue(o, x, z)
    if taxi: o.b(-.30, 1.43, 0, .22, .13, .46, OR, .02).b(-.18, 1.45, 0, .012, .08, .34, NUIT, 0); [o.b(-.1, .74, z, 2.6, .09, .012, NOIR, 0) for z in (-.853, .853)]


def camionnette(o, n):
    if n == 1:
        voiture(o, BLANC); [o.b(-.30, .56, z, 1.5, .24, .012, ORANGE, 0).b(-.30, .62, z * 1.006, 1.1, .11, .012, BLANC, 0) for z in (-.853, .853)]; o.b(-.30, 1.44, 0, .9, .05, 1.1, NOIR, .01).c(-.6, 1.49, .2, .02, .5, NOIR, n=6); return
    L = [0, 0, 4.6, 5.0, 6.4][n]; H = [0, 0, 1.95, 2.25, 2.75][n]; a = L / 2; c = BLANC
    if n < 4: o.prisme([(-a, .36), (a - .10, .36), (a, .60), (a - .06, .98), (a - .75, 1.16), (a - 1.35, H - .10), (a - 1.65, H), (-a + .05, H)], -.95, .95, c, "z", .07)
    else: o.prisme([(-a, .55), (a - 1.75, .55), (a - 1.75, H), (-a, H)], -1.12, 1.12, c, "z", .05).prisme([(a - 1.70, .40), (a - .05, .40), (a, .70), (a - .04, 1.25), (a - .45, 2.15), (a - 1.70, 2.20)], -1.05, 1.05, MARINE, "z", .07)
    l = .955 if n < 4 else 1.125
    for z in (-1, 1):
        o.b(-L * .16, .62, z * l, L * .62, .22, .012, ORANGE, 0).b(-L * .16, .88, z * l, L * .62, .07, .012, MARINE, 0)
        with o.en(-L * .20, H * .56, z * (l + .004), 0 if z > 0 else 180): o.b(0, 0, 0, 1.35, .42, .012, MARINE, 0).b(-.36, .09, .008, .44, .24, .008, BLANC, 0).b(.30, .09, .008, .60, .24, .008, ORANGE, 0)
        if n < 4: o.prisme([(a - .92, 1.20), (a - 1.40, H - .22), (a - 2.0, H - .22), (a - 2.0, 1.20)], z * l - .006, z * l + .006, "27364d", "z").b(a - .80, 1.18, z * 1.05, .12, .22, .16, NOIR, .02)
        else: o.prisme([(a - .30, 1.35), (a - .55, 2.0), (a - 1.35, 2.0), (a - 1.35, 1.35)], z * 1.055 - .006, z * 1.055 + .006, "27364d", "z").b(a - .20, 1.35, z * 1.16, .12, .34, .16, NOIR, .02)
        o.b(a - .02, .66, z * .66, .06, .18, .36, "fff6da", .02, brille=True).b(-a - .01, .70, z * .78, .04, .30, .14, "e02828", .01, brille=True)
    if n < 4: f = lambda y: a - .75 - .6 * (y - 1.16) / (H - 1.26); o.prisme([(f(1.22) + .025, 1.22), (f(H - .17) + .025, H - .17), (f(H - .17) - .02, H - .17), (f(1.22) - .02, 1.22)], -.80, .80, "27364d", "z")
    else: o.prisme([(a - .055, 1.32), (a - .42, 2.08), (a - .46, 2.08), (a - .10, 1.32)], -.92, .92, "27364d", "z")
    o.b(a, .40, 0, .08, .20, 1.5, NOIR, .02)
    for x in ([-a * .60, a * .62] if n < 4 else [-a * .66, -a * .38, a * .70]):
        for z in (-1, 1): o.c(x, .40, z * (l - .10) - .12, .47, .24, "14161b", n=16, axe="z"); roue(o, x, z * (l - .10), .38, .26)
    if n > 2:
        x = -L * .28; o.c(x, H, 0, .30, .10, GRIS, n=16).c(x, H + .08, 0, .05, .34, NOIR, n=8)
        with o.en(x, H + .46, 0, 40, -48): o.c(0, -.05, 0, .12, .16, BLANC, .62 if n == 3 else .80, 24).c(0, .02, 0, .015, .42, NOIR, n=6).s_(0, .46, 0, .05, .05, .05, ORANGE, 8, 5)
    if n == 4: o.b(-.2, H, 0, 1.0, .22, 1.3, ACIER, .03); [o.c(1.0, H, .5, .03, 1.1, ACIER, n=6)]


def parabole(o, n):
    k = [0, .55, .85, 1.15, 1.5][n]
    if n > 2: o.b(0, 0, 0, 1.9, .16, 1.9, "b8bcc4", .02)
    o.c(0, 0, 0, .34 * k, .45 * k, GRIS, .24 * k, 14).c(0, .40 * k, 0, .10 * k, .75 * k, ACIER, n=10)
    with o.en(0, 1.35 * k, 0, 45, 52, k=k):
        N = 26; R = [(.0, 0), (.45, .05), (.85, .18), (1.15, .36)]
        for (r0, y0), (r1, y1) in zip(R, R[1:]): o.c(0, y0 - .04, 0, max(r0, .02), y1 - y0 + .012, BLANC if r1 != .85 or n < 3 else "e2e8f0", r1, N)
        for i in range(3): a = math.radians(i * 120); o.tige([(math.cos(a) * 1.0, .28, math.sin(a) * 1.0), (0, 1.05, 0)], .022, GRIS, 5)
        o.c(0, .95, 0, .08, .20, ORANGE, n=10)
    if n > 2: o.b(.62, .16, .62, .44, .75, .36, "dfe4ea", .02).b(.62, .5, .805, .26, .12, .01, "43d17e", 0, brille=True)
    if n == 4: [o.tige([(a * .8, .16, -.75), (a * .12, 4.6, -.75)], .035, ROUGE) for a in (-1, 1)]; [o.tige([(-.72 + .09 * i, .55 + i * .55, -.75), (.72 - .09 * i, .55 + i * .55, -.75)], .02, BLANC, 4) for i in range(7)]; o.s_(0, 4.68, -.75, .09, .09, .09, "ff3b30", 10, 6, True)


MEUBLES = {"bureau": bureau, "bureauchef": bureauchef, "camera": camera, "plateau": plateau, "console": console, "serveur": serveur, "reseau": reseau, "atelier": atelier_, "montage": montage, "cabine": cabine, "table": table, "tableau": tableau,
           "canape": canape, "distrib": distrib, "rayonnage": rayonnage, "menage": menage, "papier": papier, "debat": debat, "camionnette": camionnette, "parabole": parabole}
MEUBLES.update(NOUVEAUX)
MEUBLES.update({"tapis_" + k: f for k, f in TAPIS.items()})
MEUBLES.update({"deco_" + k: deco(k) for k in DECOS})
MEUBLES.update(SALLES)


# ---------------------------------------------------------------- Décor fixe : la rue et le bâtiment
def porte(o):
    o.b(0, 0, 0, 1.0, 1.52, .07, "b9713a", .010)
    for y in (.16, .86): o.b(0, y, .036, .74, .54, .012, "a5622f", .012).b(0, y, -.036, .74, .54, .012, "a5622f", .012)
    for z in (-.06, .06): o.b(.38, .78, z, .12, .025, .025, ACIER, .006)
def porte_vitree(o):
    o.b(0, 0, 0, 1.45, .10, .07, NUIT, .01).b(0, 1.46, 0, 1.45, .09, .07, NUIT, .01); [o.b(a * .69, 0, 0, .08, 1.55, .07, NUIT, .01) for a in (-1, 1)]; o.b(0, .10, 0, 1.30, 1.36, .025, "9cc8e6", 0).b(.50, .55, .05, .03, .50, .03, ORANGE, .006)

def arbre(o):
    o.c(0, 0, 0, .20, 1.7, "7b5534", .13, 9).tige([(0, 1.3, 0), (.5, 2.0, .2)], .06, "7b5534").tige([(0, 1.2, 0), (-.4, 1.9, -.2)], .05, "7b5534")
    for i, (x, y, z, r) in enumerate(((0, 2.7, 0, 1.05), (.75, 2.25, .3, .72), (-.7, 2.3, -.1, .75), (.05, 2.2, .75, .66), (-.1, 2.4, -.8, .66))): o.bloc(x, y, z, r, ton("5f9f45", .10 * (i % 3) - .08), i)

def buisson(o): [o.bloc(x, .26, z, r, ton("5f9f45", k), i, .8) for i, (x, z, r, k) in enumerate(((0, 0, .42, 0), (.42, .06, .32, .10), (-.40, -.04, .34, -.10)))]
def fleurs(o):
    buisson(o); al = random.Random(3); [o.s_(al.uniform(-.6, .6), al.uniform(.42, .60), al.uniform(-.25, .3), .055, .05, .055, al.choice([ORANGE, "e0457b", OR, BLANC]), 6, 4) for _ in range(12)]

def banc(o):
    [o.b(a, 0, 0, .06, .42, .44, NOIR, .01) for a in (-.7, .7)]; [o.b(0, .42, -.15 + i * .15, 1.8, .04, .13, BOIS, .008) for i in range(3)]; [o.b(0, .60 + i * .17, -.25 - i * .02, 1.8, .12, .03, BOIS, .008, rx=-8) for i in range(2)]
def kiosque(o):
    o.b(0, 0, -.1, 2.4, 1.0, 1.5, "e07b2e", .02).b(0, 1.0, -.78, 2.4, 1.3, .10, "e07b2e", .01); [o.b(a * 1.15, 1.0, -.1, .10, 1.3, 1.5, "e07b2e", .01) for a in (-1, 1)]
    o.b(0, 1.0, .55, 2.5, .06, .55, CHENE, .012).b(0, 2.30, .02, 2.8, .12, 2.1, MARINE, .03).b(0, 2.06, .98, 2.6, .26, .05, BLANC, .01)
    for i in range(6): o.b(-1.0 + i * .40, 1.06, .56, .28, .03, .36, [BLANC, "e6eef7", "f3e6c8"][i % 3], 0).b(-1.0 + i * .40, .30, .66, .30, .42, .02, [ROUGE, MARINE, OR, "43a05f", "7a4fa3", BLANC][i], .004)
    for i in range(6): o.b(-1.17 + i * .47, 2.16, 1.04, .235, .02, .02, ORANGE, 0)

def poubelle(o): o.c(0, 0, 0, .20, .62, "2f7f5a", .24, 14, bis=.01).c(0, .62, 0, .26, .06, "276b4c", .20, 14)


FIXES = {"porte": porte, "porte_vitree": porte_vitree, "arbre": arbre, "buisson": buisson, "fleurs": fleurs, "banc": banc, "kiosque": kiosque, "poubelle": poubelle,
         "taxi": lambda o: voiture(o, "f2b21b", True), "voiture_rouge": lambda o: voiture(o, "c8342b"), "voiture_blanche": lambda o: voiture(o, "eceef1"), "voiture_bleue": lambda o: voiture(o, "3b7fc4"), "voiture_verte": lambda o: voiture(o, "4f9a6a")}
FIXES.update(VILLE); FIXES.update(DECOR); FIXES.update(FIXES5)


def tous():
    L = [(f"{k}_{n}", (lambda o, f=f, n=n: f(o, n))) for k, f in MEUBLES.items() for n in (1, 2, 3, 4)]
    return L + [("fixe_" + k, f) for k, f in FIXES.items()]


def fabrique(nom, f):
    o = Objet(nom); f(o); ob = o.objet(); r = reperes(nom, o)
    if r: ob["reperes"] = json.dumps(r, separators=(",", ":"))
    return ob


def vide():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def ecrire(fichier):
    """Format maison : positions, normales, couleurs (alpha 0 = lumineux) et triangles, prêts à être lus d'un bloc par le jeu, puis compressés."""
    import struct, zlib
    import numpy as np
    T, corps = {}, b""
    for ob in bpy.context.scene.objects:
        if ob.type != "MESH": continue
        me = ob.data; me.calc_loop_triangles(); L = len(me.loops)
        li = np.empty(L, "i4"); me.loops.foreach_get("vertex_index", li); co = np.empty(len(me.vertices) * 3, "f4"); me.vertices.foreach_get("co", co); P = co.reshape(-1, 3)[li]
        N = np.array([c.vector for c in me.corner_normals], "f4").reshape(-1, 3); C = np.empty(L * 4, "f4"); me.color_attributes["Col"].data.foreach_get("color", C); C = C.reshape(-1, 4)
        P, N = P[:, [0, 2, 1]] * (1, 1, -1), N[:, [0, 2, 1]] * (1, 1, -1); lo, hi = P.min(0), P.max(0)
        q = np.concatenate([np.round(P * 512), np.round(N * 64), np.round(np.clip(C, 0, 1) * 255)], 1).astype("i8")
        u, inv = np.unique(q, axis=0, return_inverse=True); inv = inv.reshape(-1); tri = np.empty(len(me.loop_triangles) * 3, "i4"); me.loop_triangles.foreach_get("loops", tri); I = inv[tri].reshape(-1, 3)[:, [0, 2, 1]].reshape(-1)
        d = (u[:, :3] / 512).astype("<f4").tobytes() + (u[:, 3:6] / 64).astype("<f4").tobytes() + (u[:, 6:10] / 255).astype("<f4").tobytes() + I.astype("<i4").tobytes()
        T[ob.name] = [len(u), len(I), len(corps), [round(float(x), 3) for x in np.concatenate([lo, hi])]]; corps += d
        if "reperes" in ob: T[ob.name].append(json.loads(ob["reperes"]))
    j = json.dumps(T, separators=(",", ":")).encode(); j += b" " * (-len(j) % 4); os.makedirs(os.path.dirname(fichier), exist_ok=True)
    b = struct.pack("<I", len(j)) + j + corps; open(fichier, "wb").write(struct.pack("<I", len(b)) + zlib.compress(b, 9)); return len(b)


def matiere():
    m = bpy.data.materials.new("c"); m.use_nodes = True; T = m.node_tree; T.nodes.clear(); N = T.nodes.new
    a = N("ShaderNodeVertexColor"); a.layer_name = "Col"; g = N("ShaderNodeGamma"); g.inputs[1].default_value = 2.2; d = N("ShaderNodeBsdfDiffuse"); e = N("ShaderNodeEmission"); x = N("ShaderNodeMixShader"); s = N("ShaderNodeOutputMaterial")
    e.inputs[1].default_value = 1.05
    for p, q in ((a.outputs[0], g.inputs[0]), (g.outputs[0], d.inputs[0]), (g.outputs[0], e.inputs[0]), (a.outputs[1], x.inputs[0]), (e.outputs[0], x.inputs[1]), (d.outputs[0], x.inputs[2]), (x.outputs[0], s.inputs[0])): T.links.new(p, q)
    return m


def lumieres(fond=True):
    sc = bpy.context.scene; s = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN")); s.data.energy = 3.0; s.data.angle = .15; s.rotation_euler = (.75, -.25, .15); sc.collection.objects.link(s)
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; b = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND"); b.inputs[0].default_value = (.86, .91, 1, 1); b.inputs[1].default_value = .95
    c = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); c.data.type = "ORTHO"; sc.collection.objects.link(c); sc.camera = c
    sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.max_bounces = 2; sc.cycles.use_denoising = False; sc.view_settings.view_transform = "Standard"; sc.render.threads_mode = "FIXED"
    return c


def cadre(cam, obs, marge=1.06, asp=1.0):
    d = Vector((1, -1, .98)).normalized(); cam.rotation_euler = d.to_track_quat("Z", "Y").to_euler(); R = cam.rotation_euler.to_matrix(); X, Y = R.col[0], R.col[1]
    P = [o.matrix_world @ v.co for o in obs for v in o.data.vertices]; x = [p.dot(X) for p in P]; y = [p.dot(Y) for p in P]
    cam.location = X * (min(x) + max(x)) / 2 + Y * (min(y) + max(y)) / 2 + d * 40; cam.data.ortho_scale = max(max(x) - min(x), (max(y) - min(y)) * asp) * marge; cam.data.clip_end = 200


if __name__ == "__main__":
    q = sys.argv[1]; vide(); sc = bpy.context.scene
    if q == "export":
        t = {}
        for nom, f in tous(): ob = fabrique(nom, f); t[nom] = triangles(ob)
        ecrire(os.path.join(ICI, "..", "assets", "3d", "objets.bin")); s = os.path.join(ICI, "..", "assets", "3d", "objets.bin")
        print("objets", len(t), "triangles", sum(t.values()), "les plus lourds", sorted(((v, k) for k, v in t.items()), reverse=True)[:8], os.path.getsize(s))
    elif q == "planche":
        noms = dict(tous()); L = []; m = matiere(); x = 0
        for j, k in enumerate(sys.argv[3:]):
            x = 0 if k in MEUBLES else x
            for n in ([1, 2, 3, 4] if k in MEUBLES else [0]):
                nom = f"{k}_{n}" if n else "fixe_" + k; ob = fabrique(nom, noms[nom]); ob.data.materials.append(m); b = [v.co for v in ob.data.vertices]; w = max(v.x for v in b) - min(v.x for v in b)
                x += w / 2 + .5; ob.location = (x, -j * 4.2 if k in MEUBLES else 0, 0); x += w / 2 + .1; L.append(ob)
        bpy.context.view_layer.update(); cam = lumieres(); sc.render.threads = 1; cadre(cam, L, 1.03, 1.6); sc.world.node_tree.nodes["Background"].inputs[0].default_value = (.80, .86, .95, 1)
        sc.cycles.samples = 20; sc.render.resolution_x, sc.render.resolution_y = 1280, 800; sc.render.filepath = sys.argv[2]; bpy.ops.render.render(write_still=True)
        print({o.name: triangles(o) for o in L})
    elif q == "vignettes":
        i, n = int(sys.argv[2]), int(sys.argv[3]); D = os.path.join(ICI, "vignettes"); os.makedirs(D, exist_ok=True); m = matiere(); cam = lumieres(); sc.render.threads = 1
        sc.render.film_transparent = True; sc.cycles.samples = 24; sc.render.resolution_x = sc.render.resolution_y = 128; sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"
        for nom, f in [t for t in tous() if not t[0].startswith("fixe")][i::n]:
            ob = fabrique(nom, f); ob.data.materials.append(m); bpy.context.view_layer.update(); cadre(cam, [ob], 1.04); sc.render.filepath = os.path.join(D, nom + ".png"); bpy.ops.render.render(write_still=True); bpy.data.objects.remove(ob)
