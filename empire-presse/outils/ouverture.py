"""L'écran d'ouverture : une journaliste, un caméraman, une salle de rédaction et le logo, modelés et rendus dans Blender.
   python outils/ouverture.py heros|fond|logo|journal sortie.png largeur echantillons
Tout est fait ici, sans image extérieure (police Lilita One, licence OFL)."""
import math, os, random, sys
import bpy, bmesh
from mathutils import Matrix, Vector, noise

ICI = os.path.dirname(os.path.abspath(__file__))
POLICE = os.path.join(ICI, "Lilita.ttf")


# ------------------------------------------------------------ outils
def lin(h):
    h = h.lstrip("#"); c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(((x + .055) / 1.055) ** 2.4 if x > .04045 else x / 12.92 for x in c) + (1,)


MATS = {}
def mat(nom, col, rug=.5, metal=0., sss=0., brille=0., coat=0.):
    if nom in MATS: return MATS[nom]
    m = bpy.data.materials.new(nom); m.use_nodes = True; p = m.node_tree.nodes["Principled BSDF"]
    p.inputs["Base Color"].default_value = lin(col); p.inputs["Roughness"].default_value = rug; p.inputs["Metallic"].default_value = metal
    if sss:
        p.inputs["Subsurface Weight"].default_value = sss; p.inputs["Subsurface Radius"].default_value = (.30, .12, .06); p.inputs["Subsurface Scale"].default_value = .25
    if coat: p.inputs["Coat Weight"].default_value = coat; p.inputs["Coat Roughness"].default_value = .12
    if brille: p.inputs["Emission Color"].default_value = lin(col); p.inputs["Emission Strength"].default_value = brille
    MATS[nom] = m; return m


PERE = [None]
def objet(nom, me, m, lisse=True, sub=0):
    o = bpy.data.objects.new(nom, me); bpy.context.scene.collection.objects.link(o)
    if m: me.materials.append(m)
    if lisse: me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    if sub: s = o.modifiers.new("s", "SUBSURF"); s.levels = s.render_levels = sub
    if PERE[0]: o.parent = PERE[0]
    return o


def groupe(x, y, z, rx=0, ry=0, rz=0, k=1, pere=None):
    e = bpy.data.objects.new("g", None); bpy.context.scene.collection.objects.link(e)
    e.location = (x, y, z); e.rotation_euler = [math.radians(a) for a in (rx, ry, rz)]; e.scale = (k, k, k); e.parent = pere
    PERE[0] = e; return e


def boule(p, r, m, rot=(0, 0, 0), forme=None, seg=48):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=seg * 2 // 3, radius=1)
    if forme:
        for v in bm.verts: v.co = Vector(forme(*v.co))
    me = bpy.data.meshes.new("b"); bm.to_mesh(me); bm.free(); o = objet("b", me, m)
    o.location = p; o.scale = r if isinstance(r, tuple) else (r, r, r); o.rotation_euler = [math.radians(a) for a in rot]; return o


def tube(pts, rayons, m, ferme=False, res=16, plat=1.0):
    """Tuyau souple qui passe par ces points, avec un rayon à chaque point."""
    c = bpy.data.curves.new("t", "CURVE"); c.dimensions = "3D"; c.bevel_depth = 1; c.bevel_resolution = 10; c.resolution_u = res; c.use_fill_caps = True
    s = c.splines.new("BEZIER"); s.bezier_points.add(len(pts) - 1); s.use_cyclic_u = ferme
    for b, p, r in zip(s.bezier_points, pts, rayons if hasattr(rayons, "__len__") else [rayons] * len(pts)):
        b.co = p; b.radius = r; b.handle_left_type = b.handle_right_type = "AUTO"
    o = bpy.data.objects.new("t", c); bpy.context.scene.collection.objects.link(o); c.materials.append(m); o.parent = PERE[0]
    o.scale = (1, plat, 1)
    return o


def capsule(a, b, ra, rb, m):
    a, b = Vector(a), Vector(b); d = (b - a).normalized()
    boule(a, ra, m, seg=24); boule(b, rb, m, seg=24)
    return tube([a, a.lerp(b, .5), b], [ra * .97, (ra + rb) / 2 * .985, rb * .97], m)


def boite(p, d, m, bis=.05, rot=(0, 0, 0), seg=4):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts: v.co = Vector((v.co.x * d[0], v.co.y * d[1], v.co.z * d[2]))
    if bis: bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(bis, min(d) * .45), segments=seg, profile=.6, affect="EDGES")
    me = bpy.data.meshes.new("c"); bm.to_mesh(me); bm.free(); o = objet("c", me, m, bis > 0)
    o.location = p; o.rotation_euler = [math.radians(a) for a in rot]; return o


def cylindre(p, r, h, m, rot=(0, 0, 0), r2=None, bis=.03):
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=64, radius1=r, radius2=r if r2 is None else r2, depth=h)
    if bis: bmesh.ops.bevel(bm, geom=[e for e in bm.edges if abs(e.verts[0].co.z - e.verts[1].co.z) < 1e-5], offset=bis, segments=4, affect="EDGES")
    me = bpy.data.meshes.new("y"); bm.to_mesh(me); bm.free(); o = objet("y", me, m)
    o.location = p; o.rotation_euler = [math.radians(a) for a in rot]
    o.modifiers.new("n", "WEIGHTED_NORMAL"); return o


def corps(profils, bandes, dos, mats, k=260, rayure=None):
    """Volume qui suit des ellipses empilées : (z, demi-largeur, demi-profondeur, avance).
    bandes : de l'avant vers le côté, (bord(z), relief, matière) ; les bords sont ainsi parfaitement nets."""
    def inter(z):
        for a, b in zip(profils, profils[1:]):
            if a[0] >= z >= b[0]:
                t = (a[0] - z) / (a[0] - b[0]); t = t * t * (3 - 2 * t); return [u + (v - u) * t for u, v in zip(a[1:], b[1:])]
        return profils[-1][1:]
    p = .86; bm = bmesh.new(); rg = []; cols = None
    for i in range(k + 1):
        z = profils[0][0] + (profils[-1][0] - profils[0][0]) * i / k; a, b, av = inter(z); demi = []; bord0 = 0.
        for n_, (bord, rel, m) in enumerate(bandes):
            fin = a if bord is None else min(max(bord(z), bord0 + .0012), a * .97)
            t0, t1 = math.acos((bord0 / a) ** (1 / p)), (0. if bord is None else math.acos((fin / a) ** (1 / p)))
            for q in range(17): demi.append((t0 + (t1 - t0) * q / 16, rel if not bord is None else rel * 1., m))
            bord0 = fin
        tour = [(math.pi - t, d, m) for t, d, m in demi[::-1]][:-1]          # le côté gauche, puis l'avant, puis le côté droit
        tour = [(-t, d, m) for t, d, m in tour] + [(-t, d, m) for t, d, m in demi] + [(math.pi * q / 40, 0., dos) for q in range(1, 40)]
        l = []
        for t, d, m in tour:
            cx, cy = math.cos(t), math.sin(t)
            l.append(bm.verts.new((a * math.copysign(abs(cx) ** p, cx) + cx * d, b * math.copysign(abs(cy) ** p, cy) + av + cy * d, z)))
        rg.append((z, l, [m for _, _, m in tour]))
    n = len(rg[0][1]); milieu = 17 * len(bandes) - 1
    for (z, a, ma), (_, b, _) in zip(rg, rg[1:]):
        for j in range(n):
            q = (j + 1) % n; f = bm.faces.new((a[j], b[j], b[q], a[q])); f.material_index = ma[j] if j < milieu else ma[q]
            if j >= n - 40: f.material_index = dos
            if rayure and rayure[0] < z < rayure[1] and f.material_index in rayure[2]: f.material_index = rayure[3]
    bm.faces.new(rg[0][1]); bm.normal_update()
    me = bpy.data.meshes.new("k"); bm.to_mesh(me); bm.free(); o = objet("k", me, None)
    for m in mats: me.materials.append(m)
    return o


# ------------------------------------------------------------ une tête de dessin animé
def tete(peau, levres, iris, femme, sourire, regard=(0, 0), sourcil=0.0, oeil=1.0):
    """Tête de rayon 1, tournée vers -y."""
    P = mat("peau" + peau, peau, .42, sss=.35, coat=.12); ombre = mat("ombre" + peau, sombre(peau, .55), .6)
    def crane(x, y, z):
        bas = max(0., min(1., (-z + .10) / 1.0)); bas = bas * bas * (3 - 2 * bas)
        x *= .95 * (1 - (.33 if femme else .19) * bas); y2 = y * (.94 - .05 * bas)
        if y < 0: y2 -= .06 * bas                       # menton un peu en avant
        joue = math.exp(-((abs(x) - .50) ** 2 + (z + .30) ** 2) / .05) * (1 if y < 0 else 0)
        y2 -= .07 * joue; x += math.copysign(.03 * joue, x)
        creux = math.exp(-((abs(x) - .33) ** 2 / .05 + (z - .10) ** 2 / .035)) * (1 if y < 0 else 0)
        y2 += .075 * creux                              # orbites
        return x, y2, z * (1.08 if z > 0 else 1.06)
    boule((0, 0, 0), 1, P, forme=crane, seg=128)
    # oreilles
    for s in (-1, 1):
        boule((s * .88, .06, -.05), (.10, .17, .25), P, (0, s * 12, s * -18)); boule((s * .935, .01, -.04), (.055, .09, .15), ombre, (0, s * 12, s * -18))
    # yeux : blanc, iris, pupille, reflet, paupière, cils
    B = mat("blanc", "ffffff", .12, coat=1.); N = mat("noir", "140c0a", .25, coat=.6)
    for s in (-1, 1):
        c = Vector((s * .335, -.70, .10)); r = .235
        boule(c, (r * .98, r * .72, r * 1.12 * oeil), B)
        d = Vector((regard[0], -1, regard[1])).normalized(); q = c + Vector((d.x * r * .78, d.y * r * .56, d.z * r * .86))
        a = (math.degrees(math.atan2(d.z, 1)), 0, math.degrees(math.atan2(d.x, 1)))
        boule(q, (.128, .045, .135), mat("iris" + iris, iris, .2, coat=1.), a); boule(q + Vector((0, -.032, 0)), (.070, .02, .074), N, a)
        boule(q + Vector((-.045, -.055, .055)), (.032, .012, .034), mat("reflet", "ffffff", .2, brille=2.5))
        # paupière du haut : une demi-coque qui descend un peu sur l'oeil
        def paup(x, y, z, k=.44 if femme else .42): return x, y, max(z, k + .10 * abs(x))
        boule(c + Vector((0, .010, .0)), (r * 1.13, r * .92, r * 1.25 * oeil), P, (0, s * (4 if femme else 0), 0), paup, 64)
        if femme:
            tube([c + Vector((s * -.215, -.105, .075)), c + Vector((s * -.10, -.195, .155)), c + Vector((s * .06, -.200, .165)), c + Vector((s * .20, -.125, .105)), c + Vector((s * .325, -.045, .165))], [.012, .026, .030, .028, .006], N)
            tube([c + Vector((s * -.14, -.13, .27)), c + Vector((s * .05, -.175, .31)), c + Vector((s * .23, -.08, .235))], [.006, .016, .006], ombre)
        # sourcils
        h = .46 + (.03 if femme else 0)
        e = .034 if femme else .060
        tube([(s * .14, -.945, h + .02 - sourcil), (s * .36, -.925, h + .115), (s * .62, -.74, h + .03 + sourcil * .5)], [e * 1.15, e * 1.25, e * .35], mat("poil", "1a0f0b", .6), plat=1)
    # nez
    boule((0, -.985, -.155), (.120, .130, .100), P); boule((0, -.90, .03), (.066, .115, .22), P, (-14, 0, 0))
    for s in (-1, 1): boule((s * .098, -.935, -.170), (.072, .085, .066), P); boule((s * .062, -1.005, -.225), (.034, .034, .016), ombre)
    # bouche
    L = mat("levres" + levres, levres, .30, coat=.5); F = mat("fond_bouche", "5a1018", .6); D = mat("dents", "fffaf0", .2, coat=.6)
    lg, ouv = (.35, sourire)
    zb = -.50
    def surface(x, z): return -(.905 - .42 * x * x - .05 * abs(z - zb))
    haut = [(-lg, zb + .075), (-lg * .5, zb + .035), (0, zb + .012), (lg * .5, zb + .035), (lg, zb + .075)]
    bas = [(-lg, zb + .075), (-lg * .62, zb - ouv * .62), (0, zb - ouv), (lg * .62, zb - ouv * .62), (lg, zb + .075)]
    def plaque(top, bot, m, av, n=40):
        def lisse(l, t):
            i = min(int(t * 4), 3); f = t * 4 - i; p = [l[max(i - 1, 0)], l[i], l[i + 1], l[min(i + 2, 4)]]
            return tuple(.5 * (2 * p[1][k] + (p[2][k] - p[0][k]) * f + (2 * p[0][k] - 5 * p[1][k] + 4 * p[2][k] - p[3][k]) * f * f + (3 * p[1][k] - p[0][k] - 3 * p[2][k] + p[3][k]) * f ** 3) for k in (0, 1))
        bm = bmesh.new(); g = []
        for i in range(n + 1):
            a, b = lisse(top, i / n), lisse(bot, i / n); g.append([bm.verts.new((a[0] + (b[0] - a[0]) * j / 8, surface(a[0] + (b[0] - a[0]) * j / 8, a[1] + (b[1] - a[1]) * j / 8) - av, a[1] + (b[1] - a[1]) * j / 8)) for j in range(9)])
        for a, b in zip(g, g[1:]):
            for j in range(8): bm.faces.new((a[j], b[j], b[j + 1], a[j + 1]))
        me = bpy.data.meshes.new("p"); bm.to_mesh(me); bm.free(); return objet("p", me, m)
    plaque(haut, bas, F, .030)
    plaque(haut, [(x, max(z - (.115 if abs(x) < .3 else .0) * (1 - (x / lg) ** 2 * .6), zz)) for (x, z), (_, zz) in zip(haut, bas)], D, .040)
    if ouv > .16: boule((0, surface(0, zb - ouv) + .012, zb - ouv + .055), (.15, .05, .06), mat("langue", "c8454d", .4))
    e = .036 if femme else .022
    tube([(x, surface(x, z) - .035, z + .008) for x, z in haut], [e * .35, e, e * 1.12, e, e * .35], L)
    tube([(x, surface(x, z) - .035, z - .004) for x, z in bas], [e * .35, e * 1.05, e * 1.35, e * 1.05, e * .35], L)
    for s in (-1, 1): tube([(s * .40, -.80, zb + .19), (s * .445, -.765, zb + .10), (s * .43, -.755, zb + .0)], [.004, .013, .004], ombre)
    return P


def sombre(h, k):
    return "%02x%02x%02x" % tuple(int(int(h[i:i + 2], 16) * k) for i in (0, 2, 4))


def boucles(p, r, m, forme=None, force=.10, taille=5.5, graine=0):
    """Cheveux crépus : une boule couverte de petites boucles."""
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=6, radius=1)
    for v in bm.verts:
        n = v.co.normalized(); d, _ = noise.voronoi(n * taille + Vector((graine, 0, 0)))
        h = 1 - min(d[0] * 1.35, 1); v.co = n * (1 + force * (h - .35) + .03 * noise.noise(n * 2 + Vector((graine, 3, 0))))
        if forme: v.co = Vector(forme(*v.co))
    me = bpy.data.meshes.new("h"); bm.to_mesh(me); bm.free(); o = objet("h", me, m); o.location = p; o.scale = r; return o


def sans_sss(P):
    """La même peau, sans lumière diffuse dessous : les formes qui se croisent (doigts, coudes) restent propres."""
    n = P.name + "_nette"
    if n in MATS: return MATS[n]
    m = P.copy(); m.name = n; m.node_tree.nodes["Principled BSDF"].inputs["Subsurface Weight"].default_value = 0; MATS[n] = m; return m


def main(m, P, cote=1, poing=True):
    """Main de dessin animé dans le repère du groupe : paume à l'origine, doigts vers +z, serrés autour d'un objet placé en -y."""
    if m == P: m = P = sans_sss(P)
    else: P = sans_sss(P)
    boule((0, 0, 0), (.27, .15, .30), P)
    for i, x in enumerate((-.19, -.065, .065, .185)):
        l = (.25, .30, .29, .23)[i]
        if poing:
            capsule((x, -.02, .22), (x * 1.02, -.13, .22 + l * .55), .078, .074, P); capsule((x * 1.02, -.13, .22 + l * .55), (x, -.30, .22 + l * .42), .074, .068, P)
            boule((x, -.352, .22 + l * .40), (.050, .022, .052), m)
        else:
            capsule((x, 0, .20), (x * 1.12, -.10, .24 + l * .7), .080, .072, P); capsule((x * 1.12, -.10, .24 + l * .7), (x * 1.16, -.09, .26 + l * 1.5), .072, .062, P)
            if m != P: boule((x * 1.16, -.145, .27 + l * 1.5), (.042, .022, .058), m)
    capsule((-cote * .22, -.03, -.06), (-cote * .36, -.16, .12), .092, .082, P); capsule((-cote * .36, -.16, .12), (-cote * .30, -.28, .26), .082, .070, P)


# ------------------------------------------------------------ les deux héros
def journaliste():
    bleu = mat("veste", "1d4fd8", .62); fonce = mat("revers", "163ca8", .6); blanc = mat("chemise", "f7f7fb", .6); orange = mat("bandeau", "ff8a1f", .55); dor = mat("or", "f6b53c", .22, 1.)
    T = groupe(0, -.02, .02, 4, 7, 16, 1.16, pere=BASE[0])
    P = tete("b06a42", "c4252f", "4a2414", True, .30, (.10, .02), -.01)
    noir = mat("cheveux", "1b1110", .55, coat=.15)
    def cap(x, y, z):      # la racine des cheveux : dégage le front et le visage
        f = max(0, -y); return x * (1 - .02 * f), y * (1 - .10 * f), z
    o = boucles((0, .16, .16), (.985, .98, 1.08), noir, cap, .045, 11, 2)
    # on retire ce qui couvre le visage
    bm = bmesh.new(); bm.from_mesh(o.data)
    def visage(v):
        x, y, z = v.co.x * .985, v.co.y * .98 + .16, v.co.z * 1.08 + .16
        return y < .10 and z < .74 - .55 * x * x - max(0, y + .2) * .3 or z < -.35 and y < .35
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if visage(v)], context="VERTS"); bm.to_mesh(o.data); bm.free()
    # bandeau en pagne, puis deux gros chignons bouclés
    tube([(math.sin(a) * .845, -math.cos(a) * .86 + .13, .70 + .10 * math.cos(a)) for a in [i * math.pi / 8 for i in range(16)]], .115, orange, True)
    boucles((-.52, .20, 1.28), (.60, .60, .58), noir, None, .10, 6.5, 5); boucles((.58, .24, 1.26), (.58, .60, .56), noir, None, .10, 6.5, 9)
    boule((.10, -.80, .98), (.16, .10, .13), orange); 
    for s in (-1, 1): boule((.10 + s * .23, -.76, 1.05 + .03 * s), (.20, .07, .13), orange, (0, s * 24, 0))
    for s in (-1, 1): tube([(s * .955 + math.sin(a) * .05, .0 - .02, -.43 + math.cos(a) * .15) for a in [i * math.pi / 4 for i in range(8)]], .026, dor, True); boule((s * .95, -.01, -.27), .04, dor)
    # le corps
    groupe(0, 0, 0, 0, 0, 10, pere=BASE[0])
    tube([(0, .02, -.70), (0, .06, -1.15), (0, .05, -1.75)], [.36, .335, .44], P)
    prof = [(-1.52, .44, .36, .06), (-1.72, .92, .48, .06), (-1.98, 1.30, .60, .04), (-2.45, 1.36, .74, .0), (-3.3, 1.16, .72, .0), (-4.1, .98, .62, .02), (-5.0, 1.18, .74, .04), (-6.4, 1.42, .86, .06)]
    zv = -3.55
    def ouvre(z): return max(0., .60 * (z - zv) / (-1.62 - zv)) if z > zv else 0.
    corps(prof, [(lambda z: .36 * (z + 2.25) / .62, -.09, 3), (ouvre, -.07, 2), (lambda z: ouvre(z) + (.29 if z > zv else 0), .05, 1), (None, 0., 0)], 0, (bleu, fonce, blanc, P), 420)
    for s in (-1, 1): tube([(s * .05, -.62, -2.30), (s * .22, -.60, -1.98), (s * .44, -.36, -1.62), (s * .42, .1, -1.46)], [.03, .085, .10, .08], blanc, plat=1)      # col
    for z in (-3.75, -4.25): boule((.03, -.70, z), (.075, .04, .075), dor)
    boule((-.62, -.735, -2.62), (.13, .035, .13), dor); boule((-.62, -.77, -2.62), (.085, .02, .085), mat("broche", "e0332f", .3, coat=1.))
    tube([(-.32, -.30, -1.52), (-.26, -.52, -1.85), (0, -.62, -2.02), (.26, -.52, -1.85), (.32, -.30, -1.52)], .018, dor); boule((0, -.655, -2.07), .06, dor)
    # bras gauche (à droite de l'image) levé, avec le journal
    ep = Vector((1.18, .0, -2.02)); co = Vector((2.08, -.55, -2.30)); po = Vector((2.30, -1.25, -.95))
    tube([ep, ep.lerp(co, .5) + Vector((.05, 0, .05)), co, co.lerp(po, .5), po], [.42, .37, .34, .29, .25], bleu); boule(ep, .44, bleu); boule(co, .33, bleu)
    d = (po - co).normalized(); tube([po - d * .02, po + d * .06, po + d * .14], [.225, .235, .225], blanc)
    m0 = groupe(0, 0, 0, pere=BASE[0]); m0.matrix_local = Matrix.Translation(po + d * .42) @ Matrix.Rotation(math.radians(-14), 4, "X") @ Matrix.Rotation(math.radians(12), 4, "Z") @ Matrix.Scale(1.22, 4)
    main(mat("vernis", "e0332f", .2, coat=1.), P, 1, False)
    journal_papier(m0)
    # bras droit : poing sur la hanche
    groupe(0, 0, 0, pere=BASE[0])
    ep = Vector((-1.15, .05, -2.05)); co = Vector((-2.02, .25, -3.45)); po = Vector((-1.25, -.35, -4.20))
    tube([ep, ep.lerp(co, .5) + Vector((-.10, 0, .05)), co, co.lerp(po, .5), po], [.42, .37, .33, .28, .24], bleu); boule(ep, .43, bleu); boule(co, .325, bleu)


def journal_papier(pere):
    """Le journal plié, tenu bien haut, la une face à nous."""
    PERE[0] = pere
    img = bpy.data.images.load(UNE); m = bpy.data.materials.new("une"); m.use_nodes = True; n = m.node_tree
    t = n.nodes.new("ShaderNodeTexImage"); t.image = img; p = n.nodes["Principled BSDF"]; n.links.new(t.outputs[0], p.inputs["Base Color"]); p.inputs["Roughness"].default_value = .8
    p.inputs["Emission Strength"].default_value = .10; n.links.new(t.outputs[0], p.inputs["Emission Color"])
    L, H = 2.02, 2.58
    bm = bmesh.new(); uv = bm.loops.layers.uv.new(); g = []
    for i in range(41):
        l = []
        for j in range(41):
            u, w = i / 40, j / 40; x = (u - .5) * L; z = w * H + .10
            y = .04 - .20 * math.sin(math.pi * u) * w * w + .10 * w + .05 * math.sin(u * 7 + w * 3) * w + (.10 * (u - .5) ** 2)
            l.append((bm.verts.new((x, y, z)), (u, w)))
        g.append(l)
    for a, b in zip(g, g[1:]):
        for j in range(40):
            q = (a[j], b[j], b[j + 1], a[j + 1]); f = bm.faces.new([v[0] for v in q])
            for lo, v in zip(f.loops, q): lo[uv].uv = v[1]
    me = bpy.data.meshes.new("une"); bm.to_mesh(me); bm.free()
    for k in range(3):
        o = objet("une", me.copy(), m if k == 0 else mat("papier", "efe9da", .85)); o.location = (.03 * k, .10 * k + .002, -.03 * k); o.rotation_euler = (0, math.radians(-7 + 1.6 * k), math.radians(-6))
        if k == 2: s = o.modifiers.new("e", "SOLIDIFY"); s.thickness = .05; s.offset = 1


def cameraman():
    orange = mat("gilet", "ff7a1a", .6); bande = mat("bande", "fff2c4", .4); marine = mat("tshirt", "22366e", .7); P2 = "7d472c"
    B = groupe(3.62, 1.75, -1.42, 0, 0, -10, pere=BASE[0]); B.scale = (-.98, .98, .98)
    T = groupe(0, 0, .04, 2, 5, 4, 1.14, pere=B)
    P = tete(P2, "7a3a30", "2a160e", False, .22, (.16, .03), .0)
    # casquette à l'envers, cheveux courts, bouc
    noir = mat("cheveux", "1b1110", .55, coat=.15)
    boucles((0, .10, .02), (.935, .95, 1.02), noir, lambda x, y, z: (x, y if y > -.35 else -.35 + (y + .35) * .1, max(z, -.25)), .02, 22, 1)
    cap = mat("casquette", "1f4bc4", .65)
    boule((0, .03, .50), (.965, 1.01, .74), cap, (6, 0, 0), lambda x, y, z: (x, y, max(z, .02)), 96); tube([(math.sin(a) * .955, -math.cos(a) * .99 + .03, .55 + .07 * math.cos(a)) for a in [i * math.pi / 8 for i in range(16)]], .05, mat("casquette2", "ffa31a", .6), True)
    boule((0, .03, 1.23), .07, cap); boule((0, -.945, .72), (.20, .05, .14), mat("casquette2", "ffa31a", .6), (18, 0, 0))
    tube([(-.30, -.66, -.84), (-.13, -.80, -.95), (.13, -.80, -.95), (.30, -.66, -.84)], [.04, .10, .10, .04], noir)
    # casque audio
    gris = mat("casque", "2a2f3d", .35, coat=.5)
    tube([(-.98, .05, .0), (-.98, .08, .7), (0, .10, 1.31), (.98, .08, .7), (.98, .05, .0)], .055, gris)
    for s in (-1, 1): cylindre((s * 1.0, .03, -.05), .27, .20, gris, (0, 90, 0), bis=.06); cylindre((s * 1.12, .03, -.05), .15, .06, mat("casquette2", "ffa31a", .6), (0, 90, 0))
    # corps, gilet
    groupe(0, 0, 0, pere=B)
    tube([(0, .05, -.75), (0, .08, -1.2), (0, .08, -1.8)], [.46, .45, .56], P)
    prof = [(-1.45, .54, .46, .08), (-1.68, 1.10, .58, .08), (-1.98, 1.52, .72, .05), (-2.6, 1.52, .84, .0), (-3.6, 1.34, .82, .0), (-4.8, 1.30, .80, .0), (-6.4, 1.36, .84, .0)]
    corps(prof, [(lambda z: .34 * min(1, (-1.4 - z) / .9) + .10, 0., 1), (lambda z: .74, .055, 0), (lambda z: .92, .06, 2 if False else 2), (None, .055, 0)], 0, (orange, marine, bande), 360, (-3.16, -2.94, (0, 2), 2))
    # la caméra, sur l'épaule
    C = groupe(-.96, -.55, -1.02, 0, 3, 8, 1.0, pere=B)
    corps_c = mat("camera", "2b3040", .38, coat=.4); gris2 = mat("camera2", "4b5268", .4, coat=.3); verre = mat("verre", "0b1640", .05, coat=1.)
    boite((0, .10, 0), (.86, 1.9, .92), corps_c, .12); boite((0, .15, .56), (.46, 1.0, .16), gris2, .06); tube([(0, -.45, .58), (0, -.35, .92), (0, .55, .92), (0, .70, .58)], .07, corps_c)
    cylindre((0, -1.05, 0), .40, .45, gris2, (90, 0, 0)); cylindre((0, -1.42, 0), .47, .40, corps_c, (90, 0, 0), bis=.05); cylindre((0, -1.58, 0), .50, .12, mat("bague", "ff7a1a", .35, coat=.6), (90, 0, 0))
    boule((0, -1.55, 0), (.40, .16, .40), verre); boule((-.13, -1.71, .15), (.07, .02, .05), mat("reflet", "ffffff", .2, brille=2.5), (0, 30, 0)); boule((.12, -1.70, -.13), (.035, .015, .03), mat("reflet2", "9ec4ff", .2, brille=1.2))
    boule((.31, -.87, .33), (.06, .05, .06), mat("rec", "ff2a2a", .3, brille=6.)); boite((-.44, .1, .05), (.05, .9, .30), mat("bande_c", "1f4bc4", .5), .02)
    boite((0, -.55, 1.03), (.36, .30, .24), gris2, .05); boite((0, -.71, 1.03), (.28, .03, .17), mat("torche", "fff6d8", .3, brille=5.), .01)
    # bras qui tient l'objectif, bras qui soutient
    PERE[0] = B
    ep = Vector((-1.38, .05, -2.05)); co = Vector((-1.95, -.75, -2.95)); po = Vector((-1.28, -1.75, -2.02))
    tube([ep, ep.lerp(co, .5), co], [.44, .37, .31], marine); boule(ep, .46, orange); tube([co, co.lerp(po, .5), po], [.27, .235, .185], sans_sss(P)); boule(co, .30, sans_sss(P))
    m0 = groupe(0, 0, 0, pere=B); m0.matrix_local = Matrix.Translation(po + Vector((.06, -.05, .20))) @ Matrix.Rotation(math.radians(20), 4, "Y") @ Matrix.Rotation(math.radians(150), 4, "Z") @ Matrix.Scale(1.15, 4)
    main(P, P, -1); PERE[0] = B
    ep = Vector((1.38, .05, -2.05)); co = Vector((1.92, -.35, -3.3)); po = Vector((1.05, -.95, -3.95))
    tube([ep, ep.lerp(co, .5), co], [.44, .37, .31], marine); boule(ep, .46, orange); tube([co, co.lerp(po, .5), po], [.27, .235, .19], sans_sss(P)); boule(co, .30, sans_sss(P))


BASE = [None]
UNE = ""


# ------------------------------------------------------------ la salle de rédaction, dans la profondeur
def salle():
    al = random.Random(4); mur = mat("mur", "3a56b8", .8); sol = mat("sol", "2a2350", .35)
    boite((0, 14, 0), (40, .4, 26), mur, 0); boite((0, 4, -8.2), (40, 30, .4), sol, 0)
    teintes = ["2f7bff", "ff9a3c", "35a7d6", "2350c8", "4b7bff", "ffb84f", "1f4bc4"]
    for i in range(-4, 5):                      # le mur d'écrans
        for j in range(0, 4):
            x, z = i * 2.55, -2.2 + j * 1.75; k = al.choice(teintes)
            boite((x, 13.6, z), (2.38, .2, 1.58), mat("cadre", "0b1230", .4), .05)
            boite((x, 13.45, z), (2.18, .05, 1.38), mat("ec" + k, k, .5, brille=.75), 0)
            for q in range(3): boite((x + al.uniform(-.6, .6), 13.40, z - .45 + q * .38), (al.uniform(.5, 1.3), .03, .14), mat("trait", "f6f8ff", .5, brille=1.6), 0)
    for i in range(-3, 4):                      # les bureaux
        x, y = i * 3.2, 9.4 + (i % 2) * 1.6
        boite((x, y, -5.3), (2.5, 1.2, .16), mat("bureau", "c98a4e", .5), .04); boite((x, y + .2, -6.8), (2.2, .9, 2.8), mat("caisson", "3b4a86", .6), .05)
        boite((x, y, -4.55), (1.2, .1, .85), mat("cadre", "0b1230", .4), .04); boite((x, y - .06, -4.55), (1.08, .02, .72), mat("ec2f7bff", "2f7bff", .5, brille=1.15), 0)
        cylindre((x + .8, y, -4.85), .20, .9, mat("lampe", "ffb14a", .5, brille=2.2), r2=.12)
    for i in range(-3, 4):                      # les suspensions
        cylindre((i * 3.0, 9, 6.6), .75, .5, mat("suspension", "f6b53c", .35, 1.), r2=.18); boule((i * 3.0, 9, 6.35), .38, mat("ampoule", "ffdf9a", .4, brille=9.))
        tube([(i * 3.0, 9, 6.8), (i * 3.0, 9, 10)], .03, mat("cadre", "0b1230", .4))
    for i in range(60):                         # des feuilles qui volent
        o = boite((al.uniform(-7, 7), al.uniform(3, 10), al.uniform(-6, 7)), (.42, .012, .56), mat("feuille", "f4efe2", .8), 0, (al.uniform(-70, 70), al.uniform(-70, 70), al.uniform(0, 180)))


# ------------------------------------------------------------ le logo
def lettres(t, h, ep, bis, m, m2, z, y=0, arc=0.0, serre=1.0, bord=0.0):
    """Texte en relief. arc : rayon de la courbe (0 : droit)."""
    f = bpy.data.fonts.load(POLICE, check_existing=True); l = []; x = 0
    for ch in t:
        c = bpy.data.curves.new("l", "FONT"); c.body = ch; c.font = f; c.size = h; c.extrude = ep; c.bevel_depth = bis; c.bevel_resolution = 4; c.resolution_u = 24; c.offset = bord
        o = bpy.data.objects.new("l", c); bpy.context.scene.collection.objects.link(o); o.parent = PERE[0]; c.materials.append(m)
        bpy.context.view_layer.update(); w = o.dimensions.x
        a = bpy.data.curves.new("a", "FONT"); a.body = ch + ch; a.font = f; a.size = h; ob = bpy.data.objects.new("a", a); bpy.context.scene.collection.objects.link(ob); bpy.context.view_layer.update(); av = ob.dimensions.x - (w - 2 * bis - 2 * bord); bpy.data.objects.remove(ob)
        l.append((o, x, av)); x += av * serre
    for o, dx, av in l:
        u = dx + av / 2 - x / 2
        if arc:
            a = u / arc; o.matrix_local = Matrix.Translation((math.sin(a) * arc, y, z + (math.cos(a) - 1) * arc)) @ Matrix.Rotation(a, 4, "Y") @ Matrix.Translation((-av / 2, 0, 0)) @ Matrix.Rotation(math.pi / 2, 4, "X")
        else: o.matrix_local = Matrix.Translation((u - av / 2, y, z)) @ Matrix.Rotation(math.pi / 2, 4, "X")
    return x


def logo():
    groupe(0, 0, 0, -9, 0, 0)
    dor = mat("dor", "ffb52e", .20, 1.); dor2 = mat("dor2", "ffd873", .14, 1.); nuit = mat("nuit", "0e1c4d", .45, coat=.5); fond = mat("fond", "173a9e", .5, coat=.4)
    # l'emblème : un anneau d'or, le globe, le micro de la presse
    tube([(math.sin(a) * 2.28, .55, math.cos(a) * 2.28 + 1.0) for a in [i * math.pi / 16 for i in range(32)]], .27, dor, True, 24)
    tube([(math.sin(a) * 1.92, .50, math.cos(a) * 1.92 + 1.0) for a in [i * math.pi / 16 for i in range(32)]], .055, dor2, True, 24)
    cylindre((0, .75, 1.0), 2.15, .3, fond, (90, 0, 0), bis=.05)
    for k in (-1.05, 0, 1.05):       # parallèles et méridiens
        r = math.sqrt(max(0, 1.86 ** 2 - k * k)); tube([(-r, .56, 1.0 + k), (0, .50, 1.0 + k), (r, .56, 1.0 + k)], .035, dor)
    for k in (.0, .95): 
        for s in ((1,) if k == 0 else (-1, 1)): tube([(0, .54, 2.84), (s * k * .75, .50, 2.2), (s * k * 1.05, .48, 1.0), (s * k * .75, .50, -.2), (0, .54, -.84)], .035, dor)
    PERE[0] = groupe(0, .05, 1.98, 0, 0, 0, 1.0, PERE[0])
    boule((0, 0, .30), (.52, .46, .60), dor2)
    for z in (.02, .20, .38, .56): tube([(math.sin(a) * .535 * math.sqrt(max(.05, 1 - ((z - .30) / .62) ** 2)), -math.cos(a) * .475 * math.sqrt(max(.05, 1 - ((z - .30) / .62) ** 2)), z) for a in [i * math.pi / 6 for i in range(12)]], .022, nuit, True)
    tube([(0, -.38, .85), (0, -.47, .55), (0, -.48, .3), (0, -.45, .02)], .022, nuit)
    cylindre((0, 0, -.28), .56, .22, dor, bis=.06); cylindre((0, 0, -.95), .30, 1.2, nuit, r2=.40)
    groupe(0, 0, 0, -9, 0, 0)
    acier = mat("acier", "f3f7ff", .16, .55, coat=.8); orange = mat("orange", "ffa31a", .24, .35, coat=.8)
    for (t, h, m, z, arc, y) in [("EMPIRE", 2.55, acier, -1.02, 0, -.55), ("PRESSE", 2.05, orange, -2.75, 0, -.75)]:
        lettres(t, h, .16, .05, m, None, z, y, arc, 1.03)
        lettres(t, h, .30, .06, nuit, None, z, y + .30, arc, 1.03, .10)


# ------------------------------------------------------------ l'écran « Heureux de vous revoir » : les objets posés sur le journal
def nature():
    """Un micro de reporter, des journaux, des billets et des pièces, vus d'en haut."""
    al = random.Random(7); marine = mat("nuit", "12235c", .42, coat=.5); orange = mat("orange", "ff9a1f", .35, coat=.6); blanc = mat("blanc", "f7f9ff", .4, coat=.4); noir = mat("noir", "1b2030", .38, coat=.5); dor = mat("dor", "f5a823", .5, .35); dor2 = mat("dor2", "ffcf5a", .55, .25); mousse = mat("mousse", "2a3a70", .95)
    # la pile de journaux
    img = bpy.data.images.load(UNE); m = bpy.data.materials.new("une"); m.use_nodes = True; n = m.node_tree; t = n.nodes.new("ShaderNodeTexImage"); t.image = img; p = n.nodes["Principled BSDF"]; n.links.new(t.outputs[0], p.inputs["Base Color"]); p.inputs["Roughness"].default_value = .85
    for k in range(4):
        G = groupe(1.75 + .05 * k, .35, .07 + .13 * k, 0, 0, -16 + (k * 37 % 11) - 5)
        boite((0, 0, 0), (3.5, 4.5, .11), mat("papier", "e9e3d4", .9), .03)
        bm = bmesh.new(); uv = bm.loops.layers.uv.new(); f = bm.faces.new([bm.verts.new(c) for c in ((-1.72, -2.22, .062), (1.72, -2.22, .062), (1.72, 2.22, .062), (-1.72, 2.22, .062))])
        for lo, c in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))): lo[uv].uv = c
        me = bpy.data.meshes.new("u"); bm.to_mesh(me); bm.free(); objet("u", me, m, False)
    # les billets
    vert = mat("billet", "57b36c", .7); vert2 = mat("billet2", "2f8a4b", .7); clair = mat("billet3", "d9f2dd", .7)
    for k in range(5):
        groupe(-2.15 + .07 * k, -1.35 + .05 * k, .04 + .075 * k, 0, 0, 24 - 7 * k); boite((0, 0, 0), (2.7, 1.32, .055), clair, .02); boite((0, 0, .012), (2.48, 1.10, .05), vert, .02); cylindre((0, 0, .035), .36, .02, vert2, bis=.005)
        for a in (-1, 1): cylindre((a * .98, .32, .035), .11, .02, clair, bis=.004); cylindre((a * .98, -.32, .035), .11, .02, clair, bis=.004)
    # les pièces
    for i, (x, y, h) in enumerate(((-3.75, -.35, 3), (-3.15, .25, 2), (-.62, -2.25, 2), (-3.95, -1.75, 1), (.35, -2.75, 1), (-2.75, .95, 1))):
        for k in range(h):
            groupe(x + .04 * math.sin(k * 2), y + .04 * math.cos(k * 3), .08 + .15 * k); cylindre((0, 0, 0), .37, .13, dor, bis=.03); cylindre((0, 0, .066), .28, .02, dor2, bis=.01)
    # le micro, posé par-dessus
    PERE[0] = None; M = groupe(-.55, .25, .95, 0, 66, 37); M.scale = (1.12,) * 3
    tube([(0, 0, -2.5), (0, 0, -1.2), (0, 0, .1)], [.27, .33, .37], noir); cylindre((0, 0, -2.52), .29, .22, marine, bis=.05); cylindre((0, 0, -1.0), .345, .08, dor, bis=.02)
    boite((0, 0, .62), (1.08, 1.08, 1.02), orange, .10); boite((0, 0, .62), (1.10, 1.10, .02), orange, .01)
    boule((0, 0, 1.78), (.66, .66, .76), mousse)
    boucles((0, 0, 1.78), (.67, .67, .77), mousse, None, .018, 26, 3)
    for rot, pos in (((90, 0, 0), (0, -.553, .62)), ((90, 0, 90), (.553, 0, .62)), ((90, 0, -90), (-.553, 0, .62))):
        e = bpy.data.objects.new("e", None); bpy.context.scene.collection.objects.link(e); e.parent = M; e.location = pos; e.rotation_euler = [math.radians(a) for a in rot]
        c = bpy.data.curves.new("ep", "FONT"); c.body = "EP"; c.font = bpy.data.fonts.load(POLICE, check_existing=True); c.size = .74; c.align_x = "CENTER"; c.align_y = "CENTER"; c.extrude = .012; o = bpy.data.objects.new("ep", c); bpy.context.scene.collection.objects.link(o); o.parent = e; c.materials.append(blanc)
    # l'ombre douce, gardée dans la transparence
    PERE[0] = None; bpy.ops.mesh.primitive_plane_add(size=40, location=(0, 0, 0)); bpy.context.object.is_shadow_catcher = True


# ------------------------------------------------------------ la une du journal (image à plat)
def une(sortie):
    """Dessinée avec Pillow, hors de Blender : python3 outils/ouverture.py journal sortie.png"""
    from PIL import Image, ImageDraw, ImageFont
    L, H = 1024, 1312; i = Image.new("RGB", (L, H), "#fbf6e8"); d = ImageDraw.Draw(i); f = lambda n: ImageFont.truetype(POLICE, n)
    def centre(t, y, n, c): w = d.textlength(t, font=f(n)); d.text(((L - w) / 2, y), t, font=f(n), fill=c)
    d.rectangle((40, 40, L - 40, 60), fill="#1d2d5c"); centre("EMPIRE PRESSE", 70, 142, "#16244d"); d.rectangle((40, 232, L - 40, 240), fill="#1d2d5c")
    centre("ÉDITION SPÉCIALE", 252, 54, "#d8332c"); d.rectangle((40, 322, L - 40, 328), fill="#1d2d5c")
    centre("À LA UNE : TA CHAÎNE", 344, 88, "#16244d"); centre("OUVRE SES PORTES !", 436, 96, "#16244d")
    x0, y0, x1, y1 = 60, 562, 640, 960        # la photo : le studio
    for y in range(y0, y1): t = (y - y0) / (y1 - y0); d.line((x0, y, x1, y), fill=(int(30 + 40 * t), int(84 + 70 * t), int(200 - 30 * t)))
    d.rectangle((x0 + 60, y0 + 40, x1 - 60, y0 + 230), fill="#ffb347"); d.ellipse((x0 + 100, y0 + 70, x0 + 230, y0 + 200), fill="#fff3d0")
    for k in range(4): d.rectangle((x0 + 260, y0 + 74 + k * 34, x1 - 90 - (k % 2) * 60, y0 + 92 + k * 34), fill="#fff3d0")
    d.ellipse((x0 + 238, y0 + 150, x0 + 342, y0 + 262), fill="#7a4327"); d.pieslice((x0 + 222, y0 + 128, x0 + 358, y0 + 268), 180, 360, fill="#1b1110"); d.rounded_rectangle((x0 + 190, y0 + 252, x0 + 390, y0 + 360), 40, fill="#e0332f")
    d.polygon([(x0 + 40, y1), (x0 + 90, y0 + 306), (x1 - 90, y0 + 306), (x1 - 40, y1)], fill="#f7f9ff"); d.rectangle((x0 + 84, y0 + 306, x1 - 84, y0 + 326), fill="#ffa31a")
    d.rectangle((x0, y0, x1, y1), outline="#16244d", width=6)
    al = random.Random(3)
    for k in range(17): d.rectangle((676, 566 + k * 24, 676 + al.randint(210, 288), 576 + k * 24), fill="#6b7490")
    for c in range(3):
        for k in range(11): d.rectangle((60 + c * 310, 1000 + k * 24, 60 + c * 310 + al.randint(210, 284), 1010 + k * 24), fill="#6b7490")
    d.rectangle((676, 566, 964, 610), fill="#ffd257"); i.save(sortie)


# ------------------------------------------------------------ rendu
def lumiere(p, vers, force, taille, col):
    l = bpy.data.lights.new("l", "AREA"); l.energy = force; l.size = taille; l.color = lin(col)[:3]; o = bpy.data.objects.new("l", l); bpy.context.scene.collection.objects.link(o)
    o.location = p; o.rotation_euler = (Vector(vers) - Vector(p)).to_track_quat("-Z", "Y").to_euler()


def rendre(sortie, L, H, ech, cam, vers, champ, transparent=True, flou=0., foyer=0.):
    s = bpy.context.scene; s.render.engine = "CYCLES"; s.cycles.samples = ech; s.cycles.use_denoising = True; s.cycles.device = "CPU"; s.cycles.max_bounces = 5; s.cycles.use_adaptive_sampling = True; s.cycles.adaptive_threshold = .03
    s.render.resolution_x, s.render.resolution_y, s.render.resolution_percentage = L, H, 100; s.render.film_transparent = transparent; s.view_settings.view_transform = "Standard"; s.view_settings.look = "Medium High Contrast" if False else "None"
    s.render.image_settings.file_format = "PNG"; s.render.image_settings.color_mode = "RGBA" if transparent else "RGB"
    c = bpy.data.cameras.new("c"); c.sensor_fit = "VERTICAL"; c.sensor_height = 36; c.angle_y = math.radians(champ); o = bpy.data.objects.new("c", c); s.collection.objects.link(o); s.camera = o
    o.location = cam; o.rotation_euler = (Vector(vers) - Vector(cam)).to_track_quat("-Z", "Y").to_euler()
    if flou: c.dof.use_dof = True; c.dof.aperture_fstop = flou; c.dof.focus_distance = foyer
    s.render.filepath = os.path.abspath(sortie); bpy.ops.render.render(write_still=True)


def ciel(col, force):
    w = bpy.data.worlds.new("w"); bpy.context.scene.world = w; w.use_nodes = True; b = w.node_tree.nodes["Background"]; b.inputs[0].default_value = lin(col); b.inputs[1].default_value = force


if __name__ == "__main__":
    genre, sortie, larg, ech = sys.argv[1], sys.argv[2], int(sys.argv[3]) if len(sys.argv) > 3 else 1024, int(sys.argv[4]) if len(sys.argv) > 4 else 24
    if genre == "journal": une(sortie); sys.exit()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if genre == "heros":
        UNE = sys.argv[5]
        BASE[0] = groupe(0, 0, 0); journaliste(); cameraman()
        ciel("9db4ff", .42)
        lumiere((-6, -9, 5), (0, 0, -1), 1350, 5, "fff0dc"); lumiere((7, -6, 2), (1, 0, -2), 420, 5, "ffd0a0"); lumiere((-5, 6, 4), (0, 0, -1), 900, 3, "8fb4ff"); lumiere((7, 7, 4), (2, 1, -1), 1100, 3, "ffb878")
        rendre(sortie, larg, int(larg * 1.09), ech, (1.35, -17, .1), (1.55, 0, -.42), 25.2)
    elif genre == "nature":
        UNE = sys.argv[5]; nature(); ciel("dfe8ff", .75); lumiere((-6, 5, 10), (0, 0, 0), 1500, 4, "fff3e0"); lumiere((7, -4, 7), (0, 0, 0), 420, 6, "cfe0ff")
        rendre(sortie, larg, int(larg * .70), ech, (0, -7.5, 17.5), (-.15, -.25, .3), 20.5)
    elif genre == "fond":
        salle(); ciel("2b3f8f", .5); lumiere((0, 6, 8), (0, 13.6, 1), 2200, 7, "ffc27a"); lumiere((-8, 2, 4), (0, 12, 0), 900, 6, "9db8ff"); lumiere((8, 2, 0), (0, 12, -4), 900, 6, "ffb070")
        rendre(sortie, larg, int(larg * 1.5), ech, (0, -9, .6), (0, 9, .2), 44, False, .16, 9.)
    elif genre == "logo":
        logo(); ciel("b9ccff", .55); lumiere((-5, -8, 9), (0, 0, 0), 1100, 4, "ffffff"); lumiere((6, -7, 1), (0, 0, 0), 420, 6, "ffd9a8"); lumiere((0, -3, -8), (0, 0, 0), 240, 6, "7fa0ff"); lumiere((0, 7, 7), (0, 0, 0), 700, 4, "ffffff")
        rendre(sortie, larg, int(larg * .86), ech, (0, -20, .3), (0, 0, .10), 21.5)
