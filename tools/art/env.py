"""Environment art: floor/wall tiles, props, structures per region."""
import math, random
from lib import *

REGIONS = {
    'grove':     dict(f0='#1f2d1e', f1='#3f5c36', acc='#8acf5a', wall='#16221a', wall2='#2f4a2a', glow='#8aff6a'),
    'cathedral': dict(f0='#2a2540', f1='#524c74', acc='#ffd870', wall='#1c1830', wall2='#3e3860', glow='#ffd870'),
    'ashen':     dict(f0='#241c1a', f1='#4a3a34', acc='#ff7a2a', wall='#150e0e', wall2='#3a2420', glow='#ff7a2a'),
    'frozen':    dict(f0='#2c4868', f1='#8ab8d8', acc='#e8faff', wall='#1c3050', wall2='#4a78a8', glow='#8ae8ff'),
    'abyss':     dict(f0='#150f26', f1='#2c2048', acc='#c04aff', wall='#0a0716', wall2='#241a3e', glow='#e04aff'),
    'hub':       dict(f0='#2e2430', f1='#5a4658', acc='#ffb04a', wall='#1a1220', wall2='#3e3040', glow='#ffb04a'),
}

def tile_floor(region, variant, n=64):
    R = REGIONS[region]; f0 = np.array(hexc(R['f0'])[:3], np.float32); f1 = np.array(hexc(R['f1'])[:3], np.float32)
    n1 = tileable_noise(n, 4, seed=variant * 7 + hash(region) % 97, base=3)
    n2 = tileable_noise(n, 2, seed=variant * 13 + 5, base=10)
    t = np.clip((n1 * 0.8 + n2 * 0.35 - 0.15), 0, 1)[..., None]
    rgb = f0 * (1 - t * .85) + f1 * (t * .85)
    img = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), 'RGB').convert('RGBA')
    big = img.resize((n * 2, n * 2), Image.LANCZOS)
    d = ImageDraw.Draw(big); rnd = random.Random(variant * 31 + len(region)); acc = hexc(R['acc'])
    def wrap(fn):
        for ox in (-n * 2, 0, n * 2):
            for oy in (-n * 2, 0, n * 2): fn(ox, oy)
    if region == 'grove':
        for _ in range(18 + variant * 3):
            x, y = rnd.randint(0, n * 2), rnd.randint(0, n * 2); l = rnd.randint(8, 16); a = rnd.uniform(-1.9, -1.2)
            col = shade(hexc('#4a7a3a'), rnd.uniform(.7, 1.3))
            wrap(lambda ox, oy: d.line([(x + ox, y + oy), (x + ox + math.cos(a) * l, y + oy + math.sin(a) * l)], fill=col, width=2))
    elif region in ('cathedral', 'hub'):
        for gx in range(0, n * 2, n):
            d.line([(gx, 0), (gx, n * 2)], fill=shade(hexc(R['f0']), .6), width=3)
            d.line([(0, gx), (n * 2, gx)], fill=shade(hexc(R['f0']), .6), width=3)
        if variant == 2:
            d.line([(20, 30), (50, 60), (44, 90)], fill=shade(hexc(R['f0']), .5), width=2)
    elif region == 'ashen':
        if variant % 2 == 1:
            pts = [(rnd.randint(0, n * 2), rnd.randint(0, n * 2))]
            for _ in range(5): pts.append((pts[-1][0] + rnd.randint(-22, 22), pts[-1][1] + rnd.randint(-22, 22)))
            d.line(pts, fill=hexc('#ff6a1a'), width=2); d.line(pts, fill=(255, 170, 60, 120), width=1)
    elif region == 'frozen':
        for _ in range(3):
            x, y = rnd.randint(10, n * 2 - 10), rnd.randint(10, n * 2 - 10)
            pts = [(x, y)]
            for _ in range(4): pts.append((pts[-1][0] + rnd.randint(-18, 18), pts[-1][1] + rnd.randint(-18, 18)))
            d.line(pts, fill=(235, 250, 255, 190), width=1)
    elif region == 'abyss':
        for _ in range(10):
            x, y = rnd.randint(0, n * 2), rnd.randint(0, n * 2); r = rnd.choice([1, 1, 2])
            d.ellipse([x - r, y - r, x + r, y + r], fill=(220, 150, 255, 200))
    out = big.resize((n, n), Image.LANCZOS)
    a = np.asarray(out).copy(); a[..., 3] = 255
    return Image.fromarray(a, 'RGBA')

def tile_wall(region, n=64, face=False):
    R = REGIONS[region]; w0 = hexc(R['wall']); w1 = hexc(R['wall2'])
    nz = tileable_noise(n, 3, seed=hash(region) % 50 + 3, base=4)
    rgb = np.array(w0[:3], np.float32) * (1 - nz[..., None]) + np.array(w1[:3], np.float32) * nz[..., None]
    img = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), 'RGB').convert('RGBA')
    d = ImageDraw.Draw(img)
    if face:
        d.rectangle([0, n - 10, n, n], fill=shade(w0, .6)); d.line([(0, n - 10), (n, n - 10)], fill=hexc(R['acc'])[:3] + (90,), width=2)
    d.line([(0, 0), (n, 0)], fill=shade(w1, 1.35), width=2)
    return img

def prop(region, idx):
    R = REGIONS[region]; w, h = 72, 120; im = new(w, h); d = D(im); acc = hexc(R['acc']); wl = hexc(R['wall2']); dk = hexc(R['wall'])
    cx = w / 2; gl = hexc(R['glow'])
    det = None
    if region == 'grove':
        if idx == 1:
            d.rr(cx - 10, 50, cx + 10, 116, 6, hexc('#4a3220')); d.ell(cx, 40, 32, 28, hexc('#2a5a2a')); d.ell(cx - 14, 28, 20, 18, hexc('#3a7a34')); d.ell(cx + 14, 30, 20, 18, hexc('#2f6a2e'))
        elif idx == 2:
            for (x, r) in ((cx - 14, 14), (cx + 12, 18), (cx, 11)): d.rr(x - 3, 90 - r, x + 3, 112, 3, hexc('#d8c8a0')); d.ell(x, 90 - r, r, r * .7, hexc('#c03a6a'))
            det = lambda d: [d.ell(cx - 14 + k * 9, 82 - (k % 2) * 4, 2.5, 2.5, (255, 240, 220, 255)) for k in range(4)]
        else:
            d.ell(cx, 96, 30, 22, hexc('#5a5a58')); d.ell(cx - 6, 88, 20, 14, hexc('#7a7a74')); d.ell(cx + 14, 98, 14, 10, hexc('#3a6a34'))
    elif region == 'cathedral':
        if idx == 1:
            d.rr(cx - 14, 20, cx + 14, 112, 4, hexc('#8a84a8')); d.rr(cx - 20, 8, cx + 20, 24, 4, hexc('#a8a2c8')); d.rr(cx - 20, 100, cx + 20, 116, 4, hexc('#a8a2c8'))
            det = lambda d: [d.line([(cx - 5 + k * 5, 28), (cx - 5 + k * 5, 98)], 1.6, hexc('#5a5478')) for k in range(3)]
        elif idx == 2:
            d.rr(cx - 26, 76, cx + 26, 106, 6, hexc('#6a6488')); d.rr(cx - 22, 66, cx + 22, 80, 4, hexc('#8a84a8')); d.poly([(cx - 10, 66), (cx, 36), (cx + 10, 66)], hexc('#c8c2e0'))
        else:
            d.ell(cx, 112, 24, 8, hexc('#4a4468')); d.rr(cx - 12, 52, cx + 12, 110, 6, hexc('#a8a2c8')); d.ell(cx, 40, 16, 18, hexc('#c8c2e0')); d.poly([(cx - 30, 70), (cx - 12, 56), (cx - 12, 84)], hexc('#d8d2f0')); d.poly([(cx + 30, 70), (cx + 12, 56), (cx + 12, 84)], hexc('#d8d2f0'))
    elif region == 'ashen':
        if idx == 1:
            d.poly([(cx - 22, 116), (cx - 12, 30), (cx, 6), (cx + 10, 36), (cx + 24, 116)], hexc('#2a2024')); d.poly([(cx - 6, 116), (cx, 40), (cx + 8, 116)], hexc('#4a3a40'))
            det = lambda d: d.line([(cx, 30), (cx - 4, 60), (cx + 3, 88)], 2.4, hexc('#ff7a2a'))
        elif idx == 2:
            d.ell(cx, 100, 28, 18, hexc('#3a2a2a')); d.ell(cx, 94, 20, 12, hexc('#ff6a1a')); d.ell(cx, 92, 11, 6, hexc('#ffd060'))
        else:
            d.rr(cx - 22, 84, cx + 22, 114, 6, hexc('#2a2024')); d.rr(cx - 16, 40, cx + 16, 90, 6, hexc('#3a2a30')); d.poly([(cx - 14, 40), (cx, 8), (cx + 14, 40)], hexc('#ff8a2a')); d.poly([(cx - 7, 40), (cx, 20), (cx + 7, 40)], hexc('#ffe070'))
    elif region == 'frozen':
        if idx == 1:
            d.poly([(cx - 24, 116), (cx - 14, 40), (cx - 4, 10), (cx + 6, 48), (cx + 24, 116)], hexc('#9ad8f8')); d.poly([(cx - 4, 10), (cx + 6, 48), (cx + 24, 116), (cx + 4, 116)], hexc('#6ab0e0'))
        elif idx == 2:
            d.ell(cx, 100, 28, 17, hexc('#c8e8f8')); d.ell(cx - 6, 94, 18, 11, hexc('#f0faff')); d.poly([(cx + 8, 90), (cx + 18, 64), (cx + 24, 94)], hexc('#9ad8f8'))
        else:
            d.rr(cx - 12, 56, cx + 12, 112, 6, hexc('#8ab8d8')); d.ell(cx, 46, 15, 16, hexc('#b0d8f0')); d.poly([(cx - 20, 90), (cx - 28, 60), (cx - 12, 80)], hexc('#d8f0ff')); d.ell(cx, 112, 24, 7, hexc('#e8faff'))
    else:  # abyss / hub
        if region == 'hub':
            if idx == 1: d.rr(cx - 10, 50, cx + 10, 116, 6, hexc('#4a3220')); d.ell(cx, 40, 30, 26, hexc('#5a3a5a'))
            elif idx == 2: d.ell(cx, 100, 24, 16, hexc('#5a5058'))
            else: d.rr(cx - 12, 30, cx + 12, 114, 6, hexc('#8a7a90')); d.ell(cx, 24, 14, 16, hexc('#a898b0'))
        elif idx == 1:
            d.poly([(cx - 20, 116), (cx - 8, 40), (cx, 4), (cx + 8, 40), (cx + 20, 116)], hexc('#1a1230')); d.poly([(cx, 4), (cx + 8, 40), (cx + 20, 116), (cx + 4, 116)], hexc('#2c2048'))
            det = lambda d: d.line([(cx, 20), (cx - 2, 100)], 2.2, hexc('#c04aff'))
        elif idx == 2:
            d.ell(cx, 100, 26, 16, hexc('#241a3e')); d.ell(cx, 56, 18, 18, hexc('#2c2048')); det = lambda d: (d.ell(cx, 56, 10, 10, (240, 230, 250, 255)), d.ell(cx, 56, 5, 8, hexc('#c04aff')))
        else:
            d.rr(cx - 16, 20, cx + 16, 114, 4, hexc('#120c24')); d.rr(cx - 10, 30, cx + 10, 40, 2, hexc('#241a3e')); det = lambda d: [d.line([(cx - 8, 52 + k * 16), (cx + 8, 52 + k * 16)], 2.2, hexc('#e04aff')) for k in range(4)]
    return finish(im, w, h, ow=2.4, blur=6, detail=det)

def hazard_tile(region, n=64):
    R = REGIONS[region]; t = tile_floor(region, 1, n).convert('RGBA'); a = np.asarray(t).astype(np.float32)
    col = {'grove': (90, 190, 60), 'cathedral': (255, 220, 120), 'ashen': (255, 110, 30), 'frozen': (170, 230, 255), 'abyss': (200, 70, 255)}.get(region, (255, 255, 255))
    nz = tileable_noise(n, 3, seed=77, base=4)[..., None]
    a[..., :3] = a[..., :3] * 0.3 + np.array(col, np.float32) * (0.45 + 0.4 * nz)
    img = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), 'RGBA')
    d = ImageDraw.Draw(img)
    if region == 'grove':
        for i in range(7):
            x = 6 + i * 9; d.polygon([(x, n - 4), (x + 4, 14 + (i % 3) * 6), (x + 8, n - 4)], fill=(40, 90, 30, 255), outline=(15, 40, 15, 255))
    d.rectangle([0, 0, n - 1, n - 1], outline=col + (255,), width=1)
    return img

def structure(kind):
    det = None
    if kind == 'door_closed' or kind == 'door_open':
        w, h = 140, 120; im = new(w, h); d = D(im); op = kind == 'door_open'
        d.rr(8, 14, 132, 118, 30, hexc('#4a4260')); d.rr(26, 34, 114, 118, 22, (10, 6, 20, 255) if op else hexc('#2a2038'))
        if not op:
            for k in range(3): d.rr(34 + k * 26, 40, 42 + k * 26, 118, 2, hexc('#6a5a80'))
            d.rr(20, 60, 120, 68, 3, hexc('#c8a050'))
        det = (lambda d: [d.ell(70, 80, 30 - k * 8, 34 - k * 8, (150 + k * 30, 110 + k * 40, 255, 80 + k * 50)) for k in range(3)]) if op else None
    elif kind == 'chest' or kind == 'chest_open':
        w, h = 72, 60; im = new(w, h); d = D(im); op = kind == 'chest_open'
        d.rr(6, 26, 66, 56, 8, hexc('#8a5a2a'))
        if op: d.rr(6, 6, 66, 24, 8, hexc('#a8742e')); d.rr(12, 28, 60, 36, 3, (255, 220, 120, 255))
        else: d.rr(6, 10, 66, 32, 10, hexc('#a8742e')); d.rr(32, 26, 40, 38, 2, hexc('#e8c050'))
        d.rr(6, 40, 66, 46, 2, hexc('#e8c050'))
    elif kind == 'shrine':
        w, h = 80, 110; im = new(w, h); d = D(im)
        d.rr(14, 80, 66, 106, 6, hexc('#5a5478')); d.rr(22, 50, 58, 84, 4, hexc('#7a7498')); d.poly([(40, 6), (56, 34), (40, 56), (24, 34)], hexc('#7affb0')); d.poly([(40, 6), (56, 34), (40, 56)], hexc('#4ad88a'))
    elif kind == 'stall':
        w, h = 120, 110; im = new(w, h); d = D(im)
        d.rr(8, 60, 112, 104, 6, hexc('#7a4a2a')); d.poly([(0, 62), (14, 24), (106, 24), (120, 62)], hexc('#a83a4a')); 
        for k in range(4): d.poly([(14 + k * 23, 24), (37 + k * 23, 24), (30 + k * 23, 62), (7 + k * 23, 62)], hexc('#e8d8b0'))
        d.rr(2, 20, 118, 30, 4, hexc('#6a2a30'))
        det = lambda d: [d.ell(30 + k * 30, 78, 8, 8, hexc('#e8c050')) for k in range(3)]
    elif kind == 'anvil':
        w, h = 92, 70; im = new(w, h); d = D(im)
        d.rr(22, 50, 70, 64, 4, hexc('#4a4458')); d.rr(30, 34, 62, 54, 4, hexc('#6a6478')); d.poly([(10, 28), (82, 28), (74, 38), (18, 38)], hexc('#8a849a')); d.poly([(8, 28), (0, 24), (14, 22)], hexc('#8a849a'))
        det = lambda d: d.ell(60, 26, 3, 3, (255, 180, 80, 255))
    elif kind == 'altar':
        w, h = 100, 100; im = new(w, h); d = D(im)
        d.rr(10, 70, 90, 92, 6, hexc('#4a4468')); d.rr(22, 46, 78, 74, 6, hexc('#6a6488')); d.rr(30, 36, 70, 50, 4, hexc('#8a84a8'))
        det = lambda d: [d.ell(50 + (k - 1) * 14, 42, 4, 4, hexc(c)) for k, c in enumerate(('#ff7a2a', '#8ae8ff', '#e04aff'))]
    elif kind == 'mirror':
        w, h = 76, 110; im = new(w, h); d = D(im)
        d.rr(8, 6, 68, 100, 30, hexc('#c8a050')); d.rr(16, 14, 60, 96, 24, hexc('#4a3a7a')); d.rr(22, 96, 54, 108, 3, hexc('#7a5a2a'))
        det = lambda d: d.line([(26, 30), (40, 22), (32, 54)], 2, (200, 220, 255, 150))
    elif kind == 'gate':
        w, h = 160, 150; im = new(w, h); d = D(im)
        d.rr(8, 20, 152, 146, 60, hexc('#3a2a58')); d.rr(26, 40, 134, 146, 46, (14, 8, 30, 255)); d.rr(16, 14, 40, 146, 6, hexc('#5a4a7a')); d.rr(120, 14, 144, 146, 6, hexc('#5a4a7a'))
        det = lambda d: [d.ell(80, 100, 44 - k * 10, 56 - k * 12, (170 + k * 20, 90 + k * 25, 255, 60 + k * 40)) for k in range(4)]
    elif kind == 'book':
        w, h = 64, 72; im = new(w, h); d = D(im)
        d.rr(18, 44, 46, 68, 3, hexc('#5a3a1a')); d.poly([(6, 24), (32, 32), (58, 24), (58, 46), (32, 54), (6, 46)], hexc('#e8d8b0')); d.line([(32, 32), (32, 54)], 2, hexc('#8a6a3a'))
        det = lambda d: [d.line([(12, 30 + k * 5), (28, 34 + k * 5)], 1.4, hexc('#6a4a2a')) for k in range(3)]
    elif kind == 'crystal':
        w, h = 80, 112; im = new(w, h); d = D(im)
        d.ell(40, 100, 28, 8, hexc('#3a3050')); d.poly([(40, 4), (62, 44), (50, 100), (30, 100), (18, 44)], hexc('#8a6aff')); d.poly([(40, 4), (62, 44), (50, 100), (40, 100)], hexc('#6a4ad8'))
    elif kind == 'brazier':
        w, h = 44, 70; im = new(w, h); d = D(im)
        d.rr(18, 36, 26, 66, 2, hexc('#3a2a2a')); d.poly([(4, 24), (40, 24), (30, 40), (14, 40)], hexc('#5a4a4a'))
        d.poly([(22, 0), (34, 18), (22, 28), (10, 18)], hexc('#ff8a2a')); d.poly([(22, 8), (28, 20), (22, 26), (16, 20)], hexc('#ffe070'))
    elif kind == 'dummy_post':
        w, h = 20, 20; im = new(w, h); d = D(im); d.ell(10, 10, 6, 6, hexc('#8a6a3a'))
    else:
        raise KeyError(kind)
    return finish(im, w, h, ow=2.4, blur=5, detail=det)

STRUCTS = ['door_closed', 'door_open', 'chest', 'chest_open', 'shrine', 'stall', 'anvil', 'altar', 'mirror', 'gate', 'book', 'crystal', 'brazier']
