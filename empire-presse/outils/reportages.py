#!/usr/bin/env python3
"""Les images qui passent sur les écrans des studios : 12 petites scènes montées avec les objets du jeu, puis photographiées.
  python reportages.py rendu i n dossier   -> photos des scènes i, i+n, i+2n…
  python reportages.py ranger dossier      -> ../assets/3d/images.bin (une seule grande image, 4 x 3)"""
import math, os, random, struct, sys
sys.dont_write_bytecode = True; ICI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, ICI)
L, H = 384, 216
TITRES = ["LA GRANDE TOUR FÊTE L'ÉTÉ", "BALADE SUR LE FLEUVE", "CIRCULATION : ÇA ROULE", "FINALE AU STADE CE SOIR", "LE JOURNAL SORT DE PRESSE", "LE PORT TOURNE À PLEIN", "BONNE RÉCOLTE CETTE ANNÉE", "VENT ET SOLEIL : L'ÉNERGIE", "NOUVELLE LIGNE AÉRIENNE", "CONCERT GÉANT EN VILLE", "MÉTÉO : LE SOLEIL REVIENT", "L'ÉCONOMIE REPART"]


def ton(c, k):
    from atelier import ton as t
    return t(c, k)


def sol(o, c, x=0, z=0, l=400, p=400, y=-.02): o.b(x, y - .1, z, l, .1, p, c, 0)


def s_tour(o, V, f):
    sol(o, "9dbb6c"); sol(o, "dccfae", 0, 14, 9, 60, .0); V["tour"](o)
    for i in range(6):
        for s in (-1, 1):
            with o.en(s * 7.2, 0, 11 + i * 5.2, i * 50, k=1.15): V["platane"](o)
    for i in (0, 1, 2, 3): 
        with o.en(-46 + i * 13, 0, -26): V["immeuble2"](o)
        with o.en(20 + i * 13, 0, -26): V["immeuble3"](o)
    return (5, 3.0, 66), (0, 20, 0), 62, "86bdf0", "d8ecff", 0


def s_fleuve(o, V, f):
    sol(o, "3f7fa8", y=-3.6); o.b(0, -3.6, -19, 200, 3.6, 10, "cbbd9f", 0)
    with o.en(0, 0, -4, 90): V["pont"](o)
    with o.en(-3, -4.1, 6, -14): V["bateau"](o)
    for i in range(7):
        with o.en(-44 + i * 14, 0, -29): V["immeuble%d" % (2 + i % 3)](o)
        with o.en(-40 + i * 12, 0, -17, i * 40): V["platane"](o)
    return (14, 5.0, 38), (-2, .5, -4), 52, "7fb6ea", "ffe6c4", 0


def s_rue(o, V, f):
    sol(o, "d6cbb6"); sol(o, "5c6068", 0, 0, 200, 9, .02)
    for i in range(20): o.b(-60 + i * 6, .02, 0, 2.6, .02, .16, "f6f3ea", 0)
    for i in range(6):
        with o.en(-36 + i * 13, 0, -13): V["immeuble%d" % (2 + i % 3)](o); V["reverbere"](o)
        with o.en(-32 + i * 12, 0, -6, i * 33): V["platane"](o)
    for k, x, z, a in (("bus", 3, 2.3, 180), ("taxi", -8, 2.3, 180), ("voiture_rouge", -3, -2.2, 0), ("voiture_blanche", 9, -2.2, 0), ("voiture_bleue", 16, 2.3, 180)):
        with o.en(x, 0, z, a): f["fixe_" + k](o)
    return (15, 4.2, 13), (0, 2.6, -4), 50, "9cc6ee", "eef4fb", 0


def s_stade(o, V, f):
    sol(o, "8b95a8"); al = random.Random(3)
    for i in range(10): o.b(-22.5 + i * 5, 0, 0, 5, .02, 30, "4f9f4a" if i % 2 else "5cb055", 0)
    for x, z, l, p in ((0, 0, .14, 30), (-25, 0, .14, 30), (25, 0, .14, 30), (0, 15, 50, .14), (0, -15, 50, .14), (17, 0, .14, 14), (21, 7, 8, .14), (21, -7, 8, .14)): o.b(x, .025, z, l, .012, p, "ffffff", 0)
    o.arc(0, .025, 0, 4.4, 4.54, .012, 0, 360, "ffffff", 40)
    for s in (-1, 1): o.tige([(25, 0, s * 2.6), (25, 2.6, s * 2.6)], .07, "ffffff")
    o.tige([(25, 2.6, -2.6), (25, 2.6, 2.6)], .07, "ffffff")
    for r in range(9):
        o.b(0, r * .75, -19 - r * 1.2, 56, .75, 1.2, "3d5a90", 0).b(29 + r * 1.2, r * .75, 0, 1.2, .75, 36, "3d5a90", 0)
        for i in range(80): o.b(-27.5 + i * .69, r * .75 + .75, -19 - r * 1.2, .36, .55, .3, al.choice(["e4572e", "f2b134", "ffffff", "2e86ab", "d7352f", "f4e7d0"]), 0)
        for i in range(48): o.b(29 + r * 1.2, r * .75 + .75, -17 + i * .7, .3, .55, .36, al.choice(["2e86ab", "ffffff", "2f6fd6", "f2b134"]), 0)
    for i, (x, z) in enumerate(((3, 2), (7, -3), (12, 4), (14, -1), (18, 1), (-4, -4), (-2, 5), (23.6, 0))): o.c(x, .5, z, .28, .75, "d7352f" if i % 2 else "2f6fd6", .22, 8).s_(x, 1.45, z, .2, .22, .2, "7a4b32", 8, 6).b(x, 0, z, .3, .55, .2, "f4f3ee", 0)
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


SCENES = [s_tour, s_fleuve, s_rue, s_stade, s_presse, s_port, s_champs, s_energie, s_avion, s_concert]


def rendu(i0, n, dossier):
    import bpy, objets
    from mathutils import Vector
    V = dict(objets.VILLE); f = dict(objets.tous())
    for i, sc_ in list(enumerate(SCENES))[i0::n]:
        objets.vide(); sc = bpy.context.scene; o = objets.Objet("scene"); oeil, vers, focale, haut, bas, heure = sc_(o, V, f); ob = o.objet(ao=False); ob.data.materials.append(objets.matiere()); cam = objets.lumieres()
        P = lambda q: Vector((q[0], -q[2], q[1])); d = P(oeil) - P(vers); cam.data.type = "PERSP"; cam.data.angle = math.radians(focale); cam.location = P(oeil); cam.rotation_euler = d.to_track_quat("Z", "Y").to_euler(); cam.data.clip_end = 600
        s = bpy.data.objects["s"]; s.data.energy = [3.2, 3.0, .15][heure]; s.data.color = [(1, .97, .9), (1, .72, .42), (.6, .6, 1)][heure]; s.rotation_euler = ((.75, .35, .5), (1.25, 0, .9), (.8, 0, 0))[heure]
        T = sc.world.node_tree; b = next(q for q in T.nodes if q.type == "BACKGROUND"); b.inputs[1].default_value = [.95, .85, .5][heure]; g = T.nodes.new("ShaderNodeTexCoord"); z = T.nodes.new("ShaderNodeSeparateXYZ"); r = T.nodes.new("ShaderNodeValToRGB"); lin = lambda h: tuple(c ** 2.2 for c in objets.hexa(h)) + (1,)
        r.color_ramp.elements[0].color = lin(bas); r.color_ramp.elements[1].color = lin(haut); r.color_ramp.elements[1].position = .45; T.links.new(g.outputs["Generated"], z.inputs[0]); T.links.new(z.outputs[2], r.inputs[0]); T.links.new(r.outputs[0], b.inputs[0])
        sc.render.threads = 1; sc.cycles.samples = 40; sc.cycles.use_denoising = False; sc.render.resolution_x, sc.render.resolution_y = L, H; sc.render.filepath = os.path.join(dossier, "%02d.png" % i); bpy.ops.render.render(write_still=True)


def meteo(D, I, F):
    """La carte du temps, dessinée."""
    im = I.new("RGB", (L * 2, H * 2), "#3f8fd0"); d = D.Draw(im); al = random.Random(12)
    for cx, cy, r, c in ((330, 230, 170, "#7fc06a"), (560, 150, 90, "#8fcb78"), (150, 110, 70, "#8fcb78")):
        p = [(cx + math.cos(a / 40 * math.tau) * r * (1 + .16 * math.sin(a * 1.1 + cx) + al.uniform(-.05, .05)) * 1.25, cy + math.sin(a / 40 * math.tau) * r * (1 + .12 * math.sin(a * .8) + al.uniform(-.05, .05)) * .85) for a in range(40)]; d.polygon(p, fill=c, outline="#ffffff")
    def soleil(x, y, r):
        for a in range(12): A = a / 12 * math.tau; d.line([(x + math.cos(A) * r * 1.25, y + math.sin(A) * r * 1.25), (x + math.cos(A) * r * 1.65, y + math.sin(A) * r * 1.65)], fill="#ffd21f", width=7)
        d.ellipse((x - r, y - r, x + r, y + r), fill="#ffd21f")
    def nuage(x, y, r, pluie=False):
        if pluie: [d.line([(x - r + k * r * .55, y + r * .7), (x - r * 1.15 + k * r * .55, y + r * 1.45)], fill="#cfe6ff", width=6) for k in range(5)]
        for a, b, q in ((-.9, .15, .62), (0, -.25, .85), (.9, .1, .68)): d.ellipse((x + a * r - q * r, y + b * r - q * r, x + a * r + q * r, y + b * r + q * r), fill="#ffffff")
        d.rounded_rectangle((x - r * 1.45, y, x + r * 1.5, y + r * .78), r * .38, fill="#ffffff")
    soleil(300, 170, 36); nuage(470, 260, 34); nuage(590, 130, 30, True); soleil(150, 105, 26)
    for x, y, t in ((300, 262, "31°"), (470, 330, "27°"), (640, 200, "24°"), (150, 175, "29°")): d.text((x, y), t, font=F(44), fill="#ffffff", anchor="mm", stroke_width=4, stroke_fill="#1f3a6d")
    return im


def bourse(D, I, F):
    im = I.new("RGB", (L * 2, H * 2), "#101c3a"); d = D.Draw(im); v = [.22, .30, .26, .38, .44, .40, .55, .62, .78]
    for i in range(6): d.line([(60, 60 + i * 52), (720, 60 + i * 52)], fill="#26386a", width=2)
    P = []
    for i, q in enumerate(v): x = 90 + i * 72; y = 320 - q * 270; d.rounded_rectangle((x - 20, y, x + 20, 320), 6, fill="#2f6fd6" if i < 8 else "#ff7a1a"); P.append((x, y - 34))
    d.line(P, fill="#4be08a", width=9, joint="curve"); x, y = P[-1]; d.polygon([(x + 26, y - 26), (x - 14, y - 18), (x + 18, y + 14)], fill="#4be08a"); d.text((86, 84), "+ 12 %", font=F(74), fill="#4be08a", anchor="lm")
    return im


def ranger(dossier):
    import json, io
    from PIL import Image as I, ImageDraw as D, ImageFont, ImageEnhance
    P = os.path.join(ICI, "..", "assets", "polices", "BarlowCondensed-Bold.woff2"); F = lambda t: ImageFont.truetype(P, t); G = I.new("RGB", (L * 4, H * 3))
    for i, t in enumerate(TITRES):
        im = (I.open(os.path.join(dossier, "%02d.png" % i)).convert("RGB") if i < len(SCENES) else [meteo, bourse][i - len(SCENES)](D, I, F)).resize((L, H), I.LANCZOS)
        if i < len(SCENES): im = ImageEnhance.Color(im).enhance(1.12)
        im = im.resize((L * 2, H * 2), I.LANCZOS); d = D.Draw(im); d.rectangle((0, 366, 768, 432), fill="#14224a"); d.rectangle((0, 366, 128, 432), fill="#e0243a"); d.text((64, 400), "INFO", font=F(46), fill="white", anchor="mm"); d.text((146, 400), t, font=F(46), fill="white", anchor="lm")
        G.paste(im.resize((L, H), I.LANCZOS), (i % 4 * L, i // 4 * H))
    b = io.BytesIO(); G.save(b, "JPEG", quality=84, optimize=True); G.save(os.path.join(dossier, "tout.png")); b = b.getvalue(); j = json.dumps({"col": 4, "lig": 3}).encode(); j += b" " * (-len(j) % 4)
    open(os.path.join(ICI, "..", "assets", "3d", "images.bin"), "wb").write(struct.pack("<I", len(j)) + j + b); print("images.bin", len(b))


if __name__ == "__main__":
    rendu(int(sys.argv[2]), int(sys.argv[3]), sys.argv[4]) if sys.argv[1] == "rendu" else ranger(sys.argv[2])
