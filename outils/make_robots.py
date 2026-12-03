"""Ennemis robotisés de Kill Ops 1, redessinés en pixel art (procédural, libre de droits).
Mêmes tailles d'images que les anciens sprites, donc les scènes et les hitbox restent valides.
  fourmi.png    5 x (48x24) : marche 0-3, touchée 4
  criquet.png   2 x (20x14) : ailes haut / bas
  cracheur.png  2 x (28x20) : ailes haut / bas
  reine.png     2 x (64x48) : ailes haut / bas
  scarabee.png  6 x (64x40) : marche 0-3, charge 4, tir 5   (nouveau mini-boss)
  acide.png     2 x (8x8)   : boule de plasma
Tous regardent vers la DROITE (le jeu les retourne avec flip_h)."""
import sys, os
import numpy as np
from PIL import Image

OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)


def C(h, a=255):
    h = h.lstrip('#')
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


OUTLINE = C("#14161c")
METAL = [C("#2c333c"), C("#46515e"), C("#66778a"), C("#98abbe"), C("#d0dce8")]   # sombre -> clair
GOLD = [C("#5a3c10"), C("#9a6a18"), C("#d8a830"), C("#f6d870"), C("#fff4c0")]
RED = [C("#7a1010"), C("#d02020"), C("#ff5a3a"), C("#ffd0a0")]
ORANGE = [C("#8a3a08"), C("#e07818"), C("#ffb040"), C("#fff0b0")]
GREEN = [C("#1e4a2a"), C("#2e7a3e"), C("#5ec060"), C("#c0ffb0")]
GLASS = C("#c8eaff", 120)


class Canvas:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.a = np.zeros((h, w, 4), np.uint8)

    def px(self, x, y, c):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < self.w and 0 <= y < self.h:
            self.a[y, x] = c

    def rect(self, x0, y0, x1, y1, c):
        for y in range(int(y0), int(y1) + 1):
            for x in range(int(x0), int(x1) + 1):
                self.px(x, y, c)

    def ellipse(self, cx, cy, rx, ry, ramp, light=(-0.5, -0.6), bands=None):
        """Ellipse pleine ombrée (ramp = couleurs sombre -> claire)."""
        for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
            for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
                dx, dy = (x - cx) / max(rx, 0.5), (y - cy) / max(ry, 0.5)
                d = dx * dx + dy * dy
                if d <= 1.0:
                    shade = 0.55 + (dx * light[0] + dy * light[1]) * 0.6 - d * 0.2
                    k = int(np.clip(shade * len(ramp), 0, len(ramp) - 1))
                    c = ramp[k]
                    if bands and int((x - cx + rx) // bands[0]) % 2 == 1:
                        c = bands[1][k] if k < len(bands[1]) else bands[1][-1]
                    self.px(x, y, c)

    def line(self, x0, y0, x1, y1, c):
        n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
        for i in range(n + 1):
            t = i / n
            self.px(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, c)

    def outline(self, c=OUTLINE):
        """Contour d'un pixel autour de tout ce qui est opaque (style pixel art)."""
        solid = self.a[:, :, 3] > 160
        grown = solid.copy()
        grown[1:, :] |= solid[:-1, :]
        grown[:-1, :] |= solid[1:, :]
        grown[:, 1:] |= solid[:, :-1]
        grown[:, :-1] |= solid[:, 1:]
        ring = grown & ~solid & (self.a[:, :, 3] < 60)
        self.a[ring] = c

    def image(self):
        return Image.fromarray(self.a, "RGBA")


def strip(frames):
    w, h = frames[0].w, frames[0].h
    img = Image.new("RGBA", (w * len(frames), h))
    for i, f in enumerate(frames):
        img.paste(f.image(), (i * w, 0))
    return img


def leg(cv, x, y, dx, dy, knee_up=3):
    """Patte robotique : cuisse + tibia + articulation."""
    kx, ky = x + dx * 0.5, y - knee_up
    cv.line(x, y, kx, ky, METAL[1])
    cv.line(kx, ky, x + dx, y + dy, METAL[2])
    cv.px(kx, ky, METAL[3])
    cv.px(x + dx, y + dy, METAL[0])


# ------------------------------------------------------------------ fourmi robot 48x24
def fourmi(frame):
    cv = Canvas(48, 24)
    hurt = frame == 4
    bob = [0, -1, 0, 1][frame % 4] if not hurt else 0
    phase = frame % 4
    base = 17
    # pattes (derrière le corps : on les dessine d'abord)
    offsets = [(-4, 6), (-1, 6), (3, 6)]
    for i, hip in enumerate((16, 24, 31)):
        swing = [3, 1, -2, 1][(phase + i) % 4] if not hurt else 0
        side = -1 if i == 0 else 1
        leg(cv, hip, base - 2 + bob, (offsets[i][0] + swing) * (1 if i else 1), 6 - bob, knee_up=4)
        leg(cv, hip + 2, base - 2 + bob, (offsets[i][0] - swing), 6 - bob, knee_up=3)
    # abdomen blindé (arrière, à gauche)
    cv.ellipse(10, 12 + bob, 9, 6, METAL, bands=(4, METAL[1:]))
    cv.rect(4, 9 + bob, 16, 9 + bob, METAL[3])
    cv.px(6, 14 + bob, ORANGE[1]); cv.px(8, 14 + bob, ORANGE[1]); cv.px(10, 14 + bob, ORANGE[1])
    # thorax
    cv.ellipse(24, 12 + bob, 6, 4, METAL)
    cv.rect(18, 12 + bob, 20, 13 + bob, METAL[0])          # articulation
    # tête casquée
    cv.ellipse(35, 10 + bob, 6, 5, METAL)
    cv.rect(36, 8 + bob, 40, 10 + bob, RED[1])             # visière
    cv.rect(38, 8 + bob, 39, 9 + bob, RED[3])
    # mandibules métalliques
    cv.line(40, 13 + bob, 45, 15 + bob, METAL[3]); cv.px(45, 14 + bob, METAL[4])
    cv.line(40, 14 + bob, 44, 17 + bob, METAL[2])
    # antenne radio
    cv.line(34, 6 + bob, 37, 1 + bob, METAL[2]); cv.px(37, 1 + bob, RED[2])
    # rivets
    for x in (22, 26):
        cv.px(x, 10 + bob, METAL[4])
    cv.outline()
    img = cv.image()
    if hurt:
        img = img.rotate(180, resample=Image.NEAREST)       # sur le dos, comme avant
        cv2 = Canvas(48, 24); cv2.a = np.asarray(img).copy()
        cv2.a[np.where(cv2.a[:, :, 3] > 0)] = cv2.a[np.where(cv2.a[:, :, 3] > 0)]
        return cv2
    return cv


# ------------------------------------------------------------------ criquet drone 20x14
def criquet(frame):
    cv = Canvas(20, 14)
    up = frame == 0
    # ailes-rotor
    if up:
        cv.ellipse(8, 3, 5, 2, [GLASS, C("#e0f4ff", 170)])
        cv.line(4, 4, 12, 2, C("#90a8b8"))
    else:
        cv.ellipse(8, 9, 5, 1.5, [GLASS, C("#e0f4ff", 170)])
    # pattes sauteuses
    cv.line(7, 9, 4, 12, METAL[1]); cv.line(4, 12, 2, 12, METAL[2])
    cv.line(11, 9, 12, 12, METAL[1])
    # corps
    cv.ellipse(8, 7, 6, 2.5, METAL, bands=(3, [METAL[0], METAL[1], METAL[2]]))
    cv.ellipse(15, 6, 3, 3, METAL)
    cv.px(16, 5, GREEN[3]); cv.px(17, 5, GREEN[2])           # œil LED vert
    cv.line(15, 3, 18, 0, METAL[2])
    cv.px(3, 7, GREEN[2])
    cv.outline()
    return cv


# ------------------------------------------------------------------ cracheur (guêpe canon) 28x20
def cracheur(frame):
    cv = Canvas(28, 20)
    up = frame == 0
    if up:
        cv.ellipse(12, 4, 6, 3, [GLASS, C("#e0f4ff", 170)])
        cv.line(7, 5, 17, 2, C("#90a8b8"))
    else:
        cv.ellipse(12, 12, 6, 2, [GLASS, C("#e0f4ff", 170)])
    # réservoir de plasma (abdomen)
    cv.ellipse(7, 10, 6, 4.5, METAL)
    cv.rect(4, 8, 9, 12, ORANGE[1]); cv.rect(5, 9, 8, 11, ORANGE[2]); cv.px(6, 9, ORANGE[3])
    cv.rect(3, 8, 3, 12, METAL[0]); cv.rect(10, 8, 10, 12, METAL[0])
    # thorax
    cv.ellipse(15, 10, 4, 3, METAL)
    # tête et canon
    cv.ellipse(21, 9, 4, 3.5, METAL)
    cv.px(22, 8, RED[2]); cv.px(23, 8, RED[3])
    cv.rect(23, 11, 26, 12, METAL[1]); cv.px(26, 11, ORANGE[2])
    # pattes repliées
    cv.line(14, 13, 12, 17, METAL[1]); cv.line(17, 13, 18, 17, METAL[1])
    cv.outline()
    return cv


# ------------------------------------------------------------------ reine abeille mécanique 64x48
def reine(frame):
    cv = Canvas(64, 48)
    up = frame == 0
    # ailes mécaniques (cadre + membrane)
    if up:
        for ox, oy, rx, ry in ((24, 9, 12, 8), (32, 7, 10, 7)):
            cv.ellipse(ox, oy, rx, ry, [C("#c8eaff", 90), C("#e8f8ff", 130)])
        cv.line(30, 18, 16, 3, METAL[3]); cv.line(30, 18, 34, 1, METAL[3]); cv.line(16, 3, 34, 1, METAL[2])
    else:
        cv.ellipse(24, 30, 13, 5, [C("#c8eaff", 90), C("#e8f8ff", 130)])
        cv.line(30, 24, 12, 31, METAL[3])
    # pattes pistons
    for i, x in enumerate((30, 35, 40)):
        leg(cv, x, 33, -3 + i * 3, 10, knee_up=3)
    # abdomen rayé or / noir, blindé
    cv.ellipse(16, 27, 15, 11, GOLD, bands=(5, [METAL[0], METAL[0], METAL[1], METAL[2], METAL[2]]))
    cv.rect(4, 22, 26, 22, GOLD[3])
    # dard-canon
    cv.rect(0, 27, 3, 29, METAL[2]); cv.px(0, 28, RED[2])
    # thorax
    cv.ellipse(34, 24, 8, 7, METAL)
    cv.rect(31, 21, 37, 22, GOLD[2])
    # tête
    cv.ellipse(47, 21, 8, 7, METAL)
    cv.ellipse(49, 20, 3.5, 3, RED)                           # gros œil composé
    cv.px(50, 19, RED[3])
    cv.line(53, 25, 58, 28, METAL[3]); cv.line(52, 27, 56, 31, METAL[2])   # mandibules
    # couronne
    for x in (42, 45, 48, 51):
        cv.line(x, 14, x, 10, GOLD[2]); cv.px(x, 9, GOLD[4])
    cv.rect(42, 13, 51, 14, GOLD[3])
    cv.px(46, 12, RED[2])
    # antennes
    cv.line(50, 14, 56, 7, METAL[2]); cv.px(56, 7, RED[2])
    cv.outline()
    return cv


# ------------------------------------------------------------------ scarabée blindé (mini-boss) 64x40
def scarabee(frame):
    cv = Canvas(64, 40)
    walk = frame < 4
    phase = frame % 4
    bob = [0, -1, 0, 1][phase] if walk else 0
    lean = 3 if frame == 4 else 0                            # charge : penché vers l'avant
    # pattes
    for i, hip in enumerate((20, 30, 40)):
        swing = [3, 0, -3, 0][(phase + i) % 4] if walk else (4 if frame == 4 else 0)
        leg(cv, hip + lean, 28 + bob, -2 + swing, 9 - bob, knee_up=4)
        leg(cv, hip + 3 + lean, 28 + bob, 2 - swing, 9 - bob, knee_up=3)
    # carapace
    cv.ellipse(28 + lean, 21 + bob, 22, 11, METAL)
    cv.line(10 + lean, 21 + bob, 46 + lean, 21 + bob, METAL[0])     # ligne des élytres
    for x in range(12, 46, 6):
        cv.px(x + lean, 15 + bob, METAL[4])
    # réacteurs dorsaux
    for i, x in enumerate((16, 27)):
        cv.ellipse(x + lean, 11 + bob, 5, 3.5, GOLD)
        cv.rect(x - 7 + lean, 10 + bob, x - 5 + lean, 12 + bob, METAL[1])
        if frame == 4 or (walk and phase % 2 == i % 2):
            cv.rect(x - 11 + lean, 10 + bob, x - 8 + lean, 12 + bob, ORANGE[2])
            cv.px(x - 12 + lean, 11 + bob, ORANGE[1]); cv.px(x - 8 + lean, 11 + bob, ORANGE[3])
    # tête
    cv.ellipse(50 + lean, 24 + bob, 7, 6, METAL)
    cv.ellipse(52 + lean, 22 + bob, 2.5, 2, RED); cv.px(53 + lean, 21 + bob, RED[3])
    # pinces
    open_ = 3 if frame == 5 else 1
    cv.line(54 + lean, 27 + bob, 61, 26 + bob - open_, METAL[3])
    cv.line(54 + lean, 29 + bob, 61, 31 + bob + open_, METAL[3])
    cv.px(61, 26 + bob - open_, METAL[4]); cv.px(61, 31 + bob + open_, METAL[4])
    if frame == 5:                                           # tir : boule de feu dans la gueule
        cv.ellipse(60, 28, 3, 2.5, ORANGE)
    cv.outline()
    return cv


def plasma(frame):
    cv = Canvas(8, 8)
    r = 3.2 if frame == 0 else 2.8
    cv.ellipse(4, 4, r, r, [ORANGE[0], ORANGE[1], ORANGE[2], ORANGE[3]], light=(-0.2, -0.2))
    cv.px(3, 3, C("#ffffff"))
    return cv


def balise(frame):
    """Balise de point de contrôle 12x24 : rouge (pas encore atteinte) puis verte."""
    cv = Canvas(12, 24)
    cv.rect(5, 6, 6, 21, METAL[2]); cv.px(5, 6, METAL[4])
    cv.rect(2, 20, 9, 23, METAL[1]); cv.rect(2, 20, 9, 20, METAL[3])
    lamp = RED if frame == 0 else GREEN
    cv.ellipse(5.5, 4, 3.5, 3.5, lamp[:4] if len(lamp) >= 4 else lamp)
    cv.px(4, 3, C("#ffffff"))
    if frame == 1:   # petit drapeau
        cv.rect(7, 7, 10, 10, GREEN[2]); cv.rect(7, 7, 10, 7, GREEN[3])
    cv.outline()
    return cv


strip([balise(i) for i in range(2)]).save(f"{OUT}/balise.png")
strip([fourmi(i) for i in range(5)]).save(f"{OUT}/fourmi.png")
strip([criquet(i) for i in range(2)]).save(f"{OUT}/criquet.png")
strip([cracheur(i) for i in range(2)]).save(f"{OUT}/cracheur.png")
strip([reine(i) for i in range(2)]).save(f"{OUT}/reine.png")
strip([scarabee(i) for i in range(6)]).save(f"{OUT}/scarabee.png")
strip([plasma(i) for i in range(2)]).save(f"{OUT}/acide.png")
print("ok")
