#!/usr/bin/env python3
"""Les images qui passent sur les écrans des studios : 17 petites scènes montées avec les objets du jeu, puis photographiées, et 11 dessins.
  python reportages.py rendu i n dossier   -> photos des scènes i, i+n, i+2n…
  python reportages.py ranger dossier      -> ../assets/3d/images.bin (une seule grande image, 4 x 7)"""
import math, os, random, struct, sys
sys.dont_write_bytecode = True; ICI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, ICI)
L, H = 384, 216


def ton(c, k):
    from atelier import ton as t
    return t(c, k)


def sol(o, c, x=0, z=0, l=400, p=400, y=-.02): o.b(x, y - .1, z, l, .1, p, c, 0)


def tour(o, x, z, l, p, h, c="c9d6e4", v="4f86ad", pas=1.5):
    """Un immeuble moderne : bandes de vitres, coins clairs."""
    with o.en(x, 0, z):
        o.b(0, 0, 0, l, h, p, c, .05); n = int((h - 1.2) / pas)
        for i in range(n): o.b(0, 1.2 + i * pas, 0, l * .92, pas * .62, p + .12, v, 0).b(0, 1.2 + i * pas, 0, l + .12, pas * .62, p * .92, ton(v, -.08), 0)
        o.b(0, h, 0, l * .5, .8, p * .5, ton(c, -.1), 0)


def ville(o, z=-26, n=11, g=4, x0=-44):
    al = random.Random(g); C = ["dfe6ee", "e9dcc8", "c9d6e4", "f1ede4", "d8c3a8"]; B = ["4f86ad", "3d6f95", "5e93a8", "6b7f9a"]
    for i in range(n): tour(o, x0 + i * 88 / (n - 1), z - al.uniform(0, 6), al.uniform(5, 7.5), 6, al.uniform(6, 19), al.choice(C), al.choice(B))


def drapeau(o, x, z, h=5, C=("14b53a", "fcd116", "ce1126"), k=1.0):
    o.c(x, 0, z, .06 * k, h, "e9edf3", n=8)
    for i, c in enumerate(C): o.b(x + (.36 + i * .62) * k, h - 1.25 * k, z + .06 * i, .62 * k, 1.2 * k, .05, c, 0)


def bonhomme(o, x, y, z, c, a=0, k=1.0, peau="6b4230", assis=False, bras=0):
    with o.en(x, y, z, a, k=k):
        h = .45 if assis else .85
        if not assis: o.b(-.11, 0, 0, .17, .88, .2, "26324a", .04).b(.11, 0, 0, .17, .88, .2, "26324a", .04)
        o.c(0, h, 0, .25, .62, c, .20, 12).s_(0, h + .86, 0, .19, .23, .20, peau, 14, 10).s_(0, h + .95, -.03, .20, .19, .20, "17110f", 12, 8)
        for s in (-1, 1): o.tige([(s * .24, h + .54, 0), (s * .36, h + (.30 if not bras or s < 0 else .72), .12), (s * .26, h + (.12 if not bras or s < 0 else 1.08), .30)], .06, c, 7).s_(s * .26, h + (.12 if not bras or s < 0 else 1.08), .32, .07, .07, .07, peau, 7, 5)


def s_pont(o, V, f):
    """Bamako : le grand fleuve, le pont moderne et les tours du centre."""
    sol(o, "4a8fae", y=-3.2); o.b(0, -3.4, -31, 200, 3.4, 30, "b9c98a", 0); ville(o, -24, 12, 7)
    tour(o, 6, -20, 8, 8, 24, "c98a5a", "7a4a34"); o.prisme([(2, 24), (10, 24), (8.6, 28), (3.4, 28)], -24, -16, "b9764a", "z")
    o.b(0, 2.0, 0, 130, .5, 5.0, "e9e6df", 0).b(0, 2.5, 2.4, 130, .5, .16, "ff7a1a", 0).b(0, 2.52, 0, 130, .02, 4.2, "5c6068", 0)
    for x in (-13, 15):
        for s in (-1, 1): o.b(x, -3.2, s * 2.7, .9, 18, .7, "f4f3ee", .1)
        o.b(x, 13.4, 0, .9, .8, 5.6, "f4f3ee", .1)
        for k in range(1, 7):
            for s in (-1, 1): o.tige([(x, 14.2 - k * .5, 2.7), (x + s * k * 2.1, 2.6, 2.5)], .05, "ffffff", 5)
    for k, x, z, a in (("bus", -6, .9, 180), ("taxi", 4, .9, 180), ("voiture_rouge", 10, -1.1, 0), ("voiture_blanche", -15, -1.1, 0)):
        with o.en(x, 2.52, z, a): f["fixe_" + k](o)
    for x, z in ((-9, 10), (7, 13)): o.prisme([(x - 3.4, -2.4), (x + 3.4, -2.4), (x + 2.6, -3.2), (x - 2.6, -3.2)], z - .6, z + .6, "8a5a34", "z")
    return (20, 7.0, 36), (0, 4.4, -4), 46, "74b3ea", "e6f2fb", 0


def s_afrique(o, V, f):
    sol(o, "c9b48c"); sol(o, "5c6068", 0, 9, 200, 8, .02); sol(o, "5c6068", 18, -10, 8, 60, .02); f["fixe_afrique"](o); ville(o, -34, 11, 3)
    for i in range(9): o.b(-36 + i * 9, .03, 9, 3, .02, .2, "ffffff", 0)
    for k, x, z, a in (("taxi", 9, 11, 180), ("bus", -14, 11, 180), ("voiture_bleue", 12, 7, 0)):
        with o.en(x, .03, z, a): f["fixe_" + k](o)
    for x in (-12, -20, 12, 26):
        with o.en(x, 0, 2, x * 7, k=1.1): f["fixe_arbre"](o)
    return (20, 5.0, 41), (0, 8.4, 0), 48, "5f8fe0", "ffdcae", 1


def s_rue(o, V, f):
    sol(o, "d2c4a4"); sol(o, "5c6068", 0, 0, 200, 10, .02); ville(o, -15, 10, 11, -34)
    for i in range(20): o.b(-60 + i * 6, .03, 0, 2.6, .02, .18, "f6f3ea", 0)
    for i in range(7):
        with o.en(-30 + i * 10, 0, -6.6, i * 33): f["fixe_arbre"](o)
        with o.en(-35 + i * 10, 0, -5.6): V["reverbere"](o)
    for k, x, z, a in (("bus", 3, 2.6, 180), ("taxi", -8, 2.6, 180), ("voiture_rouge", -3, -2.4, 0), ("voiture_blanche", 9, -2.4, 0), ("voiture_bleue", 16, 2.6, 180), ("taxi", -14, -2.4, 0)):
        with o.en(x, 0, z, a): f["fixe_" + k](o)
    return (15, 5.0, 15), (0, 3.4, -5), 52, "8ec3f0", "f6eedd", 0


def s_stade(o, V, f):
    sol(o, "8b95a8"); al = random.Random(3)
    for i in range(10): o.b(-22.5 + i * 5, 0, 0, 5, .02, 30, "4f9f4a" if i % 2 else "5cb055", 0)
    for x, z, l, p in ((0, 0, .14, 30), (-25, 0, .14, 30), (25, 0, .14, 30), (0, 15, 50, .14), (0, -15, 50, .14), (17, 0, .14, 14), (21, 7, 8, .14), (21, -7, 8, .14)): o.b(x, .025, z, l, .012, p, "ffffff", 0)
    o.arc(0, .025, 0, 4.4, 4.54, .012, 0, 360, "ffffff", 40)
    for s in (-1, 1): o.tige([(25, 0, s * 2.6), (25, 2.6, s * 2.6)], .07, "ffffff")
    o.tige([(25, 2.6, -2.6), (25, 2.6, 2.6)], .07, "ffffff")
    for r in range(9):
        o.b(0, r * .75, -19 - r * 1.2, 56, .75, 1.2, "3d5a90", 0).b(29 + r * 1.2, r * .75, 0, 1.2, .75, 36, "3d5a90", 0)
        for i in range(80): o.b(-27.5 + i * .69, r * .75 + .75, -19 - r * 1.2, .36, .55, .3, al.choice(["14b53a", "fcd116", "ce1126", "fcd116", "14b53a", "ffffff"]), 0)
        for i in range(48): o.b(29 + r * 1.2, r * .75 + .75, -17 + i * .7, .3, .55, .36, al.choice(["2e86ab", "ffffff", "2f6fd6", "f2b134"]), 0)
    for i, (x, z) in enumerate(((3, 2), (7, -3), (12, 4), (14, -1), (18, 1), (-4, -4), (-2, 5), (23.6, 0))): o.c(x, .5, z, .28, .75, "fcd116" if i % 2 else "2f6fd6", .22, 8).s_(x, 1.45, z, .2, .22, .2, "7a4b32", 8, 6).b(x, 0, z, .3, .55, .2, "f4f3ee", 0)
    o.s_(10, .22, 1, .22, .22, .22, "ffffff", 10, 8)
    for x in (-24, 24): o.tige([(x, 0, -31), (x, 17, -31)], .25, "c3c9d2").b(x, 16, -31, 5, 2.6, .4, "fffbe8", 0, brille=True)
    return (-13, 9, 21), (9, 1.4, -4), 46, "4f7fc0", "cfe2fa", 0


def s_presse(o, V, f):
    sol(o, "a9abb0"); o.b(0, 0, -5, 40, 9, .3, "d5dae2", 0)
    for i in range(9): o.b(-14 + i * 3.6, 0, -4.7, .25, 9, .3, "aab3c2", 0)
    for z in (-2.2, 1.4):
        with o.en(-.5, 0, z): f["presse_4"](o)
    for i in range(4):
        with o.en(4.6 + (i % 2) * 1.5, 0, -1.8 + i * 1.1): f["papier_3"](o)
    return (-3.6, 2.7, 6.2), (.4, .9, -.4), 48, "cfd8e6", "ffffff", 0


def s_port(o, V, f):
    sol(o, "2f7196", y=-1.6); o.b(0, -1.6, 14, 200, 1.7, 14, "b9b4aa", 0); al = random.Random(9); C = ["d7352f", "2f6fd6", "f2b134", "3f8f5a", "e4572e", "f4f3ee", "2f9c95"]
    o.prisme([(-30, 3.4), (-27, -1.7), (25, -1.7), (30, 4.4)], -5, 5, "26324a", "z").b(0, 3.2, 0, 54, .5, 9.6, "b3202c", 0).b(-24, 3.6, 0, 6, 8, 8, "f4f3ee", .1).b(-24, 10, 0, 6.3, 1.1, 8.4, "27364d", 0)
    for i in range(7):
        for k in range(al.choice([2, 3, 4])):
            for z in (-3, 0, 3): o.b(-16 + i * 6, 3.7 + k * 2.1, z, 5.7, 2.0, 2.7, al.choice(C), .05)
    for x in (-8, 14): 
        for s in (-1, 1): o.b(x + s * 2.6, 0, 9.5, .5, 17, .5, "ff7a1a", 0).b(x + s * 2.6, 0, 14, .5, 17, .5, "ff7a1a", 0)
        o.b(x, 16.5, 4, 5.6, .9, 32, "ff7a1a", 0).b(x, 14.6, 1, 2.2, 1.6, 2.2, "f4f3ee", 0)
    for i in range(6): o.b(-22 + i * 8, .1, 17, 5.7, 2.2, 2.7, al.choice(C), .05)
    return (31, 9, 35), (0, 5.5, 2), 46, "8cc0ea", "ffe9cf", 0


def s_champs(o, V, f):
    sol(o, "8f7a44"); al = random.Random(1)
    for i in range(34):
        c = "7fae3f" if i < 14 else "e0b548" if i < 26 else "5f9a45"; x = -34 + i * 2
        for k in range(26): o.b(x, 0, -44 + k * 2.4, 1.15, .75 + al.uniform(-.1, .12), 2.3, ton(c, al.uniform(-.06, .06)), .12, haut=.75)
    with o.en(4.0, .1, 3, 100, k=1.5): o.b(0, .8, 0, 2.3, .8, .9, "c8342b", .06).b(-.8, 1.5, 0, 1.0, 1.1, 1.0, "27364d", .05).b(-.8, 2.55, 0, 1.2, .1, 1.2, "c8342b", .03).c(.7, 1.6, 0, .05, .7, "22252d"); [o.c(x, r, z - .15, r, .30, "1b1d22", n=16, axe="z") for x, r in ((-.75, .72), (.85, .45)) for z in (-.62, .62)]
    for i in range(7):
        with o.en(-30 + i * 10, 0, -47, i * 60, k=1.7): f["fixe_arbre"](o)
    return (-9, 5.2, 16), (4, 1.6, -10), 48, "f0b26a", "ffe2b0", 1


def s_energie(o, V, f):
    sol(o, "86ad58")
    for r in range(6):
        for i in range(12):
            with o.en(-22 + i * 4, 0, 6 - r * 4.6): o.b(0, 0, 0, .14, 1.0, .14, "8b98a7", 0).b(0, 1.0, 0, 3.7, .08, 2.2, "1d3f86", 0, rx=28); [o.b(-1.8 + k * .9, 1.04, 0, .05, .09, 2.2, "a9c4ee", 0, rx=28) for k in range(5)]
    for x, z, a in ((-15, -30, 10), (2, -36, 50), (19, -30, 90)):
        o.c(x, 0, z, .55, 17, "f4f3ee", .28, 12).b(x, 16.6, z + .4, .9, .9, 2.0, "f4f3ee", .1)
        for k in range(3): A = math.radians(a + k * 120); o.tige([(x, 17.1, z + 1.5), (x + math.cos(A) * 4, 17.1 + math.sin(A) * 4, z + 1.5), (x + math.cos(A) * 9, 17.1 + math.sin(A) * 9, z + 1.5)], .26, "ffffff", 5)
    return (-7, 6.5, 21), (1, 7.0, -14), 52, "79b7ef", "e9f5ff", 0


def s_avion(o, V, f):
    sol(o, "86a05e"); sol(o, "6b6f78", 0, 0, 200, 16, .02); [o.b(-60 + i * 9, .03, 0, 4.5, .01, .5, "ffffff", 0) for i in range(16)]
    with o.en(1, 4.6, 0, 0, 0, 11):
        o.c(-11, 0, 0, 1.5, 19, "f7f8fa", n=20, axe="x").s_(8, 0, 0, 3.6, 1.5, 1.5, "f7f8fa", 18, 12).c(-17, .35, 0, .35, 6, "f7f8fa", 1.5, 18, axe="x").b(-1, -.5, 0, 18, .28, 3.06, "ff7a1a", .1)
        o.prisme([(1.5, 1.4), (-2.6, 1.4), (-6.8, 12.5), (-4.9, 12.5)], -.75, -.45, "dfe4ec", "y").prisme([(1.5, -1.4), (-2.6, -1.4), (-6.8, -12.5), (-4.9, -12.5)], -.75, -.45, "dfe4ec", "y")
        o.prisme([(-12.6, 1.0), (-16.6, 1.0), (-18.4, 5.6), (-16.4, 5.6)], -.16, .16, "ff7a1a", "z").prisme([(-14, .5), (-16.4, .5), (-17.8, 4.4), (-16.6, 4.4)], .4, .6, "dfe4ec", "y").prisme([(-14, -.5), (-16.4, -.5), (-17.8, -4.4), (-16.6, -4.4)], .4, .6, "dfe4ec", "y")
        for z in (-4.6, 4.6): o.c(-2.4, -1.5, z, .75, 2.8, "2f6fd6", n=14, axe="x")
        for i in range(17): o.b(-8.6 + i * .95, .35, 0, .42, .42, 3.04, "27364d", 0)
        o.b(9.6, .5, 0, 1.0, .5, 1.9, "27364d", .1)
    for i in range(4): o.b(-40 + i * 16, 0, -34, 14, 5 + i % 2 * 2, 8, "cfd8e6", 0).b(-40 + i * 16, 1.5, -29.9, 13, 2.4, .2, "5e93bd", 0)
    o.c(24, 0, -30, 1.6, 15, "e9edf3", 1.2, 14).c(24, 15, -30, 3.2, 3, "5e93bd", 3.8, 14).c(24, 18, -30, 4, .6, "f4f3ee", n=14)
    return (16, 2.6, 34), (-2, 6.0, 0), 50, "f59a66", "ffd9a8", 1


def s_concert(o, V, f):
    sol(o, "1a1530"); o.b(0, 0, -8, 26, 1.6, 9, "2a1a48", 0).b(0, 1.6, -12.4, 26, 11, .3, "1d1238", 0); al = random.Random(5); C = ["ff5fa2", "7a5cff", "4fd1ff", "ffb347", "ff7a1a"]
    for i in range(3): o.b(-8 + i * 8, 3.4, -12.1, 6.8, 6.4, .1, C[i], 0, brille=True); [o.b(-8 + i * 8 + al.uniform(-2.6, 2.6), 4 + al.uniform(0, 4), -12.0, al.uniform(.4, 1.6), al.uniform(.4, 1.4), .1, al.choice(C), 0, brille=True) for _ in range(9)]
    o.b(0, 12.2, -7, 27, .5, .5, "8b98a7", 0)
    for i in range(9): x = -12 + i * 3; o.c(x, 11.4, -7, .3, .8, "22252d", .4, 8); o.prisme([(x - .1, 11.4), (x + .1, 11.4), (x * .55 + 1.0, 1.7), (x * .55 - 1.0, 1.7)], -7.3, -7.28, ton(C[i % 5], -.35), "z", brille=True)
    for x, c in ((-5, "ff7a1a"), (0, "ffffff"), (5, "4fd1ff")): o.c(x, 1.6, -7.5, .34, 1.5, c, .24, 8).s_(x, 3.45, -7.5, .26, .3, .26, "5b3a29", 10, 7).tige([(x + .3, 2.9, -7.4), (x + .8, 4.0, -7.2)], .1, "5b3a29")
    for i in range(170): x, z = al.uniform(-17, 17), al.uniform(-1, 13); o.s_(x, 1.35, z, .24, .28, .24, "0d0a1c", 7, 5).c(x, 0, z, .3, 1.15, "120d24", .24, 6); (o.tige([(x + .25, 1.1, z), (x + .4, 1.95, z)], .07, "0d0a1c", 4) if al.random() < .6 else None)
    return (3, 3.4, 17), (0, 4.6, -8), 48, "0c0820", "1c1240", 2


def s_fusee(o, V, f):
    sol(o, "8fa38a"); sol(o, "b9bec6", 0, 0, 30, 24, .02); al = random.Random(2)
    o.c(0, 9, 0, 1.5, 17, "f7f8fa", n=22).c(0, 26, 0, 1.5, 5.5, "e4384c", .1, 22).b(0, 14, 0, 3.06, 1.1, 1.2, "2f6fd6", 0).b(0, 21, 0, 3.06, .5, 2, "26324a", 0)
    for s in (-1, 1): o.c(s * 2.1, 8, 0, .7, 11, "dfe4ec", n=14).c(s * 2.1, 19, 0, .7, 2, "e4384c", .05, 14).c(s * 2.1, 6.6, 0, .75, 1.4, "26324a", .45, 14)
    for y, r, c in ((3.4, 1.5, "ffd23f"), (5.6, 1.1, "fff6c8")): o.c(0, y, 0, .2, 5.4, c, r, 16, brille=True)
    for i in range(70): a = al.uniform(0, 360); d = al.uniform(1, 13); o.s_(math.cos(math.radians(a)) * d, al.uniform(.2, 3.4 - d * .18), math.sin(math.radians(a)) * d * .8, *(al.uniform(1.4, 2.9),) * 3, al.choice(["ffffff", "f3eee6", "ffe3c0"]), 10, 7)
    for x in (-9, -7): 
        for z in (-1, 1): o.b(x, 0, z, .25, 26, .25, "c94f2f", 0)
    for i in range(12): o.b(-8, 1.5 + i * 2.1, 0, 2.2, .2, 2.2, "c94f2f", 0)
    return (17, 4, 46), (0, 13.0, 0), 50, "3f6fc0", "bfe0fb", 0


def s_sommet(o, V, f):
    """Les chefs d'État autour de la table du monde."""
    sol(o, "2f4a86"); o.b(0, 0, -9, 40, 12, .3, "e6ebf2", 0); C = [("14b53a", "fcd116", "ce1126"), ("2f6fd6", "ffffff", "e4384c"), ("ff7a1a", "ffffff", "0f8a5f"), ("26324a", "e4384c", "fcd116"), ("0f8a5f", "ffffff", "0f8a5f"), ("2f6fd6", "fcd116", "2f6fd6"), ("e4384c", "ffffff", "e4384c")]
    for i in range(9): drapeau(o, -11.6 + i * 2.6, -8, 6, C[i % 7], .95)
    o.s_(0, 6.0, -8.6, 2.6, 2.6, .5, "3d8fd6", 24, 14); [o.s_(x, y, -8.15, a, b, .2, "63b45e", 14, 8) for x, y, a, b in ((-.5, 6.7, .9, .6), (.3, 5.6, .6, .9), (1.3, 6.6, .7, .5))]
    o.c(0, .72, 0, 6.2, .14, "9a6a3c", n=40).c(0, 0, 0, 5.4, .72, "7a4f2c", n=40).c(0, .87, 0, 3.6, .02, "f4f3ee", n=36)
    for i in range(13): a = math.radians(-200 + i * 220 / 12); x, z = math.cos(a) * 7.1, math.sin(a) * 7.1; bonhomme(o, x, .1, z, ["1b2030", "2d4f8f", "8a2f4a", "3b3f4a", "22345f"][i % 5], math.degrees(math.atan2(-x, -z)), 1.25, ["6b4230", "e0a884", "4a2e21", "c98f6b", "8a5638"][i % 5], True); o.b(math.cos(a) * 5.5, .87, math.sin(a) * 5.5, .5, .3, .06, "ffffff", 0, math.degrees(math.atan2(x, z)))
    return (0, 6.4, 14.5), (0, 2.3, -2), 50, "cfd8e6", "ffffff", 0


def s_assemblee(o, V, f):
    """L'Assemblée nationale : les députés dans l'hémicycle."""
    sol(o, "7a2230"); o.b(0, 0, -7, 40, 13, .3, "efe6d6", 0); al = random.Random(6)
    for i in range(7): o.b(-12 + i * 4, 0, -6.7, .8, 11, .5, "d9c9ae", .1)
    o.b(0, 0, -5.2, 7, 2.2, 1.8, "7a4f2c", .05).b(0, 2.2, -5.4, 3.0, .9, .8, "8a5a34", .05); drapeau(o, -4.6, -5.6, 5.5); drapeau(o, 3.0, -5.6, 5.5); bonhomme(o, 0, 2.2, -6.0, "1b2030", 0, 1.3); o.b(0, 6.2, -6.6, 2.6, 2.6, .1, "c9a24a", .3)
    for r in range(5):
        R = 5.0 + r * 1.9; n = 11 + r * 4
        for i in range(n):
            a = math.radians(14 + i * 152 / (n - 1)); x, z = math.cos(a) * R, math.sin(a) * R - 2.6; g = math.degrees(math.atan2(-x, -z - 3)); o.b(x, 0, z, 1.2, r * .55 + .9, .5, "9a6a3c", 0, g)
            q = 1 / math.hypot(x, z + 3); bonhomme(o, x + x * q * .55, r * .55, z + (z + 3) * q * .55, al.choice(["1b2030", "22345f", "3b3f4a", "f4f6fa", "8a2f4a", "2d6f63"]), g, 1.15, al.choice(["6b4230", "5b3a29", "8a5638"]), True, al.random() < .3)
    return (-6.5, 9.6, 14.5), (0, 1.8, -1.6), 52, "e8ddc8", "ffffff", 0


def s_urne(o, V, f):
    """Un citoyen glisse son bulletin dans l'urne."""
    sol(o, "c9d3df"); o.b(0, 0, -5, 30, 9, .3, "e6edf5", 0); drapeau(o, -5.2, -3.6, 5.2, k=1.3)
    for i in range(3): o.b(1.4 + i * 2.3, 0, -3.4, 2.0, 3.4, 1.4, "f4f6fa", .02).b(1.4 + i * 2.3, .5, -2.65, 1.7, 2.7, .1, "2f6fd6", 0)
    o.b(0, 0, 0, 3.4, .95, 1.5, "9a6a3c", .03).b(-.2, .95, 0, 1.35, 1.15, 1.0, "bfe0f2", .02).b(-.2, 2.1, 0, 1.45, .10, 1.1, "26324a", .02).b(-.2, 2.21, 0, .7, .02, .12, "0d1118", 0)
    al = random.Random(3)
    for i in range(22): o.b(-.2 + al.uniform(-.45, .45), .98 + al.uniform(0, .5), al.uniform(-.3, .3), .34, .03, .22, "ffffff", 0, al.uniform(0, 180))
    o.b(-.2, 2.28, .02, .46, .5, .03, "ffffff", 0, 0, 0, 8); bonhomme(o, .95, 0, -.75, "2d6f63", -40, 1.45, bras=1); bonhomme(o, -2.4, 0, -.8, "f2b134", 30, 1.4); o.b(1.15, .95, .1, .5, .05, .7, "ffffff", 0)
    return (-1.6, 3.0, 5.6), (-.1, 1.75, -.4), 46, "e6edf5", "ffffff", 0


def s_duel(o, V, f):
    """Deux candidats, deux pupitres."""
    sol(o, "1c2f63"); o.b(0, 0, -4, 30, 9, .3, "2f5fc4", 0).b(-7.5, 0, -3.8, 15, 9, .1, "c0394f", 0); o.b(0, 0, -3.7, .3, 9, .1, "ffffff", 0, brille=True)
    for i in range(6): o.b(-11 + i * 4.4, 5.6, -3.6, 2.6, .16, .1, "ffffff", 0, brille=True)
    for x, c, cc in ((-2.3, "22345f", "8f2436"), (2.3, "f4f6fa", "1d4796")):
        o.c(x, 0, -.4, 1.5, .16, "ffffff", n=26); o.prisme([(x - .55, .16), (x + .55, .16), (x + .68, 1.42), (x - .68, 1.42)], -.1, .35, cc, "z").b(x, 1.42, .12, 1.5, .08, .75, "f4f6fa", .02).tige([(x, 1.5, .2), (x, 1.78, .1)], .02, "17181d"); bonhomme(o, x, .16, -.75, c, 18 if x < 0 else -18, 1.32, bras=x < 0)
    return (0, 2.5, 7.4), (0, 1.75, -.5), 46, "16244e", "2f4a86", 0


def s_palais(o, V, f):
    sol(o, "86b45e"); sol(o, "e6d9bd", 0, 14, 14, 60, .01); o.b(0, 0, -6, 34, 9, 10, "f6efe0", .05).b(0, 9, -6, 35, .9, 11, "e4d6b8", .05).b(0, 0, -1, 14, 10.4, 4, "fbf6ea", .05)
    for i in range(6): o.c(-5.6 + i * 2.24, 1, 1.8, .42, 8.2, "ffffff", .36, 14)
    o.b(0, 9.2, 1.4, 14.6, 1.2, 1.8, "e4d6b8", .03).prisme([(-7.4, 10.4), (7.4, 10.4), (0, 13.4)], -.6, 2.4, "f6efe0", "z"); [o.b(0, i * .33, 3.6 - i * .5, 13 - i * .3, .33, 1.4, "efe6d2", 0) for i in range(3)]
    for s in (-1, 1):
        for i in range(4):
            for k in (0, 1): o.b(s * (8.4 + i * 2.3), 1.4 + k * 3.9, -.95, 1.2, 2.6, .12, "3d6f95", .02)
    for x in (-13, -10, 10, 13): drapeau(o, x, 8, 8, k=1.4)
    for x in (-19, 19, -24, 24):
        with o.en(x, 0, 3, x * 9, k=1.4): f["fixe_arbre"](o)
    o.c(0, 0, 13, 2.8, .5, "dfe4ea", n=28).c(0, .5, 13, 2.4, .03, "4fa3d0", n=28).c(0, .5, 13, .16, 2.4, "ffffff", .4, 12)
    return (12, 4.6, 29), (0, 5.0, 0), 48, "6fb0ea", "f2f8fd", 0


def s_conseil(o, V, f):
    sol(o, "a9764a"); o.b(0, 0, -6, 30, 8, .3, "efe6d6", 0); [o.b(-9 + i * 4.5, 1.8, -5.8, 2.6, 4, .1, "9fc4e0", 0, brille=True) for i in range(5)]; drapeau(o, -7.4, -5, 5.2, k=1.1); drapeau(o, 5.4, -5, 5.2, k=1.1)
    o.b(0, .74, 0, 4.0, .14, 11, "7a4f2c", .3).b(0, 0, 0, 2.6, .74, 9.6, "5f3c22", .1).b(0, .89, 0, 1.0, .02, 9, "e9dcc8", 0); C = ["1b2030", "22345f", "8a2f4a", "3b3f4a", "2d6f63", "f4f6fa"]
    for i in range(6):
        for s in (-1, 1): bonhomme(o, s * 2.7, .05, -4 + i * 1.7, C[(i * 2 + (s > 0)) % 6], -90 * s, 1.25, ["6b4230", "8a5638", "5b3a29"][i % 3], True, i == 2 and s > 0); o.b(s * 1.4, .88, -4 + i * 1.7, .55, .03, .75, "ffffff", 0)
    bonhomme(o, 0, .1, -5.0, "22345f", 0, 1.4, assis=True)
    return (-3.8, 5.0, 10.6), (.2, 1.0, -1.2), 48, "f2ead9", "ffffff", 0


def s_ecole(o, V, f):
    sol(o, "e0c9a0"); o.b(0, 0, -5, 24, 7, .3, "f7ead2", 0).b(0, 1.7, -4.8, 8.4, 3.2, .14, "0f6b4f", .02).b(0, 1.6, -4.75, 8.8, .14, .3, "9a6a3c", 0)
    o.texte("2 + 3 = 5", 0, 3.5, .8, "ffffff", None, .02, None) if False else None
    for x, w in ((-2.6, 1.8), (-.2, 2.2), (2.6, 1.6)): o.b(x, 3.9, -4.70, w, .10, .04, "ffffff", 0).b(x - .2, 3.3, -4.70, w * .7, .10, .04, "ffe08a", 0).b(x, 2.7, -4.70, w * .8, .10, .04, "ffffff", 0)
    bonhomme(o, 5.2, 0, -3.6, "c0394f", -28, 1.5, bras=1); al = random.Random(8)
    for r in range(3):
        for i in range(5): x, z = -5 + i * 2.5, -.8 + r * 2.0; o.b(x, .8, z, 1.7, .08, .8, "d6a566", .02).b(x - .7, 0, z, .08, .8, .6, "8b98a7", 0).b(x + .7, 0, z, .08, .8, .6, "8b98a7", 0).b(x, .88, z, .5, .03, .36, "ffffff", 0); bonhomme(o, x, .05, z + .72, al.choice(["2f6fd6", "f4f6fa", "f2b134", "2f9c95"]), 180, 1.05, al.choice(["6b4230", "5b3a29", "8a5638"]), True, al.random() < .4)
    return (-4.6, 4.0, 7.4), (.6, 1.7, -1.8), 50, "f7ead2", "ffffff", 0


SCENES = [s_pont, s_afrique, s_rue, s_stade, s_champs, s_energie, s_avion, s_sommet, s_port, s_fusee, s_concert, None, s_assemblee, None, s_duel, s_urne, s_palais, s_conseil, s_ecole, s_concert]


def rendu(i0, n, dossier):
    import bpy, objets
    from mathutils import Vector
    V = dict(objets.VILLE); f = dict(objets.tous())
    for i, sc_ in [q for q in enumerate(SCENES) if q[1]][i0::n]:
        objets.vide(); sc = bpy.context.scene; o = objets.Objet("scene"); oeil, vers, focale, haut, bas, heure = sc_(o, V, f); ob = o.objet(ao=False); ob.data.materials.append(objets.matiere()); cam = objets.lumieres()
        P = lambda q: Vector((q[0], -q[2], q[1])); d = P(oeil) - P(vers); cam.data.type = "PERSP"; cam.data.angle = math.radians(focale); cam.location = P(oeil); cam.rotation_euler = d.to_track_quat("Z", "Y").to_euler(); cam.data.clip_end = 600
        s = bpy.data.objects["s"]; s.data.energy = [3.2, 3.0, .15][heure]; s.data.color = [(1, .97, .9), (1, .72, .42), (.6, .6, 1)][heure]; s.rotation_euler = ((.75, .35, .5), (1.25, 0, .9), (.8, 0, 0))[heure]
        T = sc.world.node_tree; b = next(q for q in T.nodes if q.type == "BACKGROUND"); b.inputs[1].default_value = [.95, .85, .5][heure]; g = T.nodes.new("ShaderNodeTexCoord"); z = T.nodes.new("ShaderNodeSeparateXYZ"); r = T.nodes.new("ShaderNodeValToRGB"); lin = lambda h: tuple(c ** 2.2 for c in objets.hexa(h)) + (1,)
        r.color_ramp.elements[0].color = lin(bas); r.color_ramp.elements[1].color = lin(haut); r.color_ramp.elements[1].position = .45; T.links.new(g.outputs["Generated"], z.inputs[0]); T.links.new(z.outputs[2], r.inputs[0]); T.links.new(r.outputs[0], b.inputs[0])
        sc.render.threads = 1; sc.cycles.samples = 28; sc.cycles.use_denoising = False; sc.render.resolution_x, sc.render.resolution_y = L * 2, H * 2; sc.render.filepath = os.path.join(dossier, "%02d.png" % i); bpy.ops.render.render(write_still=True)


def fond(I, a, b):
    im = I.new("RGB", (L * 2, H * 2)); A, B = [[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in (a, b)]
    for y in range(H * 2): im.paste(tuple(int(p + (q - p) * y / (H * 2)) for p, q in zip(A, B)), (0, y, L * 2, y + 1))
    return im


MALI = [(-12.2, 14.8), (-11.9, 12.4), (-11.4, 12.2), (-10.3, 12.2), (-9.3, 12.4), (-8.8, 11.6), (-8.3, 11.0), (-8.0, 10.2), (-6.9, 10.2), (-6.2, 10.6), (-5.4, 10.4), (-5.3, 11.6), (-4.5, 12.1), (-4.2, 13.2), (-3.4, 13.3), (-2.9, 13.7), (-2.0, 14.2), (-1.0, 14.9), (.2, 14.95), (1.3, 15.3), (3.5, 15.4), (4.0, 16.4), (4.25, 19.1), (3.2, 19.1), (3.1, 19.8), (1.8, 20.6), (-4.8, 25.0), (-6.5, 25.0), (-5.6, 16.5), (-5.3, 16.3), (-5.5, 15.5), (-9.3, 15.5), (-9.5, 15.3), (-10.7, 15.4), (-11.5, 15.6)]


def carte(D, I, F):
    """La carte du temps. Les nuages, le soleil et la pluie sont ajoutés, en mouvement, par le jeu."""
    im = fond(I, "2f7fd0", "8cc8f0"); d = D.Draw(im); q = lambda x, y: (400 + (x + 3.9) * 41, 224 - (y - 15.4) * 41)
    p = [q(*m) for m in MALI]; d.polygon([(x + 9, y + 11) for x, y in p], fill="#2a6cae"); d.polygon(p, fill="#e8c274"); d.line(p + p[:1], fill="#ffffff", width=6, joint="curve")
    d.line([q(x, y) for x, y in ((-10.6, 11.9), (-8.0, 12.6), (-6.2, 13.5), (-4.2, 14.5), (-3.2, 16.4), (-1.0, 16.9), (.2, 16.2), (1.4, 14.9))], fill="#3f92d6", width=9, joint="curve")
    for x, y, n, t in ((-8.0, 12.6, "BAMAKO", 34), (-11.1, 14.2, "KAYES", 39), (-5.7, 11.2, "SIKASSO", 31), (-4.0, 14.5, "MOPTI", 36), (-3.4, 17.0, "TOMBOUCTOU", 40), (.6, 16.4, "GAO", 38), (1.0, 18.7, "KIDAL", 37)):
        a, b = q(x, y); d.ellipse((a - 7, b - 7, a + 7, b + 7), fill="#1f3a6d", outline="#ffffff", width=3); d.text((a, b - 24), "%d°" % t, font=F(40), fill="#ffffff", anchor="mm", stroke_width=4, stroke_fill="#1f3a6d"); d.text((a, b + 21), n, font=F(25), fill="#1f3a6d", anchor="mm")
    return im


def bourse(D, I, F):
    im = fond(I, "101c3a", "1c3166"); d = D.Draw(im); v = [.22, .30, .26, .38, .44, .40, .55, .62, .78]
    for i in range(6): d.line([(60, 60 + i * 52), (720, 60 + i * 52)], fill="#2c4078", width=2)
    P = []
    for i, q in enumerate(v): x = 90 + i * 72; y = 320 - q * 270; d.rounded_rectangle((x - 20, y, x + 20, 320), 6, fill="#2f6fd6" if i < 8 else "#ff7a1a"); P.append((x, y - 34))
    d.line(P, fill="#4be08a", width=9, joint="curve"); x, y = P[-1]; d.polygon([(x + 26, y - 26), (x - 14, y - 18), (x + 18, y + 14)], fill="#4be08a"); d.text((86, 84), "+ 12 %", font=F(74), fill="#4be08a", anchor="lm")
    return im


def tete(d, x, y, r, peau, haut):
    d.pieslice((x - r * 1.5, y + r * .9, x + r * 1.5, y + r * 3.9), 180, 360, fill=haut); d.ellipse((x - r, y - r * 1.15, x + r, y + r * 1.15), fill=peau); d.pieslice((x - r * 1.08, y - r * 1.3, x + r * 1.08, y + r * .7), 180, 360, fill="#17110f")


def resultats(D, I, F):
    """Soirée électorale."""
    im = fond(I, "1c2f63", "2f5fc4"); d = D.Draw(im); d.text((384, 40), "RÉSULTATS DU VOTE", font=F(50), fill="#ffffff", anchor="mm")
    for i, (x, c, v, p, h) in enumerate(((150, "#ff7a1a", 54, "#8a5638", "#22345f"), (384, "#37c26b", 31, "#5b3a29", "#8a2f4a"), (618, "#e4384c", 15, "#6b4230", "#2d6f63"))):
        t = 40 + v * 3.0; d.rounded_rectangle((x - 78, 360 - t, x + 78, 372), 10, fill=c); d.text((x, 340 - t * .32), "%d %%" % v, font=F(54), fill="#ffffff", anchor="mm"); d.ellipse((x - 47, 360 - t - 108, x + 47, 360 - t - 14), fill="#dfe9f7")
        m = I.new("L", im.size, 0); D.Draw(m).ellipse((x - 44, 360 - t - 105, x + 44, 360 - t - 17), fill=255); g = im.copy(); tete(D.Draw(g), x, 360 - t - 66, 20, p, h); im.paste(g, (0, 0), m); d = D.Draw(im)
    return im


QUIZ = [("Quel fleuve traverse Bamako ?", ["Le Niger", "Le Nil", "Le Congo", "L'Amazone"], 0), ("Combien de joueurs dans une équipe de football ?", ["9", "10", "11", "12"], 2), ("Quelle planète est la plus proche du Soleil ?", ["Mars", "Mercure", "Vénus", "Terre"], 1)]


def quiz(k):
    q, rep, bon = QUIZ[k // 2]; fini = k % 2
    def f(D, I, F):
        im = fond(I, ["2b1b6b", "0c5f7a", "7a1f5c"][k // 2], ["6a35c9", "17a2b8", "d9467a"][k // 2]); d = D.Draw(im); al = random.Random(k // 2)
        for i in range(16): x, y, r = al.uniform(0, 768), al.uniform(0, 432), al.uniform(16, 60); g = im.copy(); D.Draw(g).ellipse((x - r, y - r, x + r, y + r), fill="#ffffff"); im = I.blend(im, g, .07)
        d = D.Draw(im); d.rounded_rectangle((36, 30, 732, 164), 26, fill="#ffffff"); t = 50
        while d.textlength(q, font=F(t)) > 640: t -= 2
        d.text((384, 98), q, font=F(t), fill="#26215a", anchor="mm")
        for i, r in enumerate(rep):
            x, y = 36 + (i % 2) * 356, 190 + (i // 2) * 114; ok = fini and i == bon; d.rounded_rectangle((x, y, x + 340, y + 94), 24, fill="#37c26b" if ok else "#ffd23f" if not fini else "#8f86b8"); d.ellipse((x + 14, y + 17, x + 74, y + 77), fill="#ffffff"); d.text((x + 44, y + 47), "ABCD"[i], font=F(44), fill="#26215a", anchor="mm"); d.text((x + 206, y + 47), r, font=F(44), fill="#ffffff" if ok else "#26215a" if not fini else "#d9d4ee", anchor="mm")
        return im
    return f


def logo(D, I, F):
    im = fond(I, "14224a", "2f6fd6"); d = D.Draw(im)
    for i in range(5): d.arc((384 - 210 - i * 52, 216 - 210 - i * 52, 384 + 210 + i * 52, 216 + 210 + i * 52), 200, 340, fill="#3f82e6", width=8)
    d.text((384, 182), "EMPIRE", font=F(150), fill="#ffffff", anchor="mm"); d.text((384, 300), "PRESSE", font=F(104), fill="#ff9a45", anchor="mm"); return im


def ranger(dossier):
    """28 images (4 x 7) : 0 à 11 le journal, 12 à 15 le débat, 16-17 l'interview, 18 l'école, 19 le spectacle, 20 à 25 le quiz, 26 la carte du temps, 27 la chaîne."""
    import json, io
    from PIL import Image as I, ImageDraw as D, ImageFont, ImageEnhance
    P = os.path.join(ICI, "BarlowCondensed-Bold.woff2"); F = lambda t: ImageFont.truetype(P, int(t)); G = I.new("RGB", (L * 4, H * 7))
    T = [("MALI", "UN NOUVEAU PONT À BAMAKO"), ("MALI", "LA TOUR D'AFRIQUE EN FÊTE"), ("MALI", "ACI 2000 : ÇA ROULE MIEUX"), ("SPORT", "LES AIGLES EN FINALE"), ("MALI", "RÉCOLTE RECORD CETTE ANNÉE"), ("MALI", "UN PARC SOLAIRE GÉANT"), ("MALI", "BAMAKO-SÉNOU S'AGRANDIT"),
        ("MONDE", "SOMMET DES CHEFS D'ÉTAT"), ("MONDE", "LE COMMERCE REPART"), ("MONDE", "FUSÉE : DÉCOLLAGE RÉUSSI"), ("CULTURE", "CONCERT GÉANT CE SOIR"), ("ÉCO", "LES ENTREPRISES EMBAUCHENT"), ("DÉBAT", "L'ASSEMBLÉE VOTE LA LOI"), ("VOTE", "QUI ARRIVE EN TÊTE ?"), ("DÉBAT", "LE GRAND FACE-À-FACE"), ("VOTE", "TOUS AUX URNES"),
        ("INVITÉ", "EN DIRECT DU PALAIS"), ("INVITÉ", "LE CONSEIL DES MINISTRES"), ("ÉCOLE", "APPRENDRE, C'EST GAGNER"), ("SHOW", "LA GRANDE SOIRÉE")]
    C = {"MALI": "#0f8a5f", "MONDE": "#2f6fd6", "SPORT": "#e0641c", "CULTURE": "#a23b9a", "DÉBAT": "#c0394f", "VOTE": "#c0394f", "INVITÉ": "#b8862b", "ÉCOLE": "#0f8a5f", "SHOW": "#d9467a", "ÉCO": "#16809c"}
    for i in range(28):
        im = I.open(os.path.join(dossier, "%02d.png" % i)).convert("RGB") if i < 20 and SCENES[i] else {11: bourse, 13: resultats, 26: carte, 27: logo}.get(i, quiz(i - 20) if 20 <= i < 26 else None)(D, I, F)
        im = im.resize((L * 2, H * 2), I.LANCZOS)
        if i == 19: a, b, c = im.crop((120, 40, 648, 337)).resize((L * 2, H * 2), I.LANCZOS).transpose(I.FLIP_LEFT_RIGHT).split(); im = I.merge("RGB", (b, c, a))
        if i < 20:
            if SCENES[i]: im = ImageEnhance.Color(im).enhance(1.10)
            d = D.Draw(im); q, t = T[i]; w = int(d.textlength(q, font=F(46))) + 44; d.rectangle((0, 366, 768, 432), fill="#14224a"); d.rectangle((0, 366, w, 432), fill=C[q]); d.text((w / 2, 400), q, font=F(46), fill="white", anchor="mm"); d.text((w + 20, 400), t, font=F(47), fill="white", anchor="lm")
        G.paste(im.resize((L, H), I.LANCZOS), (i % 4 * L, i // 4 * H))
    b = io.BytesIO(); G.save(b, "JPEG", quality=84, optimize=True); G.save(os.path.join(dossier, "tout.png")); b = b.getvalue(); j = json.dumps({"col": 4, "lig": 7}).encode(); j += b" " * (-len(j) % 4)
    open(os.path.join(ICI, "..", "assets", "3d", "images.bin"), "wb").write(struct.pack("<I", len(j)) + j + b); print("images.bin", len(b))


if __name__ == "__main__":
    rendu(int(sys.argv[2]), int(sys.argv[3]), sys.argv[4]) if sys.argv[1] == "rendu" else ranger(sys.argv[2])
