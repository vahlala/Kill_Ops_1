"""Découpe les planches de TINTO en images individuelles alignées (pleine résolution)."""
import json, sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
sys.path.insert(0, '.')
from seg import load, foreground

SHEETS = {
    "abeille": ("/mnt/user-data/uploads/1141e3c8-image.jpg",
                [("hover", 53, 243, 5), ("swoop", 288, 472, 6), ("stinger", 524, 725, 6),
                 ("summon", 740, 966, 5), ("hit", 977, 1208, 4), ("death", 1213, 1429, 8)]),
    "scarabee": ("/mnt/user-data/uploads/15606d97-image.jpg",
                 [("idle", 64, 237, 4), ("walk", 301, 473, 6), ("claw", 510, 711, 6),
                  ("ranged", 741, 947, 6), ("hit", 976, 1195, 4), ("death", 1213, 1429, 8)]),
}
PAD = 22
MANUAL = {
    ("abeille", "stinger"): [205, 495, 800, 1100, 1425, 1795, 2260],
    ("abeille", "summon"): [205, 500, 805, 1105, 1420, 1780],
    ("abeille", "hit"): [195, 485, 765, 1065, 1360],
}

out = {}
for name, (path, rows) in SHEETS.items():
    a = load(path)
    H, W = a.shape[:2]
    out[name] = {}
    for anim, y0, y1, n in rows:
        ya, yb = max(0, y0 - PAD), min(H, y1 + PAD)
        band = a[ya:yb].copy()
        fg = foreground(band)
        fg[:, :200] = False
        fg[:40, :380] = False                       # étiquettes de texte
        lab, k = ndi.label(fg, structure=np.ones((3, 3)))
        sizes = ndi.sum(fg, lab, range(1, k + 1))
        keep = np.zeros(k + 1, bool); keep[1:] = sizes >= 350
        fg = keep[lab]
        occ = fg.sum(0).astype(float)
        cols = np.where(occ > 0)[0]
        xs, xe = cols[0], cols[-1]
        pitch = (xe - xs) / n
        cuts = [xs]
        for i in range(1, n):
            exp = int(xs + i * pitch)
            lo, hi = exp - int(pitch * 0.3), exp + int(pitch * 0.3)
            seg = occ[lo:hi]
            # minimum le plus large près de l'endroit attendu
            m = seg.min()
            cands = np.where(seg <= m + 1)[0] + lo
            cuts.append(int(cands[np.argmin(np.abs(cands - exp))]))
        cuts.append(xe + 1)
        if (name, anim) in MANUAL:
            cuts = MANUAL[(name, anim)]
        frames = []
        for i in range(n):
            c0, c1 = cuts[i], cuts[i + 1]
            m = fg[:, c0:c1]
            rgb = band[:, c0:c1]
            lum = rgb.mean(2)
            body = m & (lum < 150)
            ys_, xs_ = np.nonzero(body if body.sum() > 50 else m)
            anchor_x = c0 + float(np.median(xs_))
            rgba = np.zeros(m.shape + (4,), np.uint8)
            rgba[..., :3] = rgb
            rgba[..., 3] = m * 255
            fn = f"full/{name}_{anim}_{i}.png"
            Image.fromarray(rgba).save(fn)
            frames.append({"file": fn, "x0": int(c0), "anchor_x": anchor_x, "y0": int(ya), "w": int(c1 - c0), "h": int(yb - ya)})
        out[name][anim] = frames
        print(name, anim, cuts)
json.dump(out, open("frames.json", "w"), indent=1)
