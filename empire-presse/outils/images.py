#!/usr/bin/env python3
"""Range les vignettes des meubles dans une seule image et fabrique les textures des sols (tout est dessiné par le code).
  python images.py   -> ../assets/3d/vignettes.bin et ../assets/3d/sols.bin"""
import json, os, struct, sys, zlib
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode = True
import bpy

ICI = os.path.dirname(os.path.abspath(__file__)); VIG = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ICI, "vignettes"); OUT = os.path.join(ICI, "..", "assets", "3d")
N = 256


def png(a):
    h, w = a.shape[:2]; brut = b"".join(b"\0" + a[y].tobytes() for y in range(h)); f = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    return b"\x89PNG\r\n\x1a\n" + f(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6 if a.shape[2] == 4 else 2, 0, 0, 0)) + f(b"IDAT", zlib.compress(brut, 9)) + f(b"IEND", b"")


def emballe(fichier, tete, corps):
    j = json.dumps(tete, separators=(",", ":")).encode(); j += b" " * (-len(j) % 4); open(os.path.join(OUT, fichier), "wb").write(struct.pack("<I", len(j)) + j + corps); print(fichier, len(j) + len(corps))


def vignettes():
    noms = sorted(f[:-4] for f in os.listdir(VIG) if f.endswith(".png")); col = 12; lig = -(-len(noms) // col); A = np.zeros((lig * 128, col * 128, 4), "u1")
    for i, n in enumerate(noms):
        im = bpy.data.images.load(os.path.join(VIG, n + ".png")); a = np.empty(128 * 128 * 4, "f4"); im.pixels.foreach_get(a); y, x = divmod(i, col)
        A[y * 128:y * 128 + 128, x * 128:x * 128 + 128] = np.round(np.clip(a.reshape(128, 128, 4)[::-1], 0, 1) * 255)
    A[A[:, :, 3] < 6] = 0; emballe("vignettes.bin", {"noms": noms, "col": col, "taille": 128}, png(A))


H = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], "f4")
Y, X = np.mgrid[0:N, 0:N].astype("f4") / N
rng = np.random.default_rng(4)


def bruit(k, g):
    """Bruit doux qui se répète bien d'un carreau à l'autre."""
    b = rng.normal(size=(N, N)); f = np.fft.fft2(b); fy, fx = np.meshgrid(np.fft.fftfreq(N) * N, np.fft.fftfreq(N) * N, indexing="ij"); r = np.hypot(fx * k[0], fy * k[1]); b = np.fft.ifft2(f * np.exp(-(r / g) ** 2)).real
    return ((b - b.mean()) / b.std())[:, :, None]


def lattes(cols, nb, ton):
    """Parquet : lattes décalées, veines du bois."""
    c = np.zeros((N, N, 3), "f4"); g = bruit((1, .08), 9) * 4 + bruit((1, .04), 30) * 3
    for i in range(nb):
        y0, y1 = i * N // nb, (i + 1) * N // nb; d = [0, .5, .25, .75][i % 4]
        for j in range(2):
            m = ((X[0] - d - j * .5) % 1) < .5; t = H(cols[(i * 5 + j * 3) % len(cols)]) + rng.uniform(-ton, ton); c[y0:y1, m] = t
        c[y0:y0 + 2] *= .80; k = int((d % .5) * N)
        for x in (k, k + N // 2): c[y0:y1, x % N] *= .82
    return c + g


def carreaux(a, b, nb, joint, k=.0):
    i = np.floor(X * nb).astype(int); j = np.floor(Y * nb).astype(int); c = np.where(((i + j) % 2 == 0)[:, :, None], H(a), H(b)); v = rng.uniform(-3, 3, (nb, nb))[j, i][:, :, None]; c = c + v + bruit((1, 1), 14) * 1.6
    e = 1.6 / N * nb; m = ((X * nb) % 1 < e * 1.0) | ((Y * nb) % 1 < e * 1.0); c[m] = H(joint); return c


def paves(a, joint):
    """Pavés de rue, en quinconce."""
    nb = 16; j = np.floor(Y * nb).astype(int); x = (X * nb / 1.0 + (j % 2) * .5) % nb; i = np.floor(x).astype(int); v = rng.uniform(-11, 9, (nb, nb))[j, i][:, :, None]; c = H(a) + v + bruit((1, 1), 40) * 2; u, w = x % 1, (Y * nb) % 1
    c[(u < .10) | (w < .10)] = H(joint); return c


def moquette(a, b):
    c = H(a) + bruit((1, 1), 70) * 5 + bruit((1, 1), 5) * 2; m = ((np.floor(X * 2) + np.floor(Y * 2)) % 2 == 0); c[m] += H(b) - H(a); return c


SOLS = {
    "parquet": lambda: lattes(["d9a56c", "cf985e", "e0b079", "c98f56", "d6a169"], 8, 5), "parquet_clair": lambda: lattes(["ead0a8", "e3c69b", "eed8b4", "dfc092"], 8, 4), "parquet_fonce": lambda: lattes(["8d5c3c", "7f5034", "97663f", "865639"], 8, 4),
    "marbre": lambda: carreaux("f1ede4", "e9e2d4", 2, "cfc6b4"), "carrelage": lambda: carreaux("eef1f3", "e4e9ed", 4, "c6ced6"), "damier": lambda: carreaux("f0e4cf", "d98c5a", 4, "c9b79a"), "technique": lambda: carreaux("b9c2d0", "b1bbca", 4, "919cae"),
    "moquette_bleue": lambda: moquette("3d5b8f", "385485"), "moquette_grise": lambda: moquette("8b95a8", "838da0"), "moquette_rouge": lambda: moquette("a5524a", "9b4b44"), "studio": lambda: H("4a5468") + bruit((1, 1), 60) * 2.5 + bruit((1, 1), 4) * 2,
    "beton": lambda: H("b4b2ab") + bruit((1, 1), 40) * 3 + bruit((1, 1), 3) * 4, "couloir": lambda: carreaux("e6dcc6", "ddd1b8", 2, "c4b697"),
    "goudron": lambda: H("666a72") + bruit((1, 1), 90) * 6 + bruit((1, 1), 4) * 3, "trottoir": lambda: carreaux("d6cbb6", "cfc4ae", 4, "b5a98f"),
    "paves": lambda: paves("a9a79f", "8f8d86"), "gazon": lambda: H("7ea650") + bruit((1, 1), 60) * 7 + bruit((1, 1), 5) * 5 * np.array([1, .8, .5]),
}


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True); vignettes(); T, corps = {}, b""
    for n, f in SOLS.items(): d = png(np.round(np.clip(f(), 0, 255)).astype("u1")); T[n] = [len(corps), len(d)]; corps += d
    emballe("sols.bin", T, corps)
