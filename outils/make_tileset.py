"""Tileset « ruines » de Kill Ops 1 : 3 terrains (Ruines, Canyon, Temple) en tuiles de 16 px,
plateformes, eau et décors. Dessin procédural (pixel art maison, libre de droits).

Disposition de l'atlas (colonnes x lignes de 16 px) :
  lignes 0-3, colonnes 0-3   : terrain Ruines, tuile = masque des voisins (N=1, E=2, S=4, O=8)
  lignes 0-3, colonnes 4-7   : terrain Canyon
  lignes 0-3, colonnes 8-11  : terrain Temple
  lignes 0-2, colonnes 12-13 : variantes de remplissage (Ruines, Canyon, Temple)
  ligne 4                    : plateformes une direction (bois, pierre, or) gauche/milieu/droite
  ligne 5                    : eau (surface, fond), cascade
  lignes 6-11                : décors sans collision
"""
import sys, json
import numpy as np
from PIL import Image

T = 16
COLS, ROWS = 16, 12
OUT = sys.argv[1]
rng = np.random.default_rng(42)
atlas = np.zeros((ROWS * T, COLS * T, 4), np.uint8)


def hexc(h, a=255):
    h = h.lstrip('#')
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)] + [a], np.uint8)


def hash2(x, y, s=0):
    """Bruit déterministe par pixel du monde (pour que les tuiles se raccordent)."""
    v = (x * 374761393 + y * 668265263 + s * 2147483647) & 0xFFFFFFFF
    v = (v ^ (v >> 13)) * 1274126177 & 0xFFFFFFFF
    return ((v ^ (v >> 16)) & 0xFFFF) / 65535.0


def put(tile, col, row):
    atlas[row * T:(row + 1) * T, col * T:(col + 1) * T] = tile


# ---------------------------------------------------------------- palettes
PAL = {
    "ruines": dict(fill=["#4a5a4e", "#56685a", "#3e4c42"], mortar="#262f2a", hi="#6e8070",
                   cap=["#3f7a2c", "#5ea83a", "#8fd04e"], capdark="#2b5420", edge="#1c231f", under="#1a201b"),
    "canyon": dict(fill=["#9a5a36", "#b06a3e", "#83492c"], mortar="#5e3320", hi="#c98a58",
                   cap=["#5f8a2a", "#7fb03a", "#b4d65a"], capdark="#3f5c1c", edge="#3a2014", under="#2c1810"),
    "temple": dict(fill=["#8e7656", "#9c8462", "#7c6648"], mortar="#4a3a28", hi="#c2ac80",
                   cap=["#d8a830", "#f0cc50", "#fff0a0"], capdark="#8a6418", edge="#3e3020", under="#2e2418"),
}


def base_fill(kind, ox, oy, variant=0):
    """Remplissage plein d'une tuile, motif aligné sur les coordonnées du monde."""
    p = PAL[kind]
    f = [hexc(c) for c in p["fill"]]
    t = np.zeros((T, T, 4), np.uint8)
    for y in range(T):
        for x in range(T):
            wx, wy = ox * T + x, oy * T + y
            n = hash2(wx, wy, variant)
            if kind == "ruines":
                # briques 16x8 décalées d'une rangée sur l'autre
                row = wy // 8
                bx = (wx + (8 if row % 2 else 0)) % 16
                by = wy % 8
                c = f[0] if hash2(wx // 16 + (row % 2) * 7, row, 3) < 0.55 else f[1]
                if n < 0.12:
                    c = f[2]
                if by == 0 or bx == 0:
                    c = hexc(p["mortar"])
                elif by == 1 or bx == 1:
                    c = hexc(p["hi"]) if n < 0.6 else c
                # mousse dans les joints
                if (by == 0 or bx == 0) and hash2(wx, wy, 9) < 0.18:
                    c = hexc("#4f7a3a")
            elif kind == "canyon":
                # strates horizontales ondulées
                band = (y + int(round(1.5 * np.sin(2 * np.pi * x / 16.0)))) % 16
                c = f[[0, 1, 0, 2][band // 4]]
                if band in (0, 8) and n < 0.7:
                    c = hexc(p["mortar"])
                if n > 0.94:
                    c = hexc(p["hi"])
                if n < 0.03:
                    c = hexc(p["mortar"])
            else:
                # grands blocs 16x16 avec bord en relief, glyphes rares
                bx, by = wx % 16, wy % 16
                c = f[0] if hash2(wx // 16, wy // 16, 5) < 0.6 else f[1]
                if n < 0.08:
                    c = f[2]
                if bx == 15 or by == 15:
                    c = hexc(p["mortar"])
                elif bx == 0 or by == 0:
                    c = hexc(p["hi"])
                glyph = hash2(wx // 16, wy // 16, 11)
                if glyph < 0.25 and 4 <= bx <= 11 and 4 <= by <= 11:
                    g = GLYPHS[int(glyph * 16) % len(GLYPHS)]
                    if g[by - 4][bx - 4] == '#':
                        c = hexc(p["mortar"])
            t[y, x] = c
    return t


GLYPHS = [
    ["..####..", ".#....#.", "#..##..#", "#.#..#.#", "#.#..#.#", "#..##..#", ".#....#.", "..####.."],
    ["########", "#......#", "#.####.#", "#.#..#.#", "#.#..#.#", "#.####.#", "#......#", "########"],
    ["...##...", "..####..", ".##..##.", "##.##.##", "##.##.##", ".##..##.", "..####..", "...##..."],
    ["#.#.#.#.", ".#.#.#.#", "#.#.#.#.", "........", "########", "#......#", "#.#..#.#", "########"],
]


def terrain_tile(kind, mask, ox, oy):
    """Tuile de terrain selon les voisins présents (N, E, S, O)."""
    p = PAL[kind]
    t = base_fill(kind, ox, oy)
    n, e, s, w = mask & 1, mask & 2, mask & 4, mask & 8
    edge, under = hexc(p["edge"]), hexc(p["under"])
    cap = [hexc(c) for c in p["cap"]]
    capdark = hexc(p["capdark"])
    # côtés : contour sombre + biseau
    for y in range(T):
        if not w:
            t[y, 0] = edge
            t[y, 1] = (t[y, 1].astype(int) * 0.7).astype(np.uint8)
        if not e:
            t[y, T - 1] = edge
            t[y, T - 2] = (t[y, T - 2].astype(int) * 0.6).astype(np.uint8)
    # dessous : ombre et racines/stalactites
    if not s:
        for x in range(T):
            t[T - 1, x] = under
            t[T - 2, x] = (t[T - 2, x].astype(int) * 0.55).astype(np.uint8)
            if hash2(ox * T + x, oy, 21) < 0.2:
                t[T - 3, x] = (t[T - 3, x].astype(int) * 0.6).astype(np.uint8)
    # dessus : chapeau de mousse/herbe (ou dalle dorée pour le temple)
    if not n:
        for x in range(T):
            wx = ox * T + x
            if kind == "temple":
                t[0, x] = cap[2] if x % 4 else cap[1]
                t[1, x] = cap[1]
                t[2, x] = cap[0]
                t[3, x] = capdark
                if hash2(wx, 0, 31) < 0.15:       # un peu de mousse
                    t[0, x] = hexc("#5ea83a")
            else:
                depth = 3 + int(hash2(wx, 0, 17) * 3)        # 3 à 5 px
                if hash2(wx, 1, 19) < 0.18:
                    depth += 2                                # coulure
                for y in range(depth):
                    t[y, x] = cap[2] if y == 0 else (cap[1] if y < depth - 2 else cap[0])
                t[depth, x] = capdark
        if not w:
            t[0:3, 0] = edge if kind == "temple" else cap[0]
        if not e:
            t[0:3, T - 1] = edge if kind == "temple" else cap[0]
    # coins arrondis extérieurs
    def clear(x, y):
        t[y, x] = 0
    if not n and not w:
        clear(0, 0)
    if not n and not e:
        clear(T - 1, 0)
    if not s and not w:
        clear(0, T - 1)
    if not s and not e:
        clear(T - 1, T - 1)
    return t


KINDS = ["ruines", "canyon", "temple"]
for k, kind in enumerate(KINDS):
    for mask in range(16):
        col, row = k * 4 + mask % 4, mask // 4
        put(terrain_tile(kind, mask, col, row), col, row)
    for v in range(2):
        put(base_fill(kind, 12 + v, k, variant=v + 1), 12 + v, k)


# ---------------------------------------------------------------- plateformes (ligne 4)
def platform(kind, part):
    t = np.zeros((T, T, 4), np.uint8)
    if kind == "bois":
        top, mid, dark = hexc("#c08a4a"), hexc("#94622e"), hexc("#5a3a1a")
        for x in range(T):
            t[2, x] = top
            t[3:6, x] = mid
            t[6, x] = dark
            if x % 6 == 0:
                t[3:6, x] = dark
        # cordes et poteaux
        if part == 0:
            t[1:12, 1] = hexc("#6a4420"); t[1:12, 2] = hexc("#8a5a2a")
        if part == 2:
            t[1:12, 13] = hexc("#6a4420"); t[1:12, 14] = hexc("#8a5a2a")
        for x in range(T):
            if part == 1 and (x + 2) % 8 == 0:
                t[7:9, x] = hexc("#7a5a3a")
    else:
        p = PAL["ruines" if kind == "pierre" else "temple"]
        f = hexc(p["fill"][1]); hi = hexc(p["hi"]); ed = hexc(p["edge"])
        for x in range(T):
            t[2, x] = hi
            t[3:7, x] = f
            t[7, x] = ed
            if hash2(x, part, 3) < 0.3:
                t[4, x] = hexc(p["fill"][2])
        if kind == "or":
            t[2, :] = hexc("#f0cc50"); t[3, :] = hexc("#d8a830")
        if kind == "pierre":
            for x in range(T):
                if hash2(x, part, 8) < 0.5:
                    t[1, x] = hexc("#5ea83a")
        if part == 0:
            t[2:8, 0] = ed; t[2, 0] = 0
        if part == 2:
            t[2:8, T - 1] = ed; t[2, T - 1] = 0
    return t


for k, kind in enumerate(["bois", "pierre", "or"]):
    for part in range(3):
        put(platform(kind, part), k * 3 + part, 4)


# ---------------------------------------------------------------- eau (ligne 5)
def water(surface):
    t = np.zeros((T, T, 4), np.uint8)
    for y in range(T):
        for x in range(T):
            c = hexc("#1f6a78") if y > 6 else hexc("#2a8a94")
            if surface:
                if y < 3:
                    c = hexc("#9fe8e0") if (x + y * 3) % 7 < 3 else hexc("#4fbcc0")
                elif y < 6:
                    c = hexc("#3aa4ac")
            if hash2(x, y, 41) < 0.06:
                c = hexc("#6fd0d0")
            t[y, x] = c
    return t


put(water(True), 0, 5)
put(water(False), 1, 5)
casc = np.zeros((T, T, 4), np.uint8)
for y in range(T):
    for x in range(T):
        casc[y, x] = hexc("#bff4f0") if (x * 5 + y) % 6 < 2 else hexc("#5fc6d0", 230)
put(casc, 2, 5)


# ---------------------------------------------------------------- décors (lignes 6-11)
def blank():
    return np.zeros((T, T, 4), np.uint8)


def draw_rect(t, x0, y0, x1, y1, c):
    t[y0:y1, x0:x1] = c


DECOR = {}   # nom -> liste de (col, row) pour les gros objets


def column_parts(kind):
    p = PAL[kind]
    f = [hexc(c) for c in p["fill"]]
    hi, ed = hexc(p["hi"]), hexc(p["edge"])
    parts = []
    for part in ("haut", "milieu", "base"):
        t = blank()
        x0, x1 = 3, 13
        for y in range(T):
            for x in range(x0, x1):
                c = f[0]
                if x == x0 or x == x1 - 1:
                    c = ed
                elif x == x0 + 1:
                    c = hi
                elif (x - x0) % 3 == 0:
                    c = f[2]                 # cannelures
                if hash2(x, y, 51 + len(parts)) < 0.07:
                    c = hexc("#4f7a3a")
                t[y, x] = c
        if part == "haut":
            draw_rect(t, 1, 0, 15, 4, f[1]); t[0, 1:15] = hi; t[3, 1:15] = ed
            t[0:4, 1] = ed; t[0:4, 14] = ed
        if part == "base":
            draw_rect(t, 1, 11, 15, 16, f[1]); t[11, 1:15] = hi; t[15, 1:15] = ed
            t[11:16, 1] = ed; t[11:16, 14] = ed
        parts.append(t)
    return parts


for i, part in enumerate(column_parts("ruines")):
    put(part, 0, 6 + i)
for i, part in enumerate(column_parts("temple")):
    put(part, 1, 6 + i)


def vine(part):
    t = blank()
    dark, mid, light = hexc("#2b5420"), hexc("#3f7a2c"), hexc("#6cbc44")
    for y in range(T):
        x = 7 + int(round(2 * np.sin((y + part * 16) / 4.0)))
        t[y, x] = mid; t[y, x + 1] = dark
        if (y + part * 5) % 5 == 0:
            for dx in (-2, -1, 2, 3):
                t[y, x + dx] = light if dx < 0 else mid
    if part == 2:
        t[12:, :] = 0
        t[11, 6:10] = light
    return t


for i in range(3):
    put(vine(i), 2, 6 + i)


def fern(variant):
    t = blank()
    greens = [hexc("#2b5420"), hexc("#3f7a2c"), hexc("#5ea83a"), hexc("#8fd04e")]
    for k in range(6 + variant * 2):
        ang = np.pi * (0.15 + 0.7 * k / (5 + variant * 2))
        length = 9 + (k % 3) * 2
        for s in range(length):
            x = int(8 + np.cos(ang) * s * (1.0 if k % 2 else 0.9))
            y = int(15 - np.sin(ang) * s * 0.9 + (s * s) / 40.0)
            if 0 <= x < T and 0 <= y < T:
                t[y, x] = greens[min(3, 1 + (s * 3) // length)]
    return t


put(fern(0), 3, 6)
put(fern(1), 3, 7)


def tuft(variant):
    t = blank()
    for x in range(T):
        h = int(2 + hash2(x, variant, 61) * (6 if variant else 4))
        for y in range(h):
            t[15 - y, x] = hexc("#8fd04e") if y == h - 1 else hexc("#5ea83a")
    return t


put(tuft(0), 3, 8)
put(tuft(1), 4, 8)


def crate(metal):
    t = blank()
    if metal:
        a, b, c, d = hexc("#5a6670"), hexc("#7a8894"), hexc("#3a444c"), hexc("#d8a830")
    else:
        a, b, c, d = hexc("#8a5a2a"), hexc("#b07a3a"), hexc("#5a3a1a"), hexc("#c0c0c0")
    draw_rect(t, 1, 2, 15, 16, a)
    t[2, 1:15] = b; t[15, 1:15] = c; t[2:16, 1] = c; t[2:16, 14] = c
    for i in range(12):
        t[3 + i, 2 + i] = b; t[3 + i, 13 - i] = b
    t[4, 3] = d; t[4, 12] = d; t[13, 3] = d; t[13, 12] = d
    return t


put(crate(False), 4, 6)
put(crate(True), 4, 7)


def rubble():
    t = blank()
    p = PAL["ruines"]
    for cx, cy, r in ((4, 13, 3), (10, 12, 4), (13, 14, 2)):
        for y in range(T):
            for x in range(T):
                if (x - cx) ** 2 + ((y - cy) * 1.3) ** 2 <= r * r:
                    t[y, x] = hexc(p["hi"]) if y < cy - r / 2 else hexc(p["fill"][0])
    return t


put(rubble(), 5, 6)


def torch(part):
    t = blank()
    if part == 0:   # flamme
        for y in range(4, 16):
            w = max(0, (y - 4) // 3)
            for x in range(8 - w, 9 + w):
                t[y, x] = hexc("#fff0a0") if abs(x - 8) < w - 1 else hexc("#f08a20")
        t[15, 6:11] = hexc("#d8a830")
    else:           # support
        t[0:3, 4:13] = hexc("#d8a830"); t[3, 5:12] = hexc("#8a6418")
        t[3:16, 7:10] = hexc("#6e5a40"); t[3:16, 7] = hexc("#3e3020")
    return t


put(torch(0), 5, 7)
put(torch(1), 5, 8)


def statue():
    """Tête de statue 2x2 (ruines)."""
    big = np.zeros((32, 32, 4), np.uint8)
    p = PAL["ruines"]
    f0, f1, hi, ed = hexc(p["fill"][0]), hexc(p["fill"][1]), hexc(p["hi"]), hexc(p["edge"])
    for y in range(32):
        for x in range(32):
            if 4 <= x < 28 and 3 <= y < 32:
                c = f1 if x < 16 else f0
                if x in (4, 27) or y == 3:
                    c = ed
                big[y, x] = c
    big[10:13, 8:13] = ed; big[10:13, 19:24] = ed          # yeux
    big[11, 10] = hexc("#ff4040"); big[11, 21] = hexc("#ff4040")
    big[16:24, 14:18] = f0; big[16:24, 14] = ed            # nez
    big[26:28, 9:23] = ed                                  # bouche
    big[3:6, 4:28] = hi
    for y in range(32):
        for x in range(32):
            if big[y, x, 3] and hash2(x, y, 71) < 0.08:
                big[y, x] = hexc("#4f7a3a")
    return big


st = statue()
for dy in range(2):
    for dx in range(2):
        put(st[dy * 16:(dy + 1) * 16, dx * 16:(dx + 1) * 16], 6 + dx, 6 + dy)


def lily():
    t = blank()
    for y in range(12, 16):
        for x in range(2, 14):
            if ((x - 8) / 6) ** 2 + ((y - 14) / 2) ** 2 <= 1:
                t[y, x] = hexc("#5ea83a")
    t[14, 8:13] = hexc("#2b5420")
    t[12, 5] = hexc("#ff9ad0"); t[11, 5] = hexc("#ffd0e8")
    return t


put(lily(), 8, 6)


def rock_spire(part):
    t = blank()
    p = PAL["canyon"]
    for y in range(T):
        wy = y + part * 16
        half = 2 + wy // 6
        for x in range(8 - half, 8 + half):
            if 0 <= x < T:
                c = hexc(p["fill"][(wy // 4) % 3])
                if x == 8 - half:
                    c = hexc(p["edge"])
                elif x == 8 - half + 1:
                    c = hexc(p["hi"])
                t[y, x] = c
    return t


put(rock_spire(0), 9, 6)
put(rock_spire(1), 9, 7)


def glyph_panel():
    big = np.zeros((32, 32, 4), np.uint8)
    p = PAL["temple"]
    big[:, :] = hexc(p["fill"][2])
    big[0, :] = hexc(p["hi"]); big[31, :] = hexc(p["edge"]); big[:, 0] = hexc(p["hi"]); big[:, 31] = hexc(p["edge"])
    for gi, (gx, gy) in enumerate(((4, 4), (20, 4), (4, 20), (20, 20))):
        g = GLYPHS[gi]
        for y in range(8):
            for x in range(8):
                if g[y][x] == '#':
                    big[gy + y, gx + x] = hexc("#d8a830")
    big[14:18, 2:30] = hexc(p["mortar"])
    return big


gp = glyph_panel()
for dy in range(2):
    for dx in range(2):
        put(gp[dy * 16:(dy + 1) * 16, dx * 16:(dx + 1) * 16], 10 + dx, 6 + dy)


def barbed():
    t = blank()
    wood = hexc("#5a3a1a")
    for i in range(14):
        t[2 + i, 1 + i] = wood; t[2 + i, 14 - i] = wood
    for x in range(T):
        y = 6 + int(2 * np.sin(x / 2.0))
        t[y, x] = hexc("#9aa4ac")
        if x % 3 == 0:
            t[y - 1, x] = hexc("#c8d0d8")
    return t


put(barbed(), 8, 7)


def bones():
    t = blank()
    w = hexc("#e8e0c8"); d = hexc("#a89c80")
    t[12:14, 3:12] = w; t[11, 3] = w; t[14, 3] = w; t[11, 11] = w; t[14, 11] = w
    for y in range(9, 15):
        for x in range(10, 15):
            if (x - 12) ** 2 + (y - 12) ** 2 <= 5:
                t[y, x] = w
    t[11, 11] = d; t[11, 13] = d
    return t


put(bones(), 12, 6)

Image.fromarray(atlas, "RGBA").save(OUT)

# Description de l'atlas pour le script Godot qui construit le TileSet
meta = {
    "terrains": {kind: {"col": k * 4} for k, kind in enumerate(KINDS)},
    "fill_variants": {kind: [[12, k], [13, k]] for k, kind in enumerate(KINDS)},
    "platforms": {kind: [[k * 3 + i, 4] for i in range(3)] for k, kind in enumerate(["bois", "pierre", "or"])},
    "water": {"surface": [0, 5], "fond": [1, 5], "cascade": [2, 5]},
    "decor": {
        "colonne_ruines": [[0, 6], [0, 7], [0, 8]], "colonne_temple": [[1, 6], [1, 7], [1, 8]],
        "liane": [[2, 6], [2, 7], [2, 8]], "fougere": [[3, 6], [3, 7]], "touffe": [[3, 8], [4, 8]],
        "caisse": [4, 6], "caisse_metal": [4, 7], "gravats": [5, 6], "torche": [[5, 7], [5, 8]],
        "statue": [6, 6], "nenuphar": [8, 6], "aiguille": [[9, 6], [9, 7]], "glyphes": [10, 6],
        "barbele": [8, 7], "os": [12, 6],
    },
}
json.dump(meta, open(OUT.replace(".png", ".json"), "w"), indent=1)
print("ok", atlas.shape)
