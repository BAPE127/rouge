"""Hand-built pixel-art environment: hell tilesets, props and stations (raw, 1 atlas px = 2 world units).

Floor / wall / hazard tiles are 32x32 and tile seamlessly; props are 36x60 (pivot 18,56); stations keep the old footprints.
Everything is drawn with hard pixels: bevelled flagstones, dithered shadow, glowing seams.  No resampling anywhere.
"""
import math, random
import numpy as np
from PIL import Image
from pixel_hero import Px, hx, ramp

T = 32

# per-region palettes: stone ramp dark->light, mortar, two accents, wall ramp
PAL = {
    'grove':     dict(stone=['#1d1412', '#2b1d19', '#3a2824', '#4c3630'], mort='#0c0707', acc='#b01a1a', acc2='#e8d8b8', wall=['#120b0b', '#211513', '#33211d', '#4a3029']),
    'cathedral': dict(stone=['#1a1722', '#262233', '#342f45', '#463f5a'], mort='#09080d', acc='#a8142a', acc2='#d0a850', wall=['#0f0d16', '#1b1826', '#2a2638', '#3d3752']),
    'ashen':     dict(stone=['#14100f', '#1f1815', '#2d221d', '#3d2d25'], mort='#060303', acc='#ff6a14', acc2='#ffd060', wall=['#0b0707', '#17100d', '#251915', '#352520']),
    'frozen':    dict(stone=['#1a2a3e', '#273d58', '#36506e', '#4d6a88'], mort='#0a121e', acc='#bdf0ff', acc2='#ffffff', wall=['#101c2e', '#1b2d44', '#2a4260', '#3d5a7a']),
    'abyss':     dict(stone=['#0e0a18', '#171126', '#211936', '#30254a'], mort='#040208', acc='#c030ff', acc2='#ff4a9a', wall=['#07040e', '#0f0a1a', '#1a1230', '#271b44']),
    'hub':       dict(stone=['#2a2224', '#3a2f30', '#4d4040', '#645353'], mort='#120d0e', acc='#ffc850', acc2='#fff0b0', wall=['#1a1315', '#2a2023', '#3c2f32', '#554347']),
}


def C(h): return hx(h)


def hashf(x, y, seed):
    v = (x * 374761393 + y * 668265263 + seed * 2147483647) & 0xFFFFFFFF
    v = (v ^ (v >> 13)) * 1274126177 & 0xFFFFFFFF
    return ((v ^ (v >> 16)) & 0xFFFF) / 65535.0


class Tile:
    def __init__(self, n=T):
        self.n = n
        self.a = np.zeros((n, n, 4), np.uint8); self.a[..., 3] = 255

    def px(self, x, y, col):
        self.a[int(y) % self.n, int(x) % self.n, :3] = col       # wrap -> seamless

    def get(self, x, y): return tuple(self.a[int(y) % self.n, int(x) % self.n, :3])

    def image(self): return Image.fromarray(self.a, 'RGBA')


def flagstones(t, pal, seed, rows=2, wall=False):
    """bevelled flagstone / brick layout with per-stone shade, speckle, mortar and chipped corners"""
    n = t.n; rnd = random.Random(seed)
    ramp4 = [C(c) for c in (pal['wall'] if wall else pal['stone'])]
    mort = C(pal['mort'])
    rh = n // rows
    for r in range(rows):
        k = rnd.randint(9, n - 9)
        cuts = sorted([0, k, n] if rows > 1 else [0, k, n])
        off = rnd.randint(0, 5) if rows > 1 else 0
        for i in range(len(cuts) - 1):
            x0, x1 = cuts[i], cuts[i + 1]
            base = rnd.choice([0, 1, 1, 2])
            for y in range(r * rh, (r + 1) * rh):
                for x in range(x0, x1):
                    lvl = base + (1 if hashf(x, y, seed) > 0.86 else 0) - (1 if hashf(x, y, seed + 9) > 0.9 else 0)
                    if (x + y) % 2 == 0 and hashf(x, y, seed + 3) > 0.75: lvl += 1      # dither speckle
                    lvl = max(0, min(3, lvl))
                    col = ramp4[lvl]
                    ly, lx = y - r * rh, x - x0
                    if ly == 0 or lx == 0: col = ramp4[min(3, lvl + 1)] if (lx + ly) % 2 == 0 or ly == 0 else col          # lit top/left edge
                    if ly == rh - 1 or x == x1 - 1: col = mort
                    elif ly == rh - 2 or x == x1 - 2: col = tuple(int(v * 0.6) for v in col)       # shaded bottom/right
                    t.px(x, y, col)
            t.px(x0, r * rh, mort)                                                                  # chipped corner


def crack(t, rnd, x, y, length, col, col2=None, drift=0.5):
    for _ in range(length):
        t.px(x, y, col)
        if col2 and rnd.random() < 0.5: t.px(x + 1, y, col2)
        x += rnd.choice([-1, 0, 1]) + (1 if rnd.random() < drift * 0.4 else 0)
        y += rnd.choice([0, 1, 1])
    return x, y


def blob(t, rnd, cx, cy, r, col, dither=True):
    for y in range(-r, r + 1):
        for x in range(-r, r + 1):
            d = math.hypot(x, y * 1.2)
            if d <= r and (d < r - 1 or (x + y) % 2 == 0 or not dither): t.px(cx + x, cy + y, col)


def bone(t, x, y, col, vertical=False):
    for i in range(5):
        t.px(x + (0 if vertical else i), y + (i if vertical else 0), col)
    for dx, dy in ((0, -1), (0, 1), (4, -1), (4, 1)):
        t.px(x + (dy if vertical else dx) * (1 if not vertical else 1), y + (dx if vertical else dy), col)


def skull_px(t, x, y, bonec, dark):
    rows = ['.xxx.', 'xxxxx', 'xoxox', 'xxxxx', '.xxx.', '.x.x.']
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch == 'x': t.px(x + i, y + j, bonec)
            elif ch == 'o': t.px(x + i, y + j, dark)


def decorate_floor(t, region, v, pal, rnd):
    acc, acc2 = C(pal['acc']), C(pal['acc2'])
    st = [C(c) for c in pal['stone']]
    if region == 'grove':          # Charnel Reach: bones, blood, teeth
        for _ in range(2 + v % 2): blob(t, rnd, rnd.randint(0, 31), rnd.randint(0, 31), rnd.randint(2, 4), (96, 14, 16))
        for _ in range(2): blob(t, rnd, rnd.randint(0, 31), rnd.randint(0, 31), 1, (150, 26, 26), False)
        for _ in range(1 + (v == 1)): bone(t, rnd.randint(0, 28), rnd.randint(2, 29), (118, 106, 90), rnd.random() < 0.4)
        if v == 3: skull_px(t, rnd.randint(4, 24), rnd.randint(4, 22), (130, 118, 100), (16, 6, 6))
        crack(t, rnd, rnd.randint(2, 29), 0, rnd.randint(10, 22), (8, 4, 4))
    elif region == 'cathedral':    # profaned: red carpet runoff, inverted crosses, blood
        crack(t, rnd, rnd.randint(2, 29), 0, rnd.randint(12, 26), (6, 4, 10))
        if v == 1:                 # inverted cross etched in the floor
            for y in range(6, 26): t.px(16, y, (110, 14, 28))
            for x in range(12, 21): t.px(x, 11, (110, 14, 28))
            t.px(16, 25, (200, 40, 50)); t.px(16, 24, (160, 24, 40))
        if v == 2:
            for _ in range(3): blob(t, rnd, rnd.randint(0, 31), rnd.randint(0, 31), rnd.randint(2, 3), (90, 10, 24))
        if v == 3:
            for i in range(0, 32, 2): t.px(i, 15, (120, 98, 50)); t.px(i + 1, 16, (70, 56, 30))   # gilt inlay, worn
        for _ in range(4): t.px(rnd.randint(0, 31), rnd.randint(0, 31), (140, 20, 36))
    elif region == 'ashen':        # lava seams under black basalt
        for i in range(2 + v % 2):
            sx, sy = rnd.randint(2, 29), rnd.randint(0, 6)
            for s in range(rnd.randint(10, 20)):
                t.px(sx, sy, (255, 106, 20)); t.px(sx + 1, sy, (130, 36, 10))
                if s % 3 == 0: t.px(sx, sy, (255, 208, 96))
                sx += rnd.choice([-1, 0, 1]); sy += 1
        for _ in range(10): t.px(rnd.randint(0, 31), rnd.randint(0, 31), (70, 58, 52))            # ash flecks
        for _ in range(3): t.px(rnd.randint(0, 31), rnd.randint(0, 31), (255, 140, 40))            # embers
    elif region == 'frozen':       # Cocytus: black ice, frost, trapped things
        for _ in range(2 + v % 2):
            crack(t, rnd, rnd.randint(2, 29), rnd.randint(0, 8), rnd.randint(9, 18), (220, 244, 255), (110, 150, 190))
        for _ in range(8): t.px(rnd.randint(0, 31), rnd.randint(0, 31), (240, 252, 255))
        for _ in range(14): t.px(rnd.randint(0, 31), rnd.randint(0, 31), (130, 170, 210))
        if v == 2:
            x0, y0 = rnd.randint(6, 20), rnd.randint(6, 20)
            for dx, dy in ((0, 0), (1, 0), (2, 0), (1, 1), (1, 2), (0, 3), (2, 3)): t.px(x0 + dx, y0 + dy, (16, 26, 44))   # silhouette of something under the ice
    elif region == 'abyss':        # void cracks and watching eyes
        for _ in range(2 + v % 2): crack(t, rnd, rnd.randint(2, 29), rnd.randint(0, 8), rnd.randint(10, 20), (198, 48, 255), (70, 12, 110))
        for _ in range(6): t.px(rnd.randint(0, 31), rnd.randint(0, 31), (46, 30, 78))
        if v == 3:
            ex, ey = rnd.randint(6, 22), rnd.randint(6, 22)
            for dx in range(-3, 4): t.px(ex + dx, ey, (60, 30, 90)); 
            for dx in range(-2, 3): t.px(ex + dx, ey - 1, (150, 40, 210)); t.px(ex + dx, ey + 1, (90, 20, 150))
            t.px(ex, ey, (255, 80, 160))
    else:                          # hub sanctuary: warm stone with gold inlay + candle wax
        for i in range(0, 32): t.px(i, 15 if v % 2 == 0 else 16, (176, 132, 52)); 
        for i in range(0, 32, 2): t.px(i, 14 if v % 2 == 0 else 17, (255, 214, 110))
        for _ in range(5): t.px(rnd.randint(0, 31), rnd.randint(0, 31), (255, 236, 170))


def tile_floor(region, v):
    pal = PAL[region]; t = Tile()
    seed = (sum(map(ord, region)) * 31 + v * 17)
    flagstones(t, pal, seed, rows=2)
    decorate_floor(t, region, v, pal, random.Random(seed * 3 + 1))
    return t.image()


def tile_wall(region, face=False):
    pal = PAL[region]; t = Tile(); rnd = random.Random(sum(map(ord, region)) + (5 if face else 0))
    ramp4 = [C(c) for c in pal['wall']]
    if not face:                    # top-down wall mass: heavy blocks, almost black, lit edge
        flagstones(t, pal, 7 + sum(map(ord, region)), rows=2, wall=True)
        a = t.a[..., :3].astype(np.float32) * 0.78; t.a[..., :3] = a.astype(np.uint8)
        decorate_wall_top(t, region, pal, rnd)
        return t.image()
    # wallface: ledge + brick face + deep shadow, with a motif per region
    flagstones(t, pal, 11 + sum(map(ord, region)), rows=2, wall=True)
    a = t.a[..., :3].astype(np.float32)
    t.a[..., :3] = (a * 0.9).astype(np.uint8)
    for x in range(T):                                                              # stone cornice
        for y in range(0, 5):
            col = ramp4[3] if y == 0 else ramp4[2] if y < 3 else ramp4[1]
            if y == 4: col = C(pal['mort'])
            t.px(x, y, col)
    for y in range(24, T):                                                          # shadow falling toward the floor
        for x in range(T):
            if (x + y) % 2 == 0 or y > 28: t.px(x, y, tuple(int(v * 0.35) for v in t.get(x, y)))
    decorate_wall_face(t, region, pal, rnd)
    return t.image()


def decorate_wall_top(t, region, pal, rnd):
    acc = C(pal['acc'])
    if region == 'grove':
        skull_px(t, rnd.randint(4, 24), rnd.randint(4, 22), (120, 108, 90), (14, 5, 5))
    elif region == 'ashen':
        crack(t, rnd, rnd.randint(4, 27), 0, 30, (255, 106, 20), (120, 30, 8))
    elif region == 'frozen':
        for _ in range(10): t.px(rnd.randint(0, 31), rnd.randint(0, 31), (230, 248, 255))
    elif region == 'abyss':
        crack(t, rnd, rnd.randint(4, 27), 0, 28, (180, 44, 240), (60, 10, 100))
    elif region == 'cathedral':
        for _ in range(3): t.px(rnd.randint(0, 31), rnd.randint(0, 31), (150, 22, 40))
    else:
        for _ in range(4): t.px(rnd.randint(0, 31), rnd.randint(0, 31), (255, 214, 110))


def decorate_wall_face(t, region, pal, rnd):
    acc = C(pal['acc'])
    if region == 'grove':                       # blood runs down the wall
        for x in (4, 13, 22, 28):
            L = rnd.randint(8, 18)
            for y in range(5, 5 + L): t.px(x, y, (120, 16, 18) if y < 5 + L - 1 else (200, 30, 30))
    elif region == 'cathedral':                 # pointed arch niche with a dying red candle-glow
        for y in range(8, 26):
            for x in range(9, 23):
                half = 7 if y > 14 else 7 - (14 - y)
                if abs(x - 15.5) < half: t.px(x, y, (10, 6, 14) if y > 12 else (24, 10, 20))
        for y in range(12, 25): t.px(16, y, (140, 20, 34)); 
        for x in range(13, 19): t.px(x, 16, (140, 20, 34))
        t.px(16, 25, (230, 60, 60))
    elif region == 'ashen':                     # lava seeping at the base
        for x in range(T):
            h = 2 + int(2 * math.sin(x * 0.7) + 2 * hashf(x, 0, 5))
            for y in range(T - h, T): t.px(x, y, (255, 106, 20) if y > T - h + 1 else (255, 214, 100))
        for x in range(0, T, 5): crack(t, rnd, x + 1, 6, 9, (255, 106, 20), (110, 28, 8))
    elif region == 'frozen':                    # icicles
        for x in range(2, T, 4):
            L = rnd.randint(5, 13)
            for y in range(5, 5 + L): t.px(x, y, (210, 240, 255) if y < 5 + L - 2 else (255, 255, 255)); t.px(x + 1, y, (120, 170, 210)) if y < 5 + L - 4 else None
    elif region == 'abyss':
        for x in range(0, T, 6):
            crack(t, rnd, x + 2, 5, 16, (190, 48, 255), (64, 12, 110))
        for _ in range(3):
            ex, ey = rnd.randint(4, 27), rnd.randint(10, 22)
            for dx in range(-2, 3): t.px(ex + dx, ey, (70, 30, 110))
            t.px(ex, ey, (255, 80, 160))
    else:                                       # sanctuary: wall sconce glow
        for y in range(8, 20): t.px(16, y, (120, 90, 50))
        for dx, dy in ((0, -1), (0, -2), (-1, -1), (1, -1), (0, -3)): t.px(16 + dx, 8 + dy, (255, 200, 80) if dy > -3 else (255, 240, 180))


def tile_hazard(region):
    pal = PAL[region]; t = Tile(); rnd = random.Random(404 + sum(map(ord, region)))
    if region == 'grove':               # bone-spike pit: dark blood bed + white spikes
        flagstones(t, pal, 5, rows=2)
        for y in range(T):
            for x in range(T):
                if hashf(x, y, 1) > 0.15: t.px(x, y, (86, 10, 14) if (x + y) % 3 else (120, 18, 22))
        for (sx, sy, h) in ((5, 28, 14), (14, 30, 18), (24, 27, 13), (9, 15, 10), (20, 17, 12), (28, 29, 9)):
            for k in range(h):
                w = max(0, (h - k) // 4)
                for dx in range(-w, w + 1): t.px(sx + dx, sy - k, (214, 204, 180) if dx <= 0 else (140, 128, 108))
            t.px(sx, sy - h, (255, 255, 240))
    elif region == 'cathedral':         # smiting sigil: red pentagram in a ring
        flagstones(t, pal, 6, rows=2)
        c = 15.5
        for y in range(T):
            for x in range(T):
                d = math.hypot(x - c, y - c)
                if 12.5 < d < 14.3: t.px(x, y, (200, 30, 44))
                elif d < 12.5 and (x + y) % 2 == 0: t.px(x, y, tuple(int(v * 0.55) for v in t.get(x, y)))
        pts = [(c + 11 * math.sin(math.radians(a)), c - 11 * math.cos(math.radians(a))) for a in (180, 324, 108, 252, 36)]
        for i in range(5):
            (x0, y0), (x1, y1) = pts[i], pts[(i + 1) % 5]
            for s in range(40):
                f = s / 39; t.px(round(x0 + (x1 - x0) * f), round(y0 + (y1 - y0) * f), (255, 70, 70))
        t.px(16, 16, (255, 230, 160))
    elif region == 'ashen':             # magma
        for y in range(T):
            for x in range(T):
                v = (math.sin(x * 0.55 + y * 0.2) + math.sin(y * 0.6 - x * 0.15) + 2) / 4 + hashf(x, y, 8) * 0.25
                if v > 0.86: col = (255, 232, 130)
                elif v > 0.6: col = (255, 150, 30)
                elif v > 0.34: col = (222, 70, 14)
                else: col = (112, 28, 10)
                t.px(x, y, col)
        for _ in range(6): blob(t, rnd, rnd.randint(0, 31), rnd.randint(0, 31), rnd.randint(2, 3), (40, 22, 18))   # cooling crust islands
    elif region == 'frozen':            # glare ice
        flagstones(t, pal, 9, rows=2)
        for y in range(T):
            for x in range(T):
                if hashf(x, y, 2) > 0.1:
                    v = (x * 2 + y) % 11
                    t.px(x, y, (196, 232, 255) if v > 3 else (150, 200, 240) if v > 1 else (240, 252, 255))
        for _ in range(7): crack(t, rnd, rnd.randint(0, 31), rnd.randint(0, 31), 6, (255, 255, 255), (120, 170, 220))
    elif region == 'abyss':             # void rift
        for y in range(T):
            for x in range(T):
                d = math.hypot(x - 15.5, (y - 15.5) * 1.1); ang = math.atan2(y - 15.5, x - 15.5)
                v = (math.sin(ang * 3 + d * 0.5) + 1) / 2
                if d < 5: col = (6, 2, 12)
                elif d < 8: col = (255, 74, 154) if v > 0.7 else (110, 20, 160)
                elif d < 12: col = (150, 40, 220) if v > 0.5 else (60, 14, 100)
                else: col = (38, 18, 64) if hashf(x, y, 3) > 0.3 else (24, 10, 44)
                t.px(x, y, col)
        t.px(16, 16, (255, 120, 190))
    else:
        flagstones(t, pal, 3, rows=2)
    return t.image()


# ========================================================================= props (36x60, pivot 18,56) ======================
def P(w=36, h=60): return Px(w, h)


def fin(p, pivot=(18, 56)):
    p.outline()
    return p.image(), pivot


def tree_dead(p, cx):
    bark = hx('#3a2a26')
    p.thick((cx, 56), (cx, 30), 9, bark)
    p.poly([(cx - 7, 56), (cx + 7, 56), (cx + 5, 46), (cx - 5, 46)], hx('#2a1c1a'), band=False)
    p.thick((cx, 38), (cx - 13, 22), 5, bark); p.thick((cx - 13, 22), (cx - 16, 10), 3, bark); p.thick((cx - 8, 28), (cx - 17, 28), 3, bark)
    p.thick((cx, 34), (cx + 12, 18), 5, bark); p.thick((cx + 12, 18), (cx + 17, 8), 3, bark); p.thick((cx + 6, 26), (cx + 16, 30), 3, bark)
    p.thick((cx, 30), (cx - 2, 8), 5, bark)
    for (x, y) in ((cx - 2, 7), (cx - 16, 9), (cx + 17, 7)): p.px(x, y, (176, 164, 140)); p.px(x, y - 1, (176, 164, 140))
    for ex in (cx - 2, cx + 2): p.px(ex, 36, (255, 40, 30)); p.px(ex, 37, (160, 20, 20))                          # glowing knot-eyes
    p.rect(cx - 3, 40, cx + 3, 40, (16, 6, 6))
    p.line((cx + 10, 19), (cx + 10, 28), (150, 140, 120)); p.rect(cx + 8, 28, cx + 12, 31, (190, 178, 152)); p.px(cx + 9, 29, (20, 8, 8)); p.px(cx + 11, 29, (20, 8, 8))   # hanging skull


def skull_pile(p, cx):
    spots = [(cx - 11, 48, 1), (cx + 2, 50, 1), (cx - 4, 41, 1.1), (cx + 11, 43, 0.9), (cx - 12, 36, 0.9), (cx + 1, 31, 1.0), (cx - 6, 24, 0.8)]
    for (x, y, s) in spots:
        b = hx('#c8bc9c')
        p.poly([(x - 5 * s, y), (x - 6 * s, y - 6 * s), (x - 3 * s, y - 10 * s), (x + 3 * s, y - 10 * s), (x + 6 * s, y - 6 * s), (x + 5 * s, y), (x + 2 * s, y + 3 * s), (x - 2 * s, y + 3 * s)], b)
        p.rect(round(x - 4 * s), round(y - 6 * s), round(x - 2 * s), round(y - 4 * s), (20, 8, 8)); p.rect(round(x + 2 * s), round(y - 6 * s), round(x + 4 * s), round(y - 4 * s), (20, 8, 8))
        p.px(x - 1 * s, y - 1, (30, 12, 12)); p.px(x + 1 * s, y - 1, (30, 12, 12))
    p.px(cx - 3, 38, (255, 50, 30)); p.px(cx + 3, 36, (255, 50, 30))


def bone_spikes(p, cx):
    for (dx, h, w) in ((-11, 28, 5), (-4, 44, 6), (5, 36, 6), (12, 22, 5), (0, 18, 4)):
        col = hx('#d0c4a4')
        p.poly([(cx + dx - w, 56), (cx + dx - 1, 56 - h), (cx + dx + 1, 56 - h), (cx + dx + w, 56)], col)
        p.line((cx + dx, 56 - h + 2), (cx + dx, 52), hx('#8a7c60'))
    p.poly([(cx - 16, 56), (cx + 16, 56), (cx + 12, 50), (cx - 12, 50)], hx('#4a2a24'), band=False)
    for x in (cx - 9, cx + 4, cx + 10): p.px(x, 52, (170, 20, 24))


def column_broken(p, cx):
    st = hx('#5a5470')
    p.poly([(cx - 11, 56), (cx + 11, 56), (cx + 9, 50), (cx - 9, 50)], hx('#3e3a54'))
    p.poly([(cx - 8, 50), (cx + 8, 50), (cx + 8, 22), (cx + 4, 16), (cx - 2, 20), (cx - 8, 14)], st)
    p.poly([(cx + 8, 50), (cx + 8, 22), (cx + 11, 18), (cx + 11, 50)], hx('#2a2640'), bevel=False, band=False)
    for x in (cx - 4, cx, cx + 4): p.line((x, 24), (x, 48), hx('#2e2a44'))
    p.line((cx - 6, 30), (cx + 2, 38), (10, 8, 16)); p.line((cx + 2, 38), (cx - 3, 46), (10, 8, 16))
    p.px(cx, 34, (200, 30, 44)); p.px(cx, 35, (120, 18, 30))
    p.poly([(cx - 14, 56), (cx - 7, 54), (cx - 9, 59), (cx - 15, 58)], hx('#4a4664'), band=False)


def sarcophagus(p, cx):
    p.poly([(cx - 15, 56), (cx + 15, 56), (cx + 16, 40), (cx - 16, 40)], hx('#4a4466'))
    p.poly([(cx - 17, 40), (cx + 17, 40), (cx + 13, 33), (cx - 13, 33)], hx('#66608a'))
    p.poly([(cx + 4, 36), (cx + 15, 34), (cx + 16, 38), (cx + 5, 40)], hx('#0c0812'), bevel=False, band=False)      # lid shifted: dark gap
    for y in range(43, 54): p.px(cx, y, (170, 24, 40))
    for x in range(cx - 4, cx + 5): p.px(x, 46, (170, 24, 40))
    p.px(cx + 8, 37, (255, 60, 60))


def gargoyle(p, cx):
    p.poly([(cx - 12, 56), (cx + 12, 56), (cx + 10, 46), (cx - 10, 46)], hx('#44405c'))
    body = hx('#5e5878')
    p.poly([(cx - 8, 46), (cx + 8, 46), (cx + 9, 30), (cx + 5, 22), (cx - 5, 22), (cx - 9, 30)], body)
    p.poly([(cx - 9, 34), (cx - 21, 24), (cx - 19, 40), (cx - 9, 42)], hx('#4a4664')); p.poly([(cx + 9, 34), (cx + 21, 24), (cx + 19, 40), (cx + 9, 42)], hx('#4a4664'))
    p.poly([(cx - 6, 22), (cx + 6, 22), (cx + 5, 12), (cx - 5, 12)], hx('#6a6488'))
    p.poly([(cx - 7, 14), (cx - 11, 4), (cx - 4, 12)], hx('#a8a0c0'), bevel=False, band=False); p.poly([(cx + 7, 14), (cx + 11, 4), (cx + 4, 12)], hx('#a8a0c0'), bevel=False, band=False)
    p.px(cx - 3, 17, (255, 50, 50)); p.px(cx + 3, 17, (255, 50, 50)); p.rect(cx - 2, 20, cx + 2, 20, (20, 10, 20))
    p.line((cx - 5, 34), (cx + 4, 40), (14, 10, 22))


def obsidian_spire(p, cx):
    p.poly([(cx - 14, 56), (cx - 7, 26), (cx - 2, 3), (cx + 4, 24), (cx + 14, 56)], hx('#1f1816'))
    p.poly([(cx - 2, 3), (cx + 4, 24), (cx + 14, 56), (cx + 3, 56)], hx('#120c0b'), bevel=False, band=False)
    for (x0, y0, x1, y1) in ((cx - 1, 10, cx - 3, 24), (cx - 3, 24, cx + 1, 36), (cx + 1, 36, cx - 2, 50)): p.line((x0, y0), (x1, y1), (255, 106, 20)); p.line((x0 + 1, y0), (x1 + 1, y1), (140, 40, 10))
    p.px(cx - 3, 24, (255, 220, 100)); p.px(cx + 1, 36, (255, 220, 100))


def lava_vent(p, cx):
    p.poly([(cx - 16, 56), (cx + 16, 56), (cx + 18, 44), (cx + 10, 36), (cx - 10, 36), (cx - 18, 44)], hx('#2a2020'))
    p.poly([(cx - 11, 44), (cx + 11, 44), (cx + 8, 38), (cx - 8, 38)], hx('#ff6a1a'), bevel=False, band=False)
    p.poly([(cx - 6, 42), (cx + 6, 42), (cx + 4, 39), (cx - 4, 39)], hx('#ffd060'), bevel=False, band=False)
    for (x, y) in ((cx - 5, 30), (cx + 3, 24), (cx - 1, 18), (cx + 7, 32), (cx - 9, 24)): p.px(x, y, (255, 160, 40)); p.px(x, y + 1, (255, 90, 20))
    p.px(cx + 1, 12, (255, 200, 80))


def chain_pillar(p, cx):
    p.poly([(cx - 9, 56), (cx + 9, 56), (cx + 8, 8), (cx - 8, 8)], hx('#3a3030'))
    p.poly([(cx - 12, 14), (cx + 12, 14), (cx + 10, 6), (cx - 10, 6)], hx('#4a3c3c'))
    p.poly([(cx - 12, 56), (cx + 12, 56), (cx + 11, 50), (cx - 11, 50)], hx('#4a3c3c'))
    for y in range(18, 48, 6):
        p.rect(cx - 10, y, cx + 10, y + 1, (88, 80, 80)); p.px(cx - 10, y + 1, (30, 20, 20))
    p.rect(cx - 2, 22, cx + 2, 30, (200, 190, 170)); p.px(cx - 1, 25, (20, 8, 8)); p.px(cx + 1, 25, (20, 8, 8))
    p.px(cx, 36, (255, 106, 20)); p.px(cx, 37, (255, 160, 40))


def ice_spire(p, cx):
    p.poly([(cx - 14, 56), (cx - 8, 30), (cx - 3, 4), (cx + 4, 26), (cx + 14, 56)], hx('#7fc0e8'))
    p.poly([(cx - 3, 4), (cx + 4, 26), (cx + 14, 56), (cx + 2, 56)], hx('#4a88b8'), bevel=False, band=False)
    p.poly([(cx - 20, 56), (cx - 14, 40), (cx - 10, 56)], hx('#a8dcf4'))
    p.line((cx - 3, 8), (cx - 6, 36), (240, 252, 255)); p.line((cx - 2, 20), (cx + 4, 44), (190, 228, 250))
    p.px(cx - 3, 4, (255, 255, 255))


def ice_block(p, cx):
    p.poly([(cx - 15, 56), (cx + 15, 56), (cx + 16, 24), (cx + 8, 16), (cx - 8, 16), (cx - 16, 24)], hx('#6fb0d8'))
    p.poly([(cx - 9, 50), (cx + 9, 50), (cx + 10, 24), (cx - 10, 24)], hx('#1c3050'), bevel=False, band=False)             # frozen figure
    p.poly([(cx - 3, 34), (cx + 3, 34), (cx + 3, 28), (cx - 3, 28)], hx('#2a4466'), bevel=False, band=False)
    p.poly([(cx - 8, 26), (cx - 5, 18), (cx - 3, 26)], hx('#2a4466'), bevel=False, band=False); p.poly([(cx + 8, 26), (cx + 5, 18), (cx + 3, 26)], hx('#2a4466'), bevel=False, band=False)
    p.px(cx - 1, 31, (255, 60, 60)); p.px(cx + 1, 31, (255, 60, 60))
    p.line((cx - 12, 22), (cx - 6, 52), (230, 248, 255)); p.line((cx + 12, 28), (cx + 12, 40), (200, 236, 255))


def frozen_saint(p, cx):
    p.poly([(cx - 13, 56), (cx + 13, 56), (cx + 11, 48), (cx - 11, 48)], hx('#587898'))
    p.poly([(cx - 8, 48), (cx + 8, 48), (cx + 6, 22), (cx - 6, 22)], hx('#7aa0c0'))                                   # robed, headless
    p.poly([(cx - 8, 26), (cx - 17, 36), (cx - 13, 38), (cx - 6, 32)], hx('#7aa0c0')); p.poly([(cx + 8, 26), (cx + 17, 36), (cx + 13, 38), (cx + 6, 32)], hx('#7aa0c0'))
    p.poly([(cx - 4, 22), (cx + 4, 22), (cx + 3, 18), (cx - 3, 18)], hx('#587898'), band=False)
    for x in (cx - 6, cx - 1, cx + 5): p.line((x, 26), (x - 1, 46), (190, 224, 246))
    for (x, y) in ((cx - 9, 48), (cx - 4, 50), (cx + 4, 49), (cx + 9, 48)): p.px(x, y, (240, 252, 255)); p.px(x, y + 1, (200, 236, 255))


def void_obelisk(p, cx):
    p.poly([(cx - 10, 56), (cx - 7, 8), (cx, 2), (cx + 7, 8), (cx + 10, 56)], hx('#1a1230'))
    p.poly([(cx, 2), (cx + 7, 8), (cx + 10, 56), (cx + 2, 56)], hx('#0c0818'), bevel=False, band=False)
    for y in range(12, 52, 8):
        p.rect(cx - 4, y, cx + 3, y, (190, 48, 255)); p.px(cx - 2, y + 2, (255, 80, 160)); p.px(cx + 2, y + 2, (190, 48, 255))
    p.poly([(cx - 17, 24), (cx - 14, 18), (cx - 12, 26), (cx - 15, 29)], hx('#30254a')); p.poly([(cx + 14, 14), (cx + 17, 10), (cx + 19, 17), (cx + 16, 20)], hx('#30254a'))


def eye_pod(p, cx):
    p.poly([(cx - 17, 56), (cx + 17, 56), (cx + 15, 36), (cx + 6, 26), (cx - 6, 26), (cx - 15, 36)], hx('#3a1c48'))
    p.poly([(cx - 11, 42), (cx, 33), (cx + 11, 42), (cx, 50)], hx('#e8dcf0'), bevel=False, band=False)
    p.poly([(cx - 5, 41), (cx, 36), (cx + 5, 41), (cx, 47)], hx('#c030ff'), bevel=False, band=False)
    p.rect(cx - 1, 38, cx + 1, 45, (6, 2, 12)); p.px(cx - 3, 38, (255, 255, 255))
    for (x, y) in ((cx - 13, 52), (cx + 12, 50), (cx - 8, 30)): p.px(x, y, (255, 80, 160)); p.px(x, y + 1, (140, 30, 110))
    for x0 in (-14, 14): p.line((cx + x0, 38), (cx + x0 * 1.1, 52), (255, 74, 154))


def tentacles(p, cx):
    col = hx('#2c1a44')
    for (x0, x1, top) in ((-10, -14, 10), (-2, 2, 4), (8, 13, 16), (14, 8, 30), (-15, -6, 32)):
        pts = [(cx + x0, 56)]
        for i in range(1, 6):
            f = i / 5; pts.append((cx + x0 + (x1 - x0) * f + math.sin(f * 5 + x0) * 3, 56 - (56 - top) * f))
        for a, b in zip(pts, pts[1:]): p.thick(a, b, max(2, 6 - 1 * int((56 - a[1]) / 12)), col)
        p.px(pts[-1][0], pts[-1][1], (255, 80, 160))
        for (a, b) in zip(pts[1::2], pts[2::2]): p.px(a[0] + 2, a[1], (190, 48, 255))


def candelabra(p, cx):
    gold = hx('#c89840')
    p.poly([(cx - 8, 56), (cx + 8, 56), (cx + 5, 50), (cx - 5, 50)], gold)
    p.thick((cx, 50), (cx, 24), 3, gold)
    p.thick((cx - 12, 26), (cx + 12, 26), 2, gold)
    p.thick((cx - 12, 26), (cx - 12, 32), 2, gold); p.thick((cx + 12, 26), (cx + 12, 32), 2, gold)
    for x in (cx - 12, cx, cx + 12):
        p.rect(x - 1, 14, x + 1, 24, (232, 220, 190)); p.px(x, 11, (255, 220, 120)); p.px(x, 12, (255, 160, 50)); p.px(x, 10, (255, 250, 220))


def votives(p, cx):
    p.poly([(cx - 15, 56), (cx + 15, 56), (cx + 14, 46), (cx - 14, 46)], hx('#4a3c3c'))
    for (x, y, h) in ((cx - 10, 46, 8), (cx - 3, 46, 12), (cx + 4, 46, 9), (cx + 10, 46, 6), (cx - 6, 46, 5)):
        p.rect(x - 1, y - h, x + 1, y, (224, 210, 180)); p.px(x, y - h - 1, (255, 190, 70)); p.px(x, y - h - 2, (255, 240, 190))


def angel_statue(p, cx):
    p.poly([(cx - 12, 56), (cx + 12, 56), (cx + 10, 48), (cx - 10, 48)], hx('#7a6c70'))
    p.poly([(cx - 7, 48), (cx + 7, 48), (cx + 5, 26), (cx - 5, 26)], hx('#a89aa0'))
    p.poly([(cx - 6, 26), (cx + 6, 26), (cx + 4, 18), (cx - 4, 18)], hx('#b8aaaf'))
    p.poly([(cx - 5, 40), (cx - 19, 20), (cx - 17, 36), (cx - 7, 46)], hx('#c8bcc0')); p.poly([(cx + 5, 40), (cx + 19, 20), (cx + 17, 36), (cx + 7, 46)], hx('#c8bcc0'))
    p.rect(cx - 4, 9, cx + 4, 9, (255, 224, 140)); p.px(cx - 5, 10, (255, 200, 90)); p.px(cx + 5, 10, (255, 200, 90))                 # halo
    p.line((cx - 3, 30), (cx, 44), (120, 106, 110))


PROPS = {
    'grove': (tree_dead, skull_pile, bone_spikes), 'cathedral': (column_broken, sarcophagus, gargoyle),
    'ashen': (obsidian_spire, lava_vent, chain_pillar), 'frozen': (ice_spire, ice_block, frozen_saint),
    'abyss': (void_obelisk, eye_pod, tentacles), 'hub': (candelabra, votives, angel_statue),
}


def prop(region, idx):
    p = P(); PROPS[region][idx - 1](p, 18)
    return fin(p)


# ========================================================================= stations ============================================
def metal_ring(p, cx, cy, rx, ry, col):
    pass


def skull_mark(p, x, y, col=(200, 190, 165)):
    for dx, dy in ((-1, 0), (0, 0), (1, 0), (-1, 1), (1, 1), (0, 1), (-1, 2), (0, 2), (1, 2)): p.px(x + dx, y + dy, col)
    p.px(x - 1, y + 1, (20, 8, 8)); p.px(x + 1, y + 1, (20, 8, 8))


def door(open_):
    p = Px(70, 60); iron = hx('#3a3438'); cx = 35
    p.poly([(2, 58), (68, 58), (68, 10), (58, 4), (12, 4), (2, 10)], hx('#241a1c'))                       # stone frame
    p.poly([(8, 58), (62, 58), (62, 14), (54, 9), (16, 9), (8, 14)], hx('#08040a'), bevel=False, band=False)
    if open_:
        for y in range(12, 58):                                                                         # a seam of dying light beyond
            for x in range(10, 61):
                d = abs(x - cx) / 26
                if d < 1 - (y - 12) / 90 and (x + y) % 2 == 0: p.px(x, y, (200, 150, 60))
        p.poly([(14, 58), (56, 58), (56, 18), (50, 13), (20, 13), (14, 18)], hx('#2a1810'), bevel=False, band=False)
        for y in range(22, 58, 3): p.rect(26, y, 44, y, (96, 52, 24))
        p.px(cx, 30, (255, 230, 140))
    else:
        for x in range(12, 60, 6): p.thick((x, 10), (x, 58), 3, iron)                                  # iron bars
        p.thick((10, 24), (60, 24), 3, iron); p.thick((10, 44), (60, 44), 3, iron)
        for x in range(12, 60, 6):
            for y in (12, 26, 46): p.px(x, y, (255, 60, 30))
        p.poly([(27, 26), (43, 26), (43, 40), (27, 40)], hx('#5a2a2a'))
        skull_mark(p, cx, 29, (210, 196, 170)); p.px(cx - 1, 30, (255, 50, 30)); p.px(cx + 1, 30, (255, 50, 30))
    for x in (2, 62): p.poly([(x, 58), (x + 6, 58), (x + 6, 6), (x, 10)], hx('#3a2c2e'))
    p.outline(); return p.crop((cx, 58))


def chest(open_):
    p = Px(36, 30); w = hx('#3a2a22')
    p.poly([(2, 28), (34, 28), (34, 14), (2, 14)], w)
    for x in (5, 17, 29): p.rect(x, 14, x + 2, 28, (84, 76, 80))
    if open_:
        p.poly([(2, 14), (34, 14), (30, 4), (6, 4)], hx('#2a1c16'), band=False)
        p.poly([(5, 14), (31, 14), (28, 8), (8, 8)], hx('#ffd060'), bevel=False, band=False)
        for (x, y) in ((10, 11), (17, 10), (24, 11), (14, 13)): p.px(x, y, (255, 250, 200))
    else:
        p.poly([(2, 14), (34, 14), (32, 6), (4, 6)], hx('#4a3428'))
        for x in (5, 17, 29): p.rect(x, 6, x + 2, 14, (84, 76, 80))
        p.rect(15, 11, 21, 17, (150, 40, 40)); skull_mark(p, 18, 11, (220, 208, 180))
    p.outline(); return p.crop((18, 28))


def shrine():
    p = Px(40, 56)
    p.poly([(6, 54), (34, 54), (32, 46), (8, 46)], hx('#6a5c60')); p.poly([(10, 46), (30, 46), (28, 36), (12, 36)], hx('#8a7a7e'))
    p.poly([(14, 36), (26, 36), (24, 18), (16, 18)], hx('#b8aaaf'))
    p.poly([(16, 20), (24, 20), (23, 12), (17, 12)], hx('#d0c4c8'))
    p.poly([(15, 28), (2, 14), (4, 30), (14, 34)], hx('#d8ccd0')); p.poly([(25, 28), (38, 14), (36, 30), (26, 34)], hx('#d8ccd0'))
    for x in range(14, 27): p.px(x, 7, (255, 224, 140))
    for x in range(16, 25): p.px(x, 6, (255, 244, 200))
    p.rect(19, 40, 21, 44, (255, 220, 120)); p.px(20, 38, (255, 250, 210))
    p.outline(); return p.crop((20, 54))


def stall():
    p = Px(60, 56)
    p.poly([(2, 20), (58, 20), (54, 6), (6, 6)], hx('#5a2a2a'))
    for x in range(6, 56, 8): p.poly([(x, 20), (x + 4, 20), (x + 2, 25)], hx('#8a3a3a'), bevel=False, band=False)
    for x in (6, 52): p.rect(x, 20, x + 2, 52, (74, 56, 44))
    p.poly([(4, 52), (56, 52), (56, 38), (4, 38)], hx('#3a2a22'))
    for x in (12, 26, 40):
        p.poly([(x, 38), (x + 8, 38), (x + 7, 32), (x + 1, 32)], hx('#8a7a60'), band=False)
        p.px(x + 4, 30, (255, 214, 110)); p.px(x + 4, 31, (255, 160, 50))
    p.rect(27, 8, 33, 8, (210, 196, 170)); skull_mark(p, 30, 10)
    for x in (10, 50): p.line((x, 20), (x, 28), (80, 70, 60)); p.rect(x - 1, 28, x + 1, 31, (255, 190, 70))
    p.outline(); return p.crop((30, 52))


def anvil():
    p = Px(46, 36)
    p.poly([(10, 34), (36, 34), (32, 26), (14, 26)], hx('#4a4448'))
    p.poly([(14, 26), (32, 26), (30, 16), (16, 16)], hx('#5a545a'))
    p.poly([(2, 16), (44, 16), (36, 8), (10, 8)], hx('#6c666c')); p.poly([(2, 16), (-2, 16), (6, 10)], hx('#6c666c'), bevel=False)
    p.poly([(12, 9), (34, 9), (32, 6), (14, 6)], hx('#ff8a2a'), bevel=False, band=False)                       # heated bar glowing on the face
    p.px(20, 5, (255, 230, 120)); p.px(26, 4, (255, 180, 60))
    p.outline(); return p.crop((23, 34))


def altar():
    p = Px(52, 50)
    p.poly([(4, 48), (48, 48), (46, 38), (6, 38)], hx('#4a3c3c')); p.poly([(8, 38), (44, 38), (42, 24), (10, 24)], hx('#665656')); p.poly([(4, 24), (48, 24), (46, 18), (6, 18)], hx('#8a7a7a'))
    for x in range(12, 41, 5): p.rect(x, 28, x + 1, 33, (255, 214, 110))                                       # gilt runes
    for x in (10, 42): p.rect(x - 1, 10, x + 1, 18, (232, 220, 190)); p.px(x, 8, (255, 190, 70)); p.px(x, 7, (255, 244, 200))
    p.poly([(21, 18), (31, 18), (29, 8), (23, 8)], hx('#e8d8a8')); p.px(26, 5, (255, 230, 140)); p.px(26, 4, (255, 255, 230))
    p.outline(); return p.crop((26, 48))


def mirror():
    p = Px(40, 56)
    p.poly([(4, 54), (36, 54), (36, 10), (28, 2), (12, 2), (4, 10)], hx('#3a2c34'))
    p.poly([(8, 50), (32, 50), (32, 12), (26, 6), (14, 6), (8, 12)], hx('#3a5a88'), bevel=False, band=False)
    for k in range(0, 40, 3):
        for x in range(9, 32):
            if (x + k) % 9 < 2: p.px(x, 12 + k, (160, 200, 240))
    p.line((12, 14), (28, 46), (200, 230, 255)); p.line((14, 12), (30, 40), (130, 170, 220))
    for (x, y) in ((6, 12), (34, 12), (6, 44), (34, 44)): skull_mark(p, x, y, (196, 184, 160))
    p.outline(); return p.crop((20, 54))


def gate():
    """hell-mouth: a ring of teeth around a bleeding red void"""
    p = Px(82, 78); cx, cy = 41, 42
    for y in range(78):
        for x in range(82):
            d = math.hypot((x - cx) / 1.05, (y - cy) * 1.0)
            if d < 38: p.px(x, y, (60, 18, 22) if (x + y) % 2 else (46, 12, 16))
    p.outline()
    for y in range(78):
        for x in range(82):
            d = math.hypot((x - cx) / 1.05, (y - cy) * 1.0)
            ang = math.atan2(y - cy, x - cx)
            if d < 27:
                v = (math.sin(ang * 4 + d * 0.45) + 1) / 2
                col = (255, 214, 120) if d < 5 else (255, 80, 40) if d < 13 and v > 0.5 else (170, 24, 24) if d < 20 else (82, 8, 14)
                p.px(x, y, col)
    for i in range(24):                                                                                          # teeth
        a = i / 24 * math.tau
        r0 = 28; r1 = 22 if i % 2 == 0 else 24
        p.poly([(cx + math.cos(a - 0.1) * r0, cy + math.sin(a - 0.1) * r0), (cx + math.cos(a) * r1, cy + math.sin(a) * r1), (cx + math.cos(a + 0.1) * r0, cy + math.sin(a + 0.1) * r0)], hx('#e0d4b4'), bevel=False, band=False)
    for i in range(10):                                                                                          # horns
        pass
    for sx in (-1, 1): p.poly([(cx + sx * 30, 14), (cx + sx * 38, 2), (cx + sx * 34, 18), (cx + sx * 26, 20)], hx('#c8bc9c'))
    p.outline(); return p.crop((cx, 74))


def book():
    p = Px(34, 38)
    p.poly([(6, 36), (28, 36), (26, 24), (8, 24)], hx('#3a2c2c')); p.thick((17, 24), (17, 16), 4, hx('#4a3c3c'))
    p.poly([(2, 16), (17, 12), (32, 16), (30, 8), (17, 4), (4, 8)], hx('#6a2a2a'))
    p.poly([(5, 14), (16, 10), (16, 6), (6, 9)], hx('#e8dcc0'), bevel=False, band=False); p.poly([(29, 14), (18, 10), (18, 6), (28, 9)], hx('#e8dcc0'), bevel=False, band=False)
    for k in range(3): p.px(8 + k * 3, 11 - k, (150, 60, 50)); p.px(26 - k * 3, 11 - k, (150, 60, 50))
    p.px(17, 3, (255, 224, 140)); p.px(17, 2, (255, 250, 210)); p.px(15, 4, (255, 200, 90)); p.px(19, 4, (255, 200, 90))
    p.outline(); return p.crop((17, 36))


def crystal():
    p = Px(42, 58)
    p.poly([(8, 56), (34, 56), (30, 48), (12, 48)], hx('#4a4448'))
    p.poly([(12, 48), (30, 48), (32, 26), (21, 6), (10, 26)], hx('#ffe9a8'))
    p.poly([(21, 6), (32, 26), (30, 48), (21, 48)], hx('#e0b860'), bevel=False, band=False)
    p.poly([(16, 40), (21, 40), (21, 14), (17, 24)], hx('#fff8dc'), bevel=False, band=False)
    p.px(21, 3, (255, 255, 255)); p.px(21, 4, (255, 244, 190)); p.px(6, 24, (255, 232, 150)); p.px(36, 30, (255, 232, 150))
    p.outline(); return p.crop((21, 56))


def brazier():
    p = Px(24, 38)
    p.poly([(5, 36), (19, 36), (17, 30), (7, 30)], hx('#3a3438')); p.thick((12, 30), (12, 20), 3, hx('#3a3438'))
    p.poly([(2, 20), (22, 20), (19, 14), (5, 14)], hx('#5a4e52'))
    p.poly([(6, 14), (12, 2), (18, 14)], hx('#ff6a1a'), bevel=False, band=False); p.poly([(8, 14), (12, 6), (16, 14)], hx('#ffb040'), bevel=False, band=False)
    p.poly([(10, 14), (12, 9), (14, 14)], hx('#fff0a0'), bevel=False, band=False)
    p.outline(); return p.crop((12, 36))


def structure(kind):
    return {'door_closed': lambda: door(False), 'door_open': lambda: door(True), 'chest': lambda: chest(False), 'chest_open': lambda: chest(True),
            'shrine': shrine, 'stall': stall, 'anvil': anvil, 'altar': altar, 'mirror': mirror, 'gate': gate, 'book': book, 'crystal': crystal, 'brazier': brazier}[kind]()


STRUCTS = ['door_closed', 'door_open', 'chest', 'chest_open', 'shrine', 'stall', 'anvil', 'altar', 'mirror', 'gate', 'book', 'crystal', 'brazier']


def preview(path):
    regions = list(PAL)
    W = 32 * 4 + 6 * 40 + 80
    sheet = Image.new('RGBA', (1300, 9 * 70 + 40 + len(STRUCTS) * 0), (10, 6, 8, 255))
    y = 4
    for rg in regions:
        x = 4
        for v in range(4): sheet.alpha_composite(tile_floor(rg, v), (x, y)); x += 34
        sheet.alpha_composite(tile_wall(rg), (x, y)); x += 34
        sheet.alpha_composite(tile_wall(rg, True), (x, y)); x += 34
        if rg != 'hub': sheet.alpha_composite(tile_hazard(rg), (x, y)); x += 34
        else: x += 34
        for i in (1, 2, 3):
            im, pv = prop(rg, i); sheet.alpha_composite(im, (x, y + 4)); x += 40
        y += 66
    x = 4
    for k in STRUCTS:
        im, pv = structure(k)
        if x + im.width > 1290: x = 4; y += 80
        sheet.alpha_composite(im, (x, y)); x += im.width + 6
    sheet = sheet.crop((0, 0, 1300, y + 90)).resize((2600, (y + 90) * 2), Image.NEAREST)
    sheet.save(path)


if __name__ == '__main__':
    import sys
    preview(sys.argv[1] if len(sys.argv) > 1 else 'env.png')
