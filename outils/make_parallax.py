"""Parallaxes des 3 niveaux : un panorama lointain tiré de l'image des niveaux de TINTO
(nettoyé, réduit en 216 px de haut, voilé de brume) + une couche intermédiaire de silhouettes
dessinée à la main. Sorties : assets/backgrounds/<niveau>/panorama.png et milieu.png."""
import sys, os
import numpy as np
from PIL import Image, ImageFilter, ImageDraw

SRC = sys.argv[1]
OUT = sys.argv[2]
H = 216
src = Image.open(SRC).convert("RGB")

BANDS = {
    # nom : (boîte de découpe, couleur de brume)
    "ruines": ((270, 20, 1408, 234), (150, 185, 170)),
    "canyon": ((270, 260, 1408, 494), (170, 190, 175)),
    "temple": ((0, 520, 1385, 728), (225, 190, 150)),
}


def pixelize(img, colors=64):
    img = img.filter(ImageFilter.GaussianBlur(0.7))          # efface la grille de l'image
    return img.quantize(colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")


def make_panorama(name, box, haze):
    band = src.crop(box)
    w = round(band.width * H / band.height)
    band = band.resize((w, H), Image.LANCZOS)
    band = pixelize(band)
    a = np.asarray(band).astype(float)
    # brume : plus forte en haut (lointain) qu'en bas
    t = np.linspace(0.30, 0.15, H)[:, None, None]
    a = a * (1 - t) + np.array(haze)[None, None, :] * t
    a *= 0.92
    band = Image.fromarray(a.clip(0, 255).astype(np.uint8))
    # bouclage sans couture : image + son miroir
    full = Image.new("RGB", (w * 2, H))
    full.paste(band, (0, 0))
    full.paste(band.transpose(Image.FLIP_LEFT_RIGHT), (w, 0))
    os.makedirs(f"{OUT}/{name}", exist_ok=True)
    full.save(f"{OUT}/{name}/panorama.png")
    return w * 2


rng = np.random.default_rng(3)


def silhouette_layer(name):
    """Couche intermédiaire 384x216 transparente (répétée tous les 384 px) :
    une frange de feuillage et de lianes en haut de l'écran, qui défile plus vite
    que le panorama et donne la profondeur."""
    W = 384
    a = np.zeros((H, W, 4), np.uint8)
    if name == "temple":
        greens = [(40, 70, 40), (60, 100, 50), (90, 140, 60)]
    elif name == "canyon":
        greens = [(36, 70, 34), (58, 104, 44), (100, 150, 60)]
    else:
        greens = [(24, 50, 30), (40, 80, 40), (70, 120, 50)]
    # frange : hauteur qui ondule, bouclée sur 384 px
    for x in range(W):
        depth = 14 + 8 * np.sin(2 * np.pi * x / 96) + 5 * np.sin(2 * np.pi * x / 32 + 1) + rng.integers(0, 4)
        if name == "temple":
            depth *= 0.4
        for y in range(int(depth)):
            k = 0 if y < depth * 0.5 else (1 if y < depth - 2 else 2)
            a[y, x] = greens[k] + (255,)
    # grappes de feuilles sous la frange
    for _ in range(70 if name != "temple" else 25):
        cx, cy = rng.integers(0, W), rng.integers(10, 34)
        r = rng.integers(3, 7)
        for y in range(cy - r, cy + r + 1):
            for x in range(cx - r - 2, cx + r + 3):
                if ((x - cx) / (r + 2)) ** 2 + ((y - cy) / r) ** 2 <= 1 and 0 <= y < H:
                    k = 2 if y < cy - r / 2 else 1
                    a[y, x % W] = greens[k] + (255,)
    # lianes pendantes
    for x0 in range(5, W, 17 + rng.integers(0, 9)):
        length = rng.integers(25, 95)
        for y in range(10, length):
            x = int(x0 + 2.5 * np.sin(y / 7.0 + x0)) % W
            a[y, x] = greens[1] + (255,)
            if y % 7 == 0:
                a[y, (x + 1) % W] = greens[2] + (255,)
                a[y, (x - 1) % W] = greens[2] + (255,)
    Image.fromarray(a, "RGBA").save(f"{OUT}/{name}/milieu.png")


widths = {}
for name, (box, haze) in BANDS.items():
    widths[name] = make_panorama(name, box, haze)
    silhouette_layer(name)
print(widths)
