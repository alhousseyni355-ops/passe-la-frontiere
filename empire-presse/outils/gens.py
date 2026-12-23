#!/usr/bin/env python3
"""Fabrique les personnages du jeu : le corps, les habits, les coiffures et les mouvements.
Résultat : ../assets/3d/gens.bin (lu par scripts/personnage.gd).
Repères : 1 unité = 1 mètre, Y vers le haut, la personne regarde vers +Z, sa main gauche est du côté +X."""
import json, math, os, struct, sys
import numpy as np

ICI = os.path.dirname(os.path.abspath(__file__))
SORTIE = os.path.join(ICI, "..", "assets", "3d", "gens.bin")

# ------------------------------------------------------------------ Squelette
OS_ = ["bassin", "dos", "buste", "cou", "tete", "brasG", "avantG", "mainG", "brasD", "avantD", "mainD",
       "cuisseG", "tibiaG", "piedG", "cuisseD", "tibiaD", "piedD", "dossier", "tasse", "micro", "balai", "camera"]
N = {n: i for i, n in enumerate(OS_)}
EP, COUDE, POIGNET = 1.435, 1.165, 0.915          # hauteurs des articulations du bras
HANCHE, GENOU, CHEVILLE = 0.91, 0.50, 0.09
POS = {"bassin": (0, .96, 0), "dos": (0, 1.06, 0), "buste": (0, 1.22, 0), "cou": (0, 1.50, -.012), "tete": (0, 1.565, .004),
       "brasG": (.2, EP, 0), "avantG": (.2, COUDE, 0), "mainG": (.2, POIGNET, 0), "brasD": (-.2, EP, 0), "avantD": (-.2, COUDE, 0), "mainD": (-.2, POIGNET, 0),
       "cuisseG": (.092, HANCHE, 0), "tibiaG": (.092, GENOU, 0), "piedG": (.092, CHEVILLE, 0), "cuisseD": (-.092, HANCHE, 0), "tibiaD": (-.092, GENOU, 0), "piedD": (-.092, CHEVILLE, 0)}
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
    def __init__(s, region):
        s.region, s.p, s.b, s.o, s.f = region, [], [], [], []

    def pt(s, p, os2, ombre=1.0):
        s.p.append(p); s.b.append(os2); s.o.append(ombre); return len(s.p) - 1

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
    return P.tube(an, 14, True, True)


def bras(P, c, haut, bas_y, r0, r1, femme=False, os_=True):
    """Bras entre deux hauteurs (manche ou peau). c = +1 gauche, -1 droite."""
    g = "G" if c > 0 else "D"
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
    an.reverse()
    return P.tube(an, 9, True, True)


def main(P, c, f=1.0):
    g = "mainG" if c > 0 else "mainD"; x = .2 * c
    P.tube([((x, .925, 0), .024 * f, .024 * f, 2, mix("avantG" if c > 0 else "avantD", g, .5), .95), ((x, .895, .004), .019 * f, .034 * f, 2.4, ex(g), 1), ((x, .855, .006), .018 * f, .042 * f, 2.6, ex(g), 1)][::-1], 8, False, True)
    P.tube([((x - .004 * c, .775, .016), .010 * f, .026 * f, 2.6, ex(g), .9), ((x, .815, .010), .014 * f, .038 * f, 2.8, ex(g), .95), ((x, .857, .006), .018 * f, .042 * f, 2.6, ex(g), 1)], 8, True, False)
    P.boite((x - .006 * c, .853, .046 * f), (.020, .062, .020), ex(g), rot(-24, 0, 0), .95)      # pouce
    return P


def jambe(P, c, haut=.93, bas_y=.075, r=1.0, long_=True):
    g = "G" if c > 0 else "D"; cu, ti, pi = "cuisse" + g, "tibia" + g, "pied" + g
    x = .092 * c
    R = [(.93, .086, .100, 'bassin', cu, .75), (.86, .088, .098, cu, 'bassin', .7), (.76, .083, .090, cu, None, 1), (.66, .074, .080, cu, None, 1), (.57, .064, .070, cu, None, 1),
         (.535, .060, .067, cu, ti, .8), (.50, .058, .066, cu, ti, .5), (.465, .058, .064, ti, cu, .8), (.40, .060, .066, ti, None, 1), (.30, .057, .063, ti, None, 1), (.18, .053, .059, ti, None, 1), (.075, .054, .064, ti, None, 1)]
    an = [((x, y, -.004 if y < .45 else 0), rx * r, rz * r, 2.2, mix(a, b or a, w), .78 + .2 * min(1, y / .5)) for y, rx, rz, a, b, w in R if bas_y - 1e-6 <= y <= haut + 1e-6]
    an.reverse()
    return P.tube(an, 10, True, True)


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
CT = v3(0, 1.672, .012)      # centre du crâne


def crane(u, v, k=0.0, femme=False):
    """Surface de la tête : u tourne autour (0 = côté gauche, .25 = visage), v monte du menton (0) au sommet (1). k gonfle (cheveux)."""
    a = 2 * math.pi * u; th = math.pi * v
    s, c = math.sin(th), -math.cos(th)
    ca, sa = math.cos(a), math.sin(a)
    face = max(0.0, sa)
    rx, ry, rz = .079, .118, .096
    x = ca * s * rx; y = c * ry; z = sa * s * rz
    if c < 0:                                   # mâchoire plus étroite, menton en avant
        m = -c
        x *= 1 - (.30 if not femme else .36) * m
        z = z * (1 - .22 * m) + .020 * m * m + (.012 * m if face else -.010 * m)
        if not face: z *= 1 - .18 * m
    else:
        x *= 1 + .05 * c * (1 - c) * 4 * .5
        z -= .006 * c
    z = z if not face else z * (1 - .05 * abs(ca))
    n = unit(v3(ca * s, c, sa * s))
    return CT + v3(x, y, z) + n * k


def tete(L, femme):
    w = ex("tete")
    P = Piece("peau"); f = .96 if femme else 1.0
    P.surface(lambda u, v: crane(u, v, 0, femme), 16, 11, w)
    # cou
    P.tube([((0, 1.485, -.014), .056 * f, .056 * f, 2, mix("buste", "cou", .4), .8), ((0, 1.53, -.006), .050 * f, .052 * f, 2, ex("cou"), .78), ((0, 1.60, .004), .050 * f, .054 * f, 2, mix("cou", "tete", .3), .82)], 10, False, False)
    # nez
    b = CT + v3(0, -.012, .092)
    a = [P.pt(b + v3(*q), w, o) for q, o in (((0, .036, -.004), 1), ((-.011, -.012, -.004), .9), ((.011, -.012, -.004), .9), ((0, -.010, .019), 1.05), ((0, -.018, -.002), .8))]
    P.f += [(a[0], a[1], a[3]), (a[0], a[3], a[2]), (a[1], a[4], a[3]), (a[4], a[2], a[3])]
    for c in (-1, 1):                           # oreilles
        P.boule(CT + v3(.080 * c, -.012, -.008), (.010, .027, .017), w, 6, 4, .9)
    L.append(P)
    blanc, noir, levre, sourcil = Piece("blanc"), Piece("noir"), Piece("levre"), Piece("cheveux")
    for c in (-1, 1):
        o = CT + v3(.031 * c, .006, .0855)
        R = rot(-4, 16 * c, 0)
        blanc.boite(o, (.027, .0145, .008), w, R)
        noir.boite(o + R @ v3(-.001 * c, 0, .0035), (.0135, .0145, .006), w, R)
        noir.boite(o + R @ v3(0, .0085, .002), (.030, .004 if not femme else .006, .010), w, R)
        sourcil.boite(o + R @ v3(0, .024, .001), (.034, .0065 if not femme else .0045, .010), w, R @ rot(0, 0, -6 * c))
    levre.boite(crane(.25, .335, .0005, femme), (.038, .0085 if not femme else .011, .007), w, rot(14, 0, 0))
    L += [blanc, noir, levre, sourcil]


def calotte(P, k, v0, avant, femme=False, nu=16, nv=6, nuque=None):
    """Cheveux qui suivent le crâne. v0 : hauteur des côtés ; avant : hauteur sur le front ; nuque : hauteur derrière."""
    nuque = v0 if nuque is None else nuque
    def f(u, v):
        sa = math.sin(2 * math.pi * u)
        bas = v0 + (avant - v0) * max(0, sa) ** .7 + (nuque - v0) * max(0, -sa) ** .7
        kk = k * (.35 + .65 * min(1, v * 4))
        return crane(u, bas + (1 - bas) * v, kk, femme)
    P.surface(f, nu, nv, ex("tete"))
    return P


def coiffures():
    w = ex("tete"); C = {}
    def nouv(n, *l): C[n] = list(l)
    h = lambda: Piece("cheveux")
    nouv("court", calotte(h(), .010, .50, .735, nuque=.36))
    nouv("ras", calotte(h(), .005, .52, .745, nuque=.40))
    p = calotte(h(), .008, .55, .73, nuque=.42); p.tube([((0, CT[1] + .062, .0), .082, .092, 2.3, w, .95), ((0, CT[1] + .112, .0), .080, .088, 2.4, w, 1), ((0, CT[1] + .136, .0), .058, .066, 2.3, w, 1)], 12); nouv("degrade", p)
    nouv("afro", calotte(h(), .048, .42, .70, nuque=.34, nv=7))
    p = calotte(h(), .007, .50, .735, nuque=.36)
    b = Piece("cheveux"); b.surface(lambda u, v: crane(.25 + (u - .5) * .50, .04 + .29 * v, .006), 9, 4, w, ferme=False); nouv("barbe", p, b)
    p = calotte(h(), .009, .49, .735, True, nuque=.34); p.boule(CT + v3(0, .098, -.072), (.050, .046, .046), w, 10, 6); nouv("chignon", p)
    p = calotte(h(), .009, .47, .735, True, nuque=.30)
    for i in range(7):
        a = math.radians(200 + i * 140 / 6)
        c = CT + v3(math.cos(a) * .083, -.06, math.sin(a) * .088)
        p.tube([((c[0] * 1.05, 1.36, c[2] * 1.12 - .02), .009, .009, 2, mix("buste", "tete", .5), .8), ((c[0] * 1.08, 1.47, c[2] * 1.10 - .012), .013, .013, 2, mix("tete", "buste", .6), .9), ((c[0], 1.63, c[2]), .014, .014, 2, w, 1)], 6)
    nouv("tresses", p)
    p = Piece("cheveux")
    def carre(u, v):
        sa = math.sin(2 * math.pi * u); bas = .30 + (.72 - .30) * (max(0, sa) ** .5)
        return crane(u, bas + (1 - bas) * v, .016 + .010 * (1 - v), True) + v3(0, -.05 * (1 - v) ** 3 * (1 - max(0, sa) ** .5), 0)
    p.surface(carre, 18, 7, w); nouv("carre", p)
    p = calotte(h(), .009, .49, .735, True, nuque=.34); p.tube([((0, 1.46, -.125), .014, .014, 2, mix("tete", "buste", .7), .85), ((0, 1.58, -.135), .034, .030, 2, w, .95), ((0, 1.70, -.115), .030, .028, 2, w, 1), ((0, 1.725, -.09), .018, .018, 2, w, 1)], 8); nouv("queue", p)
    # foulard noué (attaché haut) et voile
    p = calotte(Piece("tissu"), .015, .55, .70, True, nuque=.42); p.boule(CT + v3(0, .115, -.035), (.078, .050, .078), w, 12, 6, 1, rot(-18, 0, 0)); p.boule(CT + v3(.02, .135, .045), (.040, .026, .024), w, 8, 5, 1.05); nouv("foulard", p)
    p = Piece("tissu")
    def voile(u, v):
        sa = math.sin(2 * math.pi * u); bas = .16 + (.76 - .16) * (max(0, sa) ** .33)
        return crane(u, bas + (1 - bas) * v, .015, True)
    p.surface(voile, 20, 8, w)
    p.tube([((0, 1.40, -.004), .150, .112, 2.3, ex("buste"), .92), ((0, 1.47, -.008), .105, .092, 2.2, mix("buste", "cou", .6), .96), ((0, 1.53, .002), .072, .076, 2, mix("cou", "tete", .5), .92), ((0, 1.60, .010), .070, .080, 2, w, .9)], 14, False, False); nouv("voile", p)
    p = calotte(Piece("tissu"), .010, .62, .70, nuque=.60, nv=4); p.tube([((0, CT[1] + .052, .0), .088, .100, 2.2, w, .95), ((0, CT[1] + .118, -.004), .082, .094, 2.2, w, 1)], 14, False, True); nouv("bonnet", calotte(Piece("cheveux"), .005, .52, .745, nuque=.40), p)
    nouv("chauve")
    return C


# ------------------------------------------------------------------ Habits et accessoires
def jupe(P, haut, bas_y, r0, r1, large=1.0):
    n = 14; rangs = []
    ys = [haut] + [y for y in (.86, .74, .62, .50, .38, .26, .14) if bas_y + .03 < y < haut] + [bas_y]
    for y in ys:
        t = (haut - y) / (haut - bas_y); rx = r0 + (r1 - r0) * t ** .8; rz = rx * (.70 + .16 * t) * large
        r = []
        for i in range(n):
            a = 2 * math.pi * i / n; ca, sa = math.cos(a), math.sin(a)
            cote = "G" if ca > 0 else "D"
            pli = 1 + .05 * t * math.cos(a * 7)
            if y > .84: w = mix("bassin", "cuisse" + cote, .5 if y < .9 else 1)
            elif y > .5: w = ("cuisse", cote)
            else: w = ("tibia", cote)
            if isinstance(w[1], str):
                autre = "D" if cote == "G" else "G"
                w = mix(w[0] + cote, w[0] + autre, .5 + .5 * min(1, abs(ca) * 1.5))
            r.append(P.pt(v3(ca * rx * pli, y, sa * rz * pli), w, .80 + .2 * (1 - t)))
        rangs.append(r)
    for A, B in zip(rangs, rangs[1:]):
        for i in range(n):
            j = (i + 1) % n; P.quad(B[i], B[j], A[j], A[i])
    return P


def habits():
    T = {}
    for femme in (False, True):
        s = "F" if femme else "H"; r = .050 if femme else .060; ra = .040 if femme else .047; fm = .88 if femme else 1.0
        def pantalon():
            P = Piece("bas")
            for c in (-1, 1): jambe(P, c, r=.95 if femme else 1.0)
            P.tube([((0, .84, 0), .150, .102, 2.6, ex("bassin"), .85), ((0, .93, 0), .168, .114, 2.6, ex("bassin"), .95), ((0, 1.0, .002), .158 if not femme else .152, .109 if not femme else .102, 2.5, mix("bassin", "dos", .7), 1)], 14, True, False)
            return P
        def pieds():
            P = Piece("chaussures")
            for c in (-1, 1): chaussure(P, c)
            return P
        def mains():
            P = Piece("peau")
            for c in (-1, 1): main(P, c, fm)
            return P
        def col(reg="haut"):
            return Piece(reg).tube([((0, 1.478, -.008), .080 * fm, .072 * fm, 2, ex("buste"), .95), ((0, 1.522, -.010), .062 * fm, .062 * fm, 2, mix("buste", "cou", .6), 1.04)], 12, False, False)
        ceinture = Piece("noir").tube([((0, .985, .002), .162 if not femme else .156, .112 if not femme else .106, 2.5, mix("bassin", "dos", .75), 1), ((0, 1.012, .002), .160 if not femme else .152, .111 if not femme else .104, 2.5, mix("bassin", "dos", .7), 1)], 14, False, False)
        # chemise ou chemisier : manches longues
        P = Piece("haut"); torse(P, femme, 1.02, 1.02, .93)
        for c in (-1, 1): bras(P, c, 1.485, .945, r, ra)
        bout = Piece("clair")
        for k in range(4): bout.boite((0, 1.08 + k * .085, (.112 if not femme else [.100, .122, .150, .128][k]) + .004), (.012, .012, .008), ex("buste" if k > 1 else "dos"))
        T["chemise" + s] = [P, col(), pantalon(), ceinture, pieds(), mains(), bout]
        # polo ou t-shirt : manches courtes
        P = Piece("haut"); torse(P, femme, 1.02, 1.02, .90)
        for c in (-1, 1): bras(P, c, 1.485, 1.25, r * 1.16, ra)
        B = Piece("peau")
        for c in (-1, 1): bras(B, c, 1.33, .925, r * .88, ra * .92)
        T["polo" + s] = [P, col("clair"), pantalon(), pieds(), mains(), B]
        # costume ou tailleur
        P = Piece("haut"); torse(P, femme, 1.10, 1.12, .86, 1.07)
        for c in (-1, 1): bras(P, c, 1.485, .945, r * 1.10, ra * 1.12)
        V = Piece("clair"); F = Piece("accent"); D = (.137 if not femme else .150)
        ch = [(1.475, .034, .082), (1.40, .040, .128), (1.30, .030, .145), (1.18, .006, .140)] if not femme else [(1.475, .030, .080), (1.42, .032, .116), (1.36, .024, .142), (1.28, .005, .158)]
        ids = [(V.pt(v3(-l, y, z), ex("buste")), V.pt(v3(l, y, z), ex("buste"))) for y, l, z in ch]
        for a, b in zip(ids, ids[1:]): V.quad(b[0], b[1], a[1], a[0])
        if not femme:
            F.boite((0, 1.462, .096), (.026, .024, .014), ex("buste")); 
            ids = [(F.pt(v3(-l, y, z + .006), ex("buste")), F.pt(v3(l, y, z + .006), ex("buste"))) for y, l, z in ((1.45, .010, .098), (1.40, .015, .130), (1.30, .019, .148), (1.21, .014, .143))]
            for a, b in zip(ids, ids[1:]): F.quad(b[0], b[1], a[1], a[0])
        reb = Piece("hautF")
        for c in (-1, 1):
            q = [reb.pt(v3(x * c, y, z), ex("buste")) for x, y, z in ((.040, 1.478, .080), (.082, 1.42, .122), (.052, 1.31, .152 if not femme else .163), (.008, 1.175, .146 if not femme else .138), (.034, 1.31, .150 if not femme else .163), (.044, 1.40, .132))]
            t = [(0, 5, 1), (5, 4, 1), (4, 2, 1), (4, 3, 2)]
            reb.f += [(q[a], q[b], q[d]) if c > 0 else (q[a], q[d], q[b]) for a, b, d in t]
        T["costume" + s] = [P, V, reb, col("clair"), pantalon(), pieds(), mains()] + ([F] if not femme else [])
        # gilet de reporter par-dessus un t-shirt
        P = Piece("haut"); torse(P, femme, 1.02, 1.02, .92)
        for c in (-1, 1): bras(P, c, 1.485, 1.25, r * 1.16, ra)
        G = Piece("gilet"); torse(G, femme, 1.10, 1.14, .93, 1.02)
        Q = Piece("giletF"); z = .134 if not femme else .140
        for c in (-1, 1):
            Q.boite((.075 * c, 1.06, .122 if not femme else .114), (.085, .085, .026), ex("dos")); Q.boite((.075 * c, 1.10, .126 if not femme else .118), (.090, .018, .030), ex("dos"))
        E_ = Piece("clair"); E_.boite((.075, 1.33, z + (.004 if not femme else .010)), (.098, .034, .012), ex("buste")); E_.boite((0, 1.33, -.134), (.20, .055, .014), ex("buste"))
        T["reporter" + s] = [P, G, Q, E_, col(), pantalon(), pieds(), mains(), Piece("peau")]
        for c in (-1, 1): bras(T["reporter" + s][-1], c, 1.33, .925, r * .88, ra * .92)
        # tenue de travail : combinaison, bande claire
        P = Piece("haut"); torse(P, femme, 1.05, 1.06, .86)
        for c in (-1, 1): bras(P, c, 1.485, .945, r * 1.08, ra * 1.12)
        K = Piece("accent"); K.tube([((0, 1.255, .012), .186 if not femme else .165, .130 if not femme else .126, 2.5, ex("buste"), 1), ((0, 1.295, .012), .192 if not femme else .172, .134 if not femme else .135, 2.5, ex("buste"), 1)], 14, False, False)
        J = pantalon(); J.region = "haut"
        T["travail" + s] = [P, K, col(), J, pieds(), mains()]
    # robe droite, robe en pagne longue, boubou
    r, ra = .050, .040
    for nom, bas_y, manche in (("robe", .50, 1.25), ("pagne", .13, 1.25)):
        P = Piece("haut"); torse(P, True, 1.03, 1.03, .93)
        for c in (-1, 1): bras(P, c, 1.485, manche, r * 1.22, ra)
        J = Piece("haut" if nom == "robe" else "bas"); jupe(J, 1.0, bas_y, .150, .205 if nom == "robe" else .215)
        B = Piece("peau")
        for c in (-1, 1):
            bras(B, c, 1.33, .925, r * .88, ra * .92); main(B, c, .88)
            jambe(B, c, .57, .075, .80)
        S = Piece("chaussures")
        for c in (-1, 1): chaussure(S, c)
        C_ = Piece("accent").tube([((0, 1.03, .001), .142, .100, 2.5, ex("dos"), 1), ((0, 1.075, .002), .135, .097, 2.5, ex("dos"), 1)], 14, False, False)
        T[nom + "F"] = [P, J, C_, B, S]
    P = Piece("haut"); torse(P, False, 1.12, 1.10, .93, 1.05); jupe(P, 1.0, .17, .178, .245, 1.05)
    for c in (-1, 1): bras(P, c, 1.485, 1.0, .078, .072)
    B = Piece("peau")
    for c in (-1, 1): bras(B, c, 1.13, .925, .05, .043); main(B, c)
    br = Piece("accent"); br.boite((0, 1.37, .134), (.10, .16, .012), ex("buste")); 
    J = Piece("bas")
    for c in (-1, 1): jambe(J, c, .40, .075, .92)
    S = Piece("chaussures")
    for c in (-1, 1): chaussure(S, c)
    T["boubouH"] = [P, B, br, col(), J, S]
    return T


def accessoires():
    A = {}; w = ex("tete")
    P = Piece("clair"); P.boite((.085, 1.27, .138), (.055, .075, .010), ex("buste")); Q = Piece("accent"); Q.boite((.085, 1.292, .144), (.055, .018, .006), ex("buste")); A["badge"] = [P, Q]
    P = Piece("noir")
    P.surface(lambda u, v: CT + v3(math.cos(math.pi * u) * (.100), math.sin(math.pi * u) * .132 + .006, (v - .5) * .026), 12, 1, w, ferme=False)
    P.surface(lambda u, v: CT + v3(math.cos(math.pi * (1 - u)) * (.100), math.sin(math.pi * u) * .132 + .006, (v - .5) * .026), 12, 1, w, ferme=False)
    for c in (-1, 1): P.boule(CT + v3(.094 * c, -.006, -.004), (.020, .038, .034), w, 8, 5)
    P.boite(CT + v3(.070, -.060, .070), (.012, .012, .085), w, rot(0, -38, 0)); A["casque"] = [P]
    P = calotte(Piece("accent"), .016, .62, .66, nuque=.58, nv=5); P.boite(CT + v3(0, .052, .128), (.130, .012, .105), w, rot(10, 0, 0)); A["casquette"] = [P]
    P = Piece("noir")
    for c in (-1, 1):
        for d in ((0, .017, .046, .005), (0, -.017, .046, .005)): P.boite(CT + v3(.032 * c, .005 + d[1], .098), (d[2], d[3], .006), w)
        for d in (-.022, .022): P.boite(CT + v3(.032 * c + d, .005, .098), (.005, .036, .006), w)
        P.boite(CT + v3(.074 * c, .012, .050), (.005, .006, .10), w)
    P.boite(CT + v3(0, .008, .100), (.016, .005, .006), w); A["lunettes"] = [P]
    P = Piece("clair"); P.boite((0, 1.02, .122), (.26, .42, .012), ex("dos")); P.boite((0, .80, .112), (.27, .14, .012), ex("bassin")); P.tube([((0, 1.055, .002), .166, .116, 2.5, ex("dos"), .9), ((0, 1.080, .002), .165, .115, 2.5, ex("dos"), .9)], 14, False, False); A["tablier"] = [P]
    # objets tenus : chacun a son os, caché quand il ne sert pas
    P = Piece("papier"); P.boite((0, 0, 0), (.30, .055, .23), ex("dossier")); Q = Piece("clair"); Q.boite((.01, .035, .005), (.28, .018, .21), ex("dossier")); A["dossier"] = [P, Q]
    P = Piece("clair"); P.tube([((0, -.045, 0), .030, .030, 2, ex("tasse"), .9), ((0, .045, 0), .038, .038, 2, ex("tasse"), 1)], 9); Q = Piece("bois"); Q.tube([((0, .046, 0), .033, .033, 2, ex("tasse"), .7), ((0, .047, 0), .033, .033, 2, ex("tasse"), .7)], 9); A["tasse"] = [P, Q]
    P = Piece("noir"); P.tube([((0, -.09, 0), .013, .013, 2, ex("micro"), 1), ((0, .05, 0), .016, .016, 2, ex("micro"), 1)], 8); P.boule((0, .085, 0), (.028, .036, .028), ex("micro"), 8, 5); Q = Piece("accent"); Q.boite((0, .035, 0), (.058, .046, .058), ex("micro")); A["micro"] = [P, Q]
    P = Piece("bois"); P.tube([((0, -1.02, 0), .012, .012, 2, ex("balai"), .9), ((0, .32, 0), .012, .012, 2, ex("balai"), 1)], 6); Q = Piece("accent"); Q.boite((0, -1.06, 0), (.30, .07, .09), ex("balai")); A["balai"] = [P, Q]
    P = Piece("noir"); W = ex("camera"); P.boite((0, 0, 0), (.13, .16, .32), W); P.boite((0, .11, .02), (.05, .05, .20), W); P.tube([((0, 0, 0), .001, .001, 2, W, 1)] * 2, 3)
    for z0, z1, r0, r1 in ((.16, .27, .045, .052), (.27, .30, .062, .062)):
        k = 10; a0 = [P.pt(v3(math.cos(t * 2 * math.pi / k) * r0, math.sin(t * 2 * math.pi / k) * r0, z0), W) for t in range(k)]; a1 = [P.pt(v3(math.cos(t * 2 * math.pi / k) * r1, math.sin(t * 2 * math.pi / k) * r1, z1), W) for t in range(k)]
        for t in range(k): P.quad(a0[t], a0[(t + 1) % k], a1[(t + 1) % k], a1[t])
        c = P.pt(v3(0, 0, z1), W, .5); P.f += [(c, a1[t], a1[(t + 1) % k]) for t in range(k)]
    Q = Piece("accent"); Q.boite((0, .02, 0), (.136, .035, .20), W); A["camera"] = [P, Q]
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


def pose(rots=None, pos=(0, 0, 0), bassin=(0, 0, 0), mains=None, pieds=None, objets=None, paume=None):
    """rots : {os: (x, y, z) en degrés}. mains/pieds : cibles des poignets et chevilles. Renvoie {os: (R, p)}."""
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
            E, W = deux_os(S, v3(*T), EP - COUDE, COUDE - POIGNET, v3(*pole))
            plie = unit(W - E) - unit(E - S)
            M["bras" + g] = (base(E - S, plie), S); M["avant" + g] = (base(W - E, W - S), E)
            R = M["avant" + g][0] @ rot(*(paume or {}).get(g, (0, 0, 0))); M["main" + g] = (R, W)
        else:
            fils("avant" + g); fils("main" + g)
        fils("cuisse" + g)
        if pieds and g in pieds:
            S = M["cuisse" + g][1]; T, tang = pieds[g]
            K, A = deux_os(S, v3(*T), HANCHE - GENOU, GENOU - CHEVILLE, v3(.06 * sg, .3, 1))
            M["cuisse" + g] = (base(K - S, -(unit(A - K) - unit(K - S))), S); M["tibia" + g] = (base(A - K, unit(K - S) - unit(A - K)), K)
            M["pied" + g] = (rot(tang, 6 * sg, 0), A)
        else:
            fils("tibia" + g); fils("pied" + g)
    for n in ("dossier", "tasse", "micro", "balai", "camera"):
        M[n] = (np.zeros((3, 3)), v3(0, 1, 0))
    for n, (os_, R, p) in (objets or {}).items():
        if os_ == "": M[n] = (R, v3(*p))
        else: M[n] = (M[os_][0] @ R, M[os_][1] + M[os_][0] @ v3(*p))
    return M


def courbe(pts, t):
    """Courbe périodique lisse passant par les points (t de 0 à 1)."""
    x = np.array([p[0] for p in pts]); y = np.array([p[1] for p in pts], float); n = len(x)
    t = t % 1.0
    i = int(np.searchsorted(x, t, side="right") - 1) % n
    x0, x1 = x[i], x[(i + 1) % n] + (1 if i == n - 1 else 0)
    if t < x0: t += 1
    u = (t - x0) / (x1 - x0)
    d = lambda k: (y[(k + 1) % n] - y[(k - 1) % n]) / ((x[(k + 1) % n] - x[(k - 1) % n]) % 1.0 or 1.0) * (x1 - x0)
    a, b, m0, m1 = y[i], y[(i + 1) % n], d(i), d((i + 1) % n)
    return (2 * u ** 3 - 3 * u * u + 1) * a + (u ** 3 - 2 * u * u + u) * m0 + (-2 * u ** 3 + 3 * u * u) * b + (u ** 3 - u * u) * m1


# Angles d'une vraie marche humaine (hanche, genou, cheville) sur un cycle, du poser du talon au suivant
H_ = [(0, 28), (.12, 22), (.30, 4), (.50, -11), (.60, -6), (.74, 20), (.87, 31)]
G_ = [(0, 4), (.14, 17), (.40, 5), (.52, 14), (.62, 38), (.73, 60), (.88, 22)]
C_ = [(0, 1), (.08, -6), (.42, 10), (.56, -4), (.64, -18), (.80, 1)]


def marche(t, porte=False, ampl=1.0):
    s = lambda k, d=0: math.sin(2 * math.pi * (t * k + d))
    r = {}
    for g, d in (("G", 0), ("D", .5)):
        h, k, c = courbe(H_, t + d) * ampl, courbe(G_, t + d), courbe(C_, t + d)
        r["cuisse" + g] = (-h, 0, 0); r["tibia" + g] = (k, 0, 0); r["pied" + g] = (-c, 0, 0)
        b = courbe(H_, t + d + .5) - 8
        r["bras" + g] = (-b * .85 * ampl + 2, 0, (7 if g == "G" else -7)); r["avant" + g] = (-18 - max(0, b) * .7, 0, 0); r["main" + g] = (-6, 0, 0)
    r["dos"] = (3, -4 * s(1, .25), 1.2 * s(1)); r["buste"] = (1, -5 * s(1, .25), 0); r["cou"] = (-1, 5 * s(1, .25), 0); r["tete"] = (-2, 4 * s(1, .25), 0)
    kw = {}
    if porte:
        y = 1.09 + .010 * s(2)
        kw = dict(mains={"G": ((.155, y - .03, .30), (.6, -1, -.4)), "D": ((-.155, y - .03, .30), (-.6, -1, -.4))}, objets={"dossier": ("", rot(4, 0, 0), (0, y + .02, .34))}, paume={"G": (-10, 0, 0), "D": (-10, 0, 0)})
        r["dos"] = (-2, 0, 0); r["buste"] = (0, 0, 0); r["cou"] = (0, 0, 0)
    def M_(y): return pose(r, (0, y, 0), (2, 6 * s(1, .25), 1.5 * s(1, .02)), **({} if not porte else dict(kw, objets={"dossier": ("", rot(4, 0, 0), (0, kw["objets"]["dossier"][2][1] + y, .34))}, mains={g: ((q[0][0], q[0][1] + y, q[0][2]), q[1]) for g, q in kw["mains"].items()})))
    m = M_(0)
    sol = min((m["pied" + g][1] + m["pied" + g][0] @ v3(0, -CHEVILLE, z))[1] for g in "GD" for z in (-.06, .02, .12, .17))
    return M_(-sol)


ASSISE = -.455         # le bassin descend jusqu'au siège
def assis_pieds(dx=0): return {"G": ((.115, CHEVILLE, .40 + dx), 0), "D": ((-.115, CHEVILLE, .36 - dx), 0)}


def clips():
    S = lambda t, k=1, d=0: math.sin(2 * math.pi * (t * k + d))
    pdeb = {"G": ((.115, CHEVILLE, .02), 0), "D": ((-.115, CHEVILLE, -.02), 0)}
    def debout(t):
        q = .012 * S(t)
        return pose({"dos": (1 + .6 * S(t, 2), 0, -1.5 * S(t)), "buste": (.8 * S(t, 2), 2 * S(t), 0), "cou": (0, 6 * S(t, 1, .1), 0), "tete": (2 * S(t, 2, .3), 9 * S(t, 1, .1), 0),
                     "brasG": (2 + S(t, 2), 0, 7), "brasD": (2 + S(t, 2), 0, -7), "avantG": (-14 - 2 * S(t), 0, 0), "avantD": (-16 + 2 * S(t), 0, 0)}, (q, -.012, 0), (0, 0, 1.2 * S(t)), pieds=pdeb)
    def assis(t):
        return pose({"dos": (-3 + .8 * S(t, 2), 0, 0), "buste": (.8 * S(t, 2), 0, 0), "cou": (2, 8 * S(t), 0), "tete": (3, 12 * S(t), 0)}, (0, ASSISE, 0), (-4, 0, 0),
                    {"G": ((.115, .635, .24), (.8, -.3, -.8)), "D": ((-.115, .635, .24), (-.8, -.3, -.8))}, assis_pieds(), paume={"G": (18, 0, 0), "D": (18, 0, 0)})
    def tape(t):
        a, b = .010 * abs(S(t, 7)), .010 * abs(S(t, 6, .2))
        regarde = -14 * max(0, S(t, 1, .55)) ** 3
        return pose({"dos": (7, 0, 0), "buste": (4 + .6 * S(t, 2), 0, 0), "cou": (2 + 3 * S(t), regarde * .4, 0), "tete": (3 + 2 * S(t), regarde, 0)}, (0, ASSISE, 0), (2, 0, 0),
                    {"G": ((.095 + .02 * S(t, 2), .800 + a, .385), (.9, -.8, -.5)), "D": ((-.095 - .03 * max(0, S(t, 1)), .800 + b, .385 + .02 * S(t, 1, .2)), (-.9, -.8, -.5))}, assis_pieds(), paume={"G": (22, 0, 0), "D": (22, 0, 0)})
    def parle_assis(t):
        return pose({"dos": (2, 0, 1.2 * S(t)), "buste": (1, 4 * S(t), 0), "cou": (0, 6 * S(t, 1, .2), 0), "tete": (3 * S(t, 3), 9 * S(t, 1, .2), 2 * S(t, 2))}, (0, ASSISE, 0), (0, 0, 0),
                    {"G": ((.15 + .04 * S(t, 2), .87 + .05 * S(t, 3), .34 + .03 * S(t, 2, .3)), (.9, -.8, -.5)), "D": ((-.17 - .05 * S(t, 2, .4), .92 + .08 * S(t, 2, .6), .34 + .03 * S(t, 3)), (-.9, -.8, -.5))}, assis_pieds(), paume={"G": (-5, 0, 30), "D": (-10, 0, -35)})
    def parle(t):
        return pose({"dos": (1, 0, -1 * S(t)), "buste": (1, 6 * S(t), 0), "cou": (0, -3 * S(t), 0), "tete": (3 * S(t, 3), 8 * S(t, 1, .2), 2 * S(t, 2)), "brasG": (4, 0, 8), "avantG": (-22 - 6 * S(t, 2), 0, 0)}, (.012 * S(t), -.012, 0), (0, 3 * S(t), 0),
                    {"D": ((-.20 - .05 * S(t, 2, .4), 1.13 + .09 * S(t, 2, .6), .32 + .04 * S(t, 3)), (-.8, -1, -.5))}, pdeb, paume={"D": (-15, 0, -40)})
    def cle(t, l):
        """Passe en douceur d'une position à la suivante : l = [(moment, position)], en boucle."""
        l = l + [(1.0, l[0][1])]
        for (t0, a), (t1, b) in zip(l, l[1:]):
            if t <= t1: k = (t - t0) / (t1 - t0); k = k * k * (3 - 2 * k); return v3(*a) * (1 - k) + v3(*b) * k
        return v3(*l[0][1])
    def filme(t):         # derrière la caméra ; de temps en temps, un signe de la main au journaliste
        g = cle(t, [(0, (.17, 1.26, .40)), (.42, (.17, 1.26, .40)), (.50, (.34, 1.62, .30)), (.58, (.44, 1.66, .26)), (.66, (.32, 1.68, .32)), (.74, (.42, 1.62, .30)), (.84, (.17, 1.26, .40))])
        haut = max(0, min(1, (g[1] - 1.26) / .36)); q = 2.5 * S(t)
        return pose({"dos": (6 - 3 * haut, q, 0), "buste": (6 - 3 * haut, q + 5 * haut, 0), "cou": (4 - 6 * haut, 0, 0), "tete": (4 - 6 * haut + 2 * S(t, 2), 6 * haut, 0)}, (.01 * S(t), -.02, -.02), (0, 0, 0),
                    {"G": (tuple(g), (.9, -.9, -.2)), "D": ((-.17, 1.30 + .01 * S(t, 2), .40), (-.9, -.9, -.2))}, {"G": ((.13, CHEVILLE, .10), 0), "D": ((-.13, CHEVILLE, -.12), 0)}, paume={"G": (-15 - 45 * haut, 0, 20 * haut), "D": (-15, 0, 0)})
    def presente(t):      # le journaliste à l'antenne : il parle avec les mains et montre les images derrière lui
        g = cle(t, [(0, (.05, .83, .38)), (.10, (.29, .97, .36)), (.18, (.20, .90, .40)), (.26, (.09, .82, .37)), (.42, (.12, .84, .37)), (.50, (.56, 1.20, -.02)), (.58, (.60, 1.28, -.06)), (.64, (.55, 1.16, .0)), (.74, (.28, 1.00, .34)), (.82, (.18, .90, .40)), (.90, (.31, .98, .33))])
        d = cle(t, [(0, (-.05, .83, .38)), (.10, (-.29, .97, .36)), (.18, (-.20, .90, .40)), (.26, (-.24, 1.14, .30)), (.32, (-.16, .96, .42)), (.37, (-.23, 1.13, .31)), (.42, (-.13, .90, .41)), (.50, (-.09, .82, .37)), (.64, (-.09, .82, .37)), (.74, (-.28, 1.00, .34)), (.82, (-.18, .90, .40)), (.90, (-.31, .98, .33))])
        m = float(cle(t, [(0, (0, 0, 0)), (.42, (0, 0, 0)), (.50, (1, 0, 0)), (.64, (1, 0, 0)), (.72, (0, 0, 0))])[0])
        return pose({"dos": (3, 8 * m, 1.2 * S(t)), "buste": (2, 16 * m + 3 * S(t, 2), 0), "cou": (0, 24 * m, 0), "tete": (3 * S(t, 5) - 4 * m, 32 * m + 6 * S(t, 1, .2) * (1 - m), 2 * S(t, 3))}, (0, ASSISE, 0), (0, 0, 0),
                    {"G": (tuple(g), (.9, -.8, -.5)), "D": (tuple(d), (-.9, -.8, -.5))}, assis_pieds(), paume={"G": (-5, 0, 35), "D": (-10, 0, -35)})
    def ecoute(t):        # un invité qui écoute et approuve de la tête
        return pose({"dos": (4, 0, .8 * S(t)), "buste": (2, 5 * S(t), 0), "cou": (2, 10 * S(t), 0), "tete": (4 + 5 * max(0, S(t, 3)) * (t > .5), 12 * S(t), 0)}, (0, ASSISE, 0), (0, 0, 0),
                    {"G": ((.06, .83 + .01 * S(t, 2), .37), (.9, -.8, -.5)), "D": ((-.06, .83, .37), (-.9, -.8, -.5))}, assis_pieds(), paume={"G": (15, 0, 10), "D": (15, 0, -10)})
    def applaudit(t):
        e = .025 + .10 * abs(math.sin(2 * math.pi * t)); y = .98 + .01 * S(t)
        return pose({"dos": (3, 0, 1.5 * S(t)), "buste": (2, 0, 0), "cou": (-2, 0, 0), "tete": (-3 + 2 * S(t), 5 * S(t), 0)}, (0, ASSISE, 0), (0, 0, 0), {"G": ((e, y, .32), (.9, -.8, -.4)), "D": ((-e, y, .32), (-.9, -.8, -.4))}, assis_pieds(), paume={"G": (-20, 0, 60), "D": (-20, 0, -60)})
    def donne(t):         # le reporter tend ses feuilles à l'imprimeur
        k = .5 - .5 * math.cos(2 * math.pi * t); z = .30 + .17 * k; y = 1.08 - .02 * k
        return pose({"dos": (2 + 8 * k, 0, 0), "buste": (2 + 4 * k, 0, 0), "cou": (2, 0, 0), "tete": (3 + 5 * k, 4 * S(t), 0)}, (0, -.012, 0), (0, 0, 0), {"G": ((.155, y - .05, z - .04), (.8, -1, -.3)), "D": ((-.155, y - .05, z - .04), (-.8, -1, -.3))}, pdeb,
                    {"dossier": ("", np.eye(3), (0, y, z))}, {"G": (-10, 0, 0), "D": (-10, 0, 0)})
    def menage(t):
        z, x = .34 + .16 * S(t), .10 * S(t, 1, .25)
        bas_ = v3(x, 0, z + .22); haut_ = v3(-.02, 1.20, .20); ax = unit(haut_ - bas_)
        R = base(-ax, v3(0, 0, 1)); m1 = bas_ + ax * 1.22; m2 = bas_ + ax * .86
        return pose({"dos": (12 + 4 * S(t), 5 * S(t, 1, .25), 0), "buste": (8, 0, 0), "cou": (8, 0, 0), "tete": (8, 0, 0)}, (0, -.03, .01 * S(t)), (3, 0, 0),
                    {"G": (tuple(m1), (.9, -.6, -.4)), "D": (tuple(m2), (-.9, -.6, -.4))}, {"G": ((.12, CHEVILLE, .14), 0), "D": ((-.12, CHEVILLE, -.12), 0)}, {"balai": ("", R, tuple(bas_ + ax * 1.09))})
    def gorgee(t): return max(0, math.sin(math.pi * min(1, max(0, (t - .30) / .32)))) ** .6
    def boit(t):
        g = gorgee(t); m = v3(-.17, 1.10, .27) * (1 - g) + v3(-.06, 1.50, .17) * g
        return pose({"dos": (1 - 3 * g, 0, 0), "cou": (0, 6 * S(t) * (1 - g), 0), "tete": (-10 * g + 2 * S(t, 2) * (1 - g), 12 * S(t) * (1 - g), 0), "brasG": (3, 0, 7), "avantG": (-16, 0, 0)}, (.01 * S(t), -.012, 0), (0, 0, 0), {"D": (tuple(m), (-.9, -.9, -.3))}, pdeb,
                    {"tasse": ("", rot(-32 * g, 0, 0), tuple(m + v3(.055 - .02 * g, .035, .062)))}, {"D": (-25, 0, -20)})
    def boit_assis(t):
        g = gorgee(t); m = v3(-.17, .80, .33) * (1 - g) + v3(-.06, 1.045, .17) * g
        return pose({"dos": (-3 - 2 * g, 0, 0), "cou": (0, 8 * S(t) * (1 - g), 0), "tete": (-10 * g + 2 * S(t, 2) * (1 - g), 14 * S(t) * (1 - g), 0)}, (0, ASSISE, 0), (-3, 0, 0), {"D": (tuple(m), (-.9, -.9, -.3)), "G": ((.12, .635, .22), (.8, -.3, -.8))}, assis_pieds(),
                    {"tasse": ("", rot(-32 * g, 0, 0), tuple(m + v3(.055 - .02 * g, .035, .062)))}, {"D": (-25, 0, -20), "G": (18, 0, 0)})
    def console(t):
        o = max(0, S(t, 1, .7)) ** .5 if S(t, 1, .7) > 0 else 0
        d = v3(-.14 - .16 * S(t, 2), .815 + .012 * abs(S(t, 6)), .43) * (1 - o) + v3(-.115, 1.21, .05) * o
        return pose({"dos": (6, 5 * S(t), 0), "buste": (3, 4 * S(t), 0), "cou": (-4, 8 * S(t, 1, .2), 0), "tete": (-5, 14 * S(t, 1, .2), 0)}, (0, ASSISE, 0), (2, 0, 0),
                    {"G": ((.17 + .10 * S(t, 1, .3), .815 + .010 * abs(S(t, 5)), .43), (.9, -.8, -.5)), "D": (tuple(d), (-1, -.6, -.4))}, assis_pieds(), paume={"G": (22, 0, 0), "D": (10, 0, 0)})
    def lit(t):
        y = 1.12 + .006 * S(t, 2)
        return pose({"dos": (2, 0, 0), "buste": (2, 3 * S(t), 0), "cou": (8, 4 * S(t, 2), 0), "tete": (12, 5 * S(t, 2), 0)}, (.01 * S(t), -.012, 0), (0, 0, 0), {"G": ((.155, y - .05, .27), (.8, -1, -.3)), "D": ((-.155, y - .05, .27), (-.8, -1, -.3))}, pdeb,
                    {"dossier": ("", rot(-22, 0, 0), (0, y, .31))}, {"G": (-10, 0, 0), "D": (-10, 0, 0)})
    def micro(t):
        m = v3(-.10, 1.24 + .01 * S(t, 2), .25)
        return pose({"dos": (1, 0, S(t)), "buste": (0, 4 * S(t), 0), "tete": (3 * S(t, 3), 7 * S(t, 1, .2), 2 * S(t, 2)), "brasG": (4, 0, 9)}, (.012 * S(t), -.012, 0), (0, 0, 0), {"D": (tuple(m), (-.9, -.9, -.3)), "G": ((.22 + .04 * S(t, 2), 1.08 + .06 * S(t, 2, .3), .28), (.8, -1, -.5))}, pdeb,
                    {"micro": ("", rot(-20, 0, 0), tuple(m + v3(.05, .10, .05)))}, {"D": (-20, 0, 0), "G": (-15, 0, 40)})
    def charge(t):
        c = .5 - .5 * math.cos(2 * math.pi * t); y = .72 + .34 * c; z = .40 + .06 * c
        return pose({"dos": (24 * (1 - c) + 2, 0, 0), "buste": (12 * (1 - c), 0, 0), "cou": (6, 0, 0), "tete": (6, 10 * S(t), 0)}, (0, -.10 * (1 - c) - .012, -.03), (10 * (1 - c), 0, 0), {"G": ((.155, y - .02, z - .05), (.8, -.8, -.4)), "D": ((-.155, y - .02, z - .05), (-.8, -.8, -.4))},
                    {"G": ((.14, CHEVILLE, .08), 0), "D": ((-.14, CHEVILLE, -.08), 0)}, {"dossier": ("", np.eye(3), (0, y + .02, z))})
    def reporter(t):      # caméra à l'épaule
        a = 6 * S(t); p = lambda x, y, z: tuple(rot(0, a, 0) @ v3(x, y, z))
        return pose({"dos": (2, a * .5, 0), "buste": (0, a * .5, 0), "tete": (2, 0, -5)}, (0, -.015, 0), (0, 0, 0), {"D": (p(-.17, 1.44, .30), (-.9, -.8, -.2)), "G": (p(.0, 1.46, .36), (.9, -.8, -.1))}, {"G": ((.13, CHEVILLE, .10), 0), "D": ((-.13, CHEVILLE, -.10), 0)}, {"camera": ("", rot(0, a, 0), p(-.165, 1.61, .12))}, {"D": (-20, 0, 0), "G": (-20, 0, 0)})
    L = [("debout", debout, 24, 5.0), ("marche", marche, 24, 1.0), ("porte", lambda t: marche(t, True, .85), 24, 1.0), ("assis", assis, 20, 6.0), ("tape", tape, 48, 5.0), ("parle_assis", parle_assis, 48, 5.0), ("parle", parle, 48, 5.0),
         ("filme", filme, 72, 9.0), ("presente", presente, 120, 13.0), ("ecoute", ecoute, 40, 6.0), ("applaudit", applaudit, 12, .5), ("donne", donne, 32, 2.6), ("menage", menage, 20, 1.9), ("boit", boit, 40, 6.0), ("boit_assis", boit_assis, 40, 6.5), ("console", console, 48, 5.0), ("lit", lit, 24, 5.0), ("micro", micro, 48, 5.0), ("charge", charge, 28, 3.2), ("reporter", reporter, 24, 6.0)]
    return L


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


def ecrire():
    modeles = {}
    for femme, nom in ((False, "teteH"), (True, "teteF")):
        L = []; tete(L, femme); modeles[nom] = L
    for n, L in coiffures().items(): modeles["c_" + n] = L
    for n, L in habits().items(): modeles["h_" + n] = L
    for n, L in accessoires().items(): modeles["a_" + n] = L
    index = {"os": OS_, "modeles": {}, "clips": {}}
    corps = bytearray(); total = 0
    for nom, L in modeles.items():
        parts = []
        for P in L:
            if not P.f: continue
            p, n, f = P.fini()
            b = np.array([(x[0], x[1]) for x in P.b], np.float32); w = np.array([x[2] for x in P.b], np.float32); o = np.array(P.o, np.float32)
            parts.append([P.region, len(p), len(f) * 3, len(corps)]); total += len(f)
            corps += p.astype("<f4").tobytes() + n.astype("<f4").tobytes() + b.astype("<f4").tobytes() + np.stack([w, o], 1).astype("<f4").tobytes() + f[:, ::-1].astype("<i4").tobytes()
        index["modeles"][nom] = parts
    images = []
    for nom, f, k, duree in clips():
        index["clips"][nom] = [len(images), k, duree]
        images += [matrices(f(i / k)) for i in range(k)]
    index["foulee"] = [foulee(marche), foulee(lambda t: marche(t, True, .85))]
    tex = np.concatenate([m.reshape(1, -1, 4) for m in images]).astype("<f2")
    index["images"] = [tex.shape[1], tex.shape[0], len(corps)]
    corps += tex.tobytes()
    tete_ = json.dumps(index, separators=(",", ":")).encode(); tete_ += b" " * (-len(tete_) % 4)
    os.makedirs(os.path.dirname(SORTIE), exist_ok=True)
    import zlib; b = struct.pack("<I", len(tete_)) + tete_ + corps; open(SORTIE, "wb").write(struct.pack("<I", len(b)) + zlib.compress(b, 9))      # taille, puis données compressées
    print("modèles", len(modeles), "triangles", total, "images", len(images), "foulée", index["foulee"], "taille", os.path.getsize(SORTIE))
    return modeles


if __name__ == "__main__":
    ecrire()
