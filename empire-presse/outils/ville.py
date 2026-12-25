"""La ville : immeubles haussmanniens, quais, métro, colonne Morris, platanes, bateau… (dans l'esprit de Paris).
Chaque immeuble a deux objets : le bâti, et ses vitres (à part, pour qu'elles s'allument la nuit)."""
import math, random
from atelier import hexa, ton

NOIR, FER, ZINC, ARDOISE, BLANC = "22252d", "2b3038", "8b98a7", "717f8f", "f4f3ee"
VERTF, BRIQUE, POT, BOIS = "1f4a3c", "b98a6c", "c9774f", "9a6a40"
PIERRES = ["ead9ba", "e2cfab", "efe2c8"]
BOUTIQUES = [["7a1f2b", "b3202c"], ["1f4a3c", "2f7f5a"], ["1f3a6d", "2f6fd6"], ["5a3a1f", "e0a030"]]
RDC, ETAGE, NB = 3.2, 2.5, 4                      # hauteurs, en mètres


def plan(o, x, y, z, l, h, col, brille=False):
    """Panneau plat tourné vers +Z (deux triangles)."""
    import bmesh
    bm = bmesh.new(); bm.faces.new([bm.verts.new(p) for p in ((x - l / 2, y, z), (x + l / 2, y, z), (x + l / 2, y + h, z), (x - l / 2, y + h, z))]); o._ajoute(bm, col, brille)


def garde_corps(o, x, y, z, l, h=.62):
    """Balcon en fer : main courante, lisse et barreaux."""
    o.b(x, y + h - .05, z, l, .05, .05, FER, 0).b(x, y + .05, z, l, .035, .03, FER, 0); n = max(3, int(l / .17))
    for i in range(n + 1): plan(o, x - l / 2 + l * i / n, y + .06, z + .012, .035, h - .1, FER)


def facade(o, L, v, vitres, boutique=True, retrait=0.0):
    """Une façade tournée vers +Z, au plan z = 0, de largeur L."""
    al = random.Random(v * 7 + int(L)); P = PIERRES[v % 3]; clair = ton(P, .35); n = max(2, int(L / 2.35)); pas = L / n; xs = [-L / 2 + pas * (i + .5) for i in range(n)]
    c, store = BOUTIQUES[v % 4]
    if not vitres:
        for y in (RDC - .10, RDC + ETAGE - .12, RDC + ETAGE * NB - .10): o.b(0, y, .10, L + .2, .24 if y > 10 else .17, .34, clair, 0)
        for i in range(4): plan(o, 0, .55 + i * .62, .012, L, .035, ton(P, -.22))
    # rez-de-chaussée : boutiques et porte cochère
    porte = al.randrange(n); gris = lambda: (al.choice([.15, .15, .55, .75, .9, 1.0]),) * 3
    for i, x in enumerate(xs):
        if i == porte or not boutique:
            if vitres: plan(o, x, 2.05, .07, .95, .55, (.9,) * 3); continue
            o.b(x, 0, .05, 1.45, 2.8, .16, clair, 0).b(x, 0, .09, 1.15, 2.0, .14, [VERTF, "26324a", "5a2a20"][v % 3], 0)
            for a in (-.27, .27): plan(o, x + a, .25, .17, .40, .60, ton([VERTF, "26324a", "5a2a20"][v % 3], .16)); plan(o, x + a, 1.0, .17, .40, .85, ton([VERTF, "26324a", "5a2a20"][v % 3], .16))
        else:
            if vitres: [plan(o, x + a, .62, .10, .82, 1.55, (1.0,) * 3) for a in (-.45, .45)]; continue
            o.b(x, 0, .02, pas - .22, 2.75, .14, c, 0).b(x, 2.32, .10, pas - .20, .42, .14, ton(c, -.15), 0); plan(o, x, 2.44, .18, pas * .62, .16, "f3dfa8")
            for k in range(6): o.b(x + (k - 2.5) * (pas - .3) / 6, 2.10, .60, (pas - .3) / 6, .05, 1.05, store if k % 2 else BLANC, 0, rx=17)
            for k in range(6): plan(o, x + (k - 2.5) * (pas - .3) / 6, 1.80, 1.11, (pas - .3) / 6, .17, store if k % 2 else BLANC)
    # étages
    for e in range(NB):
        y = RDC + e * ETAGE + .12; h = [1.95, 1.85, 1.75, 1.6][e]
        for x in xs:
            if vitres: g = gris(); [plan(o, x + a, y + .06, .085, .40, h - .12, g) for a in (-.235, .235)]; continue
            o.b(x, y - .04, .03, 1.32, h + .22, .09, clair, 0).b(x, y, .055, 1.0, h, .05, "f7f4ea", 0)
            if e == 1: o.b(x, y + h + .14, .08, 1.5, .10, .22, clair, 0)
            if e in (0, 2): garde_corps(o, x, y, .19, 1.1, .5)
        if not vitres and e in (1, 3):
            o.b(0, y - .16, .30, L - .1, .13, .62, clair, 0); garde_corps(o, 0, y - .03, .56, L - .2, .62)
            for x in xs: o.b(x - pas / 2 + .12, y - .46, .22, .14, .32, .34, clair, 0)


def immeuble(v, L=12.0, P=11.0, cotes=()):
    """Fabrique les deux fonctions d'un immeuble : (bâti, vitres). cotes : côtés qui ont aussi une façade (90 = droite, -90 = gauche)."""
    H = RDC + ETAGE * NB; angle = len(cotes) > 0
    def faces(o, vitres):
        for ry, d, larg in [(0, P / 2, L)] + [(a, L / 2, P) for a in cotes]:
            with o.en(0, 0, 0, ry):
                with o.en(0, 0, d): facade(o, larg, v, vitres)
                n = max(2, int(larg / 2.35)); pas = larg / n
                for i in range(1, n - 1) if angle else range(n):          # lucarnes du toit en zinc
                    x = -larg / 2 + pas * (i + .5)
                    if vitres: [plan(o, x + a, H + .52, d - .40, .30, .95, (.6 + .4 * (i % 2),) * 3) for a in (-.18, .18)]
                    else: o.b(x, H + .30, d - .95, 1.12, 1.40, 1.05, ton(PIERRES[v % 3], .25), 0).b(x, H + 1.70, d - .95, 1.34, .13, 1.25, ZINC, 0).b(x, H + .45, d - .43, .78, 1.10, .04, "f7f4ea", 0)
    def bati(o):
        o.b(0, 0, 0, L, H, P, PIERRES[v % 3], 0); faces(o, False)
        if angle: o.b(0, H + .12, 0, L - .35, 2.35, P - .35, ARDOISE, 0, haut=.80)
        else: o.prisme([(P / 2 - .2, H + .12), (P / 2 - 1.35, H + 2.47), (-P / 2 + 1.35, H + 2.47), (-P / 2 + .2, H + .12)], -L / 2, L / 2, ARDOISE, "x")
        l2, p2 = (L * .80, P * .80) if angle else (L, P - 2.7)
        o.b(0, H + 2.45, 0, l2, .16, p2, ZINC, 0)
        for i in range(int(l2 / 1.2)): o.b(-l2 / 2 + .7 + i * 1.2, H + 2.6, 0, .05, .05, p2 - .1, ton(ZINC, .2), 0)
        for x, z in ((-L * .30, -P * .12), (L * .28, P * .10)):      # souches de cheminées
            o.b(x, H + 1.6, z, .62, 2.3, 2.6, BRIQUE, 0).b(x, H + 3.9, z, .76, .14, 2.75, clairci(PIERRES[v % 3]), 0)
            for k in range(5): o.c(x, H + 4.0, z - 1.0 + k * .5, .13, .46, POT, .10, 7)
    return bati, (lambda o: faces(o, True))


def clairci(c): return ton(c, .2)


def platane(o):
    o.c(0, 0, 0, .17, 2.9, "b9ab8c", .12, 9); al = random.Random(4)
    for i in range(7): a = i * 2.4; o.s_(math.cos(a) * .13, .5 + i * .33, math.sin(a) * .13, .07, .13, .07, "94845f", 6, 4)
    for a in (.4, 2.4, 4.3): o.tige([(0, 2.6, 0), (math.cos(a) * .7, 3.7, math.sin(a) * .7)], .06, "a89a7c")
    for i, (x, y, z, r) in enumerate(((0, 4.7, 0, 1.15), (.85, 4.15, .35, .85), (-.80, 4.2, .25, .85), (.1, 4.1, -.85, .82), (.0, 4.0, .85, .75), (.35, 5.35, .1, .75))): o.bloc(x, y, z, r, ton("6d9a4a", .09 * (i % 3) - .08), i)
    for i in range(4): o.arc(0, .0, 0, .28 + i * .15, .34 + i * .15, .03, 0, 360, FER, 14)


def reverbere(o):
    c = "24453a"; o.c(0, 0, 0, .19, .22, c, .16, 10).c(0, .22, 0, .12, .5, c, .07, 10).c(0, .72, 0, .055, 2.5, c, .045, 8).c(0, .72, 0, .10, .08, c, n=8).c(0, 2.7, 0, .09, .07, c, n=8)
    for a in (-1, 1): o.tige([(0, 2.75, 0), (a * .30, 2.72, 0), (a * .46, 2.95, 0)], .025, c, 5).c(a * .46, 2.95, 0, .07, .34, "fff0c0", .14, 8, brille=True).c(a * .46, 3.29, 0, .17, .16, c, .04, 8)
    o.c(0, 3.2, 0, .07, .36, "fff0c0", .14, 8, brille=True).c(0, 3.56, 0, .17, .18, c, .03, 8)


def colonne(o):
    """Colonne Morris et ses affiches."""
    c = "1f4a3c"; o.c(0, 0, 0, .74, .32, c, .70, 18).c(0, .32, 0, .62, 2.1, ton(c, .06), n=18).c(0, 2.42, 0, .80, .18, c, .84, 18).c(0, 2.6, 0, .80, .12, ton(c, -.2), .72, 18).s_(0, 2.72, 0, .66, .62, .66, ton(c, .05), 14, 7, coupe=0).c(0, 3.3, 0, .07, .42, "d9b25a", .01, 8)
    for i, (a, b) in enumerate((("d7352f", BLANC), ("f0b429", "1f3a6d"), ("2f6fd6", "ffe9b0"), ("f4e7d0", "d7352f"))):
        A = i * 90 + 8; o.arc(0, .52, 0, .63, .655, 1.66, A, A + 74, a, 5); o.arc(0, 1.50, 0, .655, .665, .42, A + 10, A + 64, b, 4); [o.arc(0, .72 + k * .20, 0, .655, .665, .08, A + 14, A + 58 - k * 9, b, 3) for k in range(3)]


def metro(o):
    """Entrée de métro : grille verte, escalier qui descend, arche et lampes."""
    c = "3c6e4f"; l, p = 2.3, 3.6
    for i in range(7): o.b(0, .004 + .001 * i, -p / 2 + .30 + i * .47, l - .25, .012, .44, ton("8d8a83", -.12 * i), 0)
    for x in (-l / 2, l / 2):
        o.b(x, 0, 0, .12, .12, p, "cfc6b2", .01).b(x, .92, 0, .07, .07, p, c, .01).b(x, .16, 0, .05, .05, p, c, 0)
        for i in range(16): o.b(x, .16, -p / 2 + .1 + i * (p - .2) / 15, .03, .78, .03, c, 0)
        for i in range(4): o.s_(x, .56, -p / 2 + .45 + i * .9, .05, .24, .24, ton(c, .12), 8, 5)
    o.b(0, 0, p / 2, l, .12, .12, "cfc6b2", .01).b(0, .92, p / 2, l, .07, .07, c, .01); [o.b(-l / 2 + .15 + i * (l - .3) / 9, .16, p / 2, .03, .78, .03, c, 0) for i in range(10)]
    z = -p / 2
    for a in (-1, 1): o.tige([(a * l / 2, 0, z), (a * l / 2, 1.5, z), (a * (l / 2 + .12), 2.2, z), (a * (l / 2 - .16), 2.75, z + .15)], .055, c, 6).s_(a * (l / 2 - .22), 2.70, z + .24, .12, .19, .12, "ffb347", 8, 6, True)
    o.b(0, 2.20, z, 1.9, .46, .06, "f0d489", .012).b(0, 2.62, z, 2.3, .08, .10, c, .01).b(0, 2.12, z, 2.3, .08, .10, c, .01)


def terrasse(o):
    """Terrasse de café : tables rondes et chaises, sous un parasol."""
    al = random.Random(2)
    for i, (x, z) in enumerate(((-1.5, 0), (0, .15), (1.5, -.05))):
        o.c(x, 0, z, .20, .03, NOIR, n=12).c(x, .03, z, .03, .66, NOIR, n=6).c(x, .69, z, .36, .035, BLANC, n=16).c(x, .725, z, .05, .08, "ffffff", n=8).c(x + .14, .725, z + .1, .045, .10, "c98f2f", n=8)
        for a in (20 + i * 25, 200 + i * 25):
            A = math.radians(a)
            with o.en(x + math.cos(A) * .62, 0, z + math.sin(A) * .62, -a - 90):
                for q in (-.16, .16): [o.b(q, 0, w, .035, .42, .035, "a8743f", 0) for w in (-.16, .16)]
                o.b(0, .42, 0, .42, .05, .40, "d9b27a", .01).b(0, .50, -.20, .42, .38, .04, ["b3202c", "2f7f5a", "b3202c"][i], .012, rx=-8)
    o.c(0, 0, -.55, .03, 2.35, BLANC, n=6)
    for k in range(10): o.arc(0, 2.20, -.55, .02, 1.5, .04, k * 36, k * 36 + 36, "b3202c" if k % 2 else BLANC, 2)
    o.c(0, 2.22, -.55, 1.3, .34, "b3202c", .05, 10)


def bouquiniste(o):
    """Boîte verte des bouquinistes, ouverte, pleine de livres."""
    c = "2c5a43"; al = random.Random(5); o.b(0, .62, 0, 2.0, .42, .62, c, .01).b(0, 1.12, -.36, 2.0, .60, .05, ton(c, .08), .008, rx=-22).b(0, 1.68, -.22, 2.05, .05, .62, ton(c, -.1), .01, rx=12); x = -.92
    while x < .9: l = al.uniform(.05, .12); o.b(x + l / 2, 1.02, .02, l * .92, al.uniform(.16, .28), .34, al.choice(["b3202c", "e6d8b8", "2f5fa8", "e0a030", "f4f3ee", "5a3a1f", "2f7f5a"]), 0); x += l
    for i in range(4): plan(o, -.7 + i * .46, .66, .32, .34, .30, ["f3e6c8", "cfe0ff", "ffd9b8", "e6eef7"][i])


def bus(o):
    c, v = "f2f4f1", "2f9c7a"
    o.b(0, .34, 0, 9.4, .82, 2.3, v, .08, seg=2).b(0, 1.12, 0, 9.4, 1.55, 2.3, c, .10, seg=2).b(0, 2.62, 0, 8.9, .14, 2.05, ton(c, -.08), .04).b(-2.6, 2.74, 0, 2.0, .20, 1.3, ton(c, -.14), .04)
    for z in (-1.156, 1.156): o.b(-.35, 1.36, z, 8.3, .88, .012, "27364d", 0); [o.b(-3.6 + i * 1.62, 1.34, z * 1.004, .07, .92, .012, c, 0) for i in range(6)]
    o.b(4.70, 1.28, 0, .03, 1.10, 2.0, "27364d", .01).b(4.70, 2.42, 0, .035, .22, 1.5, "ffb347", 0, brille=True)
    for z in (-.85, .85): o.b(4.71, .62, z, .05, .18, .34, "fff6da", .02, brille=True).b(-4.71, .70, z, .05, .22, .22, "e02828", .02, brille=True)
    for x in (-2.9, 3.1):
        for z in (-.98, .98): o.c(x, .46, z - .13, .52, .26, "14161b", n=16, axe="z").c(x, .44, z - .15, .44, .30, "1b1d22", n=16, axe="z").c(x, .44, z - .16, .24, .32, "c3c9d2", n=12, axe="z")


def bateau(o):
    """Bateau de promenade sur le fleuve."""
    o.prisme([(-9, .9), (-8.6, 0), (7.4, 0), (9.6, 1.0)], -2.1, 2.1, "f4f3ee", "z", .10).b(.2, .86, 0, 17.6, .12, 4.0, "c9a36a", .03).b(.2, .58, 0, 17.9, .16, 4.24, "ff7a1a", .02)
    o.b(-.6, .98, 0, 13.0, 1.45, 3.3, "9cc8e6", .16, haut=.86, seg=2).b(-.6, 2.40, 0, 11.4, .10, 2.9, "f4f3ee", .04); [o.b(-6.6 + i * 1.5, .98, 0, .10, 1.46, 3.34, "f4f3ee", .01, haut=.87) for i in range(9)]
    o.b(-7.9, .98, 0, 1.5, 1.7, 2.2, "f4f3ee", .08).b(-7.3, 1.75, 0, .36, .60, 1.9, "27364d", .02)
    for i in range(4):
        for z in (-1.1, 0, 1.1): o.b(6.5 + i * .55, .98, z * (1 - i * .16), .10, .42, .7, "b3202c", .02)


def pont(o):
    """Pont de pierre à arches, le long de Z (28 m)."""
    c = "d8cbb0"; L, l = 28.0, 8.4; y = 0
    for x in (-l / 2, l / 2):
        for k in range(3):
            zc = -L / 3 + k * L / 3; R = L / 6 - .55
            pts = [(zc - L / 6, y - 3.6), (zc - R, y - 3.6)] + [(zc - math.cos(math.pi * i / 12) * R, y - 3.6 + math.sin(math.pi * i / 12) * 2.75) for i in range(1, 12)] + [(zc + R, y - 3.6), (zc + L / 6, y - 3.6), (zc + L / 6, y - .12), (zc - L / 6, y - .12)]
            o.prisme(pts, x - .25, x + .25, c, "x")
        o.b(x, y - .16, 0, .75, .22, L, ton(c, .2), .02).b(x, y + .06, 0, .34, .72, L, c, .01).b(x, y + .78, 0, .50, .12, L, ton(c, .25), .02)
        for k in range(4): z = -L / 2 + k * L / 3; o.b(x, y - 3.6, max(-L / 2 + .5, min(L / 2 - .5, z)), 1.5, 4.5, 1.2, ton(c, .08), .04).b(x, y + .9, max(-L / 2 + .5, min(L / 2 - .5, z)), .9, .2, .9, ton(c, .25), .03)
    o.b(0, y - .14, 0, l, .10, L, "b9b4aa", 0)


def dejeuner(o):
    """Petit déjeuner posé sur une table ronde : croissants, bols, jus d'orange."""
    o.c(0, 0, 0, .15, .012, BLANC, n=14)
    for i, (x, z, a) in enumerate(((-.05, .03, 20), (.05, -.03, 80), (.0, .07, 140))):
        with o.en(x, .012, z, a): [o.s_(-.045 + k * .03, .022 - abs(k - 1.5) * .006, abs(k - 1.5) * .014, .024, .022, .024, "d9953f", 7, 5) for k in range(4)]
    for x, z, c in ((.24, .12, "f4f3ee"), (-.24, -.12, "ff7a1a"), (.12, -.24, "2f6fd6")): o.c(x, 0, z, .04, .06, c, .062, 12).c(x, .054, z, .054, .006, "6a4128", n=12)
    o.c(-.20, 0, .20, .035, .13, "ffab2e", .042, 10).c(-.05, 0, -.25, .05, .10, "c9482f", n=10).c(-.05, .10, -.25, .052, .02, BLANC, n=10)


VILLE = {"platane": platane, "reverbere": reverbere, "colonne": colonne, "metro": metro, "terrasse": terrasse, "bouquiniste": bouquiniste, "bus": bus, "bateau": bateau, "pont": pont, "dejeuner": dejeuner}
for _i, _q in enumerate(((0, 12.0, 11.0, (90,)), (1, 12.0, 11.0, (-90,)), (2, 12.0, 11.0), (1, 12.0, 11.0), (3, 12.0, 11.0))):
    VILLE["immeuble%d" % _i], VILLE["vitres%d" % _i] = immeuble(*_q)


def loin(v, vitres):
    """Immeuble simplifié, pour les rues du fond (façade vers +Z et côté droit)."""
    def f(o):
        L, P, H = 12.0, 11.0, RDC + ETAGE * NB; pierre = PIERRES[v % 3]
        if not vitres:
            o.b(0, 0, 0, L, H, P, pierre, 0).prisme([(P / 2 - .2, H), (P / 2 - 1.35, H + 2.4), (-P / 2 + 1.35, H + 2.4), (-P / 2 + .2, H)], -L / 2, L / 2, ARDOISE, "x").b(0, H + 2.4, 0, L, .16, P - 2.7, ZINC, 0)
            for x, z in ((-3.6, -1.2), (3.4, 1.0)): o.b(x, H + 1.6, z, .62, 2.3, 2.6, BRIQUE, 0).b(x, H + 3.9, z, .76, .14, 2.75, clairci(pierre), 0)
        for ry, d, l in ((0, P / 2, L), (90, L / 2, P)):
            with o.en(0, 0, 0, ry):
                if not vitres: [o.b(0, y, d, l, .18, .5, clairci(pierre), 0) for y in (RDC - .1, H - .12)]; [plan(o, 0, RDC + e * ETAGE + .1, d + .30, l, .5, "3a3f49") for e in (1, 3)]; plan(o, 0, .1, d + .03, l - .3, 2.6, BOUTIQUES[v % 4][0])
                for e in range(NB):
                    for i in range(5): plan(o, -l / 2 + l / 5 * (i + .5), RDC + e * ETAGE + .15, d + .05, .92, 1.75, (random.Random(v * 99 + e * 7 + i + ry).choice([.15, .55, .8, 1.0]),) * 3) if vitres else plan(o, -l / 2 + l / 5 * (i + .5), RDC + e * ETAGE + .05, d + .03, 1.2, 1.98, "f7f4ea")
    return f


for _i in range(3): VILLE["loin%d" % _i], VILLE["vitres_loin%d" % _i] = loin(_i, False), loin(_i, True)


# ---------------------------------------------------------------- La deuxième ville : des immeubles modernes, verre et béton clair
MODERNES = [("e9eef0", "0f8f94", 6), ("f3f1ea", "e8743b", 5), ("dfe7ec", "2f6fd6", 6), ("f1f4f5", "0f8f94", 11), ("d9e2e8", "2b3a55", 14)]      # béton, couleur, étages


def moderne(v, vitres, simple=False):
    beton, col, n = MODERNES[v]; L, P, E = 12.0, 11.0, 2.75
    def f(o):
        H = 3.4 + n * E; al = random.Random(v * 7 + 1)
        if not vitres:
            o.b(0, 0, 0, L - .5, H, P - .5, ton(beton, -.10), 0).b(0, 0, 0, L - .1, .5, P - .1, "9aa6ad", 0).b(0, 3.0, 0, L + .5, .42, P + .5, col, .06)
            for e in range(1, n + 1): o.b(0, 3.05 + e * E, 0, L + (.45 if v != 1 or e % 2 else .1), .34, P + (.45 if v != 1 or e % 2 else .1), beton, .05)
            if v in (1, 2):                      # des balcons, et un grand pan de couleur
                for e in range(n): o.b((-2.6 if e % 2 else 2.4), 3.4 + e * E, P / 2 + .55, 3.8, .85, .9, "f8fafb" if v == 1 else "cfe3ea", .04)
                o.b(L / 2 + .02, 3.4, -2.6, .3, H - 3.4, 1.7, col, .03)
            if v == 0: o.b(-L / 2 + .7, 0, P / 2 + .02, 1.0, H + 1.0, .5, col, .04)
            if v >= 3:                           # les tours : arêtes claires et couronne
                for a in (-1, 1):
                    for b in (-1, 1): o.b(a * (L / 2 + .02), 0, b * (P / 2 + .02), .6, H + .8, .6, beton, .05)
            if simple: o.b(0, H, 0, L - 2, .9, P - 2, ton(beton, -.05), 0); return
            o.b(0, H, 0, L + .3, .7, P + .3, beton, .05).b(0, H + .12, 0, L - .5, .62, P - .5, "aab7bd", 0).b(-2.6, H + .7, -1.6, 3.4, 1.5, 3.0, "c3ced4", .04).b(2.8, H + .7, 1.6, 1.6, .9, 1.6, "8f9ca4", .04).b(2.8, H + .7, -2.2, 1.6, .9, 1.6, "8f9ca4", .04)
            if v in (1, 2):                      # un jardin sur le toit
                for i in range(6): o.s_(-4.2 + i * 1.6, H + 1.0, P / 2 - 1.3, .62, .55, .55, "4f9a52", 8, 5)
            if v == 4: o.c(-2.6, H + 2.2, -1.6, .10, 5.5, "d7dee2", .05, 6)
            return
        for ry, d, larg in ((0, P / 2, L), (90, L / 2, P), (-90, L / 2, P)):
            with o.en(0, 0, 0, ry):
                m = 4 if simple else 5; pas = (larg - .8) / m
                for i in range(m): plan(o, -larg / 2 + .4 + pas * (i + .5), .55, d - .22, pas - .16, 2.35, (.9,) * 3)
                for e in range(n):
                    for i in range(m): plan(o, -larg / 2 + .4 + pas * (i + .5), 3.45 + e * E, d - .23, pas - (.12 if v != 1 else .7), E - .42, (al.choice((.12, .22, .32, .38, .60, 1.0)),) * 3)
    return f


for _i in range(5): VILLE["moderne%d" % _i], VILLE["vitres_moderne%d" % _i] = moderne(_i, False), moderne(_i, True)
for _i, _v in enumerate((0, 3, 1)): VILLE["moderne_loin%d" % _i], VILLE["vitres_moderne_loin%d" % _i] = moderne(_v, False, True), moderne(_v, True, True)
