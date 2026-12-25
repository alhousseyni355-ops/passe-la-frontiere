"""Les meubles refaits ou ajoutés dans la version 5. Chaque objet donne aussi ses repères au jeu :
  o.ecrans  : images animées [genre, largeur, hauteur, x, y, z, angle, colonnes, rangs]
  o.places  : sièges [x, y, z, angle, geste]        o.poste : où travaille l'employé [[x, y, z, angle, geste], …]
  o.solides : place prise au sol [x, z, l, p]       o.cases : emplacements des cassettes [x, y, z, angle]
  o.bandes  : papier qui défile [points, demi-largeur]   o.tapis_r : tapis roulants [x0, x1, y, z, genre]
  o.rouleaux: cylindres qui tournent [x, y, z0, z1, rayon]    o.lampes : têtes des projecteurs [x, y, z]"""
import math, random
from atelier import hexa, ton
from salles import (NOIR, ACIER, BLANC, NUIT, MARINE, ORANGE, OR, BOIS, ROUGE, CIEL, CHENE, GRIS, VERT, SAUGE, CORAIL, SARCELLE, LILAS, ANTHRA, BRUME, POLICE, MUR,
                    plat, rect, rond, arrondi, feuillage, magazine, sansev_petit, coupe_or, cadre, neon, plante, mousse, fauteuil_real)


# ---------------------------------------------------------------- Les fonds de studio
def lattes_bois(o, x, y, z, l, h, col=CHENE, pas=.085):
    """Un panneau de tasseaux de bois, comme dans les studios d'aujourd'hui."""
    o.b(x, y, z, l, h, .04, ton(col, -.55), 0); n = int(l / pas)
    for i in range(n): o.b(x - l / 2 + l / n * (i + .5), y, z + .035, l / n * .58, h, .035, ton(col, .05 * ((i * 3) % 4) - .05), 0)


def fond(o, n, y, z, col, accent, genre, bois=CHENE, demi=3.05):
    """Le fond d'un plateau : grand écran au milieu, tasseaux, colonnes de lumière. Il ne dépasse pas les murs."""
    H = 2.0 - y; L, h, Y = [None, (2.74, 1.10, .74), (3.3, 1.22, .56), (3.9, 1.36, .44), (4.3, 1.44, .38)][n]; noir = ton(col, -.55)
    if n == 1:
        for a in (-1.6, 0, 1.6): o.b(a, 0, z, 1.56, 1.98, .07, col if a else ton(col, -.12), .01)
    else:
        o.b(0, y, z, demi * 2, H, .10, noir, .015); w = demi - L / 2 - .16
        for s in (-1, 1):
            x = s * (L / 2 + .10 + w / 2)
            if n == 2: o.b(x, y + .04, z + .06, w - .04, H - .08, .03, col, 0)
            else: lattes_bois(o, x, y + .04, z + .06, w - .06, H - .08, bois)
            o.b(s * (demi - .035), y + .03, z + .07, .05, H - .06, .03, accent, 0, brille=n > 2)
        if n > 2: o.b(0, y + H - .035, z + .062, demi * 2 - .16, .028, .012, accent, 0, brille=True)
    o.b(0, y + Y - .05, z + .07, L + .10, h + .10, .04, NUIT, .008).b(0, y + Y, z + .092, L, h, .006, ton(col, .10), 0, brille=True)
    o.ecrans.append([genre, L, h, 0, y + Y + h / 2, z + .105, 0, 1, 1])
    if n == 4:
        for a in (-1, 1):                                  # deux ailes tournées vers les caméras
            with o.en(a * (demi + .36), y, z + .46, -a * 56): o.b(0, 0, 0, 1.0, H, .08, noir, .012).b(0, .10, .045, .84, H - .20, .012, col, 0, brille=True); [o.b(0, .22 + i * .27, .054, .84 * (.35 + .55 * ((i * 5 + 2) % 7) / 7), .09, .005, [accent, ton(col, .45), ton(col, .25)][i % 3], 0, brille=True) for i in range(6)]


def estrade(o, n, z, l, p, col, accent):
    """L'estrade à deux tons, bordée de lumière."""
    if n < 2: return
    o.prisme(arrondi(0, z, l, p, .45), 0, .10, ton(col, -.35), "y"); plat(o, arrondi(0, z, l - .16, p - .16, .40), .102, col)
    if n > 2: o.prisme(arrondi(0, z, l + .05, p + .05, .47), .035, .062, accent, "y", brille=True)


# ---------------------------------------------------------------- Météo et interview
def meteo(o, n):
    """Le coin météo : un grand écran où passent les nuages, et la marque au sol du présentateur."""
    L, h, Y = [None, (1.70, 1.00, .80), (2.10, 1.20, .62), (2.50, 1.34, .50), (2.80, 1.44, .44)][n]; y = 0 if n < 2 else .10; z = -.95; C = "2a8fd8"
    estrade(o, n, .05, L + 1.0, 2.4, ["", "", "3d7fb0", "2f6d9f", "245c8c"][n], "9fe0ff"); H = 2.0 - y
    if n == 1:
        for a in (-1, 1): o.tige([(a * .7, 0, z + .22), (a * .62, 1.86, z)], .022, CHENE).tige([(a * .7, 0, z - .22), (a * .62, 1.86, z)], .022, CHENE)
    else:
        o.b(0, y, z, L + .84, H, .10, "1b4f7c", .015)
        for s in (-1, 1):
            x = s * (L / 2 + .23)
            if n > 2: lattes_bois(o, x, y + .04, z + .06, .30, H - .08, "9fc4dd")
            o.b(s * (L / 2 + .40), y + .03, z + .07, .04, H - .06, .02, "9fe0ff", 0, brille=n > 2)
    o.b(0, y + Y - .05, z + .06, L + .10, h + .10, .05, NUIT, .01).b(0, y + Y, z + .088, L, h, .006, C, 0, brille=True); o.ecrans.append(["meteo", L, h, 0, y + Y + h / 2, z + .10, 0, 1, 1])
    plat(o, rond(L * .36, .42, .30, 24), y + .012, "ffd23f"); plat(o, rond(L * .36, .42, .24, 24), y + .014, "2f6d9f" if n > 1 else "4a5568")
    if n > 1:                                               # le petit pupitre et sa manette
        o.c(-L * .42, y, .55, .12, .03, NOIR, n=12).c(-L * .42, y + .03, .55, .02, .82, ACIER, n=6).b(-L * .42, y + .84, .55, .36, .03, .26, BLANC, .006, rx=14)
    if n > 2: o.s_(-L * .5 - .1, y + .34, .35, .22, .22, .22, "3f8fd0", 16, 10).c(-L * .5 - .1, y, .35, .15, .12, BLANC, .06, 14); [o.s_(-L * .5 - .1 + a, y + .34 + b, .35 + c, .10, .09, .07, "6fbf73", 7, 5) for a, b, c in ((.10, .10, .14), (-.08, -.04, .18), (.02, .17, .05))]
    if n > 3: o.c(L * .5 + .25, y, .15, .10, .03, NOIR, n=12).tige([(L * .5 + .25, y, .15), (L * .5 + .25, y + 1.25, .15)], .014, BLANC, 6); [o.tige([(L * .5 + .25, y + 1.22, .15), (L * .5 + .25 + math.cos(a) * .15, y + 1.22, .15 + math.sin(a) * .15)], .008, BLANC, 4).s_(L * .5 + .25 + math.cos(a) * .17, y + 1.22, .15 + math.sin(a) * .17, .045, .045, .045, ROUGE, 8, 5) for a in (.3, 2.4, 4.5)]
    o.poste = [[L * .36, y, .42, -22, "meteo"]]; o.solides = [[-L / 2 - .4, z - .12, L + .8, .30], [-L * .42 - .2, .35, .4, .4]]


def fauteuil_club(o, x, y, z, ry, col, n):
    """Un fauteuil d'interview, rond et confortable."""
    with o.en(x, y, z, ry):
        o.b(0, .10, 0, .74, .26, .68, ton(col, -.12), .05, seg=2).b(0, .33, .06, .56, .13, .54, ton(col, .10), .045, seg=2).b(0, .34, -.28, .74, .50 if n < 4 else .62, .16, col, .05, rx=-8, seg=2)
        for s in (-1, 1): o.b(s * .33, .30, .02, .12, .28, .64, col, .04, seg=2); [o.b(s * .28, 0, b, .05, .10, .05, CHENE if n > 2 else NOIR, 0) for b in (-.24, .24)]


def salon(o, n):
    """Le salon d'interview : deux fauteuils face à face, un fond élégant, des micros."""
    y = 0 if n < 2 else .10; z = -1.30; C = [None, "7a8699", "2f7f79", "1f6f78", "17505e"][n]; F = [None, "8a5a34", ORANGE, "d9704a", "c9582f"][n]; H = 2.0 - y; D = [0, 1.5, 1.75, 1.95, 2.05][n]
    estrade(o, n, .0, D * 2 + .1, 3.0, ["", "", "5c7f86", "3f6a74", "2b5460"][n], "ffd9a8")
    if n == 1: [o.b(a, 0, z, 1.0, 1.9, .06, C if a else ton(C, .12), .01) for a in (-1.02, 0, 1.02)]; cadre(o, 0, .95, .8, .6, "ville", CHENE, 1, z + .03)
    else:
        o.b(0, y, z, D * 2, H, .10, ton(C, -.4), .012)
        for s in (-1, 1): lattes_bois(o, s * (D - .52), y + .03, z + .06, .96, H - .06, CHENE if n < 4 else "8a5a3a")
        L, h, Y = [None, None, (1.30, .84, .82), (1.62, 1.02, .66), (1.90, 1.14, .56)][n]; o.b(0, y + Y - .04, z + .07, L + .08, h + .08, .04, NUIT, .008).b(0, y + Y, z + .092, L, h, .006, "2f7f86", 0, brille=True); o.ecrans.append(["interview", L, h, 0, y + Y + h / 2, z + .105, 0, 1, 1])
        if n > 2: o.b(0, y + H - .03, z + .06, D * 2 - .1, .026, .012, "ffd9a8", 0, brille=True)
        plat(o, rond(0, .15, 1.30, 36, .95), y + .010, ["", "", "e8dcc4", "f1e7d4", "efe6d6"][n]); plat(o, rond(0, .15, 1.12, 36, .80), y + .012, ["", "", "d3b98f", "8fb0b4", "24525e"][n])
    fauteuil_club(o, -.80, y, .05, 38, F, n); fauteuil_club(o, .80, y, .05, -38, F, n)
    o.c(0, y, .42, .16, .03, NOIR, n=16).c(0, y + .03, .42, .03, .36, ACIER if n < 4 else "c99a3a", n=8).c(0, y + .39, .42, .34, .035, CHENE if n < 3 else "f7f4ee", n=26); sansev_petit(o, 0, y + .425, .34, 3); [o.c(a, y + .425, .52, .028, .09, "bfe0ee", .032, 9) for a in (-.17, .17)]
    if n > 2: o.c(D - .35, y, -.75, .14, .03, NOIR, n=14).c(D - .35, y + .03, -.75, .014, 1.18, NOIR, n=6).c(D - .35, y + 1.16, -.75, .17, .24, "ffe9b8", .12, 16, brille=True)
    if n > 1:
        with o.en(-D + .32, y, -.80): plante(o, 1.25 if n < 4 else 1.55, BLANC, 5)
    if n > 3: o.b(D - .95, y, -.98, .5, .55, .26, "c99a3a", .01); coupe_or(o, D - .95, y + .55, -.98, 1.4)
    o.poste = [[-.80, y, .10, 38, "ecoute"]]; o.places = [[.80, y, .10, -38, "assis"]]; o.solides = [[-D, z - .1, D * 2, .28], [-1.2, -.35, .8, .8], [.4, -.35, .8, .8], [-.34, .1, .68, .66]]


# ---------------------------------------------------------------- Loges et cuisine
def coiffeuse(o, n):
    """La table de maquillage et son miroir entouré de lampes."""
    l = [0, 1.25, 1.45, 1.65, 1.80][n]; T = [None, CHENE, BLANC, "3a2a34", "f7f0ea"][n]; B = [None, "8a94a3", "c99a3a", "d9b56a", "d9b56a"][n]
    o.b(0, .72, 0, l, .05, .50, T, .01)
    for s in (-1, 1): o.b(s * (l / 2 - .19), .05, 0, .34, .67, .44, ton(T, -.12), .008); [o.b(s * (l / 2 - .19), .10 + i * .21, .222, .30, .18, .012, T, 0).b(s * (l / 2 - .19), .18 + i * .21, .23, .08, .018, .012, B, 0) for i in range(3)]
    w, h = l * .72, .80 if n < 4 else .92; o.b(0, .82, -.20, w + .12, h + .12, .05, B, .012).b(0, .88, -.172, w, h, .006, "bfdcea", 0, brille=n > 1).b(-w * .18, .95, -.168, .06, h - .20, .003, "e6f4fa", 0, rz=-14, brille=n > 1)
    for i in range(3 + n):
        for s in (-1, 1): o.s_(s * (w / 2 + .03), .92 + i * (h - .06) / (2 + n), -.165, .028, .028, .028, "fff3cf", 8, 5, True)
    if n > 1: [o.s_(-w / 2 + .10 + i * (w - .2) / 4, .82 + h + .06, -.165, .028, .028, .028, "fff3cf", 8, 5, True) for i in range(5)]
    al = random.Random(n); [o.c(-l * .30 + i * .075, .77, -.06 + .05 * (i % 2), .020, al.uniform(.06, .13), al.choice([ROUGE, CORAIL, "f0b6c8", B, NOIR, BLANC]), .016, 8) for i in range(3 + n * 2)]; o.b(l * .28, .77, .02, .24, .03, .16, NOIR, 0); [o.b(l * .28 - .08 + i * .055, .80, .02, .04, .006, .12, [CORAIL, "f0b6c8", "c98f5c", ROUGE][i], 0) for i in range(4)]
    if n > 2: o.c(l * .10, .77, -.02, .035, .16, "f0b6c8", .05, 10); feuillage(o, l * .10, .92, -.02, .20, .12, 8, 3, .03, "ef7e96", 3)
    col = [None, "8a94a3", CORAIL, "a5566f", "d98aa0"][n]
    if n < 3: o.c(0, 0, .72, .20, .03, NOIR, n=14).c(0, .03, .72, .03, .36, ACIER, n=8).c(0, .39, .72, .20, .08, col, n=18, bis=.015)
    else: o.c(0, 0, .72, .22, .03, B, n=16).c(0, .03, .72, .03, .34, B, n=8).b(0, .37, .72, .46, .10, .44, col, .03, seg=2).b(0, .46, .93, .46, .34, .08, col, .03, rx=8, seg=2)
    o.places = [[0, 0, .70, 180, "assis"]]; o.poste = [[.62, 0, .82, -118, "soigne"]]; o.solides = [[-l / 2, -.3, l, .58], [-.22, .48, .44, .5]]


def portant(o, n):
    """Les vestes et les robes de l'antenne, bien rangées."""
    l = [0, 1.1, 1.3, 1.5, 1.6][n]; H = 1.42; c = [None, ACIER, NOIR, NOIR, "c99a3a"][n]
    for s in (-1, 1): o.b(s * l / 2, .06, 0, .035, H, .035, c, 0).b(s * l / 2, .05, 0, .05, .035, .50, c, 0); [o.c(s * l / 2, .03, b * .22 - .015, .035, .03, "14161b", n=8, axe="z") for b in (-1, 1)]
    o.b(0, H + .04, 0, l, .03, .03, c, 0).b(0, .14, 0, l, .02, .02, c, 0); m = 4 + n * 2; al = random.Random(n + 2); V = [MARINE, "8d95a3", ORANGE, "2f7f79", NOIR, BLANC, ROUGE, LILAS, "c98f5c", "3f5f93"]
    for i in range(m):
        x = -l / 2 + .10 + (l - .2) * i / (m - 1); q = V[(i * 3 + n) % 10]; h = al.uniform(.56, .74); o.prisme([(-.20, H - .10 - h), (.20, H - .10 - h), (.19, H - .16), (.05, H - .06), (-.05, H - .06), (-.19, H - .16)], x - .030, x + .030, q, "x").b(x, H - .07, 0, .010, .12, .010, ACIER, 0)
        if i % 3 == 0: o.b(x + .032, H - .34, .02, .003, .16, .05, ton(q, .45), 0)
    if n > 1: [o.b(-l / 2 + .22 + i * .36, .16, 0, .30, .16, .24, ["d8ae78", CORAIL, BRUME, MARINE][i % 4], .01) for i in range(int(l / .38))]
    if n > 2: o.b(-l * .25, H + .06, 0, .24, .06, .24, CHENE, .01).c(-l * .25, H + .12, 0, .08, .09, "7a5a44", .07, 12); o.b(l * .22, H + .06, 0, .30, .15, .22, "a5566f", .015)
    o.solides = [[-l / 2 - .05, -.26, l + .1, .52]]


def cuisine(o, n):
    """La kitchenette : évier, plaques et four, hotte, carrelage."""
    l = [0, 1.6, 2.3, 2.9, 3.15][n]; T = [None, "c9ced6", BLANC, "f1ece2", "2f5a4c"][n]; P = [None, CHENE, CHENE, "4a5364", "f3efe6"][n]; k = max(2, int(l / .56)); w = l / k; four = k - 2 if k > 2 else 1
    for i in range(k):
        x = -l / 2 + w * (i + .5)
        if i == four and n > 1: o.b(x, .06, 0, w - .01, .80, .58, ACIER, .006).b(x, .14, .292, w - .10, .42, .012, NUIT, 0).b(x, .20, .299, w - .18, .28, .004, "ffb46a" if n > 2 else "3a4150", 0, brille=n > 2).b(x, .62, .31, w - .12, .025, .025, BLANC, 0); [o.c(x - .14 + q * .09, .74, .29, .018, .025, NOIR, n=8, axe="z") for q in range(4)]
        else: o.b(x, .08, -.01, w - .01, .78, .56, T, .006).b(x, .13, .272, w - .05, .68, .012, ton(T, .07), 0).b(x + w * .30, .62, .285, .018, .13, .016, ACIER if n < 4 else OR, 0)
    o.b(0, 0, -.04, l - .06, .08, .50, NOIR, 0).b(0, .86, 0, l + .03, .045, .64, P, .008); fx = -l / 2 + w * (four + .5)
    o.b(fx, .905, .02, w - .06, .010, .46, NOIR, 0); [o.c(fx + a * .12, .915, .02 + b * .11, .075, .004, "3a3f4a" if (a, b) != (-1, 1) else "ff5a3c", n=16, brille=(a, b) == (-1, 1)) for a in (-1, 1) for b in (-1, 1)]
    if n > 1: o.c(fx + .12, .919, .13, .095, .12, ROUGE if n < 4 else OR, n=16).c(fx + .12, 1.039, .13, .10, .015, ACIER, n=16).c(fx + .12, 1.05, .13, .018, .03, NOIR, n=8)
    ex = -l / 2 + w * (.5 if four else 1.5) + (.0 if k < 4 else w * .5); o.b(ex, .895, .02, .52, .014, .40, "dfe4ea", 0).b(ex, .80, .02, .42, .108, .30, "aab3bd", 0).b(ex, .911, .02, .40, .002, .28, "8f99a6", 0).tige([(ex, .90, -.20), (ex, 1.18, -.20), (ex, 1.20, -.06), (ex, 1.14, -.04)], .016, ACIER, 6)
    o.b(ex + .36, .905, .06, .07, .16, .07, "43a05f", .01)
    if n > 1: o.b(0, .905, -.295, l, .52, .02, ["", "", "dfe8ee", "e9ddc8", "dbe9e2"][n], 0); [o.b(-l / 2 + .1 + i * .2, .905, -.283, .008, .52, .003, BLANC, 0) for i in range(int(l / .2))]; [o.b(0, 1.03 + j * .13, -.283, l, .008, .003, BLANC, 0) for j in range(3)]
    if n > 2:
        o.prisme([(fx - .30, 1.50), (fx + .30, 1.50), (fx + .13, 1.72), (fx - .13, 1.72)], -.28, .10, ACIER, "z").b(fx, 1.72, -.14, .22, .20, .20, ACIER, 0).b(fx, 1.495, -.08, .40, .008, .20, "fff3cf", 0, brille=True)
        for i in range(k):
            if i != four: x = -l / 2 + w * (i + .5); o.b(x, 1.42, -.17, w - .02, .48, .28, T, .006).b(x + w * .30, 1.46, -.02, .016, .12, .014, ACIER if n < 4 else OR, 0)
    kx = l / 2 - .22; o.b(kx, .905, -.02, .24, .30, .24, NOIR, .012).b(kx, .95, .10, .16, .12, .06, ANTHRA, 0).c(kx, .92, .11, .030, .07, BLANC, .034, 9)
    if n > 2: [o.c(ex - .34 - i * .09, .905, -.14, .034, .12 + .03 * i, [ORANGE, SAUGE, OR][i], n=10) for i in range(2)]
    o.solides = [[-l / 2, -.34, l, .72]]


def frigo(o, n):
    H = [0, .95, 1.55, 1.70, 1.78][n]; l = [0, .56, .64, .78, .92][n]; c = [None, BLANC, "cfd6de", ROUGE, "3a4150"][n]
    o.b(0, .03, 0, l, H, .62, c, .03, seg=2)
    if n < 4: o.b(0, H * .66, .312, l - .02, .012, .006, ton(c, -.4), 0).b(-l / 2 + .08, H * .30, .33, .030, H * .26, .035, ACIER, 0); (o.b(-l / 2 + .08, H * .72, .33, .030, H * .16, .035, ACIER, 0) if n > 1 else None)
    else: o.b(0, .06, .312, .010, H - .06, .006, NOIR, 0); [o.b(s * .06, .55, .33, .030, .80, .035, ACIER, 0) for s in (-1, 1)]; o.b(-.24, 1.02, .315, .22, .34, .010, NOIR, 0).b(-.24, 1.26, .322, .16, .05, .004, CIEL, 0, brille=True)
    al = random.Random(n); [o.b(l * al.uniform(-.05, .38), H * (.40 + .13 * i), .316, .075, .085, .004, [OR, "9fd0ff", BLANC, CORAIL][i], 0, rz=al.uniform(-12, 12)) for i in range(4)]
    o.solides = [[-l / 2, -.32, l, .66]]


def microondes(o, n):
    """La table pliante : micro-ondes, bouilloire, cafetière et de quoi grignoter."""
    l = [0, .95, 1.15, 1.35, 1.50][n]; T = [None, "d9dee5", BLANC, CHENE, "f3efe6"][n]; o.b(0, .74, 0, l, .035, .56, T, .008)
    for s in (-1, 1): o.tige([(s * (l / 2 - .08), 0, -.22), (s * (l / 2 - .14), .74, .20)], .016, ACIER, 5).tige([(s * (l / 2 - .08), 0, .22), (s * (l / 2 - .14), .74, -.20)], .016, ACIER, 5)
    x = -l / 2 + .32; o.b(x, .775, -.04, .52, .30, .38, [None, BLANC, "cfd6de", NOIR, ACIER][n], .012).b(x - .06, .805, .152, .34, .24, .006, NUIT, 0).b(x - .06, .84, .157, .24, .16, .003, "ffcf7a", 0, brille=True).b(x + .19, .97, .153, .09, .06, .004, "43d17e", 0, brille=True); [o.b(x + .19, .82 + i * .045, .153, .07, .025, .004, GRIS, 0) for i in range(3)]
    q = l / 2 - .22; o.c(q, .775, -.02, .075, .17, ACIER if n < 4 else ROUGE, .060, 14).c(q, .945, -.02, .05, .03, NOIR, n=12).tige([(q + .07, .80, -.02), (q + .13, .84, -.02), (q + .12, .93, -.02), (q + .05, .94, -.02)], .012, NOIR, 5)
    [o.c(q - .20 - i * .085, .775, .12, .030, .075, [ORANGE, BLANC, MARINE][i], .035, 9) for i in range(min(3, n + 1))]
    if n > 1: o.b(0, .20, 0, l - .30, .03, .44, T, 0); [o.b(-l / 2 + .30 + i * .28, .23, 0, .24, .18, .30, ["d8ae78", CORAIL, SAUGE, "9fc4dd"][i], .008) for i in range(n)]
    if n > 2: o.c(.10, .775, -.10, .11, .02, BLANC, n=16); [o.s_(.10 + math.cos(a) * .05, .82, -.10 + math.sin(a) * .05, .042, .040, .042, c, 8, 5) for a, c in ((0, ROUGE), (2.1, "f0a02e"), (4.2, "7fb53f"))]
    if n > 3: o.b(x, 1.08, -.04, .44, .05, .30, CHENE, .008); [o.s_(x - .14 + i * .14, 1.15, -.04, .06, .035, .085, "d99a4e", 8, 5) for i in range(3)]
    o.solides = [[-l / 2, -.3, l, .6]]


def tablecafe(o, n):
    """Une table ronde de la salle de pause, avec ses chaises."""
    k = [0, 2, 3, 4, 4][n]; r = .46; T = [None, "d9dee5", BLANC, BLANC, "f7f4ee"][n]; C = [None, ["8a94a3"], ["e0a24a", SARCELLE], ["7a4a68", SARCELLE], ["d9704a", "2f5a4c"]][n]
    o.c(0, 0, 0, .24, .03, NOIR if n < 4 else "c99a3a", n=18).c(0, .03, 0, .035, .68, ACIER if n < 4 else "c99a3a", n=8).c(0, .71, 0, r, .035, T, n=28).c(0, .70, 0, r - .012, .012, ton(T, -.3), n=28)
    for i in range(k):
        a = 45 + i * 360 / k; c = C[i % len(C)]; A = math.radians(a)
        with o.en(math.cos(A) * .80, 0, math.sin(A) * .80, -a - 90):
            [o.b(s * .17, 0, b * .16, .028, .42, .028, NOIR if n < 4 else CHENE, 0) for s in (-1, 1) for b in (-1, 1)]; o.b(0, .42, .01, .42, .06 if n < 3 else .09, .40, c, .02, seg=2).b(0, .60 if n < 3 else .52, -.20, .42, .26 if n < 3 else .38, .05 if n < 3 else .08, c, .02, rx=-8, seg=2)
            if n < 3: [o.b(s * .16, .46, -.19, .025, .18, .025, NOIR, 0) for s in (-1, 1)]
        o.places.append([math.cos(A) * .80, 0, math.sin(A) * .80, -a - 90, "assis"])
    o.b(.10, .745, -.12, .17, .07, .11, [None, "9fc4dd", CORAIL, SAUGE, MARINE][n], .008).b(.10, .815, -.12, .06, .03, .03, BLANC, 0); o.solides = [[-1.0, -.72, 2.0, 1.44], [-.72, -1.0, 1.44, 2.0]]


# ---------------------------------------------------------------- Accueil
def comptoir(o, n):
    """Le comptoir de l'accueil : trois côte à côte font une longue banque. L'hôte est du côté +Z, les visiteurs du côté -Z."""
    l = 2.16; c, d, e = [None, (CHENE, "8a5a34", None), (BLANC, MARINE, ORANGE), ("eef1f5", "2f6fd6", ORANGE), (BLANC, MARINE, "ffb061")][n]
    o.b(0, 0, -.06, l, .08, .48, NUIT, 0).b(0, .08, -.08, l, .90, .46, c, .012).b(0, .98, -.12, l, .05, .66, d, .01)
    if n == 1: [o.b(a, .16, -.318, .60, .74, .018, ton(CHENE, .12), 0) for a in (-.7, 0, .7)]
    elif n == 2: o.b(0, .34, -.318, l, .16, .016, ORANGE, 0)
    else:
        for s in (-1, 1): [o.b(s * (.52 + i * .095), .10, -.322, .055, .86, .028, ton(CHENE, .04 * (i % 3)), 0) for i in range(6)]
        o.b(0, .14, -.322, .86, .78, .02, MARINE if n < 4 else NUIT, 0); k = len(o.col); o.texte(0, .42, -.336, "EMPIRE PRESSE" if n < 4 else "EP", .16 if n < 4 else .30, BLANC if n < 4 else e, POLICE, larg=.74 if n < 4 else None, ry=180)
        if n > 3: o.col[k:] = [q[:3] + (0.0,) for q in o.col[k:]]
        o.b(0, .955, -.325, l, .022, .02, e, 0, brille=True).b(0, .085, -.325, l, .022, .02, e, 0, brille=n > 3)
    o.b(0, .70, .30, l - .1, .035, .36, CHENE if n < 3 else BLANC, 0); [o.b(a * (l / 2 - .08), 0, .24, .05, .70, .30, ton(c, -.15), 0) for a in (-1, 1)]
    ecran_bureau(o, -.42, .735, .22, .48, .30, g=n); o.b(-.42, .735, .42, .40, .014, .13, NOIR if n > 1 else "d9d3c4", 0)
    if n > 2: ecran_bureau(o, .48, .735, .22, .48, .30, g=n + 4)
    o.b(.12, .735, .36, .15, .05, .18, NUIT, .006).b(.12, .785, .36, .16, .025, .05, NUIT, 0); magazine(o, .72, 1.03, -.12, 8, ROUGE); magazine(o, .74, 1.042, -.12, -4, MARINE)
    if n > 1: sansev_petit(o, -.82, 1.03, -.12, n, ORANGE if n < 4 else BLANC); o.b(.22, 1.03, -.22, .22, .13, .012, "cfe6f7", 0, rx=-14)
    if n > 2: o.c(-.50, 1.03, -.16, .055, .03, "c99a3a", n=14).s_(-.50, 1.06, -.16, .045, .035, .045, OR, 10, 6, coupe=0)
    chaise_bureau(o, -.15, .84, 180, n, MARINE if n < 4 else NOIR); o.poste = [[-.15, 0, .84, 180, "tape"]]; o.solides = [[-1.08, -.46, 2.16, .94], [-.5, .45, .7, .75]]


def ecran_bureau(o, x, y, z, l, h, ry=0, c="1d4f8f", g=0):
    with o.en(x, y, z, ry): o.b(0, 0, -.02, .18, .012, .13, NOIR, 0).b(0, .01, -.03, .04, .11, .02, NOIR, 0).b(0, .09, 0, l, h, .025, NOIR, 0).b(0, .10, .014, l - .024, h - .024, .003, c, 0, brille=True).b(-l * .12, .10 + h * .36, .018, l * .52, h * .42, .002, ["6fd3a8", "ffd27a", "ff9d7a", "9fd0ff"][g % 4], 0, brille=True).b(l * .30, .10 + h * .36, .018, l * .22, h * .42, .002, ton(c, .7), 0, brille=True).b(0, .10 + h * .12, .018, l * .80, h * .12, .002, ORANGE, 0, brille=True)


def chaise_bureau(o, x, z, ry, n, col):
    with o.en(x, 0, z, ry):
        for i in range(5):
            with o.en(0, 0, 0, i * 72 + 20): o.b(.15, .05, 0, .28, .03, .045, NOIR, 0).c(.27, .03, -.02, .03, .04, NOIR, n=7, axe="z")
        o.c(0, .07, 0, .028, .34, ACIER, n=8).b(0, .41, .01, .48, .08, .46, col, .028, seg=2).b(0, .52, -.225, .06, .14, .035, NOIR, 0).b(0, .58, -.235, .45, [0, .34, .44, .54, .62][n], .07, col, .028, rx=-7, seg=2)


def sieges(o, n):
    """Une rangée de sièges de la salle d'attente."""
    l = 2.24; X = [(-.72, 0, .72)] * 3 + [(-.84, -.28, .28, .84)] * 2; X = X[n]; w = [0, .66, .66, .53, .54][n]; c = [None, "8a94a3", "5b8fb9", "2f7f8a", "2f5d9c"][n]
    if n < 4:
        o.b(0, .30, 0, l - .1, .05, .06, ACIER, 0)
        for a in (-.86, .86): o.b(a, 0, 0, .05, .30, .05, ACIER, 0).b(a, 0, 0, .07, .025, .50, ACIER, 0)
        for x in X: o.b(x, .36, .03, w, .05 if n < 3 else .09, .50, c, .015, seg=2).b(x, .46, -.23, w, .46, .05 if n < 3 else .09, c, .015, rx=-10, seg=2)
        for x in ([-1.09, -.36, .36, 1.09] if n < 3 else [-1.12, 0, 1.12]): o.b(x, .40, .02, .04, .21, .38, NOIR, 0)
    else:
        o.b(0, .06, 0, l, .10, .70, NUIT, 0).b(0, .07, .352, l, .035, .008, "ffb061", 0, brille=True).b(0, .15, 0, l, .20, .74, ton(c, -.18), .03).b(0, .36, -.31, l, .44, .16, c, .05, rx=-6, seg=2)
        for x in X: o.b(x, .33, .05, w, .13, .60, ton(c, .10), .035, seg=2)
        for s in (-1, 1): o.b(s * (l / 2 + .02), .15, .0, .12, .42, .74, c, .035, seg=2)
        o.b(-.84, .46, -.12, .30, .26, .10, ORANGE, .04, rx=-18, seg=2).b(.28, .46, -.12, .30, .26, .10, "f3e4cb", .04, rx=-18, seg=2)
    o.places = [[x, 0, .06, 0, "assis"] for x in X]; o.solides = [[-1.16, -.38, 2.32, .78]]


# ---------------------------------------------------------------- Studio
def gradin(o, n):
    """La tribune : le public regarde +Z, vers le plateau. Les rangs montent vers l'arrière."""
    R, k = [None, (2, 5), (3, 5), (3, 6), (4, 6)][n]; L = 3.66; c = [None, "7a8699", "2f6fd6", "c5404a", "d9552f"][n]; b = [None, CHENE, "5a6478", "3a4358", "262e42"][n]
    for r in range(R):
        z = 1.02 - r * .74; h = .06 + r * .22
        o.b(0, 0, z - .03, L + .06, h, .74, ton(b, -.06 * (r % 2)), .008 if r == 0 else 0)
        if n > 2: o.b(0, h - .035, z + .343, L + .02, .022, .008, "ffb061" if n > 3 else ACIER, 0, brille=n > 3)
        for i in range(k):
            x = -L / 2 + L / k * (i + .5); w = L / k - .07
            if n == 1: o.b(x, h + .36, .0 + z, w, .05, .36, c, 0).b(x, h, z, .06, .36, .28, NOIR, 0)
            else: o.b(x, h, z - .02, .08, .34, .28, NOIR, 0).b(x, h + .34, z + .02, w, .09, .42, c, .018).b(x, h + .42, z - .20, w, .40, .08, ton(c, -.08), .018, rx=-6)
            o.places.append([round(x, 3), h, round(z + .02, 3), 0, "assis"])
    H = .06 + (R - 1) * .22; z1 = 1.02 - (R - 1) * .74 - .42
    if n > 1:                                               # la rambarde du fond et des côtés
        for s in (-1, 1): o.tige([(s * (L / 2 + .03), .06, 1.30), (s * (L / 2 + .03), .56, 1.30), (s * (L / 2 + .03), H + .60, z1), (s * (L / 2 + .03), 0, z1)], .018, ACIER if n < 4 else "ffb061", 5)
    o.solides = [[-L / 2 - .05, z1, L + .1, 1.40 - z1]]


def lumiere(o, n):
    """Un projecteur sur pied, tourné vers +Z."""
    for i in range(3): a = math.radians(30 + i * 120); o.tige([(math.cos(a) * .36, .02, math.sin(a) * .36), (0, .55, 0)], .016, NOIR, 5).c(math.cos(a) * .36, 0, math.sin(a) * .36, .035, .03, NOIR, n=8)
    H = [0, 1.55, 1.62, 1.70, 1.76][n]; o.c(0, .38, 0, .022, H - .38, GRIS, n=7); T = [None, [(0, 0)], [(0, 0)], [(-.30, 0), (.30, 0)], [(-.44, 0), (0, .16), (.44, 0)]][n]
    if len(T) > 1: o.b(0, H - .06, 0, abs(T[0][0]) * 2 + .1, .035, .035, NOIR, 0)
    for x, dy in T:
        with o.en(x, H + dy, 0, -x * 26, 24):
            if n == 1: o.b(0, -.02, 0, .46, .34, .16, NOIR, .015).b(0, .01, .083, .40, .28, .006, "fff6df", 0, brille=True)
            elif n == 4: o.b(0, -.05, 0, .40, .40, .10, NOIR, .012).b(0, -.02, .053, .34, .34, .006, "fff8e6", 0, brille=True).b(0, .10, -.12, .20, .14, .14, ANTHRA, .01); [o.b(s * .22, -.05, .10, .012, .40, .18, NOIR, 0, ry=s * 24) for s in (-1, 1)]
            else: o.c(0, .08, -.22, .10, .16, ANTHRA, .13, 12, "z").c(0, .08, -.06, .13, .16, NOIR, .15, 14, "z").c(0, .08, .10, .135, .010, "fff1c4", n=16, axe="z", brille=True); [o.b(0, .08 + s * .16 - .005, .18, .28, .010, .16, NOIR, 0, rx=-26 * s) for s in (-1, 1)]; [o.b(s * .16, -.02, .18, .010, .20, .16, NOIR, 0, ry=26 * s) for s in (-1, 1)]
        o.lampes.append([x, H + dy + .04, .14])
    if n > 1: o.b(.05, .10, .05, .20, .12, .16, ORANGE, .01)          # le sac de lest
    o.solides = [[-.38, -.38, .76, .76]]


# ---------------------------------------------------------------- Régie et archives
def regiemur(o, n):
    """Le mur d'écrans géant de la régie."""
    L, h, Y, c, r = [None, (2.6, .86, .92, 3, 1), (4.2, 1.10, .74, 4, 2), (5.6, 1.26, .62, 6, 3), (6.9, 1.40, .52, 8, 4)][n]; C = [None, "4a5364", "2f3950", "232c42", "171e32"][n]
    o.b(0, 0, -.02, L + .30, Y + h + .10, .16, C, .012).b(0, Y - .05, .07, L + .10, h + .10, .04, NOIR, .008).b(0, Y, .092, L, h, .006, "0f2246", 0, brille=True); o.ecrans.append(["regie", L, h, 0, Y + h / 2, .105, 0, c, r])
    if n > 1: o.b(0, .06, .14, L, Y - .16, .22, ton(C, .10), .01); m = int(L / .55); al = random.Random(n); [o.b(-L / 2 + L / m * (i + .5), .12, .255, L / m - .05, Y - .30, .008, ton(C, -.1), 0) for i in range(m)]; [o.b(-L / 2 + .12 + i * .16, Y - .20, .262, .05, .025, .006, al.choice(["43d17e", CIEL, ORANGE, "43d17e", ROUGE]), 0, brille=True) for i in range(int(L / .16) - 1)]
    if n > 2: o.b(0, Y + h + .055, .10, L + .06, .022, .02, CIEL, 0, brille=True); [o.b(s * (L / 2 + .10), Y - .05, .10, .05, h + .10, .02, CIEL if n > 3 else ORANGE, 0, brille=True) for s in (-1, 1)]
    o.solides = [[-L / 2 - .15, -.12, L + .3, .42]]


def murinfo(o, n):
    """Les écrans d'information de la rédaction."""
    L, h, Y, c, r = [None, (1.45, .80, .84, 1, 1), (2.10, .90, .76, 2, 1), (2.45, 1.06, .66, 2, 1), (2.75, 1.16, .60, 3, 2)][n]
    o.b(0, 0, -.02, L + .20, Y + h + .08, .10, [None, "8a94a3", "4a5364", "2b3345", NUIT][n], .012).b(0, Y - .04, .045, L + .08, h + .08, .03, NOIR, 0).b(0, Y, .062, L, h, .006, "0f2246", 0, brille=True).b(0, Y - .20, .045, L, .10, .02, ROUGE, 0, brille=n > 1); o.ecrans.append(["jt", L, h, 0, Y + h / 2, .072, 0, c, r]); o.texte(0, Y - .185, .057, "INFO EN CONTINU", .06, BLANC, POLICE)
    o.solides = [[-L / 2 - .1, -.12, L + .2, .3]]


def etagere(o, n):
    """Une armoire d'archives. Elle est vide : le jeu y range les cassettes une par une."""
    H, R, C = [None, (1.45, 3, 4), (1.65, 3, 6), (1.80, 4, 6), (1.90, 4, 8)][n]; L = 2.05; P = .42; c = [None, CHENE, "8a5a3a", "5a6a80", MARINE][n]
    o.b(0, 0, -P / 2 + .015, L, H, .03, ton(c, -.45), 0).b(0, 0, 0, L, .07, P, ton(c, -.2), 0).b(0, H, 0, L + .04, .04, P + .03, ton(c, .08), .006); hh = (H - .07) / R
    for a in (-1, 1): o.b(a * (L / 2 - .02), .0, 0, .04, H, P, c, 0)
    if n > 2: o.b(0, .07, 0, .03, H - .07, P - .02, c, 0)
    for j in range(R):
        y = .07 + j * hh; o.b(0, y, 0, L - .06, .025, P - .01, ton(c, .10), 0); o.b(0, y + .001, P / 2 - .004, L - .06, .035, .012, "ffe08a" if n > 3 else ton(c, .28), 0, brille=n > 3)
        for i in range(C):
            m = C // 2; x = (-L / 2 + .06 + (i + .5) * (L - .12) / C) if n < 3 else ((-1 if i < m else 1) * (L / 4 - .005) + ((i % m) - (m - 1) / 2) * (L / 2 - .09) / m); o.cases.append([round(x, 3), round(y + .025, 3), .02, 0, round(min(.17, (L - .12) / C - .02), 3), round(hh - .10, 3)])
    if n > 1: o.b(0, H + .04, 0, .70, .12, .04, NUIT, 0).texte(0, H + .065, .024, "ARCHIVES", .07, BLANC, POLICE, larg=.6)
    o.solides = [[-L / 2, -.24, L, .5]]


def casier(o):
    """Le petit casier où les cassettes attendent (régie et montage)."""
    L, H, P = 1.10, .98, .34; o.b(0, 0, -P / 2 + .012, L, H, .024, "232c42", 0).b(0, 0, 0, L, .06, P, NUIT, 0).b(0, H, 0, L + .03, .03, P + .02, "5a6a80", .004); [o.b(a * (L / 2 - .015), 0, 0, .03, H, P, "3a4663", 0) for a in (-1, 1)]
    for j in range(3):
        y = .06 + j * .305; o.b(0, y, 0, L - .04, .02, P - .01, "4a5877", 0).b(0, y + .001, P / 2 - .004, L - .04, .022, .010, ORANGE, 0, brille=True); [o.cases.append([round(-L / 2 + .06 + (i + .5) * (L - .12) / 5, 3), round(y + .02, 3), .02, 0, .15, .24]) for i in range(5)]
    o.solides = [[-L / 2, -.2, L, .42]]


def cassette(k):
    c = ["2f6fd6", "e8743b", "2f9c78", "c93a56", "e0b03a", "6a5fc0"][k]
    def f(o): o.b(0, 0, 0, 1, 1, .27, c, 0).b(0, .46, .136, .72, .34, .003, BLANC, 0).b(0, .60, .139, .50, .05, .002, NUIT, 0).b(0, .18, .136, .30, .14, .003, NUIT, 0)
    return f


# ---------------------------------------------------------------- Imprimerie
def presse(o, n):
    """Une rotative : bobine, tours d'encre, plieuse et tapis de sortie. Le papier défile quand elle imprime. L'ouvrier est du côté +Z."""
    m = n; w = [0, 1.10, 1.02, .98, .96][n]; L = m * w; c = [None, "8d9bb0", "4f7fb5", MARINE, "e6eaf0"][n]; s = [None, "c3ccd8", "dfe6ee", ORANGE, "2f6fd6"][n]; xb = -L / 2 - .62; xf = L / 2 + .42; Z = .46; E = [CIEL, "e0457b", OR, "3a3f4a"]
    o.b((xb + xf) / 2, 0, 0, xf - xb + 1.0, .09, 1.44, "2b3140", .01); [o.b(xb - .44 + i * .26, .092, .69, .13, .002, .05, OR, 0) for i in range(int((xf - xb + .9) / .26))]
    for z in (-1, 1): o.prisme([(xb - .24, .09), (xb + .24, .09), (xb + .07, .68), (xb - .07, .68)], z * (Z + .12) - .04, z * (Z + .12) + .04, s, "z")          # la bobine
    o.rouleaux.append([xb, .62, -Z, Z, .42, 1]); o.rouleaux.append([xb, .62, -Z - .20, Z + .20, .05, 0]); B = [[xb + .10, 1.02], [xb + .34, 1.10]]
    for i in range(m):
        x = -L / 2 + w * (i + .5); h = 1.20
        for z in (-1, 1): o.b(x, .09, z * (Z + .15), w * .74, h, .12, c, .02).b(x, h + .09, z * (Z + .15), w * .78, .05, .15, ton(c, -.2), 0)
        o.b(x, .09, 0, w * .60, .46, Z * 2, ton(c, -.35), 0).b(x, .30, Z + .215, w * .52, .62, .012, NUIT, 0).b(x, .98, Z + .216, w * .52, .16, .012, E[i % 4], 0, brille=n > 1).b(x - w * .12, .60, Z + .224, .16, .10, .006, CIEL, 0, brille=True); [o.b(x + w * .06 + q * .07, .62, Z + .224, .04, .04, .010, ["43d17e", ORANGE, ROUGE][q], 0, brille=True) for q in range(3)]
        for dx, y, r in ((-w * .24, 1.06, .085), (0, 1.34, .11), (w * .24, 1.06, .085), (0, .84, .13)): o.rouleaux.append([round(x + dx, 3), y, -Z, Z, r, 2 if r > .12 else 0])
        for a in (-150, -120, -90, -60, -30) if i % 1 == 0 else (): A = math.radians(-a); B.append([round(x + math.cos(A) * .125, 3), round(1.34 + math.sin(A) * .125, 3)])
        B.append([round(x + w * .5, 3), 1.16]) if i < m - 1 else None
        if n > 2: o.c(x + w * .30, h + .14, Z + .15, .035, .10, ["43d17e", "43d17e", OR, "43d17e"][i % 4], n=10, brille=True)
    B += [[xf - .34, 1.20], [xf - .16, 1.34], [xf - .02, 1.26], [xf + .02, .98]]
    o.b(xf, .09, 0, .56, .74, 1.16, c, .02).b(xf, .83, 0, .40, .16, 1.02, ton(c, -.2), .01).b(xf, .24, .584, .40, .40, .012, NUIT, 0); [o.b(xf, .30 + i * .09, .592, .34, .03, .006, ton(c, .1), 0) for i in range(4)]      # la plieuse
    o.bandes.append([[[round(x, 3), round(y, 3), 0] for x, y in B], [0, 0, Z - .03]])
    x0, x1 = xf + .28, xf + 1.42; o.b((x0 + x1) / 2, .56, 0, x1 - x0, .06, .62, NOIR, 0); [o.b((x0 + x1) / 2, .60, a * .33, x1 - x0, .06, .03, s, 0) for a in (-1, 1)]; [o.b(x, .0, a * .26, .05, .56, .05, ACIER, 0) for x in (x0 + .16, x1 - .10) for a in (-1, 1)]
    o.rouleaux.append([x1, .59, -.30, .30, .035, 0]); o.tapis_r.append([x0, x1, .625, 0, "journal"])
    o.b(-L / 2 + .1, .09, .92, .46, .72, .26, s, .012).b(-L / 2 + .1, .80, .92, .48, .04, .32, NUIT, 0, rx=22).b(-L / 2 + .1, .845, .925, .36, .006, .20, CIEL, 0, rx=22, brille=True)          # le pupitre
    if n > 2: o.tige([(-L / 2, .09, -.72), (-L / 2, 1.72, -.72), (L / 2, 1.72, -.72), (L / 2, .09, -.72)], .025, ORANGE if n < 4 else "2f6fd6", 5).b(0, 1.58, -.72, L * .7, .24, .03, MARINE, 0).texte(0, 1.63, -.70, "EMPIRE PRESSE", .13, BLANC, POLICE, larg=L * .6)
    if n > 3: o.b(0, 1.70, -.70, L, .03, .03, "ffb061", 0, brille=True)
    o.poste = [[.25, 0, 1.24, 180, "charge"]]; o.solides = [[xb - .5, -.75, xf - xb + 1.0, 1.5], [x0, -.36, x1 - x0, .72], [-L / 2 - .15, .75, .5, .34]]


def imprimante(o, n):
    """Imprimante numérique : la grande feuille descend devant, et les textes sortent sur le côté. L'imprimeur est du côté +Z."""
    c, d = [None, ("d5dae2", "8d9bb0"), (BLANC, "2f6fd6"), ("e3e8ef", MARINE), ("2a3350", ORANGE)][n]; l = [0, 1.30, 1.55, 1.80, 2.05][n]; H = .98; w = l * .62
    o.b(0, .06, -.08, l, .46, .64, c, .015).b(0, .52, -.12, l, H - .52, .56, ton(c, -.08) if n < 4 else ton(c, .10), .015).b(0, H, -.14, l * .96, .10, .46, d, .02); [o.b(a * (l / 2 - .10), 0, -.08, .10, .06, .56, NOIR, 0) for a in (-1, 1)]
    o.b(-l * .13, H - .16, .165, w + .06, .06, .02, NUIT, 0); o.rouleaux.append([0, 0, 0, 0, 0, -1]); X = -l * .13
    o.bandes.append([[[X, H - .12, .16], [X, H - .16, .24], [X, H - .30, .275], [X, .50, .285], [X, .22, .32], [X, .10, .42]], [w / 2, 0, 0]]); o.b(X, .02, .40, w + .10, .06, .34, NOIR, 0)
    o.b(l * .36, .60, .20, l * .20, .04, .18, NOIR, 0); [o.b(l * .36, .64 + i * .010, .20, .20, .009, .15, [BLANC, "e6eef7"][i % 2], 0, ry=(-1) ** i * 4) for i in range(3 + n)]
    with o.en(l * .36, H + .10, .0, 0, -28): o.b(0, 0, 0, .30, .03, .20, NOIR, 0).b(0, .03, 0, .25, .004, .15, "7fe3b0", 0, brille=True)
    o.b(-l * .30, H + .10, -.14, .30, .07, .24, ton(c, -.15), .01); [o.b(-l * .02 + i * .10, H + .10, -.18, .07, .11, .20, q, 0) for i, q in enumerate((CIEL, "e0457b", OR, "3a3f4a"))]
    if n > 2: o.b(0, .53, .205, l * .98, .018, .008, d if n < 4 else "ffb061", 0, brille=True)
    if n > 3: o.b(-l / 2 - .02, .30, -.10, .03, .60, .40, "ffb061", 0, brille=True)
    o.rouleaux = []; o.poste = [[.15, 0, 1.02, 180, "charge"]]; o.solides = [[-l / 2, -.45, l, 1.02]]


def pliage(o, n):
    """La table de coupe et de pliage : les journaux avancent, on les range en paquets."""
    c = [None, "8a94a3", "4f7fb5", ORANGE, MARINE][n]; l = [0, 1.7, 1.9, 2.05, 2.2][n]; o.b(0, .72, 0, l, .05, .78, CHENE if n < 3 else "dfe4ea", .008); [o.b(a * (l / 2 - .08), 0, b * .32, .07, .72, .07, c, 0) for a in (-1, 1) for b in (-1, 1)]; o.b(0, .20, 0, l - .16, .03, .66, ton(c, .2), 0)
    o.b(-l * .12, .77, -.16, l * .66, .035, .32, NOIR, 0); o.tapis_r.append([-l * .45, l * .21, .81, -.16, "journal"]); o.b(l * .34, .77, -.10, l * .24, .36, .50, c, .012).b(l * .34, .98, .156, l * .17, .08, .008, NUIT, 0).b(l * .34, 1.13, -.10, l * .20, .02, .40, ton(c, .25), 0).b(l * .42, 1.02, .158, .05, .04, .006, "43d17e", 0, brille=True)
    [o.b(-l * .36 + i * .30, .77, .20, .22, .05 + .035 * ((i * 2) % 4), .28, [BLANC, "ebe6d8"][i % 2], 0).b(-l * .36 + i * .30, .77, .20, .04, .052 + .035 * ((i * 2) % 4), .284, ORANGE, 0) for i in range(n + 1)]; [o.b(-l * .34 + i * .44, .23, .0, .38, .16 + .08 * (i % 2), .46, [BLANC, "ebe6d8", "f7f4ea"][i], 0).b(-l * .34 + i * .44, .23, 0, .05, .165 + .08 * (i % 2), .466, ORANGE, 0) for i in range(min(3, n))]
    if n > 2: o.b(0, 1.52, -.36, l, .04, .10, NOIR, 0).b(0, 1.512, -.36, l - .1, .008, .06, "fff6df", 0, brille=True); [o.b(a * (l / 2 - .02), .74, -.37, .03, .80, .03, NOIR, 0) for a in (-1, 1)]
    o.poste = [[-.2, 0, .95, 180, "charge"]]; o.solides = [[-l / 2, -.42, l, .84]]


def feuille_journal(o):
    """Un journal plié, qui avance sur le tapis roulant."""
    o.b(0, 0, 0, .20, .030, .30, "f7f4ea", 0).b(-.055, .031, 0, .045, .002, .25, ROUGE, 0).b(.03, .031, .055, .09, .002, .13, "6f97bd", 0); [o.b(.03, .031, -.05 - i * .035, .09, .002, .018, "8f949d", 0) for i in range(3)]


NOUVEAUX = {"meteo": meteo, "salon": salon, "coiffeuse": coiffeuse, "portant": portant, "cuisine": cuisine, "frigo": frigo, "microondes": microondes, "tablecafe": tablecafe, "comptoir": comptoir, "sieges": sieges,
            "gradin": gradin, "lumiere": lumiere, "regiemur": regiemur, "murinfo": murinfo, "etagere": etagere, "presse": presse, "imprimante": imprimante, "pliage": pliage}
FIXES5 = {"casier": casier, "journal": feuille_journal}
FIXES5.update({"cassette%d" % k: cassette(k) for k in range(6)})
