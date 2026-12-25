"""Les repères des meubles pour le jeu : sièges, poste de travail, place au sol, écrans… Ceux que le meuble ne donne pas lui-même
(voir nouveaux.py) sont écrits ici. Tout est en taille de meuble, +Z vers l'avant ; angle 0 = regarde +Z."""
import math

A1 = [None, 1.62, 1.62, 2.05, 2.05]


def _autour(x, z, r, a): return [x + math.cos(math.radians(a)) * r, z + math.sin(math.radians(a)) * r]


def _regle(m, n):
    """places, poste, solides"""
    P, W, S = [], [], []; y = 0 if n < 2 else .10
    if m == "bureau": W = [[-.10, 0, .66, 180, "tape"]]; S = [[-.9, -.38, 1.8, .76], [-.42, .3, .64, .68]]
    elif m == "bureauchef": W = [[0, 0, .78, 180, "tape"]]; S = [[-1.15, -.45, 2.3, .9], [-.36, .4, .72, .72]]
    elif m == "console": W = [[0, 0, .78, 180, "console"]]; S = [[-1.1, -.42, 2.2, .86], [-.36, .4, .72, .72]]
    elif m == "montage": W = [[-.05, 0, .68, 180, "console"]]; S = [[-1.0, -.4, 2.0, .8], [-.36, .35, .72, .68]]
    elif m == "atelier": W = [[.05, 0, .72, 180, "tape"]]; S = [[-.95, -.4, 1.9, .8], [-.36, .35, .72, .68]]
    elif m == "camera": W = [[0, 0, .62, 180, "filme"]]; S = [[-.4, -.4, .8, .8]]
    elif m == "menage": W = [[.95, 0, .2, 0, "debout"]]; S = [[-.5, -.3, 1.0, .6]]
    elif m == "plateau":
        W = [[0, y, -.42, 0, "tape"]] if n < 2 else [[-.52, y, -.42, 0, "tape"], [.52, y, -.42, 0, "tape"]]
        S = [[-3.05, -1.75, 6.1, .35], [-1.35, .15, 2.7, .95]] + ([[-.36, -.76, .72, .7]] if n < 2 else [[-.9, -.76, 1.8, .7]])
    elif m == "debat":
        a = [270, 200, 340] if n < 3 else [270, 222, 318, 180, 0]; r = 1.62 if n == 1 else 2.05
        for i, q in enumerate(a):
            x, z = _autour(0, .45, r, q); (W if i == 0 else P).append([round(x, 3), y, round(z, 3), -q - 90, "ecoute" if i == 0 else "assis"]); S.append([x - .34, z - .34, .68, .68])
        S += [[-3.05, -2.45, 6.1, .35], [-1.15, -.7, 2.3, 2.3] if n == 1 else [-1.62, -1.17, 3.24, 1.96]]
    elif m == "quiz":
        d = lambda x, z, q, r: [round(x + math.sin(math.radians(q)) * r, 3), y, round(z + math.cos(math.radians(q)) * r, 3), q, "debout"]
        W = [d(-1.95, .15, 28, -.62)]; P = [d(x, z, q, -.62) for x, z, q in ((.10, .35, -6), (1.30, .15, -14), (2.45, -.20, -24))]
        S = [[-3.05, -2.45, 6.1, .35], [-2.45, -.3, 1.0, .8], [-.4, .05, .95, .6], [.85, -.15, .95, .6], [1.95, -.5, 1.0, .65]]
    elif m == "table":
        l, k = [0, 1.9, 2.7, 3.5, 4.3][n], n + 1; S = [[-l / 2, -1.25, l, 2.5]]
        P = [[round(-l / 2 + l / k * (i + .5), 3), 0, c * .92, 180 if c > 0 else 0, "assis"] for i in range(k) for c in (1, -1)]
    elif m == "canape":
        l, k = [0, 1.5, 1.9, 2.2, 2.4][n] - .22, 2 if n < 3 else 3; S = [[-1.2, -.45, 2.4, .9]]; P = [[round(-l / 2 + l / k * (i + .5), 3), 0, .06, 0, "assis"] for i in range(k)]
    elif m == "roue": S = [[-.6, -.4, 1.2, .8]]
    elif m == "cabine": S = [[-1.0, -.85, 2.0, 1.7]]
    elif m == "distrib": S = [[-.2, -.2, .4, .4] if n == 1 else [-.46, -.4, .92, .8] if n == 2 else [-.94, -.4, 1.88, .8]]
    elif m == "serveur": S = [[-.36, -.45, .72, .9] if n < 4 else [-.72, -.45, 1.44, .9]]
    elif m == "rayonnage": S = [[-1.15, -.4, 2.3, .8]]
    elif m == "reseau": S = [[-.55, -.28, 1.1, .56]]
    elif m == "tableau": S = [[-1.45, -.12, 2.9, .3]] if n == 4 else [[-.8, -.3, 1.6, .6]]
    elif m == "papier": S = [[-.55, -.5, 1.1, 1.0]]
    elif m == "parabole": S = [[-.95, -.95, 1.9, 1.9]]
    elif m == "camion": l = [0, 3.9, 4.5, 5.0, 5.6][n]; S = [[-l / 2, -1.0, l, 2.0]]
    elif m == "camionnette": l = [0, 4.2, 4.6, 5.0, 6.4][n]; S = [[-l / 2, -.95, l, 1.9]]
    elif m == "tele": t = [None, (.74, .46, 1.00, .25), (1.04, .60, .92, .22), (1.34, .77, .84, .22), (1.62, .92, .76, .22)][n]; return P, W, S, [["tele", t[0] - .07, t[1] - .07, 0, t[2] + t[1] / 2, t[3], 0, 1, 1]]
    return P, W, S, []


def reperes(nom, o):
    m, _, n = nom.rpartition("_"); P, W, S, E = (_regle(m, int(n)) if n.isdigit() else ([], [], [], []))
    r = {"e": o.ecrans or E, "p": o.places or P, "w": o.poste or W, "s": o.solides or S, "c": o.cases, "b": o.bandes, "t": o.tapis_r, "r": o.rouleaux, "l": o.lampes}
    f = lambda v: round(v, 3) if isinstance(v, float) else [f(x) for x in v] if isinstance(v, (list, tuple)) else v
    return {k: f(v) for k, v in r.items() if v}
