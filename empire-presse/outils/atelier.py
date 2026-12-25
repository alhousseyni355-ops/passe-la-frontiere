"""Petit atelier Blender : on pose des formes (repères de Godot : Y en haut, unité = mètre), on obtient un objet propre,
aux arêtes adoucies, avec les couleurs et les ombres douces enregistrées dans les sommets."""
import math, random
import bpy, bmesh
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree


def hexa(h):
    if not isinstance(h, str): return h
    h = h.lstrip("#"); return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def ton(c, k):
    """Éclaircit (k > 0) ou assombrit (k < 0) une couleur."""
    c = hexa(c); return tuple(x + (1 - x) * k for x in c) if k > 0 else tuple(x * (1 + k) for x in c)


class Objet:
    def __init__(s, nom):
        s.nom, s.v, s.f, s.col, s.piles = nom, [], [], [], [Matrix.Identity(4)]
        s.ecrans, s.places, s.poste, s.solides, s.cases, s.bandes, s.tapis_r, s.rouleaux, s.lampes = [], [], [], [], [], [], [], [], []      # les repères pour le jeu (voir nouveaux.py)

    # -- repères emboîtés : with o.en(x, y, z, ry): ...
    def en(s, x=0, y=0, z=0, ry=0, rx=0, rz=0, k=1.0):
        s._m = s.piles[-1] @ Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(ry), 4, "Y") @ Matrix.Rotation(math.radians(rx), 4, "X") @ Matrix.Rotation(math.radians(rz), 4, "Z") @ Matrix.Scale(k, 4)
        return s

    def __enter__(s): s.piles.append(s._m); return s
    def __exit__(s, *a): s.piles.pop()

    def _ajoute(s, bm, col, brille):
        m = s.piles[-1]; n = len(s.v)
        bm.verts.index_update()
        s.v += [m @ v.co for v in bm.verts]
        c = hexa(col) + ((0.0,) if brille else (1.0,))
        for f in bm.faces: s.f.append([n + v.index for v in f.verts]); s.col.append(c)
        bm.free()

    def b(s, x, y, z, lx, ly, lz, col, bis=.012, ry=0, rx=0, rz=0, brille=False, seg=1, haut=1.0):
        """Boîte : (x, z) au centre, y = dessous. haut < 1 : plus étroite en haut."""
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts:
            k = haut if v.co.y > 0 else 1
            v.co = Vector((v.co.x * lx * k, v.co.y * ly, v.co.z * lz * k))
        bis = min(bis, lx * .3, ly * .3, lz * .3); d = sorted((lx, ly, lz))
        if bis >= .004 and d[0] > .025 and d[1] > .20:
            bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bis, segments=seg, profile=.6, affect="EDGES")        # pas pour les petites pièces : on ne le verrait pas
        M = Matrix.Translation((x, y + ly / 2, z)) @ Matrix.Rotation(math.radians(ry), 4, "Y") @ Matrix.Rotation(math.radians(rx), 4, "X") @ Matrix.Rotation(math.radians(rz), 4, "Z")
        bmesh.ops.transform(bm, matrix=M, verts=bm.verts); s._ajoute(bm, col, brille); return s

    def c(s, x, y, z, r, h, col, r2=None, n=14, axe="y", bis=0.0, brille=False):
        """Cylindre ou cône : y = dessous (ou début, si couché sur l'axe x ou z)."""
        r2 = r if r2 is None else r2
        bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r, radius2=max(r2, 1e-4), depth=h)
        if bis: bmesh.ops.bevel(bm, geom=[e for e in bm.edges if abs(e.verts[0].co.z - e.verts[1].co.z) < 1e-6], offset=min(bis, h * .4, r * .4), segments=1, affect="EDGES")
        R = {"y": Matrix.Rotation(-math.pi / 2, 4, "X"), "z": Matrix.Identity(4), "x": Matrix.Rotation(math.pi / 2, 4, "Y")}[axe]
        T = {"y": (x, y + h / 2, z), "z": (x, y, z + h / 2), "x": (x + h / 2, y, z)}[axe]
        bmesh.ops.transform(bm, matrix=Matrix.Translation(T) @ R, verts=bm.verts); s._ajoute(bm, col, brille); return s

    def s_(s, x, y, z, rx, ry, rz, col, n=10, k=6, brille=False, coupe=None):
        """Boule étirée ; coupe : ne garde que ce qui est au-dessus de cette hauteur (-1 à 1)."""
        bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=n, v_segments=k, radius=1)
        bmesh.ops.transform(bm, matrix=Matrix.Rotation(-math.pi / 2, 4, "X"), verts=bm.verts)
        if coupe is not None:
            for v in bm.verts: v.co.y = max(v.co.y, coupe)
        bmesh.ops.transform(bm, matrix=Matrix.Translation((x, y, z)) @ Matrix.Diagonal((rx, ry, rz, 1)), verts=bm.verts); s._ajoute(bm, col, brille); return s

    def bloc(s, x, y, z, r, col, graine=0, plat=.85):
        """Masse de feuillage ou rocher : boule à facettes, un peu irrégulière."""
        al = random.Random(graine); bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=2, radius=1)
        for v in bm.verts: v.co *= r * (1 + al.uniform(-.13, .13)); v.co.y *= plat
        bmesh.ops.transform(bm, matrix=Matrix.Translation((x, y, z)), verts=bm.verts); s._ajoute(bm, col, False); return s

    def prisme(s, pts, a, b, col, axe="z", bis=.0, brille=False):
        """Profil 2D étiré entre a et b. axe z : points (x, y) ; axe x : points (z, y) ; axe y : points (x, z)."""
        bm = bmesh.new()
        P = {"z": lambda p, t: (p[0], p[1], t), "x": lambda p, t: (t, p[1], p[0]), "y": lambda p, t: (p[0], t, p[1])}[axe]
        v0 = [bm.verts.new(P(p, a)) for p in pts]; v1 = [bm.verts.new(P(p, b)) for p in pts]; n = len(pts)
        bm.faces.new(v0); bm.faces.new(v1[::-1])
        for i in range(n): bm.faces.new((v0[i], v1[i], v1[(i + 1) % n], v0[(i + 1) % n]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if bis: bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bis, segments=1, affect="EDGES")
        s._ajoute(bm, col, brille); return s

    def arc(s, x, y, z, r0, r1, h, a0, a1, col, n=12, bis=0.0, brille=False):
        """Morceau d'anneau (comptoir courbe) : angles en degrés, 90 = vers +Z."""
        A = [math.radians(a0 + (a1 - a0) * i / n) for i in range(n + 1)]
        pts = [(x + math.cos(a) * r1, z + math.sin(a) * r1) for a in A] + [(x + math.cos(a) * r0, z + math.sin(a) * r0) for a in A[::-1]]
        bm = bmesh.new(); bas = [bm.verts.new((p[0], y, p[1])) for p in pts]; ht = [bm.verts.new((p[0], y + h, p[1])) for p in pts]; m = len(pts)
        for i in range(m): bm.faces.new((bas[i], ht[i], ht[(i + 1) % m], bas[(i + 1) % m]))
        for i in range(n):
            j = m - 1 - i; bm.faces.new((ht[i], ht[i + 1], ht[j - 1], ht[j])); bm.faces.new((bas[i], bas[j], bas[j - 1], bas[i + 1]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if bis: bmesh.ops.bevel(bm, geom=[e for e in bm.edges if e.calc_face_angle(0) > .9], offset=bis, segments=1, affect="EDGES")
        s._ajoute(bm, col, brille); return s

    def tige(s, pts, r, col, n=6):
        """Tube qui passe par des points."""
        P = [Vector(p) for p in pts]; bm = bmesh.new(); rangs = []
        for i, p in enumerate(P):
            d = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized(); u = d.orthogonal().normalized() if i == 0 else (u0 - d * u0.dot(d)).normalized(); u0 = u; w = d.cross(u)
            rangs.append([bm.verts.new(p + (u * math.cos(2 * math.pi * k / n) + w * math.sin(2 * math.pi * k / n)) * r) for k in range(n)])
        for A, B in zip(rangs, rangs[1:]):
            for k in range(n): bm.faces.new((A[k], A[(k + 1) % n], B[(k + 1) % n], B[k]))
        bm.faces.new(rangs[0][::-1]); bm.faces.new(rangs[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); s._ajoute(bm, col, False); return s

    def feuille(s, pts, larg, col, ep=.0):
        """Feuille ou palme : ruban en V le long d'une courbe."""
        P = [Vector(p) for p in pts]; bm = bmesh.new(); R = []
        for i, p in enumerate(P):
            d = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized(); c = d.cross(Vector((0, 1, 0))).normalized(); t = i / (len(P) - 1); l = larg * math.sin(math.pi * min(1, .12 + t * .88)) ** .6
            R.append([bm.verts.new(p - c * l + Vector((0, -l * .35, 0))), bm.verts.new(p), bm.verts.new(p + c * l + Vector((0, -l * .35, 0)))])
        for A, B in zip(R, R[1:]):
            for k in (0, 1): bm.faces.new((A[k], A[k + 1], B[k + 1], B[k])); bm.faces.new([bm.verts.new(v.co - Vector((0, .006, 0))) for v in (B[k], B[k + 1], A[k + 1], A[k])])
        s._ajoute(bm, col, False); return s

    def texte(s, x, y, z, t, h, col, police, ep=.006, larg=None, ry=0):
        """Des lettres en relief, centrées sur x, tournées vers +Z ; h = hauteur des capitales, larg = largeur à ne pas dépasser."""
        cu = bpy.data.curves.new("t", "FONT"); cu.body = t; cu.font = bpy.data.fonts.load(police, check_existing=True); cu.align_x = "CENTER"; cu.resolution_u = 2; cu.extrude = ep / 2; cu.fill_mode = "FRONT"
        ob = bpy.data.objects.new("t", cu); bm = bmesh.new(); me = ob.to_mesh(); bm.from_mesh(me); ob.to_mesh_clear(); bpy.data.objects.remove(ob); bpy.data.curves.remove(cu)
        a, b = min(v.co.y for v in bm.verts), max(v.co.y for v in bm.verts); l = max(v.co.x for v in bm.verts) - min(v.co.x for v in bm.verts); k = h / (b - a); kx = min(k, larg / l) if larg else k
        for v in bm.verts: v.co = Vector((v.co.x * kx, (v.co.y - a) * k, v.co.z))
        bmesh.ops.transform(bm, matrix=Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(ry), 4, "Y"), verts=bm.verts); s._ajoute(bm, col, False); return s

    # -- objet Blender final
    def objet(s, sol=True, ao=True):
        me = bpy.data.meshes.new(s.nom); V = [(v.x, -v.z, v.y) for v in s.v]
        me.from_pydata(V, [], s.f); me.update()
        bm = bmesh.new(); bm.from_mesh(me); bm.to_mesh(me); bm.free()
        for p in me.polygons: p.use_smooth = True
        me.set_sharp_from_angle(angle=math.radians(50))
        ob = bpy.data.objects.new(s.nom, me); bpy.context.scene.collection.objects.link(ob)
        mo = ob.modifiers.new("n", "WEIGHTED_NORMAL"); mo.keep_sharp = True; mo.weight = 80
        dg = bpy.context.evaluated_depsgraph_get(); me2 = bpy.data.meshes.new_from_object(ob.evaluated_get(dg)); ob.modifiers.clear(); ob.data = me2; me2.name = s.nom
        at = me2.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
        F = [list(p.vertices) for p in me2.polygons]; VV = [v.co.copy() for v in me2.vertices]
        if sol:
            k = len(VV); VV += [Vector(q) for q in ((-30, -30, -.002), (30, -30, -.002), (30, 30, -.002), (-30, 30, -.002))]; F.append([k, k + 1, k + 2, k + 3])
        arbre = BVHTree.FromPolygons(VV, F) if ao else None
        al = random.Random(1); D = []
        while len(D) < 26:
            d = Vector((al.uniform(-1, 1), al.uniform(-1, 1), al.uniform(-1, 1)))
            if .1 < d.length < 1: D.append(d.normalized())
        cache = {}
        for p in me2.polygons:
            c = s.col[p.index]; brille = c[3] < .5
            for li in p.loop_indices:
                o = 1.0
                if ao and not brille:
                    vi = me2.loops[li].vertex_index; cle = (vi, tuple(round(x, 1) for x in p.normal))
                    if cle not in cache:
                        n = p.normal; q = me2.vertices[vi].co + n * .012 + (p.center - me2.vertices[vi].co) * .04; t = 0.0
                        for d in D:
                            r = d if d.dot(n) > 0 else -d; hit = arbre.ray_cast(q, r, .9)
                            if hit[0] is not None: t += (1 - hit[3] / .9) ** .7 * r.dot(n)
                        cache[cle] = 1 - min(1, t / len(D) * 2)
                    o = .50 + .50 * cache[cle]
                at.data[li].color = (c[0] * o, c[1] * o, c[2] * o, c[3])
        me2.color_attributes.active_color = at
        return ob


def triangles(ob): return sum(len(p.vertices) - 2 for p in ob.data.polygons)
