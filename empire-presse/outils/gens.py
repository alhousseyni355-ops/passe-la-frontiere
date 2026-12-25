#!/usr/bin/env python3
"""Fabrique les personnages du jeu : le corps, les habits, les coiffures et les mouvements.
Style : grosse tête, grands yeux, sourcils épais, une tenue par métier.
Résultat : ../assets/3d/gens.bin (lu par scripts/personnage.gd).
Repères : 1 unité = 1 mètre, Y vers le haut, la personne regarde vers +Z, sa main gauche est du côté +X.
Les habits sont dessinés sur un corps « réel » puis ramenés aux proportions du jeu (CORPS et BRAS)."""
import json, math, os, struct, sys
import numpy as np

ICI = os.path.dirname(os.path.abspath(__file__))
SORTIE = os.path.join(ICI, "..", "assets", "3d", "gens.bin")

# ------------------------------------------------------------------ Squelette
OS_ = ["bassin", "dos", "buste", "cou", "tete", "brasG", "avantG", "mainG", "brasD", "avantD", "mainD", "cuisseG", "tibiaG", "piedG", "cuisseD", "tibiaD", "piedD",
       "yeux", "sourcils", "bouche", "dossier", "tasse", "micro", "balai", "camera", "cassette", "outil", "pancarte", "pinceau", "carnet", "telephone"]
OBJETS = OS_[20:]
N = {n: i for i, n in enumerate(OS_)}
CORPS_ = ([0, .09, .50, .91, 1.0, 1.23, 1.435, 1.505, 1.6, 1.8], [0, .09, .435, .785, .868, 1.03, 1.19, 1.245, 1.31, 1.46])
BRAS_ = ([.70, .775, .915, 1.165, 1.435, 1.505], [.575, .640, .760, .972, 1.19, 1.245])
yc = lambda y: float(np.interp(y, *CORPS_)); yb = lambda y: float(np.interp(y, *BRAS_))
LARG, PROF = .92, .97
def corps_(p): return np.array([p[0] * LARG, yc(p[1]), p[2] * PROF])
def bras_(p): x = .2 if p[0] > 0 else -.2; return np.array([x * LARG + (p[0] - x) * 1.06, yb(p[1]), p[2] * 1.06])
EP, COUDE, POIGNET = yb(1.435), yb(1.165), yb(.915)          # hauteurs des articulations du bras
HANCHE, GENOU, CHEVILLE = yc(.91), yc(.50), .09
XB, XJ = .2 * LARG, .092 * LARG
CT = np.array([0, 1.455, .010])                              # centre de la tête
RT = (.140, .200, .140)
YEUX, BOUCHE = -.018, -.112                                  # hauteur des yeux et de la bouche, depuis le centre de la tête
POS = {"bassin": (0, yc(.96), 0), "dos": (0, yc(1.06), 0), "buste": (0, yc(1.22), 0), "cou": (0, 1.245, -.012), "tete": (0, 1.29, .0),
       "brasG": (XB, EP, 0), "avantG": (XB, COUDE, 0), "mainG": (XB, POIGNET, 0), "brasD": (-XB, EP, 0), "avantD": (-XB, COUDE, 0), "mainD": (-XB, POIGNET, 0),
       "cuisseG": (XJ, HANCHE, 0), "tibiaG": (XJ, GENOU, 0), "piedG": (XJ, CHEVILLE, 0), "cuisseD": (-XJ, HANCHE, 0), "tibiaD": (-XJ, GENOU, 0), "piedD": (-XJ, CHEVILLE, 0),
       "yeux": (0, CT[1] + YEUX, 0), "sourcils": (0, CT[1] + .05, 0), "bouche": (0, CT[1] + BOUCHE + .012, 0)}
PARENT = {"dos": "bassin", "buste": "dos", "cou": "buste", "tete": "cou", "brasG": "buste", "avantG": "brasG", "mainG": "avantG", "brasD": "buste", "avantD": "brasD",
          "mainD": "avantD", "cuisseG": "bassin", "tibiaG": "cuisseG", "piedG": "tibiaG", "cuisseD": "bassin", "tibiaD": "cuisseD", "piedD": "tibiaD"}
v3 = lambda *a: np.array(a, float)
unit = lambda a: a / (np.linalg.norm(a) + 1e-9)


def rot(x=0, y=0, z=0):
    x, y, z = map(math.radians, (x, y, z))
    cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
    X = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]); Y = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]); Z = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return Y @ X @ Z


# ------------------------------------------------------------------ Atelier de formes
class Piece:
    """Un morceau d'une seule couleur (« region »), avec les os qui le font bouger."""
    def __init__(s, region, carte=corps_):
        s.region, s.p, s.b, s.o, s.f, s.carte = region, [], [], [], [], carte

    def pt(s, p, os2, ombre=1.0):
        s.p.append(s.carte(p) if s.carte else p); s.b.append(os2); s.o.append(ombre); return len(s.p) - 1

    def quad(s, a, b, c, d):
        s.f += [(a, b, c), (a, c, d)]

    def tube(s, anneaux, n=12, bas=True, haut=True):
        """anneaux : [(centre, rx, rz, forme, (os0, os1, poids0), ombre)] — une peau tendue de l'un à l'autre."""
        rangs = []
        for c, rx, rz, ex, w, om in anneaux:
            r = []
            for i in range(n):
                a = 2 * math.pi * i / n
                ca, sa = math.cos(a), math.sin(a)
                x = math.copysign(abs(ca) ** (2 / ex), ca) * rx; z = math.copysign(abs(sa) ** (2 / ex), sa) * rz
                r.append(s.pt(v3(c[0] + x, c[1], c[2] + z), w, om))
            rangs.append(r)
        for A, B in zip(rangs, rangs[1:]):
            for i in range(n):
                j = (i + 1) % n
                s.quad(A[i], A[j], B[j], B[i])
        for ok, r, a in ((bas, rangs[0], anneaux[0]), (haut, rangs[-1], anneaux[-1])):
            if ok:
                c = s.pt(v3(*a[0]), a[4], a[5])
                s.f += [(c, r[(i + 1) % n], r[i]) for i in range(n)] if r is rangs[0] else [(c, r[i], r[(i + 1) % n]) for i in range(n)]
        return s

    def boite(s, c, t, w, R=None, ombre=1.0, biseau=0.0):
        """Boîte, arêtes franches ; biseau adoucit le dessus."""
        R = np.eye(3) if R is None else R
        c = v3(*c)
        for ax in range(3):
            for sg in (-1, 1):
                u, v = (ax + 1) % 3, (ax + 2) % 3
                q = []
                for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    d = np.zeros(3); d[ax] = sg * t[ax] / 2; d[u] = a * t[u] / 2; d[v] = b * t[v] / 2
                    if biseau and d[1] > 0: d[0] *= 1 - biseau; d[2] *= 1 - biseau
                    q.append(s.pt(c + R @ d, w, ombre * (0.86 if d[1] < 0 else 1)))
                s.quad(*(q if sg > 0 else q[::-1]))
        return s

    def surface(s, f, nu, nv, w, ombre=1.0, ferme=True):
        """Surface f(u, v) -> point, u tourne de 0 à 1."""
        g = [[s.pt(f(i / nu, j / nv), w, ombre) for i in range(nu if ferme else nu + 1)] for j in range(nv + 1)]
        for j in range(nv):
            for i in range(nu):
                k = (i + 1) % nu if ferme else i + 1
                s.quad(g[j][i], g[j][k], g[j + 1][k], g[j + 1][i])
        return s

    def boule(s, c, r, w, nu=10, nv=6, ombre=1.0, R=None):
        R = np.eye(3) if R is None else R
        return s.surface(lambda u, v: v3(*c) + R @ (v3(*r) * v3(math.cos(2 * math.pi * u) * math.sin(math.pi * v), -math.cos(math.pi * v), math.sin(2 * math.pi * u) * math.sin(math.pi * v))), nu, nv, w, ombre)

    def dehors(s, p, f):
        """Chaque morceau fermé montre bien ses faces vers l'extérieur (sinon on verrait l'intérieur du corps)."""
        _, u = np.unique(np.round(p, 5), axis=0, return_inverse=True); u = u.reshape(-1); par = list(range(u.max() + 1))
        def r(x):
            while par[x] != x: par[x] = par[par[x]]; x = par[x]
            return x
        for a, b, c in u[f]: par[r(a)] = r(b); par[r(b)] = r(c)
        g = np.array([r(x) for x in u[f[:, 0]]]); f = f.copy()
        for k in set(g):
            i = np.where(g == k)[0]; T = p[f[i]]; T = T - T.reshape(-1, 3).mean(0); vol = (T[:, 0] * np.cross(T[:, 1], T[:, 2])).sum() / 6
            taille = np.ptp(T.reshape(-1, 3), axis=0).max() ** 3
            if vol < -1e-3 * taille: f[i] = f[i][:, ::-1]
        return f

    def fini(s):
        p = np.array(s.p); f = s.dehors(p, np.array(s.f))
        n = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]])
        # Godot dessine les faces dans le sens des aiguilles d'une montre : on les retourne si besoin à la fin
        N_ = np.zeros_like(p)
        cle = {}
        for k in range(3): np.add.at(N_, f[:, k], n)
        # sommets confondus (coutures, pôles) : même normale s'ils appartiennent à des faces proches
        N_ = N_ / (np.linalg.norm(N_, axis=1, keepdims=True) + 1e-12)
        return p, N_, f


ex = lambda n: (N[n], N[n], 1.0)
mix = lambda a, b, w: (N[a], N[b], w)


def torse(P, femme, l=1.0, prof=1.0, bas=0.86, evase=1.0, col=True):
    """Le haut du corps, du bassin au cou. l et prof élargissent (veste, gilet)."""
    if femme:
        R = [(.86, .158, .108, 0, 'bassin', None, 1), (.93, .168, .112, 0, 'bassin', None, 1), (1.0, .150, .100, 0, 'bassin', 'dos', .7), (1.07, .130, .092, 0, 'dos', 'bassin', .8),
             (1.15, .132, .094, .004, 'dos', 'buste', .65), (1.23, .146, .108, .016, 'buste', 'dos', .7), (1.30, .160, .124, .026, 'buste', None, 1), (1.37, .166, .108, .010, 'buste', None, 1),
             (1.435, .168, .086, -.004, 'buste', None, 1), (1.478, .132, .068, -.010, 'buste', None, 1), (1.50, .066, .056, -.012, 'buste', 'cou', .6)]
    else:
        R = [(.86, .158, .108, 0, 'bassin', None, 1), (.93, .164, .112, 0, 'bassin', None, 1), (1.0, .158, .108, .002, 'bassin', 'dos', .7), (1.07, .154, .106, .004, 'dos', 'bassin', .8),
             (1.15, .160, .110, .005, 'dos', 'buste', .65), (1.23, .173, .117, .007, 'buste', 'dos', .7), (1.31, .186, .121, .008, 'buste', None, 1), (1.38, .190, .114, .003, 'buste', None, 1),
             (1.44, .184, .092, -.006, 'buste', None, 1), (1.482, .146, .074, -.011, 'buste', None, 1), (1.505, .072, .060, -.012, 'buste', 'cou', .6)]
    an = []
    for y, rx, rz, dz, a, b, w in R:
        if y < bas - 1e-6: continue
        k = 1.0 + (l - 1.0) * (1 if y < 1.45 else .55); kz = 1.0 + (prof - 1.0) * (1 if y < 1.45 else .55)
        e = evase if y < 1.0 else 1.0
        an.append(((0, y, dz), rx * k * e, rz * kz * e, 2.5, mix(a, b or a, w), .80 + .20 * min(1, (y - .84) / .35)))
    return P.tube(an, 12, True, True)


def bras(P, c, haut, bas_y, r0, r1, femme=False, os_=True):
    """Bras entre deux hauteurs (manche ou peau). c = +1 gauche, -1 droite."""
    g = "G" if c > 0 else "D"; carte, P.carte = P.carte, bras_
    x = .2 * c
    ep = "bras" + g; av = "avant" + g; ma = "main" + g
    niv = [1.485, 1.455, 1.40, 1.33, 1.25, 1.20, 1.165, 1.13, 1.08, 1.00, .945, .925]
    larg = {1.485: .40, 1.455: .76, 1.40: .98, 1.33: 1.0, 1.25: .92, 1.20: .86, 1.165: .84, 1.13: .86, 1.08: .84, 1.0: .74, .945: .66, .925: .64}
    an = []
    for y in [n for n in niv if bas_y - 1e-6 <= n <= haut + 1e-6]:
        k = larg[y]; r = r0 * k if y > 1.165 else r1 * k * 1.12
        if y >= 1.455: w = mix("buste", ep, .55 if y > 1.47 else .28)
        elif y > 1.21: w = ex(ep)
        elif y > 1.18: w = mix(ep, av, .8)
        elif y > 1.15: w = mix(ep, av, .5)
        elif y > 1.12: w = mix(av, ep, .85)
        elif y > .95: w = ex(av)
        else: w = mix(av, ma, .75)
        dx = -.052 * c if y > 1.47 else (-.026 * c if y > 1.44 else (-.006 * c if y > 1.39 else 0))
        an.append(((x + dx, y, 0), r, r * 1.04, 2.0, w, .9 if y < 1.3 else 1.0))
    an.reverse(); P.tube(an, 8, True, True); P.carte = carte
    return P


def main(P, c, f=1.0):
    g = "mainG" if c > 0 else "mainD"; x = .2 * c; carte, P.carte = P.carte, bras_; f *= 1.12
    P.tube([((x, .925, 0), .024 * f, .024 * f, 2, mix("avantG" if c > 0 else "avantD", g, .5), .95), ((x, .895, .004), .019 * f, .034 * f, 2.4, ex(g), 1), ((x, .855, .006), .018 * f, .042 * f, 2.6, ex(g), 1)][::-1], 8, False, True)
    P.tube([((x - .004 * c, .775, .016), .010 * f, .026 * f, 2.6, ex(g), .9), ((x, .815, .010), .014 * f, .038 * f, 2.8, ex(g), .95), ((x, .857, .006), .018 * f, .042 * f, 2.6, ex(g), 1)], 8, True, False)
    P.boite((x - .006 * c, .853, .046 * f), (.020, .062, .020), ex(g), rot(-24, 0, 0), .95); P.carte = carte      # pouce
    return P


def jambe(P, c, haut=.93, bas_y=.075, r=1.0, long_=True):
    g = "G" if c > 0 else "D"; cu, ti, pi = "cuisse" + g, "tibia" + g, "pied" + g
    x = .092 * c
    R = [(.93, .086, .100, 'bassin', cu, .75), (.86, .088, .098, cu, 'bassin', .7), (.76, .083, .090, cu, None, 1), (.66, .074, .080, cu, None, 1), (.57, .064, .070, cu, None, 1),
         (.535, .060, .067, cu, ti, .8), (.50, .058, .066, cu, ti, .5), (.465, .058, .064, ti, cu, .8), (.40, .060, .066, ti, None, 1), (.30, .057, .063, ti, None, 1), (.18, .053, .059, ti, None, 1), (.075, .054, .064, ti, None, 1)]
    an = [((x, y, -.004 if y < .45 else 0), rx * r, rz * r, 2.2, mix(a, b or a, w), .78 + .2 * min(1, y / .5)) for y, rx, rz, a, b, w in R if bas_y - 1e-6 <= y <= haut + 1e-6]
    an.reverse()
    return P.tube(an, 9, True, True)


def chaussure(P, c, talon=False):
    g = "piedG" if c > 0 else "piedD"; x = .092 * c
    w = ex(g)
    F = [(-.075, .030, .020, .050), (-.060, .040, .010, .078), (-.01, .043, .006, .098), (.05, .045, .006, .078), (.11, .047, .006, .052), (.165, .038, .008, .040), (.195, .018, .014, .030)]
    n = 8
    rangs = []
    for z, rx, y0, y1 in F:
        r = []
        for i in range(n):
            a = 2 * math.pi * i / n + math.pi / 8
            r.append(P.pt(v3(x + math.cos(a) * rx * 1.12, max(0.0, (y0 + y1) / 2 + math.sin(a) * (y1 - y0) / 2 * 1.1), z), w, .85 if math.sin(a) < 0 else 1))
        rangs.append(r)
    for A, B in zip(rangs, rangs[1:]):
        for i in range(n):
            j = (i + 1) % n; P.quad(A[j], A[i], B[i], B[j])
    for r, sg, z in ((rangs[0], 0, F[0]), (rangs[-1], 1, F[-1])):
        k = P.pt(v3(x, (z[2] + z[3]) / 2, z[0]), w)
        P.f += [(k, r[i], r[(i + 1) % n]) if not sg else (k, r[(i + 1) % n], r[i]) for i in range(n)]
    return P


# ------------------------------------------------------------------ Tête
def peau_tete(ca, c, sa, k=0.0, femme=False):
    """Un point de la tête : (ca, sa) = direction autour, c = hauteur de -1 (menton) à 1 (sommet). k l'éloigne de la peau (cheveux)."""
    s = max(0.0, 1 - c * c) ** .42; rx, ry, rz = RT
    x, y, z = ca * s * rx, c * ry, sa * s * rz
    if c < 0:                                   # la mâchoire se resserre un peu, le menton avance
        m = -c; x *= 1 - (.24 if not femme else .33) * m ** 1.4
        z = z * (1 - .10 * m) + (.012 * m if sa > 0 else -.012 * m)
        if sa < 0: z *= 1 - .26 * m
    else: x *= 1 + .03 * math.sin(math.pi * c)
    n = unit(v3(ca * s / rx, c / ry, sa * s / rz))
    return CT + v3(x, y, z) + n * k


def crane(u, v, k=0.0, femme=False):
    a = 2 * math.pi * u; return peau_tete(math.cos(a), -math.cos(math.pi * v), math.sin(a), k, femme)


def visage(x, y, k=0.0, femme=False):
    """Un point sur le visage, à x (gauche-droite) et y (haut-bas) du centre de la tête."""
    c = max(-.99, min(.99, y / RT[1])); s = (1 - c * c) ** .42; f = 1 - (.24 if not femme else .33) * max(0, -c) ** 1.4
    ca = max(-.98, min(.98, x / (s * RT[0] * f))); return peau_tete(ca, c, math.sqrt(1 - ca * ca), k, femme)


def disque(P, x, y, rx, ry, k, w, femme, n=12, a0=0, a1=360, om=1.0):
    """Une pastille posée sur le visage."""
    c = P.pt(visage(x, y, k, femme), w, om); t = [math.radians(a0 + (a1 - a0) * i / n) for i in range(n + (a1 - a0 < 360))]
    r = [P.pt(visage(x + math.cos(a) * rx, y + math.sin(a) * ry, k, femme), w, om) for a in t]; m = len(r)
    P.f += [(c, r[i], r[(i + 1) % m]) for i in range(m if a1 - a0 >= 360 else m - 1)]


def ruban(P, pts, larg, k, w, femme):
    """Un trait sur le visage : pts = [(x, y)], larg = nombre ou liste."""
    L = larg if isinstance(larg, (list, tuple)) else [larg] * len(pts); q = []
    for i, (x, y) in enumerate(pts):
        a, b = pts[max(0, i - 1)], pts[min(len(pts) - 1, i + 1)]; d = math.hypot(b[0] - a[0], b[1] - a[1]) or 1; nx, ny = -(b[1] - a[1]) / d, (b[0] - a[0]) / d
        q.append((P.pt(visage(x - nx * L[i] / 2, y - ny * L[i] / 2, k, femme), w), P.pt(visage(x + nx * L[i] / 2, y + ny * L[i] / 2, k, femme), w)))
    for a, b in zip(q, q[1:]): P.quad(a[0], b[0], b[1], a[1])


class Visage(Piece):
    """Un morceau plat : ses faces regardent toujours vers l'extérieur de la tête."""
    def dehors(s, p, f):
        n = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]); d = p[f].mean(1) - (CT - v3(0, 0, .02)); f = f.copy(); i = (n * d).sum(1) < 0; f[i] = f[i][:, ::-1]; return f


def tete(L, femme):
    w = ex("tete"); P = Piece("peau", None); f = .92 if femme else 1.0
    P.surface(lambda u, v: crane(u, v, 0, femme), 16, 10, w)
    P.tube([((0, 1.215, -.012), .062 * f, .060 * f, 2, mix("buste", "cou", .4), .82), ((0, 1.262, -.010), .055 * f, .055 * f, 2, ex("cou"), .74), ((0, 1.31, -.004), .056 * f, .058 * f, 2, mix("cou", "tete", .3), .70)], 9, False, False)
    P.boule(visage(0, -.060, .006, femme), (.017 * f, .020 * f, .020), w, 7, 5, 1.03)
    for c in (-1, 1):
        P.boule(CT + v3(.140 * c, -.022, -.008), (.022, .041, .031), w, 7, 5, .95, rot(0, 18 * c, -8 * c)); P.boule(CT + v3(.153 * c, -.022, .006), (.012, .024, .017), w, 5, 4, .72)
    L.append(P); Y = ex("yeux"); y = YEUX
    blanc, iris, noir, levre, sourcil, joue, dent = Visage("blanc", None), Visage("iris", None), Visage("noir", None), Visage("levre", None), Visage("cheveux", None), Visage("joue", None), Visage("blanc", None)
    for c in (-1, 1):
        x = .058 * c; rx, ry = (.033, .038) if not femme else (.034, .041)
        disque(blanc, x, y, rx, ry, .003, Y, femme, 12); disque(iris, x - .004 * c, y - .002, .0215, .0265, .0055, Y, femme, 10); disque(noir, x - .004 * c, y - .002, .0125, .0165, .0075, Y, femme, 8)
        disque(blanc, x - .004 * c + .008, y + .010, .0065, .0075, .0095, Y, femme, 6)
        pts = [(x + math.cos(a) * rx * 1.04, y + math.sin(a) * ry * 1.04) for a in (math.radians(q) for q in (8, 40, 68, 90, 112, 140, 172))]
        ruban(noir, pts, [.004, .008, .010, .010, .010, .008, .004] if not femme else [.008, .011, .013, .013, .013, .011, .008], .0065, Y, femme)
        if femme: ruban(noir, [(x + rx * c * .92, y + ry * .45), (x + rx * c * 1.40, y + ry * .78)], [.010, .002], .0065, Y, femme)
        b = [(x - .036 * c, y + .058), (x - .012 * c, y + .067), (x + .016 * c, y + .066), (x + .040 * c, y + .054)]; ruban(sourcil, b, [.014, .018, .016, .006] if not femme else [.009, .010, .009, .004], .006, ex("sourcils"), femme)
        disque(joue, x + .020 * c, y - .060, .018, .011, .0022, w, femme, 8)
    m = BOUCHE; ruban(levre, [(-.034, m + .010), (-.018, m + .001), (0, m - .002), (.018, m + .001), (.034, m + .010)], [.004, .008, .009, .008, .004] if not femme else [.005, .012, .015, .012, .005], .003, w, femme)
    B = ex("bouche"); bouche = Visage("gorge", None); disque(bouche, 0, m - .006, .030, .024, .0045, B, femme, 10); disque(dent, 0, m + .002, .024, .011, .0062, B, femme, 6, 0, 180)
    L += [blanc, iris, noir, levre, sourcil, joue, bouche, dent]


def calotte(P, k, v0, avant, femme=False, nu=16, nv=6, nuque=None, decale=None):
    """Cheveux qui suivent la tête. v0 : hauteur sur les côtés, avant : sur le front, nuque : derrière (0 = menton, 1 = sommet). k : épaisseur, ou une fonction de l'angle et de la hauteur."""
    nuque = v0 if nuque is None else nuque
    def f(u, v):
        ca, sa = math.cos(2 * math.pi * u), math.sin(2 * math.pi * u)
        bas = v0 + (avant - v0) * max(0, sa) ** .6 + (nuque - v0) * max(0, -sa) ** .7; h = bas + (1 - bas) * v
        e = k(ca, sa, v) if callable(k) else k; e = e * (.30 + .70 * min(1, v * 3.5))
        return crane(u, h, e, femme) + (decale(ca, sa, v) if decale else 0)
    P.surface(f, nu, nv, ex("tete")); return P


def coiffures():
    w = ex("tete"); C = {}; h = lambda r="cheveux": Piece(r, None)
    def nouv(n, *l): C[n] = list(l)
    def favoris(P, bas=.40):                  # les pattes devant les oreilles
        for c in (-1, 1): P.boite(CT + v3(.130 * c, .010, .040), (.016, .070, .026), w, rot(0, 14 * c, 0), .95)
        return P
    lisse = lambda x: max(0, min(1, x)) ** 2 * (3 - 2 * max(0, min(1, x)))
    # la houppe du journaliste : cheveux coiffés vers le haut et sur le côté
    houppe = calotte(h(), lambda ca, sa, v: .016 + .022 * v, .545, .70, nuque=.38, nv=7, decale=lambda ca, sa, v: v3(.016 * lisse(v * 1.5), .060 * lisse(v * 1.6) * lisse(sa * .8 + .55), .034 * lisse(v * 2) * max(0, sa) * (1 - v * .6)))
    for i, (x, z, a) in enumerate(((-.055, .085, 16), (-.010, .100, 4), (.040, .096, -10), (.082, .066, -24))): houppe.boule(CT + v3(x, .175 + .010 * (i % 3), z), (.040, .034, .052), w, 7, 5, 1.04, rot(-30, a, a * .6))
    nouv("houppe", favoris(houppe))
    p = calotte(h(), lambda ca, sa, v: .012 + .018 * v, .55, .72, nuque=.39, decale=lambda ca, sa, v: v3(0, .012 * lisse(v * 2), .010 * max(0, sa))); nouv("court", favoris(p))
    nouv("ras", calotte(h(), .007, .55, .735, nuque=.41))
    p = calotte(h(), .006, .55, .72, nuque=.42); p.tube([((0, CT[1] + .100, -.002), .128, .128, 2.6, w, .96), ((0, CT[1] + .170, -.002), .132, .132, 2.8, w, 1), ((0, CT[1] + .222, -.004), .118, .118, 2.6, w, 1.02), ((0, CT[1] + .240, -.004), .080, .080, 2.4, w, 1.04)], 14, False, True); nouv("degrade", p)
    def boucle(P, n, r, ray, y0, y1, seed):
        al = np.random.RandomState(seed)
        for i in range(n):
            a = i * 2.399; t = (i + .5) / n; y = y0 + (y1 - y0) * t; c = max(-1, min(1, y / (RT[1] + .02))); q = math.sqrt(max(0, 1 - c * c)) * ray
            z = math.sin(a) * q; x = math.cos(a) * q
            if z > .05 and y < .10: continue
            P.boule(CT + v3(x, y, z - .006), (r, r * .95, r), w, 6, 4, al.uniform(.92, 1.08))
        return P
    nouv("boucles", boucle(calotte(h(), .016, .55, .72, nuque=.38), 30, .042, .135, .06, .225, 3))
    nouv("afro", calotte(h(), lambda ca, sa, v: .062 + .010 * v, .43, .70, nuque=.34, nv=8))
    p = calotte(h(), .012, .55, .725, nuque=.38); b = Visage("cheveux", None)
    b.surface(lambda u, v: crane(.25 + (u - .5) * .56, .035 + (.255 + .10 * abs(u - .5) * 2) * v, .009), 10, 4, w, ferme=False); m = Visage("cheveux", None); ruban(m, [(-.040, BOUCHE + .018), (-.018, BOUCHE + .030), (0, BOUCHE + .027), (.018, BOUCHE + .030), (.040, BOUCHE + .018)], [.008, .016, .014, .016, .008], .0075, w, False)
    # la barbe laisse voir la bouche
    f = []; bb = np.array(b.p)
    for t in b.f:
        c = bb[list(t)].mean(0) - CT
        if not (abs(c[0]) < .040 and BOUCHE - .020 < c[1] < BOUCHE + .030): f.append(t)
    b.f = f; nouv("barbe", p, b, m)
    nouv("mi_long", favoris(calotte(h(), lambda ca, sa, v: .022 + .012 * v, .40, .73, nuque=.24, nv=7, decale=lambda ca, sa, v: v3(.014 * lisse(v * 2), .010, .016 * max(0, sa)))))
    # femmes
    raie = lambda ca, sa, v: v3(0, .010 * lisse(v * 2), 0)
    p = calotte(h(), .016, .48, .72, True, nuque=.34, decale=raie); p.boule(CT + v3(0, .190, -.062), (.070, .064, .066), w, 10, 6); p.boule(CT + v3(0, .150, -.050), (.050, .030, .050), w, 8, 4, .85); nouv("chignon", p)
    p = calotte(h(), .014, .47, .72, True, nuque=.32)
    for i in range(9):
        a = math.radians(196 + i * 148 / 8); c = v3(math.cos(a) * .132, 0, math.sin(a) * .135)
        p.tube([((c[0] * 1.06, 1.12, c[2] * 1.0 - .012), .012, .012, 2, mix("buste", "tete", .6), .8), ((c[0] * 1.10, 1.24, c[2] * 1.06 - .006), .017, .017, 2, mix("tete", "buste", .6), .9), ((c[0] * 1.04, 1.40, c[2] * 1.04), .019, .019, 2, w, 1), ((c[0] * .98, 1.50, c[2]), .016, .016, 2, w, 1)], 5)
    nouv("tresses", p)
    def carre(long_, k=.026):
        def f(u, v):
            sa = math.sin(2 * math.pi * u); av = max(0, sa) ** .45; bas = .20 + (.71 - .20) * av
            return crane(u, bas + (1 - bas) * v, k + .012 * (1 - v), True) * (1, 1, 1) + v3(0, -long_ * (1 - v) ** 2.2 * (1 - av), -.012 * (1 - v) * (sa < 0))
        return f
    p = h(); p.surface(carre(.045), 20, 7, w); nouv("carre", p)
    p = h(); p.surface(carre(.060), 20, 7, w)
    p.tube([((0, 1.075, -.118), .096, .026, 2.4, ex("buste"), .86), ((0, 1.16, -.126), .122, .042, 2.4, mix("buste", "tete", .7), .9), ((0, 1.26, -.108), .138, .060, 2.4, mix("tete", "buste", .7), .95), ((0, 1.38, -.070), .140, .085, 2.3, w, 1)], 12, True, False); nouv("long", p)
    p = calotte(h(), .016, .48, .72, True, nuque=.34, decale=raie); p.tube([((0, 1.18, -.205), .016, .016, 2, mix("tete", "buste", .6), .85), ((0, 1.30, -.225), .046, .040, 2, mix("tete", "buste", .8), .95), ((0, 1.45, -.215), .052, .046, 2, w, 1), ((0, 1.56, -.165), .034, .032, 2, w, 1), ((0, 1.575, -.125), .024, .024, 2, w, 1)], 9); q = Piece("accent", None); q.tube([((0, 1.545, -.170), .037, .035, 2, w, 1), ((0, 1.570, -.158), .037, .035, 2, w, 1)], 9); nouv("queue", p, q)
    p = h(); p.surface(carre(.030, .024), 20, 7, w); fr = Visage("cheveux", None); fr.surface(lambda u, v: crane(.25 + (u - .5) * .30, .585 + .14 * v, .020 + .012 * v, True), 8, 3, w, ferme=False); nouv("frange", p, fr)
    nouv("boucles_f", boucle(calotte(h(), .024, .42, .71, True, nuque=.30), 46, .050, .150, -.13, .215, 5))
    nouv("chauve")
    return C


# ------------------------------------------------------------------ Habits et accessoires
def jupe(P, haut, bas_y, r0, r1, large=1.0, plis=.05):
    n = 12; rangs = []; ys = [haut] + [y for y in (.86, .74, .62, .50, .38, .26, .14) if bas_y + .03 < y < haut] + [bas_y]
    for y in ys:
        t = (haut - y) / (haut - bas_y); rx = r0 + (r1 - r0) * t ** .8; rz = rx * (.70 + .16 * t) * large; r = []
        for i in range(n):
            a = 2 * math.pi * i / n; ca, sa = math.cos(a), math.sin(a); cote = "G" if ca > 0 else "D"; autre = "D" if ca > 0 else "G"; pli = 1 + plis * t * math.cos(a * 6)
            if y > .84: W = mix("bassin", "cuisse" + cote, .5 if y < .9 else 1)
            else: b = "cuisse" if y > .5 else "tibia"; W = mix(b + cote, b + autre, .5 + .5 * min(1, abs(ca) * 1.5))
            r.append(P.pt(v3(ca * rx * pli, y, sa * rz * pli), W, .80 + .2 * (1 - t)))
        rangs.append(r)
    for A, B in zip(rangs, rangs[1:]):
        for i in range(n): j = (i + 1) % n; P.quad(B[i], B[j], A[j], A[i])
    return P


def habits():
    T = {}; bst = ex("buste")
    for femme in (False, True):
        s = "F" if femme else "H"; r = .053 if femme else .062; ra = .042 if femme else .050; fm = .90 if femme else 1.0; av = .133 if not femme else .140          # av : profondeur de la poitrine
        def jambes(reg="bas"):
            P = Piece(reg)
            for c in (-1, 1): jambe(P, c, r=.97 if femme else 1.05)
            return P.tube([((0, .84, 0), .152, .104, 2.6, ex("bassin"), .85), ((0, .93, 0), .170, .116, 2.6, ex("bassin"), .95), ((0, 1.0, .002), .160 if not femme else .152, .110 if not femme else .102, 2.5, mix("bassin", "dos", .7), 1)], 12, True, False)
        def pieds():
            P = Piece("chaussures"); [chaussure(P, c) for c in (-1, 1)]; return P
        def mains(reg="peau"):
            P = Piece(reg); [main(P, c, fm) for c in (-1, 1)]; return P
        def avant(haut=1.13, reg="peau"):
            P = Piece(reg); [bras(P, c, haut, .925, r * .88, ra * .92) for c in (-1, 1)]; return P
        def col(reg="haut"):                    # un vrai col rabattu
            P = Piece(reg).tube([((0, 1.470, -.006), .088 * fm, .080 * fm, 2, bst, .95), ((0, 1.520, -.008), .068 * fm, .068 * fm, 2, mix("buste", "cou", .6), 1.04)], 11, False, False)
            for c in (-1, 1): P.boite((.040 * c, 1.470, .088), (.056, .040, .014), bst, rot(-34, 18 * c, -24 * c), 1.05)
            return P
        def haut(l=1.02, p=1.02, bas=.90, manche=.945, reg="haut", k=1.0):
            P = Piece(reg); torse(P, femme, l, p, bas); [bras(P, c, 1.485, manche, r * k, ra * k) for c in (-1, 1)]; return P
        def anneau(reg, y0, y1, l=1.0, gonfle=0.0):
            a = .186 if not femme else .166; b = .128 if not femme else .126
            if y1 < 1.15: a, b = (.165, .114) if not femme else (.146, .104)
            return Piece(reg).tube([((0, y, .008), a * l + gonfle, b * l + gonfle, 2.5, mix("buste", "dos", .5 if y < 1.2 else 1), 1) for y in (y0, y1)], 12, False, False)
        def poignets(reg, y, k=1.12):
            P = Piece(reg)
            for c in (-1, 1):
                g = "avantG" if c > 0 else "avantD"; carte, P.carte = P.carte, bras_; P.tube([((.2 * c, y, 0), ra * k, ra * k * 1.04, 2, ex(g), .95), ((.2 * c, y + .045, 0), ra * k * 1.04, ra * k * 1.08, 2, ex(g), 1.04)], 8, True, True); P.carte = carte
            return P
        def ceinture():
            t = (.164, .113) if not femme else (.156, .106); C = Piece("ceinture").tube([((0, .985, .002), t[0], t[1], 2.5, mix("bassin", "dos", .75), 1), ((0, 1.018, .002), t[0] - .002, t[1] - .001, 2.5, mix("bassin", "dos", .7), 1)], 12, False, False)
            B = Piece("dore"); B.boite((0, 1.002, t[1] + .003), (.040, .030, .010), mix("bassin", "dos", .7)); return [C, B]
        def montre():
            M_ = Piece("noir", bras_); M_.tube([((.2, .935, 0), ra * .78, ra * .82, 2, ex("avantG"), 1), ((.2, .958, 0), ra * .80, ra * .84, 2, ex("avantG"), 1)], 8, False, False); C = Piece("clair", bras_); C.boite((.2 + ra * .84, .946, 0), (.010, .030, .030), ex("avantG")); return [M_, C]
        def poche(reg, x, y, l=.070, h=.075):
            P = Piece(reg); P.boite((x, y, av - .006), (l, h, .012), bst, rot(-4, 8, 0)); P.boite((x, y + h * .42, av - .002), (l * 1.05, h * .20, .014), bst, rot(-4, 8, 0), 1.06); return P
        def boutons(reg="clair"):
            P = Piece(reg); [P.boite((0, 1.09 + k * .08, [.112, .118, .126, .124][k] + (.004 if not femme else [-.008, .006, .020, .008][k])), (.012, .012, .008), ex("buste" if k > 1 else "dos")) for k in range(4)]; return P
        base_ = [jambes(), pieds(), mains()]
        # la chemise du journaliste, manches retroussées, poche et montre
        T["chemise" + s] = [haut(1.03, 1.03, .93, 1.13, k=1.06), poignets("hautF", 1.10, 1.30), col(), poche("hautF", .080, 1.34), boutons("hautF")] + ceinture() + montre() + base_ + [avant()]
        # le polo
        T["polo" + s] = [haut(1.03, 1.03, .90, 1.25, k=1.14), col("hautF"), poche("hautF", .080, 1.34, .05, .05)] + base_ + [avant(1.33)] + montre()
        # le pull à capuche
        P = haut(1.07, 1.08, .92, .955, k=1.16); H_ = Piece("hautF"); H_.boule((0, 1.475, -.070), (.105, .050, .070), bst, 10, 5); H_.tube([((0, 1.475, .0), .094 * fm, .086 * fm, 2, bst, .95), ((0, 1.515, -.006), .078 * fm, .076 * fm, 2, mix("buste", "cou", .7), 1)], 10, False, False)
        Q = Piece("clair"); [Q.boite((.030 * c, 1.40, av + .004), (.007, .10, .007), bst, rot(-10, 0, 0)) for c in (-1, 1)]; T["pull" + s] = [P, H_, Q, anneau("hautF", .925, .965, 1.05), poignets("hautF", .945, 1.20)] + base_
        # la veste : revers, chemise, cravate
        P = Piece("haut"); torse(P, femme, 1.10, 1.12, .84, 1.06); [bras(P, c, 1.485, .955, r * 1.10, ra * 1.12) for c in (-1, 1)]
        V = Visage("clair"); F = Visage("cravate"); reb = Visage("hautF"); V.dehors = F.dehors = reb.dehors = None
        ch = [(1.475, .036, .084), (1.40, .044, .130), (1.30, .034, .147), (1.17, .006, .142)] if not femme else [(1.475, .032, .082), (1.42, .036, .118), (1.36, .028, .145), (1.27, .005, .161)]
        class Face(Piece):
            def dehors(q, p, f):
                n = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]); f = f.copy(); i = n[:, 2] < 0; f[i] = f[i][:, ::-1]; return f
        def bande(reg, pts, dz=0.0):
            B = Face(reg); ids = [(B.pt(v3(-l, y, z + dz), bst), B.pt(v3(l, y, z + dz), bst)) for y, l, z in pts]; [B.quad(b[0], b[1], a[1], a[0]) for a, b in zip(ids, ids[1:])]; return B
        def cravate(dz=0.0):
            C = bande("cravate", [(1.448, .010, .104), (1.40, .017, .132), (1.27, .023, .149), (1.13, .017, .143), (1.10, .001, .138)] if not femme else [(1.448, .010, .100), (1.40, .015, .134), (1.29, .020, .166), (1.15, .014, .140), (1.12, .001, .130)], dz); C.boite((0, 1.464, .100 + dz), (.028, .026, .016), bst); return C
        R_ = Face("hautF")
        for c in (-1, 1):
            q = [R_.pt(v3(x * c, y, z), bst) for x, y, z in ((.042, 1.478, .082), (.090, 1.42, .122), (.058, 1.31, .153 if not femme else .164), (.008, 1.165, .147 if not femme else .140), (.036, 1.31, .152 if not femme else .165), (.046, 1.40, .134))]; R_.f += [(q[a], q[b], q[d]) for a, b, d in ((0, 5, 1), (5, 4, 1), (4, 2, 1), (4, 3, 2))]
        B = Piece("dore"); [B.boite((0, y, z), (.016, .016, .010), ex("dos")) for y, z in ((1.12, .128 if not femme else .112), (1.05, .124 if not femme else .110))]
        veste = [P, bande("clair", ch), R_, B, col("clair"), poignets("clair", .935, 1.04)]
        T["costume" + s] = veste + base_ + ([cravate(.004)] if not femme else [])
        # le gilet par-dessus un polo : caméra (orange) ou technique (jaune, bandes claires)
        G = Piece("gilet"); torse(G, femme, 1.12, 1.17, .93, 1.02); O = bande("haut", [(1.478, .040, .090), (1.42, .034, .132), (1.34, .014, .156 if not femme else .170), (1.30, .001, .158 if not femme else .172)])
        Z = Piece("noir"); Z.boite((0, 1.10, .133 if not femme else .118), (.010, .24, .010), ex("dos"))
        Q = Piece("giletF"); [Q.boite((.082 * c, 1.055, .122 if not femme else .108), (.088, .085, .030), ex("dos")) for c in (-1, 1)]; [Q.boite((.082 * c, 1.092, .127 if not femme else .113), (.094, .020, .032), ex("dos")) for c in (-1, 1)]
        RF = [anneau("reflet", 1.155, 1.195, 1.13 if not femme else 1.09, .004)]; E_ = Piece("reflet"); [E_.boite((.098 * c, 1.36, (.139 if not femme else .148)), (.030, .19, .010), bst, rot(-6, 14 * c, 0)) for c in (-1, 1)]; [E_.boite((.098 * c, 1.36, -.122), (.030, .20, .010), bst, rot(5, -10 * c, 0)) for c in (-1, 1)]
        D_ = Piece("clair"); D_.boite((0, 1.35, -.138), (.13, .070, .010), bst, rot(4, 0, 0))
        T["gilet" + s] = [haut(1.02, 1.02, .92, 1.25, k=1.14), G, O, Z, Q, E_, D_, col()] + RF + base_ + [avant(1.33)] + montre()
        # la tenue de l'agent de nettoyage : tunique, gants, liseré
        P = Piece("haut"); torse(P, femme, 1.08, 1.10, .84, 1.10); [bras(P, c, 1.485, 1.27, r * 1.16, ra) for c in (-1, 1)]
        L_ = Piece("clair"); L_.boite((0, 1.22, .131 if not femme else .134), (.012, .40, .012), ex("buste")); [L_.boite((.085 * c, 1.045, .126 if not femme else .114), (.095, .016, .014), ex("dos")) for c in (-1, 1)]
        PO = Piece("hautF"); [PO.boite((.085 * c, .995, .124 if not femme else .114), (.095, .10, .018), ex("bassin")) for c in (-1, 1)]; ga = Piece("gants"); [bras(ga, c, 1.10, .925, r, ra * 1.10) for c in (-1, 1)]
        T["nettoyage" + s] = [P, L_, PO, col("clair"), jambes(), pieds(), mains("gants"), ga, avant(1.33)]
        # la salopette de l'imprimeur
        SA = Piece("gilet"); torse(SA, femme, 1.07, 1.09, .86, 1.05); bav = [f_ for f_ in SA.f]; pp = np.array(SA.p); lim = yc(1.17); hautbav = yc(1.34)
        SA.f = [f_ for f_ in bav if all(pp[i][1] < lim + .02 for i in f_) or (all(pp[i][1] < hautbav for i in f_) and all(pp[i][2] > .03 and abs(pp[i][0]) < .13 for i in f_))]
        BR = Piece("gilet"); [BR.boite((.090 * c, 1.395, .118 if not femme else .126), (.034, .16, .014), bst, rot(-20, 0, 0)) for c in (-1, 1)]; [BR.boite((.090 * c, 1.30, -.118), (.034, .36, .012), bst, rot(6, 0, -8 * c)) for c in (-1, 1)]; [BR.boite((.090 * c, 1.478, .010), (.034, .016, .20), bst, rot(6, 0, -8 * c)) for c in (-1, 1)]
        BO = Piece("dore"); [BO.boite((.090 * c, 1.325, .140 if not femme else .155), (.026, .026, .012), bst) for c in (-1, 1)]
        T["salopette" + s] = [haut(1.02, 1.02, .92, 1.13, k=1.08), poignets("hautF", 1.10, 1.30), SA, BR, BO, poche("giletF", 0, 1.24, .10, .080), jambes("gilet"), pieds(), mains(), avant(), col("hautF")]
        # le blouson du chauffeur
        P = haut(1.10, 1.12, .92, .955, k=1.18); Z = Piece("dore"); Z.boite((0, 1.20, .134 if not femme else .140), (.010, .46, .010), bst); T["blouson" + s] = [P, Z, anneau("hautF", .92, .97, 1.10), poignets("hautF", .945, 1.24), col("hautF"), poche("hautF", .085, 1.33, .06, .05), Piece("reflet").tube([((0, 1.225, .010), .203 if not femme else .183, .140, 2.5, bst, 1), ((0, 1.250, .010), .205 if not femme else .185, .141, 2.5, bst, 1)], 12, False, False)] + base_
        if femme:
            def nues(P=None):
                P = Piece("peau"); [jambe(P, c, .50, .075, .84) for c in (-1, 1)]; return P
            J = jupe(Piece("bas"), 1.0, .47, .154, .176, 1.04, .0); T["tailleurF"] = veste + [J, nues(), pieds(), mains()]
            FO = Piece("cravate"); FO.tube([((0, 1.468, .0), .082, .078, 2, bst, .95), ((0, 1.505, -.006), .066, .066, 2, mix("buste", "cou", .6), 1)], 10, False, False); FO.boite((.030, 1.445, .098), (.060, .034, .026), bst, rot(0, 20, -30)); FO.boite((.012, 1.420, .112), (.030, .070, .018), bst, rot(-20, 10, 14)); T["hotesseF"] = veste + [FO, jupe(Piece("bas"), 1.0, .47, .154, .176, 1.04, .0), nues(), pieds(), mains()]
            P = Piece("haut"); torse(P, True, 1.03, 1.03, 1.0); [bras(P, c, 1.485, 1.27, r * 1.18, ra) for c in (-1, 1)]; C_ = Piece("accent").tube([((0, 1.03, .001), .144, .102, 2.5, ex("dos"), 1), ((0, 1.070, .002), .138, .099, 2.5, ex("dos"), 1)], 12, False, False)
            T["robeF"] = [P, jupe(Piece("haut"), 1.045, .50, .142, .215), C_, nues(), avant(1.33), pieds(), mains()]
            T["jupeF"] = [haut(1.02, 1.02, 1.0, 1.25, k=1.12), col("hautF"), jupe(Piece("bas"), 1.025, .54, .152, .205)] + ceinture() + [nues(), avant(1.33), pieds(), mains()]
        T["_cravate" + s] = [cravate()]
    return T


def accessoires():
    A = {}; w = ex("tete"); bst = ex("buste"); h = lambda r: Piece(r, None)
    # le badge et son cordon bleu
    for s, d in (("H", 0), ("F", .012)):
        for g, dz in (("", .0), ("_v", .016)):
            P = Piece("cordon")
            for c in (-1, 1):
                a = [P.pt(v3(x + e, y, z + d + dz), bst) for x, y, z in ((.066 * c, 1.488, .050), (.052 * c, 1.42, .112 + .004), (.006 * c, 1.27, .134)) for e in (-.008, .008)]
                for i in (0, 2): P.quad(a[i], a[i + 1], a[i + 3], a[i + 2]); P.quad(a[i + 2], a[i + 3], a[i + 1], a[i])
            Q = Piece("clair"); Q.boite((0, 1.215, .136 + d + dz), (.068, .092, .010), bst); R = Piece("cordon"); R.boite((0, 1.247, .141 + d + dz), (.068, .022, .006), bst); T_ = Piece("peau"); T_.boite((-.012, 1.212, .141 + d + dz), (.026, .032, .005), bst); A["badge" + g + s] = [P, Q, R, T_]
    # le casque-micro
    P = h("noir"); arc = lambda u, v: CT + v3(math.cos(math.pi * u) * .160, math.sin(math.pi * u) * .232 - .012, (v - .5) * .034 - .010); P.surface(arc, 12, 1, w, ferme=False); P.surface(lambda u, v: arc(1 - u, v) * v3(1, 1, 1) + v3(0, .004, 0), 12, 1, w, ferme=False)
    for c in (-1, 1): P.boule(CT + v3(.158 * c, -.020, -.008), (.024, .050, .046), w, 9, 6)
    P.boite(CT + v3(.112, -.086, .092), (.012, .012, .12), w, rot(0, -44, 0)); P.boule(CT + v3(.064, -.092, .138), (.014, .012, .014), w, 6, 4); Q = h("accent"); [Q.boule(CT + v3(.176 * c, -.020, -.008), (.010, .026, .024), w, 7, 4) for c in (-1, 1)]; A["casque"] = [P, Q]
    P = calotte(h("casquette"), .030, .60, .70, nuque=.58, nv=5); P.surface(lambda u, v: CT + v3((u - .5) * .22, .108 - .020 * v - .028 * (2 * u - 1) ** 2, .112 + .110 * v * (1 - .5 * (2 * u - 1) ** 2)), 6, 2, w, ferme=False); P.surface(lambda u, v: CT + v3((.5 - u) * .22, .100 - .020 * v - .028 * (2 * u - 1) ** 2, .112 + .110 * v * (1 - .5 * (2 * u - 1) ** 2)), 6, 2, w, ferme=False)
    Q = h("clair"); Q.boite(CT + v3(0, .150, .122), (.060, .036, .012), w, rot(-40, 0, 0)); A["casquette"] = [P, Q]
    P = Visage("noir", None)
    for c in (-1, 1):
        x = .058 * c; ruban(P, [(x + math.cos(a) * .044, YEUX + math.sin(a) * .044) for a in (math.radians(q * 30) for q in range(13))], .008, .016, w, False); L_ = [CT + v3(.100 * c, YEUX + .010, .112), CT + v3(.150 * c, YEUX + .006, .0)]; a = [P.pt(q + v3(0, e, 0), w) for q in L_ for e in (-.005, .005)]; P.quad(a[0], a[1], a[3], a[2])
    ruban(P, [(-.016, YEUX + .012), (0, YEUX + .016), (.016, YEUX + .012)], .008, .018, w, False); A["lunettes"] = [P]
    for s, d in (("H", 0), ("F", .004)):
        P = Piece("noir"); P.boite((0, 1.20, .134 + d), (.22, .30, .010), ex("dos")); P.boite((0, .90, .124), (.29, .30, .012), ex("bassin")); P.tube([((0, 1.055, .002), .168, .118, 2.5, ex("dos"), .9), ((0, 1.080, .002), .167, .117, 2.5, ex("dos"), .9)], 12, False, False); Q = Piece("dore"); [Q.boite((-.06 + i * .04, .98 + .02 * (i % 2), .134), (.012, .09, .012), ex("bassin")) for i in range(4)]; A["tablier" + s] = [P, Q]
        P = Piece("ceinture"); P.tube([((0, .965, .002), .176, .124, 2.5, ex("bassin"), 1), ((0, 1.005, .002), .174, .122, 2.5, ex("bassin"), 1)], 12, False, False); [P.boite((.150 * c, .925, .045), (.050, .10, .080), ex("bassin")) for c in (-1, 1)]; Q = Piece("accent"); Q.boite((.150, .990, .055), (.018, .085, .018), ex("bassin")); Q.boite((-.150, .990, .035), (.018, .085, .018), ex("bassin")); R = Piece("acier"); R.boite((-.150, 1.00, .062), (.014, .09, .014), ex("bassin")); A["outils" + s] = [P, Q, R]
    # objets tenus : chacun a son os, caché quand il ne sert pas
    f = lambda n: ex(n)
    P = h("papier"); P.boite((0, 0, 0), (.27, .055, .21), f("dossier")); Q = h("clair"); Q.boite((.01, .035, .005), (.25, .018, .19), f("dossier")); A["dossier"] = [P, Q]
    P = h("clair"); P.tube([((0, -.050, 0), .032, .032, 2, f("tasse"), .9), ((0, .050, 0), .042, .042, 2, f("tasse"), 1)], 9); Q = h("accent"); Q.tube([((0, -.015, 0), .0375, .0375, 2, f("tasse"), 1), ((0, .022, 0), .041, .041, 2, f("tasse"), 1)], 9, False, False); A["tasse"] = [P, Q]
    P = h("noir"); P.tube([((0, -.09, 0), .015, .015, 2, f("micro"), 1), ((0, .05, 0), .019, .019, 2, f("micro"), 1)], 8); P.boule((0, .092, 0), (.036, .044, .036), f("micro"), 9, 6); Q = h("accent"); Q.boite((0, .035, 0), (.064, .050, .064), f("micro")); A["micro"] = [P, Q]
    P = h("bois"); P.tube([((0, -.98, 0), .013, .013, 2, f("balai"), .9), ((0, .30, 0), .013, .013, 2, f("balai"), 1)], 6); Q = h("accent"); Q.boite((0, -1.02, 0), (.32, .07, .10), f("balai")); A["balai"] = [P, Q]
    P = h("noir"); W = f("camera"); P.boite((0, 0, 0), (.13, .16, .32), W); P.boite((0, .11, .02), (.05, .05, .20), W)
    for z0, z1, r0, r1 in ((.16, .27, .045, .052), (.27, .30, .062, .062)):
        k = 10; a0 = [P.pt(v3(math.cos(t * 2 * math.pi / k) * r0, math.sin(t * 2 * math.pi / k) * r0, z0), W) for t in range(k)]; a1 = [P.pt(v3(math.cos(t * 2 * math.pi / k) * r1, math.sin(t * 2 * math.pi / k) * r1, z1), W) for t in range(k)]
        for t in range(k): P.quad(a0[t], a0[(t + 1) % k], a1[(t + 1) % k], a1[t])
        c = P.pt(v3(0, 0, z1), W, .5); P.f += [(c, a1[t], a1[(t + 1) % k]) for t in range(k)]
    Q = h("accent"); Q.boite((0, .02, 0), (.136, .035, .20), W); A["camera"] = [P, Q]
    P = h("noir"); P.boite((0, 0, 0), (.20, .13, .055), f("cassette")); Q = h("accent"); Q.boite((0, .012, .029), (.15, .060, .006), f("cassette")); R = h("clair"); R.boite((0, -.040, .029), (.15, .022, .006), f("cassette")); A["cassette"] = [P, Q, R]
    P = h("acier"); P.boite((0, .02, 0), (.020, .20, .014), f("outil")); P.boite((-.018, .135, 0), (.020, .055, .016), f("outil"), rot(0, 0, 24)); P.boite((.018, .135, 0), (.020, .055, .016), f("outil"), rot(0, 0, -24)); Q = h("accent"); Q.boite((0, -.045, 0), (.028, .10, .022), f("outil")); A["outil"] = [P, Q]
    P = h("bois"); P.tube([((0, -.28, 0), .012, .012, 2, f("pancarte"), .9), ((0, .30, 0), .012, .012, 2, f("pancarte"), 1)], 6); Q = h("clair"); Q.boite((0, .42, 0), (.46, .30, .020), f("pancarte")); R = h("levre"); [R.boite((0, .48 - i * .055, .012), (.34 - .08 * (i % 2), .026, .006), f("pancarte")) for i in range(3)]; [R.boite((0, .48 - i * .055, -.012), (.34 - .08 * (i % 2), .026, .006), f("pancarte")) for i in range(3)]; A["pancarte"] = [P, Q, R]
    P = h("noir"); P.tube([((0, -.06, 0), .007, .007, 2, f("pinceau"), 1), ((0, .03, 0), .010, .010, 2, f("pinceau"), 1)], 6); Q = h("joue"); Q.boule((0, .055, 0), (.020, .034, .020), f("pinceau"), 7, 5); A["pinceau"] = [P, Q]
    P = h("cordon"); P.boite((0, 0, 0), (.14, .012, .18), f("carnet")); Q = h("clair"); Q.boite((0, .010, 0), (.13, .010, .165), f("carnet")); R = h("noir"); R.tube([((.05, .02, .01), .005, .005, 2, f("carnet"), 1), ((.07, .12, .03), .006, .006, 2, f("carnet"), 1)], 5); A["carnet"] = [P, Q, R]
    P = h("noir"); P.boite((0, 0, 0), (.060, .125, .014), f("telephone")); Q = h("ecran"); Q.boite((0, 0, .008), (.052, .110, .003), f("telephone")); A["telephone"] = [P, Q]
    return A


# ------------------------------------------------------------------ Mouvements
def base(dir_y, avant):
    """Repère d'un membre : l'axe -Y suit le membre, +Z est le côté vers lequel il plie."""
    y = -unit(dir_y); z = avant - y * np.dot(avant, y)
    if np.linalg.norm(z) < 1e-4: z = v3(0, 0, 1) - y * y[2]
    z = unit(z); return np.stack([np.cross(y, z), y, z], 1)


def deux_os(S, T, a, b, pole):
    d = T - S; L = min(np.linalg.norm(d), (a + b) * .999); u = unit(d)
    c = (a * a + L * L - b * b) / (2 * a * L); h = a * math.sqrt(max(0, 1 - c * c))
    p = pole - u * np.dot(pole, u)
    return S + u * (a * c) + unit(p) * h, S + u * L


def pose(rots=None, pos=(0, 0, 0), bassin=(0, 0, 0), mains=None, pieds=None, objets=None, paume=None, face=(1.0, 0.0, 0.0)):
    """rots : {os: (x, y, z) en degrés}. mains/pieds : cibles des poignets et chevilles. face : yeux ouverts, bouche ouverte, sourcils levés."""
    rots = rots or {}; M = {}
    M["bassin"] = (rot(*bassin), v3(*POS["bassin"]) + v3(*pos))
    def fils(n):
        R, p = M[PARENT[n]]
        M[n] = (R @ rot(*rots.get(n, (0, 0, 0))), p + R @ (v3(*POS[n]) - v3(*POS[PARENT[n]])))
    for n in ("dos", "buste", "cou", "tete"): fils(n)
    for g, sg in (("G", 1), ("D", -1)):
        fils("bras" + g)
        if mains and g in mains:
            S = M["bras" + g][1]; T, pole = mains[g]
            E, W = deux_os(S, v3(*T), EP - COUDE, COUDE - POIGNET, v3(*pole)); plie = unit(W - E) - unit(E - S)
            M["bras" + g] = (base(E - S, plie), S); M["avant" + g] = (base(W - E, W - S), E); M["main" + g] = (M["avant" + g][0] @ rot(*(paume or {}).get(g, (0, 0, 0))), W)
        else: fils("avant" + g); fils("main" + g)
        fils("cuisse" + g)
        if pieds and g in pieds:
            S = M["cuisse" + g][1]; T, tang = pieds[g]; K, A = deux_os(S, v3(*T), HANCHE - GENOU, GENOU - CHEVILLE, v3(.06 * sg, .3, 1))
            M["cuisse" + g] = (base(K - S, -(unit(A - K) - unit(K - S))), S); M["tibia" + g] = (base(A - K, unit(K - S) - unit(A - K)), K); M["pied" + g] = (rot(tang, 6 * sg, 0), A)
        else: fils("tibia" + g); fils("pied" + g)
    R, p = M["tete"]; v = lambda n: p + R @ (v3(*POS[n]) - v3(*POS["tete"]))
    M["yeux"] = (R @ np.diag([1, max(.10, face[0]), 1.0]), v("yeux")); M["sourcils"] = (R, v("sourcils") + R @ v3(0, face[2], 0)); M["bouche"] = (R @ np.diag([.75 + .25 * face[1], face[1], 1.0]) if face[1] > .02 else np.zeros((3, 3)), v("bouche"))
    for n in OBJETS: M[n] = (np.zeros((3, 3)), v3(0, 1, 0))
    for n, (os_, R, p) in (objets or {}).items(): M[n] = (R, v3(*p)) if os_ == "" else (M[os_][0] @ R, M[os_][1] + M[os_][0] @ v3(*p))
    return M


def courbe(pts, t):
    """Courbe périodique lisse passant par les points (t de 0 à 1)."""
    x = np.array([p[0] for p in pts]); y = np.array([p[1] for p in pts], float); n = len(x); t = t % 1.0
    i = int(np.searchsorted(x, t, side="right") - 1) % n; x0, x1 = x[i], x[(i + 1) % n] + (1 if i == n - 1 else 0)
    if t < x0: t += 1
    u = (t - x0) / (x1 - x0); d = lambda k: (y[(k + 1) % n] - y[(k - 1) % n]) / ((x[(k + 1) % n] - x[(k - 1) % n]) % 1.0 or 1.0) * (x1 - x0)
    a, b, m0, m1 = y[i], y[(i + 1) % n], d(i), d((i + 1) % n)
    return (2 * u ** 3 - 3 * u * u + 1) * a + (u ** 3 - 2 * u * u + u) * m0 + (-2 * u ** 3 + 3 * u * u) * b + (u ** 3 - u * u) * m1


# Angles d'une vraie marche humaine (hanche, genou, cheville) sur un cycle, du poser du talon au suivant
H_ = [(0, 28), (.12, 22), (.30, 4), (.50, -11), (.60, -6), (.74, 20), (.87, 31)]
G_ = [(0, 4), (.14, 17), (.40, 5), (.52, 14), (.62, 38), (.73, 60), (.88, 22)]
C_ = [(0, 1), (.08, -6), (.42, 10), (.56, -4), (.64, -18), (.80, 1)]


def marche(t, porte="", ampl=1.0):
    s = lambda k, d=0: math.sin(2 * math.pi * (t * k + d)); r = {}
    for g, d in (("G", 0), ("D", .5)):
        h, k, c = courbe(H_, t + d) * ampl, courbe(G_, t + d), courbe(C_, t + d); b = courbe(H_, t + d + .5) - 8
        r["cuisse" + g] = (-h, 0, 0); r["tibia" + g] = (k, 0, 0); r["pied" + g] = (-c, 0, 0); r["bras" + g] = (-b * .95 * ampl + 2, 0, (9 if g == "G" else -9)); r["avant" + g] = (-24 - max(0, b) * .8, 0, 0); r["main" + g] = (-6, 0, 0)
    r["dos"] = (4, -5 * s(1, .25), 1.5 * s(1)); r["buste"] = (1, -6 * s(1, .25), 0); r["cou"] = (-2, 6 * s(1, .25), 0); r["tete"] = (-2, 5 * s(1, .25), 1.5 * s(1, .5))
    if porte: r["dos"] = (-2, 0, 0); r["buste"] = (0, 0, 0); r["cou"] = (0, 0, 0); r["tete"] = (0, 0, 0)
    def M_(y):
        kw = {}; b = y + .008 * s(2)
        if porte == "dossier": kw = dict(mains={"G": ((.140, .885 + b, .270), (.6, -1, -.4)), "D": ((-.140, .885 + b, .270), (-.6, -1, -.4))}, objets={"dossier": ("", rot(4, 0, 0), (0, .935 + b, .31))}, paume={"G": (-10, 0, 0), "D": (-10, 0, 0)})
        elif porte == "cassette": kw = dict(mains={"G": ((.095, .940 + b, .275), (.8, -1, -.4)), "D": ((-.095, .940 + b, .275), (-.8, -1, -.4))}, objets={"cassette": ("", rot(-12, 0, 0), (0, .995 + b, .32))}, paume={"G": (-10, 0, 10), "D": (-10, 0, -10)})
        elif porte == "outil": kw = dict(mains={"D": ((-.215, .90 + b, .24), (-.8, -1, -.5))}, objets={"outil": ("", rot(24, 0, 0), (-.205, .955 + b, .285))}, paume={"D": (-10, 0, 0)})
        return pose(r, (0, y, 0), (2, 6 * s(1, .25), 1.5 * s(1, .02)), **kw)
    m = M_(0); sol = min((m["pied" + g][1] + m["pied" + g][0] @ v3(0, -CHEVILLE, z))[1] for g in "GD" for z in (-.06, .02, .12, .17)); return M_(-sol)


def grand_pas(t): return marche(t, ampl=1.24)


ASSISE = -.322         # le bassin descend jusqu'au siège
def assis_pieds(dx=0): return {"G": ((.105, CHEVILLE, .36 + dx), 0), "D": ((-.105, CHEVILLE, .32 - dx), 0)}


def clips():
    S = lambda t, k=1, d=0: math.sin(2 * math.pi * (t * k + d)); lisse = lambda x: max(0, min(1, x)) ** 2 * (3 - 2 * max(0, min(1, x))); sg = {"G": 1, "D": -1}
    pdeb = {"G": ((.105, CHEVILLE, .02), 0), "D": ((-.105, CHEVILLE, -.02), 0)}
    def F(t, parle=0.0, clins=(.21, .68), duree=5.0, sour=0.0):
        """Le visage : clins d'yeux, bouche qui parle, sourcils."""
        o = 1.0
        for c in clins: o = min(o, max(0, min(1, abs(t - c) * duree / .11 - .25)))
        b = parle * max(0, abs(S(t, 9)) * (.55 + .45 * S(t, 4, .2)) * (1 if S(t, 2, .1) > -.75 else .1)); return (o, b, sour)
    deux = lambda x, y, z, px=.9, py=-.8, pz=-.5: {g: ((x * sg[g], y, z), (px * sg[g], py, pz)) for g in "GD"}
    pm = lambda a, c=0: {"G": (a, 0, c), "D": (a, 0, -c)}
    def cle(t, l):
        """Passe en douceur d'une position à la suivante : l = [(moment, position)], en boucle."""
        l = l + [(1.0, l[0][1])]
        for (t0, a), (t1, b) in zip(l, l[1:]):
            if t <= t1: k = lisse((t - t0) / (t1 - t0)); return v3(*a) * (1 - k) + v3(*b) * k
        return v3(*l[0][1])
    def debout(t):
        return pose({"dos": (1 + .8 * S(t, 2), 0, -1.8 * S(t)), "buste": (1.0 * S(t, 2), 2 * S(t), 0), "cou": (0, 6 * S(t, 1, .1), 0), "tete": (2 * S(t, 2, .3), 9 * S(t, 1, .1), 2 * S(t)), "brasG": (3 + 2 * S(t, 2), 0, 10), "brasD": (3 + 2 * S(t, 2), 0, -10), "avantG": (-20 - 3 * S(t), 0, 0), "avantD": (-22 + 3 * S(t), 0, 0)},
                    (.012 * S(t), -.010, 0), (0, 0, 1.4 * S(t)), pieds=pdeb, face=F(t))
    def attend(t):        # les bras croisés, il patiente
        return pose({"dos": (-1, 0, 2 * S(t)), "buste": (1.2 * S(t, 2), 0, 0), "tete": (3 * S(t, 2), 16 * S(t, 1, .1), 0)}, (.014 * S(t), -.010, 0), (0, 0, 2 * S(t)), {"G": ((-.075, 1.02 + .004 * S(t, 2), .185), (1, -.7, .2)), "D": ((.075, 1.055 + .004 * S(t, 2), .20), (-1, -.7, .2))}, pdeb, paume={"G": (0, 0, 70), "D": (0, 0, -70)}, face=F(t, sour=.006))
    def telephone(t):
        return pose({"dos": (1, 0, S(t)), "buste": (0, 5 * S(t), 0), "cou": (0, 4, 0), "tete": (3 * S(t, 2), -6 + 8 * S(t, 1, .2), -7), "brasD": (3, 0, -10), "avantD": (-24 - 8 * S(t, 2), 0, 0)}, (.010 * S(t), -.010, 0), (0, 0, 0), {"G": ((.175, 1.35, .055), (1, -.6, .1))}, pdeb, {"telephone": ("", rot(10, 75, -10), (.185, 1.40, .065))}, {"G": (0, 60, 0)}, F(t, .7))
    def assis(t):
        return pose({"dos": (-3 + 1.0 * S(t, 2), 0, 0), "buste": (1.0 * S(t, 2), 0, 0), "cou": (2, 8 * S(t), 0), "tete": (3, 12 * S(t), 0)}, (0, ASSISE, 0), (-4, 0, 0), {g: ((.100 * sg[g], .600, .22), (.8 * sg[g], -.3, -.8)) for g in "GD"}, assis_pieds(), paume=pm(18), face=F(t))
    def patiente(t):      # assis dans la salle d'attente, il regarde son téléphone
        k = max(0, S(t, 1, .6)) ** 2
        return pose({"dos": (6 - 4 * k, 0, 0), "buste": (4, 0, 0), "cou": (10 - 12 * k, 14 * k, 0), "tete": (12 - 12 * k, 18 * k, 0)}, (0, ASSISE, 0), (-2, 0, 0), {"G": ((.075, .800, .25), (.9, -.8, -.4)), "D": ((-.055 + .006 * S(t, 6), .805, .26), (-.9, -.8, -.4))}, assis_pieds(), {"telephone": ("", rot(-48, 0, 0), (.015, .870, .295))}, pm(-15, 20), F(t))
    def tape(t):
        a, b = .010 * abs(S(t, 7)), .010 * abs(S(t, 6, .2)); reg = -14 * max(0, S(t, 1, .55)) ** 3
        return pose({"dos": (7, 0, 0), "buste": (4 + .8 * S(t, 2), 0, 0), "cou": (0 + 3 * S(t), reg * .4, 0), "tete": (1 + 2 * S(t), reg, 0)}, (0, ASSISE, 0), (2, 0, 0), {"G": ((.090 + .02 * S(t, 2), .800 + a, .350), (.9, -.8, -.5)), "D": ((-.090 - .03 * max(0, S(t, 1)), .800 + b, .350 + .02 * S(t, 1, .2)), (-.9, -.8, -.5))}, assis_pieds(), paume=pm(22), face=F(t, sour=-.004))
    def parle_assis(t):
        return pose({"dos": (2, 0, 1.4 * S(t)), "buste": (1, 4 * S(t), 0), "cou": (0, 6 * S(t, 1, .2), 0), "tete": (3 * S(t, 3), 9 * S(t, 1, .2), 2 * S(t, 2))}, (0, ASSISE, 0), (0, 0, 0), {"G": ((.15 + .04 * S(t, 2), .85 + .04 * S(t, 3), .30 + .03 * S(t, 2, .3)), (.9, -.8, -.5)), "D": ((-.17 - .05 * S(t, 2, .4), .89 + .07 * S(t, 2, .6), .30 + .03 * S(t, 3)), (-.9, -.8, -.5))}, assis_pieds(), paume={"G": (-5, 0, 30), "D": (-10, 0, -35)}, face=F(t, 1, sour=.004 + .005 * S(t, 2)))
    def parle(t):
        return pose({"dos": (1, 0, -1.4 * S(t)), "buste": (1, 6 * S(t), 0), "cou": (0, -3 * S(t), 0), "tete": (3 * S(t, 3), 8 * S(t, 1, .2), 2 * S(t, 2)), "brasG": (4, 0, 10), "avantG": (-28 - 8 * S(t, 2), 0, 0)}, (.012 * S(t), -.010, 0), (0, 3 * S(t), 0), {"D": ((-.20 - .05 * S(t, 2, .4), .98 + .08 * S(t, 2, .6), .27 + .04 * S(t, 3)), (-.8, -1, -.5))}, pdeb, paume={"D": (-15, 0, -40)}, face=F(t, 1, sour=.004))
    def filme(t):         # derrière la caméra ; de temps en temps, un signe de la main au présentateur
        g = cle(t, [(0, (.13, 1.13, .30)), (.42, (.13, 1.13, .30)), (.50, (.30, 1.38, .22)), (.58, (.37, 1.42, .20)), (.66, (.28, 1.44, .24)), (.74, (.35, 1.38, .22)), (.84, (.13, 1.13, .30))]); h = max(0, min(1, (g[1] - 1.13) / .28)); q = 2.5 * S(t)
        return pose({"dos": (6 - 3 * h, q, 0), "buste": (5 - 3 * h, q + 5 * h, 0), "cou": (2 - 4 * h, 0, 0), "tete": (1 - 3 * h + 2 * S(t, 2), 6 * h, 0)}, (.01 * S(t), -.015, -.02), (0, 0, 0), {"G": (tuple(g), (.9, -.9, -.2)), "D": ((-.13, 1.13 + .008 * S(t, 2), .30), (-.9, -.9, -.2))}, {"G": ((.125, CHEVILLE, .10), 0), "D": ((-.125, CHEVILLE, -.10), 0)}, paume={"G": (-15 - 45 * h, 0, 20 * h), "D": (-15, 0, 0)}, face=F(t, duree=9))
    def presente(t):      # le journaliste à l'antenne : il parle avec les mains et montre les images derrière lui
        g = cle(t, [(0, (.05, .815, .33)), (.10, (.27, .93, .31)), (.18, (.19, .87, .35)), (.26, (.09, .81, .33)), (.42, (.12, .82, .33)), (.50, (.52, 1.08, -.02)), (.58, (.56, 1.14, -.06)), (.64, (.51, 1.05, .0)), (.74, (.26, .95, .30)), (.82, (.17, .87, .35)), (.90, (.29, .94, .29))])
        d = cle(t, [(0, (-.05, .815, .33)), (.10, (-.27, .93, .31)), (.18, (-.19, .87, .35)), (.26, (-.22, 1.05, .26)), (.32, (-.15, .92, .36)), (.37, (-.21, 1.04, .27)), (.42, (-.12, .87, .35)), (.50, (-.09, .81, .32)), (.64, (-.09, .81, .32)), (.74, (-.26, .95, .30)), (.82, (-.17, .87, .35)), (.90, (-.29, .94, .29))])
        m = float(cle(t, [(0, (0, 0, 0)), (.42, (0, 0, 0)), (.50, (1, 0, 0)), (.64, (1, 0, 0)), (.72, (0, 0, 0))])[0])
        return pose({"dos": (3, 8 * m, 1.4 * S(t)), "buste": (2, 14 * m + 3 * S(t, 2), 0), "cou": (0, 18 * m, 0), "tete": (3 * S(t, 5) - 4 * m, 22 * m + 6 * S(t, 1, .2) * (1 - m), 2 * S(t, 3))}, (0, ASSISE, 0), (0, 0, 0), {"G": (tuple(g), (.9, -.8, -.5)), "D": (tuple(d), (-.9, -.8, -.5))}, assis_pieds(), paume={"G": (-5, 0, 35), "D": (-10, 0, -35)}, face=F((t * 2.6) % 1, 1, sour=.003 + .006 * S(t, 3)) if t < .99 else F(0))
    def ecoute(t):        # un invité qui écoute et approuve de la tête
        return pose({"dos": (3, 0, .8 * S(t)), "buste": (2, 5 * S(t), 0), "cou": (2, 10 * S(t), 0), "tete": (3 + 5 * max(0, S(t, 3)) * (t > .5), 12 * S(t), 0)}, (0, ASSISE, 0), (0, 0, 0), {g: ((.055 * sg[g], .805 + .01 * S(t, 2) * (g == "G"), .32), (.9 * sg[g], -.8, -.5)) for g in "GD"}, assis_pieds(), paume=pm(15, 10), face=F(t))
    def applaudit(t):
        e = .025 + .09 * abs(math.sin(2 * math.pi * t)); y = .93 + .01 * S(t)
        return pose({"dos": (3, 0, 1.5 * S(t)), "buste": (2, 0, 0), "cou": (-2, 0, 0), "tete": (-3 + 2 * S(t), 5 * S(t), 0)}, (0, ASSISE, 0), (0, 0, 0), deux(e, y, .28, pz=-.4), assis_pieds(), paume=pm(-20, 60), face=(1, .7, .010))
    def donne(t):         # il tend ses feuilles
        k = .5 - .5 * math.cos(2 * math.pi * t); z = .27 + .13 * k; y = .935 - .02 * k
        return pose({"dos": (2 + 8 * k, 0, 0), "buste": (2 + 4 * k, 0, 0), "cou": (0, 0, 0), "tete": (2 + 3 * k, 4 * S(t), 0)}, (0, -.010, 0), (0, 0, 0), deux(.140, y - .05, z - .04, .8, -1, -.3), pdeb, {"dossier": ("", np.eye(3), (0, y, z))}, pm(-10), F(t, .6))
    def menage(t):
        z, x = .32 + .15 * S(t), .10 * S(t, 1, .25); bas_ = v3(x, 0, z + .20); haut_ = v3(-.02, 1.10, .19); ax = unit(haut_ - bas_); R = base(-ax, v3(0, 0, 1)); m1 = bas_ + ax * 1.08; m2 = bas_ + ax * .78
        return pose({"dos": (12 + 4 * S(t), 5 * S(t, 1, .25), 0), "buste": (8, 0, 0), "cou": (2, 0, 0), "tete": (4, 0, 0)}, (0, -.02, .01 * S(t)), (3, 0, 0), {"G": (tuple(m1), (.9, -.6, -.4)), "D": (tuple(m2), (-.9, -.6, -.4))}, {"G": ((.11, CHEVILLE, .13), 0), "D": ((-.11, CHEVILLE, -.11), 0)}, {"balai": ("", R, tuple(bas_ + ax * 1.05))}, face=F(t, duree=1.9, clins=(.3,)))
    gorgee = lambda t: max(0, math.sin(math.pi * min(1, max(0, (t - .30) / .32)))) ** .6
    def boit(t):
        g = gorgee(t); m = v3(-.16, .95, .24) * (1 - g) + v3(-.075, 1.28, .185) * g
        return pose({"dos": (1 - 3 * g, 0, 0), "cou": (0, 6 * S(t) * (1 - g), 0), "tete": (-8 * g + 2 * S(t, 2) * (1 - g), 12 * S(t) * (1 - g), 0), "brasG": (3, 0, 10), "avantG": (-20, 0, 0)}, (.01 * S(t), -.010, 0), (0, 0, 0), {"D": (tuple(m), (-.9, -.9, -.3))}, pdeb, {"tasse": ("", rot(-34 * g, 0, 0), tuple(m + v3(.058 - .004 * g, .040, .058)))}, {"D": (-25, 0, -20)}, F(t))
    def boit_assis(t):
        g = gorgee(t); m = v3(-.16, .80, .30) * (1 - g) + v3(-.075, .965, .185) * g
        return pose({"dos": (-3 - 2 * g, 0, 0), "cou": (0, 8 * S(t) * (1 - g), 0), "tete": (-8 * g + 2 * S(t, 2) * (1 - g), 14 * S(t) * (1 - g), 0)}, (0, ASSISE, 0), (-3, 0, 0), {"D": (tuple(m), (-.9, -.9, -.3)), "G": ((.105, .600, .20), (.8, -.3, -.8))}, assis_pieds(), {"tasse": ("", rot(-34 * g, 0, 0), tuple(m + v3(.058 - .004 * g, .040, .058)))}, {"D": (-25, 0, -20), "G": (18, 0, 0)}, F(t, .5 * (1 - g)))
    def console(t):
        o = max(0, S(t, 1, .7)) ** .5 if S(t, 1, .7) > 0 else 0; d = v3(-.13 - .14 * S(t, 2), .810 + .012 * abs(S(t, 6)), .37) * (1 - o) + v3(-.15, 1.02, .10) * o
        return pose({"dos": (6, 5 * S(t), 0), "buste": (3, 4 * S(t), 0), "cou": (-4, 8 * S(t, 1, .2), 0), "tete": (-4, 14 * S(t, 1, .2), 0)}, (0, ASSISE, 0), (2, 0, 0), {"G": ((.16 + .09 * S(t, 1, .3), .810 + .010 * abs(S(t, 5)), .37), (.9, -.8, -.5)), "D": (tuple(d), (-1, -.6, -.4))}, assis_pieds(), paume={"G": (22, 0, 0), "D": (10, 0, 0)}, face=F(t, .6 * o))
    def lit(t):
        y = .965 + .006 * S(t, 2)
        return pose({"dos": (2, 0, 0), "buste": (2, 3 * S(t), 0), "cou": (8, 4 * S(t, 2), 0), "tete": (10, 5 * S(t, 2), 0)}, (.01 * S(t), -.010, 0), (0, 0, 0), deux(.140, y - .05, .235, .8, -1, -.3), pdeb, {"dossier": ("", rot(-22, 0, 0), (0, y, .275))}, pm(-10), F(t))
    def note(t):          # le reporter écrit dans son carnet
        a = .012 * S(t, 9) * (S(t, 1) > -.4)
        return pose({"dos": (2, 0, 1.2 * S(t)), "buste": (2, 0, 0), "cou": (7 * max(0, S(t, 1, .1)), 0, 0), "tete": (9 * max(0, S(t, 1, .1)), 4 * S(t, 2), 0)}, (.008 * S(t), -.010, 0), (0, 0, 0), {"G": ((.095, .965, .225), (.9, -1, -.3)), "D": ((-.030 + a, 1.030, .235), (-.9, -.9, -.2))}, pdeb, {"carnet": ("", rot(26, 0, 0), (.020, 1.000, .275))}, {"G": (-15, 0, 20), "D": (10, 0, -20)}, F(t))
    def micro(t):
        m = v3(-.095, 1.115 + .01 * S(t, 2), .205)
        return pose({"dos": (1, 0, 1.4 * S(t)), "buste": (0, 4 * S(t), 0), "tete": (3 * S(t, 3), 7 * S(t, 1, .2), 2 * S(t, 2))}, (.012 * S(t), -.010, 0), (0, 0, 0), {"D": (tuple(m), (-.9, -.9, -.3)), "G": ((.24 + .05 * S(t, 2), .97 + .06 * S(t, 2, .3), .25), (.8, -1, -.5))}, pdeb, {"micro": ("", rot(-14, 0, -8), tuple(m + v3(.045, .095, .045)))}, {"D": (-20, 0, 0), "G": (-15, 0, 40)}, F(t, 1, sour=.004))
    def meteo(t):         # il montre la carte derrière lui, puis revient vers la caméra
        g = cle(t, [(0, (.24, 1.00, .26)), (.12, (.30, 1.05, .20)), (.24, (.50, 1.26, -.06)), (.36, (.54, 1.10, -.05)), (.48, (.56, 1.30, -.08)), (.58, (.48, 1.02, .0)), (.70, (.22, .96, .28)), (.85, (.26, 1.04, .26))]); m = float(cle(t, [(0, (0, 0, 0)), (.12, (.15, 0, 0)), (.24, (1, 0, 0)), (.56, (1, 0, 0)), (.70, (0, 0, 0))])[0])
        return pose({"dos": (1, 8 * m, 1.4 * S(t)), "buste": (1, 12 * m, 0), "cou": (0, 12 * m, 0), "tete": (3 * S(t, 4), 18 * m + 6 * S(t) * (1 - m), 2 * S(t, 2)), "brasD": (4, 0, -9)}, (.012 * S(t), -.010, 0), (0, 4 * m, 0), {"G": (tuple(g), (.9, -.9, -.4)), "D": ((-.16, .93 + .04 * S(t, 3), .25), (-.9, -.9, -.4))}, pdeb, paume={"G": (-10, 0, 30), "D": (-10, 0, -25)}, face=F((t * 2) % 1, 1, sour=.005))
    def charge(t):
        c = .5 - .5 * math.cos(2 * math.pi * t); y = .62 + .30 * c; z = .35 + .04 * c
        return pose({"dos": (24 * (1 - c) + 2, 0, 0), "buste": (12 * (1 - c), 0, 0), "cou": (0, 0, 0), "tete": (0, 10 * S(t), 0)}, (0, -.09 * (1 - c) - .010, -.03), (10 * (1 - c), 0, 0), deux(.140, y - .02, z - .05, .8, -.8, -.4), {"G": ((.125, CHEVILLE, .08), 0), "D": ((-.125, CHEVILLE, -.08), 0)}, {"dossier": ("", np.eye(3), (0, y + .02, z))}, face=F(t, clins=(.4,), duree=3))
    def reporter(t):      # caméra à l'épaule
        a = 6 * S(t); p = lambda x, y, z: tuple(rot(0, a, 0) @ v3(x, y, z))
        return pose({"dos": (2, a * .5, 0), "buste": (0, a * .5, 0), "tete": (2, 0, 6)}, (0, -.012, 0), (0, 0, 0), {"D": (p(-.23, 1.23, .25), (-.9, -.8, -.2)), "G": (p(-.05, 1.22, .29), (.9, -.8, -.1))}, {"G": ((.12, CHEVILLE, .10), 0), "D": ((-.12, CHEVILLE, -.10), 0)}, {"camera": ("", rot(0, a, 0), p(-.245, 1.37, .10))}, pm(-20), F(t))
    def repare(t):        # le technicien, un genou à terre, serre un boulon puis essuie
        k = S(t, 4) * (t < .62); x = lisse((t - .64) * 9) * (1 - lisse((t - .92) * 13)); h = v3(-.07 + .035 * k, .86 + .03 * abs(k), .36)
        R = rot(0, 0, -30 + 34 * k); o = h + v3(.02, .03, .05)
        return pose({"dos": (16, 4 * k, 0), "buste": (10, 0, 0), "cou": (0, 0, 0), "tete": (4 - 10 * x, 14 * x, 0)}, (0, -.36, -.02), (6, 0, 0), {"D": (tuple(h * (1 - x) + v3(-.10, 1.20, .15) * x), (-.9, -.7, -.3)), "G": ((.13, .80, .37), (.9, -.8, -.3))}, {"G": ((.13, CHEVILLE, .22), 0), "D": ((-.12, .07, -.30), 55)}, {"outil": ("", R, tuple(o * (1 - x) + v3(-.06, 1.10, .24) * x))}, {"D": (-10, 0, 0), "G": (10, 0, 0)}, F(t, sour=-.006))
    def repare_haut(t):   # debout, le bras levé vers une machine haute
        k = S(t, 5) * (t < .7); h = v3(-.10 + .03 * k, 1.12 + .02 * k, .33)
        return pose({"dos": (4, 3 * k, 0), "buste": (2, 0, 0), "cou": (-3, 0, 0), "tete": (-2, -5 + 14 * (t > .72) * S(t, 2), 0)}, (0, -.010, 0), (0, 0, 0), {"D": (tuple(h), (-.9, -.7, -.3)), "G": ((.13, 1.00, .34), (.9, -.8, -.3))}, pdeb, {"outil": ("", rot(20, 0, -30 + 34 * k), tuple(h + v3(.02, .04, .05)))}, {"D": (-10, 0, 0), "G": (-10, 0, 0)}, F(t, sour=-.006))
    def range_(t):        # l'archiviste pose la cassette sur l'étagère
        k = lisse(t * 2.2) * (1 - lisse((t - .62) * 3)); m = v3(0, .96, .26) * (1 - k) + v3(0, 1.17, .37) * k; vis = 1.0 if t < .62 else 0.0
        return pose({"dos": (4 * k, 0, 0), "tete": (-4 * k, 0, 0)}, (0, -.010 + .012 * k, 0), (0, 0, 0), {"G": (tuple(m + v3(.095, -.02, -.03)), (.9, -.9, -.3)), "D": (tuple(m + v3(-.095, -.02, -.03)), (-.9, -.9, -.3))}, pdeb, {"cassette": ("", np.eye(3) * vis, tuple(m + v3(0, .03, .02)))}, pm(-15, 10), F(t, duree=2.4, clins=(.8,)))
    def soigne(t):        # la maquilleuse, debout, poudre le visage de la personne assise
        k = v3(.04 * S(t, 5), .03 * S(t, 3, .2), 0) * (t < .74); m = v3(-.06, 1.10, .36) + k; r = lisse((t - .74) * 9) * (1 - lisse((t - .93) * 14)); m = m * (1 - r) + v3(-.20, .92, .26) * r
        return pose({"dos": (8 - 5 * r, 0, 0), "buste": (4, 5 * S(t), 0), "cou": (2, 0, 0), "tete": (8, 6 * S(t), 6 * S(t, 2))}, (.01 * S(t), -.010, 0), (0, 0, 0), {"D": (tuple(m), (-.9, -.8, -.3)), "G": ((.14, .95, .24), (.9, -1, -.3))}, pdeb, {"pinceau": ("", rot(62, 0, 0), tuple(m + v3(.03, .03, .06)))}, {"D": (-10, 0, 0), "G": (-15, 0, 30)}, F(t))
    def proteste(t):      # la grève : la pancarte monte et descend, on crie
        k = .5 + .5 * S(t, 2); y = 1.16 + .10 * k
        return pose({"dos": (-2, 0, 3 * S(t)), "buste": (-2, 6 * S(t), 0), "cou": (-3, 0, 0), "tete": (-4, 8 * S(t), 0)}, (0, -.016 + .010 * k, 0), (0, 0, 2 * S(t)), {"D": ((-.17, y, .17), (-1, -.5, .1)), "G": ((.27, 1.22 + .12 * (1 - k), .14), (1, -.6, 0))}, pdeb, {"pancarte": ("", rot(4, 0, 5 * S(t)), (-.165, y + .22, .20))}, {"D": (-20, 0, 0), "G": (-20, 0, 0)}, (1, .45 + .55 * k, -.012))
    def salue(t):         # l'accueil : un signe de la main, debout ou derrière le comptoir
        k = lisse(t * 4) * (1 - lisse((t - .72) * 4)); m = v3(-.16, .82, .30) * (1 - k) + v3(-.34 - .05 * S(t, 4), 1.10, .16) * k
        return pose({"dos": (2, 0, 0), "buste": (1, 3 * S(t), 0), "tete": (4 * max(0, S(t, 2)), 6 * S(t), 4 * k)}, (0, ASSISE, 0), (0, 0, 0), {"D": (tuple(m), (-1, -.7, -.2)), "G": ((.10, .800, .33), (.9, -.8, -.5))}, assis_pieds(), paume={"D": (-30 * k, 0, 0), "G": (18, 0, 0)}, face=F(t, .8, duree=3, sour=.006))
    def pense(t):         # la main au menton
        return pose({"dos": (3, 0, 0), "buste": (3, 0, 0), "cou": (0, 5 * S(t), 0), "tete": (-2 + 2 * S(t), 10 * S(t), -4)}, (0, ASSISE, 0), (0, 0, 0), {"D": ((-.055, 1.015, .165), (-.8, -1, .3)), "G": ((.02, .80, .27), (.9, -.8, -.4))}, assis_pieds(), paume={"D": (-40, 0, 0), "G": (15, 0, 40)}, face=F(t, sour=.008))
    return [("debout", debout, 24, 5.0), ("marche", grand_pas, 24, 1.0), ("porte", lambda t: marche(t, "dossier", 1.12), 24, 1.0), ("porte_cassette", lambda t: marche(t, "cassette", 1.16), 24, 1.0), ("porte_outil", lambda t: marche(t, "outil", 1.2), 24, 1.0), ("assis", assis, 24, 6.0), ("patiente", patiente, 32, 7.0), ("tape", tape, 48, 5.0), ("parle_assis", parle_assis, 60, 5.0),
            ("parle", parle, 60, 5.0), ("filme", filme, 72, 9.0), ("presente", presente, 156, 13.0), ("ecoute", ecoute, 40, 6.0), ("applaudit", applaudit, 12, .5), ("donne", donne, 32, 2.6), ("menage", menage, 20, 1.9), ("boit", boit, 40, 6.0), ("boit_assis", boit_assis, 40, 6.5), ("console", console, 48, 5.0), ("lit", lit, 24, 5.0), ("note", note, 60, 6.0),
            ("micro", micro, 60, 5.0), ("meteo", meteo, 120, 11.0), ("charge", charge, 28, 3.2), ("reporter", reporter, 24, 6.0), ("repare", repare, 72, 6.0), ("repare_haut", repare_haut, 60, 5.0), ("range", range_, 36, 2.4), ("soigne", soigne, 60, 6.0), ("proteste", proteste, 24, 1.6), ("salue", salue, 48, 3.4), ("pense", pense, 24, 6.0), ("attend", attend, 32, 6.5), ("telephone", telephone, 60, 6.0)]


def matrices(M):
    """Pour chaque os : matrice 3x4 qui amène un point du corps au repos à sa place."""
    out = np.zeros((len(OS_), 3, 4), np.float32)
    for n, i in N.items():
        R, p = M[n]; out[i, :, :3] = R; out[i, :, 3] = p - R @ v3(*POS.get(n, (0, 0, 0)))
    return out


def foulee(f):
    """Longueur d'un cycle de marche, mesurée sur le pied posé (pour que les pieds ne glissent pas)."""
    z = [f(t)["piedG"][1][2] for t in np.linspace(.08, .45, 12)]
    return float((z[0] - z[-1]) / .37)


def foule():
    """Les spectateurs de la tribune : très légers, dessinés par dizaines. UV2.y = main qui applaudit (-1 ou 1), UV.x = matière."""
    M = {}; TEINTES = {"peau": 0, "cheveux": 1, "haut": 2, "bas": 3, "blanc": 4, "noir": 5}
    dx = ASSISE
    for femme, nom in ((False, "foule_h"), (True, "foule_f")):
        w = ex("tete"); L = []; t = lambda r: Piece(r, None)
        P = t("peau"); P.surface(lambda u, v: crane(u, v, 0, femme) + v3(0, dx, 0), 10, 7, w); P.tube([((0, .86, 0), .056, .056, 2, w, .8), ((0, .99, 0), .056, .056, 2, w, .75)], 6, False, False); L.append(P)
        H = t("cheveux"); f = lambda u, v: crane(u, (lambda b: b + (1 - b) * v)((.46 if not femme else .24) + ((.70 if not femme else .70) - (.46 if not femme else .24)) * max(0, math.sin(2 * math.pi * u)) ** .5), .028 * (.4 + .6 * min(1, v * 3)), femme) + v3(0, dx, 0); H.surface(f, 12, 4, w); L.append(H)
        E, I = Visage("blanc", None), Visage("noir", None)
        for q in (E, I): q.dehors = lambda p, f, q=q: Visage.dehors(q, p - v3(0, dx, 0), f)
        for c in (-1, 1):
            for D, rx, ry, k in ((E, .034, .040, .004), (I, .019, .026, .008)):
                n0 = len(D.p); disque(D, .058 * c, YEUX, rx, ry, k, w, femme, 7); D.p[n0:] = [q + v3(0, dx, 0) for q in D.p[n0:]]
        L += [E, I]
        T = t("haut"); l = .92 if femme else 1.0; T.tube([((0, .44, 0), .150 * l, .115, 2.5, w, .75), ((0, .62, .006), .150 * l, .112, 2.5, w, .9), ((0, .80, .006), .172 * l, .116, 2.5, w, 1), ((0, .885, -.004), .150 * l, .085, 2.4, w, 1.02), ((0, .92, -.008), .070, .066, 2, w, 1)], 8, False, True)
        J = t("bas"); C = t("noir"); B = t("haut"); K = t("peau")
        for c in (-1, 1):
            J.boite((.090 * c, .475, .165), (.150, .150, .36), w, None, .9); J.boite((.090 * c, .26, .335), (.120, .36, .125), w, None, .85); C.boite((.095 * c, .045, .37), (.105, .09, .22), w)
            ep, co, mn = v3(.185 * c, .855, 0), v3(.225 * c, .69, .10), v3(.085 * c, .70, .285)
            for a, b, r in ((ep, co, .056), (co, mn, .044)):
                d = unit(b - a); u = unit(np.cross(d, v3(0, 0, 1) if abs(d[2]) < .9 else v3(1, 0, 0))); q = np.cross(d, u); R1 = [B.pt(a + (u * math.cos(k * math.pi / 2.5) + q * math.sin(k * math.pi / 2.5)) * r, (0, 0, c if a is co else 0), 1) for k in range(5)]; R2 = [B.pt(b + (u * math.cos(k * math.pi / 2.5) + q * math.sin(k * math.pi / 2.5)) * r * .85, (0, 0, c), .95) for k in range(5)]
                for k in range(5): B.quad(R1[k], R1[(k + 1) % 5], R2[(k + 1) % 5], R2[k])
            K.boule(mn, (.034, .042, .040), (0, 0, c), 6, 4)
        L += [T, J, C, B, K]; M[nom] = L
    return M, TEINTES


def modeles_():
    modeles = {}
    for femme, nom in ((False, "teteH"), (True, "teteF")): L = []; tete(L, femme); modeles[nom] = L
    for n, L in coiffures().items(): modeles["c_" + n] = L
    for n, L in habits().items(): modeles[("a" if n[0] == "_" else "h_") + n] = L
    for n, L in accessoires().items(): modeles["a_" + n] = L
    return modeles


def ecrire():
    modeles = modeles_(); index = {"os": OS_, "modeles": {}, "clips": {}, "regions": []}; corps = bytearray(); total = 0; F_, TE = foule()
    for nom, L in list(modeles.items()) + list(F_.items()):
        parts = []; seul = nom in F_
        for P in L:
            if not P.f: continue
            p, n, f = P.fini()
            if P.region not in index["regions"]: index["regions"].append(P.region)
            if seul: b = np.full((len(p), 2), TE[P.region], np.float32); w = np.array([x[2] if not isinstance(x[0], int) or x[0] == 0 and x[1] == 0 else 0 for x in P.b], np.float32)
            else: b = np.array([(x[0], x[1]) for x in P.b], np.float32); w = np.array([x[2] for x in P.b], np.float32)
            parts.append([P.region, len(p), len(f) * 3, len(corps)]); total += len(f)
            corps += p.astype("<f4").tobytes() + n.astype("<f4").tobytes() + b.astype("<f4").tobytes() + np.stack([w, np.array(P.o, np.float32)], 1).astype("<f4").tobytes() + f[:, ::-1].astype("<i4").tobytes()
        index["modeles"][nom] = parts
    images = []
    for nom, f, k, duree in clips(): index["clips"][nom] = [len(images), k, duree]; images += [matrices(f(i / k)) for i in range(k)]
    index["foulee"] = foulee(grand_pas); tex = np.concatenate([m.reshape(1, -1, 4) for m in images]).astype("<f2"); index["images"] = [tex.shape[1], tex.shape[0], len(corps)]; corps += tex.tobytes()
    tete_ = json.dumps(index, separators=(",", ":")).encode(); tete_ += b" " * (-len(tete_) % 4)
    os.makedirs(os.path.dirname(SORTIE), exist_ok=True)
    import zlib; b = struct.pack("<I", len(tete_)) + tete_ + corps; open(SORTIE, "wb").write(struct.pack("<I", len(b)) + zlib.compress(b, 9))      # taille, puis données compressées
    print("modèles", len(modeles), "triangles", total, "images", len(images), "foulée", index["foulee"], "taille", os.path.getsize(SORTIE), "matières", len(index["regions"]), index["regions"]); return modeles


if __name__ == "__main__":
    ecrire()
