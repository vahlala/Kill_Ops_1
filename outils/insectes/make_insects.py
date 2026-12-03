"""Planches de sprites du jeu à partir des images découpées des planches de TINTO.
Chaque ennemi = une image en grille (une ligne par animation) + un fichier JSON
qui décrit les cellules et les animations (lu par outils/appliquer_sprites.gd)."""
import json, sys, os, colorsys
import numpy as np
from PIL import Image, ImageFilter

FR = json.load(open("frames.json"))
OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)

# bas de chaque bande (ligne de sol du dessin), pour aligner les animations entre elles
BAND_BOTTOM = {
    "abeille": {"hover": 243, "swoop": 472, "stinger": 725, "summon": 966, "hit": 1208, "death": 1429},
    "scarabee": {"idle": 237, "walk": 473, "claw": 711, "ranged": 947, "hit": 1195, "death": 1429},
}


def tint(rgba, mode):
    """Recolore un insecte (variantes de couleur pour les ennemis de base)."""
    a = rgba.astype(float) / 255.0
    rgb = a[..., :3]
    out = rgb.copy()
    mx, mn = rgb.max(2), rgb.min(2)
    sat = mx - mn
    if mode == "fourmi":          # scarabée gris -> brun-rouge (fourmi soldat)
        grey = sat < 0.18
        lum = rgb.mean(2, keepdims=True)
        brown = np.concatenate([lum * 1.25, lum * 0.72, lum * 0.5], 2)
        out = np.where(grey[..., None], brown, rgb)
    elif mode in ("guepe", "criquet"):
        hsv = np.vectorize(colorsys.rgb_to_hsv)
        r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
        h, s, v = hsv(r, g, b)
        gold = (h > 0.05) & (h < 0.18) & (s > 0.3)
        shift = -0.07 if mode == "guepe" else 0.12        # or -> rouge (guêpe) ou -> vert-jaune (criquet)
        h2 = np.where(gold, (h + shift) % 1.0, h)
        s2 = np.where(gold, np.clip(s * 1.1, 0, 1), s)
        r2, g2, b2 = np.vectorize(colorsys.hsv_to_rgb)(h2, s2, v)
        out = np.stack([r2, g2, b2], 2)
    a[..., :3] = np.clip(out, 0, 1)
    return (a * 255).astype(np.uint8)


def downscale(rgba, s):
    """Réduction propre : alpha prémultiplié, puis alpha tranché net (pixel art)."""
    im = rgba.astype(float) / 255.0
    pm = im.copy()
    pm[..., :3] *= pm[..., 3:4]
    w, h = max(1, round(im.shape[1] * s)), max(1, round(im.shape[0] * s))
    chans = [np.asarray(Image.fromarray((pm[..., c] * 255).astype(np.uint8)).resize((w, h), Image.LANCZOS)).astype(float) / 255
             for c in range(4)]
    r, g, b, al = chans
    safe = np.maximum(al, 1e-4)
    rgb = np.stack([r / safe, g / safe, b / safe], 2)
    alpha = (al > 0.42).astype(float)
    out = np.concatenate([np.clip(rgb, 0, 1), alpha[..., None]], 2)
    return (out * 255).astype(np.uint8)


def outline(rgba, color=(18, 14, 12)):
    solid = rgba[..., 3] > 0
    grown = solid.copy()
    grown[1:] |= solid[:-1]; grown[:-1] |= solid[1:]
    grown[:, 1:] |= solid[:, :-1]; grown[:, :-1] |= solid[:, 1:]
    ring = grown & ~solid
    rgba[ring] = color + (255,)
    return rgba


def build(enemy, sheet, anims, scale, cell, baseline, mode=None, do_outline=True):
    """anims : [(nom_godot, ligne_source, fps, boucle)]."""
    cw, ch = cell
    cols = max(len(FR[sheet][src]) for _, src, _, _ in anims)
    img = np.zeros((ch * len(anims), cw * cols, 4), np.uint8)
    spec = {"texture": f"{enemy}.png", "cell": [cw, ch], "hframes": cols, "vframes": len(anims),
            "baseline": baseline, "animations": {}}
    for row, (gname, src, fps, loop) in enumerate(anims):
        frames = FR[sheet][src]
        bottom = BAND_BOTTOM[sheet][src]
        idx = []
        for i, f in enumerate(frames):
            raw = np.asarray(Image.open(f["file"]))
            if mode:
                raw = tint(raw, mode)
            small = downscale(raw, scale)
            if do_outline:
                small = outline(small)
            # placement : ancre du corps au centre de la cellule, ligne de sol sur baseline
            ax = (f["anchor_x"] - f["x0"]) * scale
            band_bottom_in_crop = (bottom - f["y0"]) * scale
            px = int(round(cw / 2 - ax))
            py = int(round(baseline - band_bottom_in_crop))
            canvas = np.zeros((ch, cw, 4), np.uint8)
            h, w = small.shape[:2]
            x0, y0 = max(0, px), max(0, py)
            sx0, sy0 = x0 - px, y0 - py
            x1, y1 = min(cw, px + w), min(ch, py + h)
            if x1 > x0 and y1 > y0:
                canvas[y0:y1, x0:x1] = small[sy0:sy0 + (y1 - y0), sx0:sx0 + (x1 - x0)]
            img[row * ch:(row + 1) * ch, i * cw:(i + 1) * cw] = canvas
            idx.append(row * cols + i)
        spec["animations"][gname] = {"frames": idx, "fps": fps, "loop": loop}
    Image.fromarray(img).save(f"{OUT}/{enemy}.png")
    return spec


specs = {}
specs["reine"] = build("reine", "abeille", [
    ("Fly", "hover", 12, True), ("Dive", "swoop", 12, True), ("Attack", "stinger", 12, False),
    ("Summon", "summon", 10, False), ("Hurt", "hit", 12, False), ("Dead", "death", 9, False)],
    scale=0.30, cell=(168, 88), baseline=82)
specs["scarabee"] = build("scarabee", "scarabee", [
    ("Idle", "idle", 6, True), ("Walk", "walk", 10, True), ("Charge", "claw", 14, True),
    ("Fire", "ranged", 10, False), ("Hurt", "hit", 12, False), ("Dead", "death", 9, False)],
    scale=0.30, cell=(136, 72), baseline=66)
specs["fourmi"] = build("fourmi", "scarabee", [
    ("Walk", "walk", 10, True), ("Charge", "walk", 18, True), ("Hurt", "hit", 12, False),
    ("Dead", "death", 12, False)],
    scale=0.17, cell=(72, 40), baseline=36, mode="fourmi")
specs["cracheur"] = build("cracheur", "abeille", [
    ("Fly", "hover", 14, True), ("Attack", "stinger", 14, False), ("Dead", "death", 12, False)],
    scale=0.15, cell=(80, 44), baseline=40, mode="guepe")
specs["criquet"] = build("criquet", "abeille", [("Fly", "hover", 16, True)],
    scale=0.085, cell=(28, 22), baseline=20, mode="criquet", do_outline=True)
json.dump(specs, open(f"{OUT}/insectes.json", "w"), indent=1)
print({k: (v["cell"], v["hframes"], v["vframes"]) for k, v in specs.items()})
