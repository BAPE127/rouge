"""Weapons, effects, runic glyphs, rune icons, UI icons."""
import math, random
from lib import *

def polar(w, h, cx=None, cy=None):
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    cx = w / 2 if cx is None else cx; cy = h / 2 if cy is None else cy
    dx, dy = xx - cx, yy - cy
    return np.sqrt(dx * dx + dy * dy), np.arctan2(dy, dx)

def to_img(a, color=(255, 255, 255)):
    h, w = a.shape
    arr = np.zeros((h, w, 4), np.uint8)
    arr[..., 0], arr[..., 1], arr[..., 2] = color
    arr[..., 3] = (np.clip(a, 0, 1) * 255).astype(np.uint8)
    return Image.fromarray(arr, 'RGBA')

def slash_arc(size=256, span=110, thick=0.34, R=0.46, tail=1.0):
    """crescent sweep pointing along +x; brighter toward leading (+angle) end"""
    r, th = polar(size, size)
    r = r / size; half = math.radians(span / 2)
    t = th / half  # -1..1
    inside = np.abs(t) <= 1
    outer = R
    inner = R - thick * np.cos(np.clip(t, -1, 1) * math.pi / 2) ** 0.8
    a = ((r <= outer) & (r >= inner) & inside).astype(np.float32)
    # soft edges
    edge = np.clip((outer - r) / 0.025, 0, 1) * np.clip((r - inner) / 0.04, 0, 1)
    fade = np.clip((t + 1) / (1.6 * tail), 0, 1) ** 1.3  # transparent at start
    a = edge * fade * inside
    a = np.clip(a * 1.15, 0, 1)
    # bright core near outer edge
    core = np.clip((r - (outer - 0.06)) / 0.06, 0, 1)
    a = np.clip(a + core * a * 0.3, 0, 1)
    return to_img(a)

def streak(w=256, h=48):
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    u = xx / w; v = (yy - h / 2) / (h / 2)
    prof = np.clip(1 - np.abs(v) / (0.15 + 0.85 * (1 - u) ** 0.8 * (u ** 0.35)), 0, 1)
    a = prof ** 0.7 * np.clip(u * 3, 0, 1) * np.clip((1 - u) * 14, 0, 1)
    return to_img(a)

def beam(w=256, h=48):
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    v = np.abs((yy - h / 2 + .5) / (h / 2))
    a = np.clip(1 - v, 0, 1) ** 1.4
    core = np.clip(1 - v * 3.2, 0, 1)
    return to_img(np.clip(a * 0.8 + core, 0, 1))

def ring_img(size=256, w=0.06, r0=0.45, soft=0.5):
    r, _ = polar(size, size); r = r / size
    a = np.clip(1 - np.abs(r - r0) / w, 0, 1) ** soft
    return to_img(a)

def disc_img(size=128, soft=0.9):
    return radial(size, size, soft)

def spark(size=64, pts=4, thin=0.12):
    r, th = polar(size, size); r = r / (size / 2)
    a = np.clip(1 - r, 0, 1) ** 1.6
    star = np.abs(np.cos(th * pts / 2)) ** (1 / thin * 0.15 + 6)
    return to_img(np.clip(a * (0.25 + 1.2 * star), 0, 1))

def smoke(size=96, seed=1):
    n = tileable_noise(size, 3, seed, 3)
    r, _ = polar(size, size); r = r / (size / 2)
    a = np.clip(1 - r, 0, 1) ** 0.8 * (0.5 + n)
    return to_img(np.clip(a * 0.9, 0, 1))

def flame(w=48, h=72):
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    u = (xx - w / 2) / (w / 2); v = yy / h
    width = np.clip(np.sin(np.clip(1 - v, 0, 1) * math.pi * 0.5) ** 0.7, 0, 1) * (1 - 0.2 * np.sin(v * 9))
    a = np.clip(1 - np.abs(u) / (width * 0.9 + 1e-3), 0, 1) ** 0.8 * (v > 0.02)
    return to_img(a)

def shard(w=32, h=56):
    im = new(w, h); d = D(im)
    d.poly([(w / 2, 1), (w - 3, h * .62), (w / 2, h - 2), (3, h * .62)], (255, 255, 255, 255))
    return finish(im, w, h, ol=(30, 60, 110), ow=1.6, blur=3.5)

def drop(w=28, h=40):
    im = new(w, h); d = D(im)
    d.poly([(w / 2, 2), (w - 5, h * .6), (w / 2, h - 3), (5, h * .6)], (255, 255, 255, 255)); d.ell(w / 2, h * .62, w / 2 - 4, w / 2 - 4, (255, 255, 255, 255))
    return finish(im, w, h, ol=(255, 255, 255), ow=0.6, blur=3)

def leaf(w=40, h=24):
    im = new(w, h); d = D(im)
    d.poly([(2, h / 2), (w / 2, 2), (w - 2, h / 2), (w / 2, h - 2)], (255, 255, 255, 255))
    return finish(im, w, h, ol=(40, 90, 40), ow=1.2, blur=3)

def sky_sword(w=44, h=180):
    im = new(w, h); d = D(im)
    d.poly([(w / 2, h - 2), (w / 2 + 9, 40), (w / 2 + 6, 24), (w / 2 - 6, 24), (w / 2 - 9, 40)], (240, 250, 255, 255))
    d.rr(w / 2 - 18, 18, w / 2 + 18, 26, 3, (255, 225, 120, 255)); d.rr(w / 2 - 4, 0, w / 2 + 4, 20, 3, (200, 170, 90, 255))
    return finish(im, w, h, ol=(90, 120, 200), ow=1.8, blur=4)

def giant_spear(w=420, h=70):
    im = new(w, h); d = D(im)
    d.rr(0, h / 2 - 5, w - 90, h / 2 + 5, 4, (230, 210, 150, 255))
    d.poly([(w - 100, h / 2 - 24), (w - 2, h / 2), (w - 100, h / 2 + 24), (w - 80, h / 2)], (255, 250, 230, 255))
    return finish(im, w, h, ol=(255, 200, 90), ow=2.0, blur=4)

def rune_char(idx, size=48):
    rnd = random.Random(1000 + idx * 17)
    im = new(size, size); d = D(im)
    c = size / 2; col = (255, 255, 255, 255)
    d.line([(c, 6), (c, size - 6)], 3.2, col)
    for _ in range(rnd.randint(2, 4)):
        y0 = rnd.uniform(8, size - 20); dy = rnd.uniform(-14, 14); dx = rnd.choice([-1, 1]) * rnd.uniform(8, 16)
        d.line([(c, y0), (c + dx, y0 + dy)], 3.0, col)
        if rnd.random() < .35:
            d.line([(c + dx, y0 + dy), (c + dx * .3, y0 + dy + rnd.uniform(6, 12))], 2.6, col)
    if rnd.random() < .5: d.ell(c, size - 8, 3, 3, col)
    base = im.resize((size, size), Image.LANCZOS)
    glow = base.filter(ImageFilter.GaussianBlur(2.2))
    out = Image.alpha_composite(glow, base)
    return glow_white(out)

def circle_layer_a(n_ticks, size=384, dbl=True, seed=0):
    """outer ring with double lines, ticks, dots"""
    im = new(size, size); d = D(im); c = size / 2; col = (255, 255, 255, 255)
    for (rr_, w) in ((c - 6, 3.4), (c - 16, 2.0)) if dbl else ((c - 8, 3.4),):
        d.arc(c, c, rr_, rr_, 0, 360, w, col)
    rnd = random.Random(seed)
    for i in range(n_ticks):
        a = i / n_ticks * 2 * math.pi
        L = 10 if i % 2 == 0 else 5
        r0 = c - 16 - L; r1 = c - 16
        d.line([(c + math.cos(a) * r0, c + math.sin(a) * r0), (c + math.cos(a) * r1, c + math.sin(a) * r1)], 2.2, col)
    # inner glyph track ring
    d.arc(c, c, c * .78, c * .78, 0, 360, 2.0, col); d.arc(c, c, c * .62, c * .62, 0, 360, 2.0, col)
    for i in range(n_ticks // 2):
        a = (i + .5) / (n_ticks // 2) * 2 * math.pi
        d.ell(c + math.cos(a) * c * .70, c + math.sin(a) * c * .70, 1.6, 1.6, col)
    out = im.resize((size, size), Image.LANCZOS); g = out.filter(ImageFilter.GaussianBlur(2.5))
    return glow_white(Image.alpha_composite(g, out))

def circle_layer_b(n, k, size=320, extra=0):
    im = new(size, size); d = D(im); c = size / 2; col = (255, 255, 255, 255)
    R = c - 8
    pts = [(c + math.cos(i / n * 2 * math.pi - math.pi / 2) * R, c + math.sin(i / n * 2 * math.pi - math.pi / 2) * R) for i in range(n)]
    for i in range(n):
        d.line([pts[i], pts[(i + k) % n]], 2.6, col)
    d.arc(c, c, R, R, 0, 360, 2.6, col)
    d.arc(c, c, R * .5, R * .5, 0, 360, 2.2, col)
    if extra:
        pts2 = [(c + math.cos(i / extra * 2 * math.pi) * R * .5, c + math.sin(i / extra * 2 * math.pi) * R * .5) for i in range(extra)]
        for i in range(extra): d.line([pts2[i], pts2[(i + 2) % extra]], 2.2, col)
    for (x, y) in pts: d.ell(x, y, 4.5, 4.5, col)
    out = im.resize((size, size), Image.LANCZOS); g = out.filter(ImageFilter.GaussianBlur(2.4))
    return glow_white(Image.alpha_composite(g, out))

def sigil(kind, size=192):
    im = new(size, size); d = D(im); c = size / 2; col = (255, 255, 255, 255)
    W = 3.2
    def P(a, r): return (c + math.cos(a) * r, c + math.sin(a) * r)
    if kind == 'cataclysm':
        for k in range(8):
            a = k / 8 * 2 * math.pi; d.line([P(a, 14), P(a, 70)], W, col)
        d.poly([P(-math.pi / 2 + i * 2 * math.pi / 3, 52) for i in range(3)], (0, 0, 0, 0)); 
        for i in range(3): d.line([P(-math.pi / 2 + i * 2.094, 52), P(-math.pi / 2 + (i + 1) * 2.094, 52)], W, col)
        d.arc(c, c, 18, 18, 0, 360, W, col)
    elif kind == 'judgment':
        d.line([(c, 14), (c, size - 20)], W + 1, col); d.line([(c - 30, 60), (c + 30, 60)], W, col)
        for s in (-1, 1):
            d.line([(c + s * 8, 70), (c + s * 46, 40), (c + s * 58, 62)], W, col); d.line([(c + s * 8, 92), (c + s * 36, 82)], W, col)
    elif kind == 'singularity':
        pts = []
        for i in range(90):
            a = i * 0.28; r = 4 + i * 0.75; pts.append(P(a, r))
        d.line(pts, W, col); d.ell(c, c, 6, 6, col)
    elif kind == 'inferno':
        d.poly([P(-math.pi / 2, 70), P(math.pi / 6, 60), P(5 * math.pi / 6, 60)], (0, 0, 0, 0))
        for i in range(3): d.line([P(-math.pi / 2 + i * 2.094, 64), P(-math.pi / 2 + (i + 1) * 2.094, 64)], W, col)
        d.line([(c, c + 36), (c - 22, c + 4), (c - 6, c - 14), (c - 8, c - 44), (c + 10, c - 20), (c + 22, c + 6), (c, c + 36)], W, col)
    elif kind == 'frost':
        for k in range(6):
            a = k / 6 * 2 * math.pi; d.line([P(a, 4), P(a, 70)], W, col)
            for t in (30, 48):
                d.line([P(a, t), P(a + 0.5, t + 14)], 2.6, col); d.line([P(a, t), P(a - 0.5, t + 14)], 2.6, col)
    elif kind == 'spear':
        d.line([(c, 12), (c, size - 12)], W + 1, col); d.poly([(c, 8), (c + 14, 44), (c, 36), (c - 14, 44)], col)
        for i in range(3): d.line([(c - 26, 80 + i * 18), (c, 100 + i * 18), (c + 26, 80 + i * 18)], W, col)
    elif kind == 'bloodmoon':
        d.arc(c, c, 54, 54, 0, 360, W, col)
        d.arc(c - 14, c, 54, 54, 270, 90, W + 1, col)
        d.poly([(c + 30, c - 14), (c + 38, c + 4), (c + 22, c + 4)], col); d.ell(c + 30, c + 10, 10, 10, col)
    elif kind == 'storm':
        d.line([(c + 12, 14), (c - 16, c - 8), (c + 6, c - 4), (c - 20, size - 14)], W + 1.5, col)
        for k in range(4):
            a = k / 4 * 2 * math.pi + .4; d.arc(c, c, 66, 66, math.degrees(a), math.degrees(a) + 40, W, col)
    elif kind == 'legion':
        for i in range(5):
            a = -math.pi / 2 + i / 5 * 2 * math.pi
            x, y = P(a, 52); d.ell(x, y, 9, 9, col); d.line([P(a, 52), P(a + 2 * math.pi * 2 / 5, 52)], W, col)
        d.ell(c, c, 12, 12, col)
    elif kind == 'fracture':
        d.arc(c, c, 58, 58, 0, 360, W, col)
        d.poly([(c - 26, c - 44), (c + 26, c - 44), (c, c)], (0, 0, 0, 0))
        for (a, b) in (((c - 26, c - 44), (c + 26, c - 44)), ((c + 26, c - 44), (c, c)), ((c, c), (c - 26, c - 44)), ((c - 26, c + 44), (c + 26, c + 44)), ((c + 26, c + 44), (c, c)), ((c, c), (c - 26, c + 44))):
            d.line([a, b], W, col)
        d.line([(c + 50, c - 30), (c + 30, c - 6), (c + 46, c + 6), (c + 24, c + 34)], W, col)
    elif kind == 'worldbreaker':
        d.poly([(c - 60, c + 40), (c - 20, c - 40), (c, c - 4), (c + 20, c - 56), (c + 60, c + 40)], (0, 0, 0, 0))
        d.line([(c - 60, c + 40), (c - 20, c - 40), (c, c - 4), (c + 20, c - 56), (c + 60, c + 40), (c - 60, c + 40)], W, col)
        d.line([(c, c - 4), (c - 8, c + 18), (c + 6, c + 26), (c - 4, c + 40)], W, col)
    elif kind == 'eclipse':
        d.ell(c, c, 40, 40, col); d.ell(c + 10, c - 4, 40, 40, (0, 0, 0, 0))
        arr = np.asarray(im).copy(); hole = Image.new('L', im.size, 0); ImageDraw.Draw(hole).ellipse([(c + 10 - 38) * S, (c - 4 - 38) * S, (c + 10 + 38) * S, (c - 4 + 38) * S], fill=255)
        arr[..., 3] = np.where(np.asarray(hole) > 0, 0, arr[..., 3]); im = Image.fromarray(arr, 'RGBA'); d = D(im)
        for k in range(12):
            a = k / 12 * 2 * math.pi; d.line([P(a, 52), P(a, 66)], W, col)
    out = im.resize((size, size), Image.LANCZOS); g = out.filter(ImageFilter.GaussianBlur(2.2))
    return glow_white(Image.alpha_composite(g, out))

ULT_GLYPHS = {  # id: (ticks, n, k, extra)
    'cataclysm': (24, 8, 3, 0), 'judgment': (28, 7, 2, 0), 'singularity': (20, 9, 4, 5), 'inferno': (24, 6, 2, 3),
    'frost': (30, 6, 2, 6), 'spear': (16, 5, 2, 0), 'bloodmoon': (26, 12, 5, 4), 'storm': (22, 8, 3, 0),
    'legion': (32, 10, 3, 5), 'fracture': (36, 12, 5, 0), 'worldbreaker': (18, 4, 1, 4), 'eclipse': (40, 9, 4, 3),
}

# ---------------- elemental rune icons ----------------
def rune_icon(kind, size=64):
    cols = {'fire': (255, 120, 40), 'ice': (110, 220, 255), 'lightning': (255, 240, 80), 'blood': (230, 40, 70), 'shadow': (170, 90, 255), 'arcane': (120, 140, 255), 'celestial': (255, 225, 120), 'nature': (110, 220, 90)}
    col = cols[kind] + (255,)
    im = new(size, size); d = D(im); c = size / 2
    d.ell(c, c, c - 4, c - 4, (58, 52, 72, 255))
    def detail(d):
        d.arc(c, c, c - 9, c - 9, 0, 360, 1.6, col[:3] + (150,))
        W = 3.4
        if kind == 'fire':
            d.line([(c, c + 16), (c - 12, c + 2), (c - 4, c - 8), (c - 4, c - 20), (c + 6, c - 8), (c + 12, c + 4), (c, c + 16)], W, col)
        elif kind == 'ice':
            for k in range(3):
                a = k / 3 * math.pi; d.line([(c + math.cos(a) * 18, c + math.sin(a) * 18), (c - math.cos(a) * 18, c - math.sin(a) * 18)], W, col)
        elif kind == 'lightning':
            d.line([(c + 6, c - 20), (c - 8, c + 2), (c + 4, c + 2), (c - 6, c + 20)], W + 1, col)
        elif kind == 'blood':
            d.poly([(c, c - 20), (c + 13, c + 4), (c, c + 18), (c - 13, c + 4)], col); d.ell(c, c + 5, 12, 12, col)
        elif kind == 'shadow':
            d.arc(c, c, 16, 16, 40, 320, W + 1, col); d.ell(c + 4, c, 4, 4, col)
        elif kind == 'arcane':
            d.line([(c, c - 20), (c + 17, c + 10), (c - 17, c + 10), (c, c - 20)], W, col); d.ell(c, c, 4, 4, col)
        elif kind == 'celestial':
            d.ell(c, c, 7, 7, col)
            for k in range(8):
                a = k / 8 * 2 * math.pi; d.line([(c + math.cos(a) * 11, c + math.sin(a) * 11), (c + math.cos(a) * 20, c + math.sin(a) * 20)], 2.8, col)
        elif kind == 'nature':
            d.poly([(c - 16, c + 14), (c - 2, c - 18), (c + 16, c - 8), (c + 4, c + 14)], col); d.line([(c - 14, c + 16), (c + 6, c - 6)], 2.6, (58, 52, 72, 255))
    return finish(im, size, size, ol=(20, 14, 28), ow=2.0, blur=4, detail=detail), cols[kind]

# ---------------- weapons ----------------
STEEL = hexc('#c8d4e4'); STEEL2 = hexc('#8a9ab4'); GOLD = hexc('#e8c050'); WOOD = hexc('#7a4a2a'); DARK = hexc('#3a2a4a'); BONE = hexc('#e8e0c8'); PURP = hexc('#8a4acf')

def weapon_img(kind):
    if kind == 'sword':
        w, h, piv = 112, 34, (16, 17); im = new(w, h); d = D(im)
        d.rr(2, 13, 14, 21, 3, WOOD); d.ell(3, 17, 5, 5, GOLD); d.rr(14, 5, 22, 29, 3, GOLD)
        d.poly([(22, 11), (92, 11), (108, 17), (92, 23), (22, 23)], STEEL)
        def det(d): d.line([(26, 17), (90, 17)], 1.6, (255, 255, 255, 200))
    elif kind == 'greatsword':
        w, h, piv = 176, 52, (22, 26); im = new(w, h); d = D(im)
        d.rr(2, 21, 22, 31, 4, WOOD); d.ell(4, 26, 7, 7, GOLD); d.rr(22, 6, 32, 46, 4, GOLD)
        d.poly([(32, 14), (150, 12), (172, 26), (150, 40), (32, 38)], STEEL)
        def det(d):
            d.line([(40, 26), (150, 26)], 2.4, (110, 230, 255, 230))
            for x in (60, 84, 108): d.line([(x, 22), (x + 6, 30)], 2, (110, 230, 255, 230))
    elif kind == 'dagger':
        w, h, piv = 70, 26, (10, 13); im = new(w, h); d = D(im)
        d.rr(2, 10, 12, 16, 3, DARK); d.rr(12, 4, 18, 22, 2, GOLD)
        d.poly([(18, 8), (50, 7), (68, 14), (50, 20), (18, 18)], STEEL)
        def det(d): d.line([(22, 13), (56, 13)], 1.4, (255, 255, 255, 190))
    elif kind == 'axe':
        w, h, piv = 112, 78, (12, 39); im = new(w, h); d = D(im)
        d.rr(2, 35, 100, 43, 3, WOOD)
        d.poly([(66, 38), (74, 6), (104, 2), (112, 38), (104, 74), (74, 70)], STEEL)
        d.poly([(66, 38), (76, 16), (80, 38), (76, 60)], STEEL2)
        def det(d): d.line([(100, 12), (106, 38), (100, 64)], 2, (255, 255, 255, 200))
    elif kind == 'spear':
        w, h, piv = 200, 30, (34, 15); im = new(w, h); d = D(im)
        d.rr(2, 12, 156, 18, 3, WOOD); d.ell(6, 15, 6, 6, GOLD)
        d.poly([(150, 15), (166, 5), (198, 15), (166, 25)], STEEL); d.rr(148, 9, 158, 21, 3, GOLD)
        def det(d): d.line([(164, 15), (192, 15)], 1.6, (255, 255, 255, 200))
    elif kind == 'scythe':
        w, h, piv = 150, 124, (18, 100); im = new(w, h); d = D(im)
        d.line([(10, 104), (118, 28)], 7, WOOD)
        d.poly([(110, 28), (132, 6), (148, 30), (136, 66), (124, 46), (126, 32)], STEEL)
        d.poly([(110, 28), (122, 30), (126, 44), (112, 34)], PURP)
        d.ell(14, 100, 8, 8, PURP)
        def det(d): d.line([(130, 14), (142, 32), (132, 56)], 1.8, (255, 255, 255, 190)); d.ell(118, 36, 3, 3, (255, 120, 255, 255))
    elif kind == 'staff':
        w, h, piv = 128, 44, (16, 22); im = new(w, h); d = D(im)
        d.line([(4, 22), (96, 22)], 6, WOOD); d.line([(80, 22), (92, 12), (104, 16)], 4, WOOD); d.line([(80, 22), (92, 32), (104, 28)], 4, WOOD)
        d.ell(108, 22, 14, 14, (120, 140, 255, 255)); d.ell(108, 22, 7, 7, (230, 240, 255, 255))
        def det(d): d.ell(104, 17, 3, 3, (255, 255, 255, 230))
    return finish(im, w, h, ow=1.8, blur=3.5, detail=det), piv

# ---------------- ui/map icons ----------------
def icon(kind, size=48):
    im = new(size, size); d = D(im); c = size / 2; det = None
    G = GOLD; Sv = STEEL
    if kind == 'helm':
        d.ell(c, c - 2, 17, 17, STEEL2); d.rr(c - 17, c - 2, c + 17, c + 18, 4, STEEL2); d.rr(c - 14, c - 2, c + 14, c + 5, 2, DARK); d.rr(c - 3, c - 18, c + 3, c + 18, 2, G)
    elif kind == 'chest':
        d.rr(c - 17, c - 14, c + 17, c + 18, 6, STEEL2); d.rr(c - 22, c - 14, c - 12, c - 2, 4, STEEL); d.rr(c + 12, c - 14, c + 22, c - 2, 4, STEEL); d.rr(c - 4, c - 10, c + 4, c + 16, 2, G)
    elif kind == 'gloves':
        d.rr(c - 14, c - 6, c + 14, c + 18, 6, STEEL2); 
        for i in range(4): d.rr(c - 14 + i * 7.5, c - 20, c - 8 + i * 7.5, c - 2, 3, STEEL2)
        d.rr(c - 15, c + 12, c + 15, c + 20, 3, G)
    elif kind == 'boots':
        d.rr(c - 10, c - 20, c + 4, c + 8, 4, STEEL2); d.rr(c - 10, c + 2, c + 20, c + 18, 6, STEEL2); d.rr(c - 12, c - 20, c + 6, c - 12, 3, G)
    elif kind == 'amulet':
        d.line([(c - 18, c - 18), (c, c + 4), (c + 18, c - 18)], 3, G); d.ell(c, c + 8, 11, 11, G); d.ell(c, c + 8, 6, 6, (230, 60, 110, 255))
    elif kind == 'ring':
        d.ell(c, c + 4, 15, 15, G); d.ell(c, c + 4, 8, 8, (0, 0, 0, 0))
        arr = np.asarray(im).copy(); hole = Image.new('L', im.size, 0); ImageDraw.Draw(hole).ellipse([(c - 8) * S, (c + 4 - 8) * S, (c + 8) * S, (c + 4 + 8) * S], fill=255)
        arr[..., 3] = np.where(np.asarray(hole) > 0, 0, arr[..., 3]); im = Image.fromarray(arr, 'RGBA'); d = D(im)
        d.poly([(c, c - 18), (c + 7, c - 10), (c, c - 4), (c - 7, c - 10)], (110, 230, 255, 255))
    elif kind == 'relic':
        d.poly([(c, c - 20), (c + 14, c - 2), (c, c + 20), (c - 14, c - 2)], (150, 110, 255, 255)); d.poly([(c, c - 20), (c + 5, c - 2), (c, c + 20), (c - 5, c - 2)], (210, 190, 255, 255))
        d.arc(c, c, 21, 21, 0, 360, 1.8, G)
    elif kind == 'heart':
        d.ell(c - 9, c - 5, 10, 10, (230, 50, 80, 255)); d.ell(c + 9, c - 5, 10, 10, (230, 50, 80, 255)); d.poly([(c - 18, c), (c + 18, c), (c, c + 20)], (230, 50, 80, 255))
        det = lambda d: d.ell(c - 10, c - 9, 3, 3, (255, 200, 210, 255))
    elif kind == 'shard':
        d.poly([(c, c - 21), (c + 12, c - 4), (c + 6, c + 20), (c - 6, c + 20), (c - 12, c - 4)], (170, 90, 255, 255)); det = lambda d: d.line([(c, c - 16), (c + 3, c + 14)], 2, (240, 210, 255, 255))
    elif kind == 'coin':
        d.ell(c, c, 17, 17, G); det = lambda d: (d.ell(c, c, 11, 11, shade(G, .8)), d.rr(c - 2, c - 8, c + 2, c + 8, 1, G))
    elif kind == 'ember':
        d.poly([(c, c - 20), (c + 14, c + 6), (c, c + 20), (c - 14, c + 6)], (255, 130, 40, 255)); det = lambda d: d.ell(c, c + 2, 6, 8, (255, 230, 130, 255))
    elif kind == 'potion':
        d.rr(c - 6, c - 20, c + 6, c - 8, 2, hexc('#c8a070')); d.ell(c, c + 6, 16, 15, (230, 50, 80, 255)); det = lambda d: d.ell(c - 6, c + 1, 4, 4, (255, 200, 210, 255))
    elif kind == 'n_combat':
        d.line([(c - 14, c + 14), (c + 12, c - 14)], 5, STEEL); d.line([(c + 14, c + 14), (c - 12, c - 14)], 5, STEEL); d.rr(c - 18, c + 8, c - 8, c + 14, 2, G); d.rr(c + 8, c + 8, c + 18, c + 14, 2, G)
    elif kind == 'n_elite':
        d.ell(c, c - 3, 15, 14, BONE); d.rr(c - 9, c + 6, c + 9, c + 18, 4, BONE); det = lambda d: (d.ell(c - 6, c - 3, 4, 5, (150, 20, 40, 255)), d.ell(c + 6, c - 3, 4, 5, (150, 20, 40, 255)))
    elif kind == 'n_shop':
        d.rr(c - 14, c - 6, c + 14, c + 18, 5, hexc('#a0703a')); d.arc(c, c - 6, 9, 11, 180, 360, 3, hexc('#a0703a')); det = lambda d: d.ell(c, c + 6, 5, 5, G)
    elif kind == 'n_heal':
        d.poly([(c, c - 20), (c + 13, c + 2), (c, c + 18), (c - 13, c + 2)], (110, 230, 130, 255)); det = lambda d: (d.rr(c - 2, c - 8, c + 2, c + 8, 1, (255, 255, 255, 255)), d.rr(c - 8, c - 2, c + 8, c + 2, 1, (255, 255, 255, 255)))
    elif kind == 'n_treasure':
        d.rr(c - 18, c - 8, c + 18, c + 16, 5, hexc('#a0703a')); d.rr(c - 18, c - 16, c + 18, c - 2, 6, hexc('#b8844a')); d.rr(c - 3, c - 4, c + 3, c + 6, 1, G)
    elif kind == 'n_boss':
        d.poly([(c - 18, c + 14), (c - 18, c - 10), (c - 8, c + 2), (c, c - 18), (c + 8, c + 2), (c + 18, c - 10), (c + 18, c + 14)], (255, 90, 110, 255)); d.rr(c - 18, c + 10, c + 18, c + 18, 2, G)
    elif kind == 'n_event':
        d.ell(c, c, 17, 17, (120, 140, 255, 255)); det = lambda d: (d.rr(c - 2.5, c - 11, c + 2.5, c + 2, 2, (255, 255, 255, 255)), d.ell(c, c + 8, 3, 3, (255, 255, 255, 255)))
    return finish(im, size, size, ow=1.8, blur=3.5, detail=det)
