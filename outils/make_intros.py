"""Vidéos d'intro des 3 niveaux (assets/videos/intro_N.ogv, Theora + Vorbis, 384x216, 10 s).
Niveau 1 : l'image d'intro de TINTO (camion dans les ruines), zoom lent.
Niveaux 2 et 3 : travelling sur les bandes de l'image des niveaux.
Titre « MISSION N », nom du niveau, briefing en machine à écrire, bande-son synthétisée.
Usage : python3 make_intros.py image_intro.jpg image_niveaux.jpg dossier_sortie"""
import sys, os, subprocess
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy.io import wavfile
from scipy.signal import lfilter

INTRO_IMG, LEVELS_IMG, OUT = sys.argv[1], sys.argv[2], sys.argv[3]
os.makedirs(OUT, exist_ok=True)
W, H, FPS, DUR = 384, 216, 24, 10.0
N = int(FPS * DUR)
TOP_BAR, BOTTOM_BAR = 14, 38
BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
REG = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
f_mission = ImageFont.truetype(BOLD, 24)
f_title = ImageFont.truetype(BOLD, 13)
f_brief = ImageFont.truetype(REG, 10)

MISSIONS = [
    ("MISSION 1", "LES RUINES OUBLIÉES",
     ["Des insectes robots ont envahi les ruines de la jungle.",
      "Un scarabée blindé garde la sortie. En avant, soldat !"]),
    ("MISSION 2", "LA RIVIÈRE DU CANYON",
     ["La nuée remonte la rivière jusqu'au temple.",
      "Traverse le canyon sans tomber à l'eau !"]),
    ("MISSION 3", "LE CŒUR DU TEMPLE",
     ["La Reine mécanique commande toute l'invasion.",
      "Détruis-la et libère la Terre !"]),
]

intro = Image.open(INTRO_IMG).convert("RGB")
levels = Image.open(LEVELS_IMG).convert("RGB")


def ease(t):
    return t * t * (3 - 2 * t)


def frame_source(level, t):
    """Image de fond (384x216) au temps t (0..1)."""
    if level == 0:
        # zoom lent sur le soldat ; on évite le texte du bas de l'image (y > 1300)
        x0a, y0a, wa = 0, 0, 2311
        wb = 1900
        cx, cy = 1330, 680
        x0b, y0b = cx - wb / 2, cy - wb * 9 / 32
        k = ease(t)
        w = wa + (wb - wa) * k
        x0 = x0a + (x0b - x0a) * k
        y0 = y0a + (y0b - y0a) * k
        h = w * 9 / 16
        return intro.resize((W, H), Image.LANCZOS, box=(x0, y0, x0 + w, y0 + h))
    box = (270, 260, 1408, 494) if level == 1 else (0, 520, 1385, 728)
    band = levels.crop(box).filter(ImageFilter.GaussianBlur(0.5))
    bw = band.width * H / band.height
    band_s = band.resize((int(bw), H), Image.LANCZOS)
    k = ease(t)
    x = (band_s.width - W) * (k if level == 1 else 1 - k)
    return band_s.crop((int(x), 0, int(x) + W, H))


def render(level):
    mission, title, brief = MISSIONS[level]
    frames = []
    total_chars = sum(len(l) for l in brief)
    for i in range(N):
        t = i / FPS
        img = frame_source(level, i / (N - 1)).convert("RGBA")
        d = ImageDraw.Draw(img)
        # bandes noires « cinéma »
        d.rectangle((0, 0, W, TOP_BAR), fill=(0, 0, 0, 255))
        d.rectangle((0, H - BOTTOM_BAR, W, H), fill=(0, 0, 0, 255))
        # MISSION N : glisse depuis la gauche
        if t > 0.8:
            k = ease(min(1.0, (t - 0.8) / 0.5))
            x = -180 + (14 + 180) * k
            d.text((x, TOP_BAR + 8), mission, font=f_mission, fill=(255, 215, 70, 255),
                   stroke_width=2, stroke_fill=(0, 0, 0, 255))
        # nom du niveau : apparaît en fondu
        if t > 1.4:
            a = int(255 * min(1.0, (t - 1.4) / 0.6))
            d.text((16, TOP_BAR + 38), title, font=f_title, fill=(255, 255, 255, a),
                   stroke_width=2, stroke_fill=(0, 0, 0, a))
        # briefing en machine à écrire
        if t > 2.6:
            shown = int((t - 2.6) * 30)
            y = H - BOTTOM_BAR + 6
            for line in brief:
                part = line[:max(0, min(len(line), shown))]
                shown -= len(line)
                d.text((12, y), part, font=f_brief, fill=(210, 255, 210, 255))
                y += 14
            if int(t * 4) % 2 == 0 and (t - 2.6) * 30 < total_chars:
                pass
        # fondus d'entrée et de sortie
        fade = min(1.0, t / 0.7, (DUR - t) / 0.7)
        if fade < 1.0:
            black = Image.new("RGBA", (W, H), (0, 0, 0, int(255 * (1 - max(fade, 0)))))
            img = Image.alpha_composite(img, black)
        frames.append(img.convert("RGB"))
    return frames


# ---------------------------------------------------------------- bande-son
SR = 44100


def soundtrack(level, typing_start=2.6):
    rng = np.random.default_rng(level)
    t = np.arange(int(SR * DUR)) / SR
    root = [110.0, 98.0, 87.31][level]               # la, sol, fa : de plus en plus grave
    out = np.zeros_like(t)
    # nappe sombre (accord mineur), monte doucement
    for mult, g in ((1, 0.35), (1.189, 0.2), (1.498, 0.25), (2, 0.12)):
        ph = 2 * np.pi * root * mult * t
        saw = 2 * ((root * mult * t) % 1) - 1
        out += g * (0.6 * np.sin(ph) + 0.4 * saw)
    out = lfilter([0.04], [1, -0.96], out) * np.clip(t / 3.0, 0, 1)
    # timbale au moment du titre
    def hit(at, gain, f0=70):
        n = int(SR * 0.8); tt = np.arange(n) / SR
        s = np.sin(2 * np.pi * np.cumsum(f0 + 60 * np.exp(-tt * 12)) / SR) * np.exp(-tt * 4)
        i = int(at * SR); out[i:i + n] += gain * s[:len(out) - i]
    hit(0.8, 1.4); hit(1.4, 0.9, 60)
    # cliquetis de la machine à écrire
    for k in range(int((DUR - typing_start - 1.5) * 30 * 0.8)):
        at = typing_start + k / 30.0 / 0.8
        n = 300; i = int(at * SR)
        if i + n < len(out):
            out[i:i + n] += 0.12 * rng.uniform(-1, 1, n) * np.exp(-np.arange(n) / 40)
    # roulement de caisse claire qui monte à la fin
    for k in range(40):
        at = 7.6 + k * 0.045
        n = 1500; i = int(at * SR)
        if i + n < len(out):
            out[i:i + n] += (0.08 + 0.4 * k / 40) * rng.uniform(-1, 1, n) * np.exp(-np.arange(n) / 300)
    hit(9.4, 1.6, 55)
    out *= np.clip((DUR - t) / 0.4, 0, 1)
    out = out / np.max(np.abs(out)) * 0.8
    return (out * 32767).astype(np.int16)


for level in range(3):
    frames = render(level)
    wav = f"/tmp/intro_{level + 1}.wav"
    wavfile.write(wav, SR, soundtrack(level))
    dst = f"{OUT}/intro_{level + 1}.ogv"
    proc = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24",
                             "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", "-i", wav,
                             "-c:v", "libtheora", "-q:v", "9", "-pix_fmt", "yuv420p",
                             "-c:a", "libvorbis", "-q:a", "5", "-shortest", dst], stdin=subprocess.PIPE)
    for f in frames:
        proc.stdin.write(f.tobytes())
    proc.stdin.close()
    proc.wait()
    frames[int(5.5 * FPS)].save(f"/tmp/intro_{level + 1}_preview.png")
    os.remove(wav)
    print(dst, os.path.getsize(dst) // 1024, "Kio")
