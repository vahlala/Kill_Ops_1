import numpy as np
from PIL import Image
from scipy import ndimage as ndi

def load(f):
    return np.asarray(Image.open(f).convert("RGB")).astype(int)

def bg_candidates(a):
    mx, mn = a.max(2), a.min(2)
    lum = a.mean(2)
    return ((mx - mn) < 14) & (lum > 140)

def foreground(a):
    """Tout ce qui n'est pas relié au bord par du gris clair peu saturé."""
    cand = bg_candidates(a)
    lab, n = ndi.label(cand)
    border = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    bg = np.isin(lab, list(border))
    fg = ~bg
    fg = ndi.binary_opening(fg, iterations=1)
    return fg

def frames_in_band(a, y0, y1, min_area=1500):
    sub = a[y0:y1]
    fg = foreground(sub)
    lab, n = ndi.label(fg, structure=np.ones((3, 3)))
    objs = ndi.find_objects(lab)
    comps = []
    for i, sl in enumerate(objs):
        area = (lab[sl] == i + 1).sum()
        if area >= 80:
            comps.append((sl[1].start, sl[1].stop, sl[0].start, sl[0].stop, area, i + 1))
    # regroupe les composantes proches horizontalement (effets, ailes séparées)
    comps.sort()
    groups = []
    for c in comps:
        if groups and c[0] < groups[-1][1] + 18:
            g = groups[-1]
            groups[-1] = [g[0], max(g[1], c[1]), min(g[2], c[2]), max(g[3], c[3]), g[4] + c[4], g[5] + [c[5]]]
        else:
            groups.append([c[0], c[1], c[2], c[3], c[4], [c[5]]])
    groups = [g for g in groups if g[4] >= min_area and g[0] > 150]
    return fg, lab, groups

def effect_mask(a):
    """Flammes, étincelles, projectiles lumineux, poussière : on les retire (refaits en shaders)."""
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    lum = a.mean(2)
    flame = (lum > 175) & (r - b > 70) & (r > 220)
    hot = (r > 235) & (g > 200) & (b < 170)
    return flame | hot

def body_mask(a):
    fg = foreground(a)
    fg &= ~ndi.binary_dilation(effect_mask(a), iterations=2)
    fg = ndi.binary_opening(fg, iterations=1)
    lab, n = ndi.label(fg, structure=np.ones((3, 3)))
    sizes = ndi.sum(fg, lab, range(1, n + 1))
    keep = np.zeros(n + 1, bool)
    keep[1:] = sizes >= 400
    return keep[lab]
