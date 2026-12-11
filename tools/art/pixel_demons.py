"""Pixel-art demons: every enemy, boss and the training effigy, drawn with the same angular pixel toolkit as the hero.

All sprites are authored at final resolution (1 atlas px == 1 canvas px == 2 world units) and scaled by the per-creature
`k` factor *at draw time of the geometry* (never by resampling), so big creatures get more pixels, not blurrier ones.
"""
import math
import numpy as np
from PIL import Image
from pixel_hero import Px, ramp, hx

DARK = (18, 8, 20)


def lite(c, f):
    return tuple(max(0, min(255, int(v * f))) for v in c)


class Pal:
    """named colour sets"""
    def __init__(self, skin, belly, horn, eye, metal='#5a5560', accent='#ff5a1a'):
        self.skin, self.belly, self.horn, self.eye, self.metal, self.accent = hx(skin), hx(belly), hx(horn), hx(eye), hx(metal), hx(accent)


PAL = {
    'imp':    Pal('#8e2a26', '#c0553c', '#d8caa6', '#ffd23a', '#5a4a48', '#ff5a1a'),
    'ash':    Pal('#5a4c4c', '#8a7466', '#cfc2a8', '#ff6a2a', '#403a42', '#ff7a2a'),
    'ember':  Pal('#a8401c', '#e0702a', '#3a2a2a', '#fff070', '#4a3a36', '#ffb030'),
    'bone':   Pal('#cfc4a6', '#e8dfc4', '#8a7a62', '#ff3030', '#5e564c', '#ff3030'),
    'frost':  Pal('#5a82a8', '#a4c8e0', '#e4f4ff', '#c8f4ff', '#3c5878', '#9ae4ff'),
    'void':   Pal('#4e3878', '#7a5cb0', '#b89aea', '#ff6aef', '#3a2c58', '#e06aff'),
    'flesh':  Pal('#8a4a44', '#c08470', '#d8caa6', '#ffe060', '#4a3a3a', '#ff3a3a'),
    'lava':   Pal('#3a2220', '#6a3a2c', '#1e1414', '#ffb020', '#2a1c1c', '#ff6a10'),
    'gore':   Pal('#7a2a2a', '#a8483c', '#d8caa6', '#ffd23a', '#4a3a3a', '#ff3a2a'),
    'magma':  Pal('#6a3426', '#9a5430', '#2a1a18', '#ffd040', '#3a2622', '#ff8a20'),
    'rot':    Pal('#5e6a3a', '#8e9a58', '#cfc2a0', '#ffe84a', '#4a4a3a', '#a8d040'),
}


class Part:
    pass


def sc(pts, k):
    return [(x * k, y * k) for x, y in pts]


def horns(p, cx, y, k, style, col, side=1):
    """pairs of horns around cx at height y"""
    for sx in (-1, 1):
        if style == 'short':
            p.poly(sc([(cx + sx * 6, y), (cx + sx * 11, y - 8), (cx + sx * 9, y + 1)], 1) if k == 1 else [(cx + sx * 6 * k, y), (cx + sx * 11 * k, y - 8 * k), (cx + sx * 9 * k, y + 1 * k)], col)
        elif style == 'curved':
            p.poly([(cx + sx * 5 * k, y), (cx + sx * 10 * k, y - 4 * k), (cx + sx * 12 * k, y - 11 * k), (cx + sx * 14 * k, y - 4 * k), (cx + sx * 9 * k, y + 2 * k)], col)
        elif style == 'ram':
            p.poly([(cx + sx * 6 * k, y - 1 * k), (cx + sx * 13 * k, y - 4 * k), (cx + sx * 16 * k, y + 3 * k), (cx + sx * 12 * k, y + 8 * k), (cx + sx * 11 * k, y + 3 * k), (cx + sx * 8 * k, y + 1 * k)], col)
        elif style == 'long':
            p.poly([(cx + sx * 5 * k, y), (cx + sx * 8 * k, y - 14 * k), (cx + sx * 12 * k, y - 20 * k), (cx + sx * 10 * k, y - 8 * k), (cx + sx * 8 * k, y + 1 * k)], col)


# ===================================================================== humanoid ===========================================
def humanoid(spec):
    """imp / cultist / robed / summoner / knight / heavy / skeleton share one parametric biped"""
    k = spec.get('k', 1.0)
    pal = PAL[spec['pal']]
    kind = spec['kind']
    W, H = int(54 * k) + 8, int(52 * k) + 8
    cx = W // 2
    gy = H - 6                              # ground line inside the canvas
    parts = {}
    skin, belly, horn, eye, metal, acc = pal.skin, pal.belly, pal.horn, pal.eye, pal.metal, pal.accent
    robe = spec.get('robe')
    # ---------------------------------------------------------------- body
    b = Px(W, H)
    T = lambda pts: [(cx + x * k, gy + y * k) for x, y in pts]     # body-space points (x from centre, y from ground, negative = up)
    if kind in ('imp', 'skeleton', 'cultist'):
        wd = {'imp': 9, 'skeleton': 8, 'cultist': 9}[kind]
        hunch = 4 if kind == 'imp' else 0
        cloth = hx(spec.get('cloth', '#3a2a2a'))
        if kind == 'cultist':
            b.poly(T([(-wd - 2, -34), (wd + 2, -34), (wd + 5, -14), (wd + 8, -1), (-wd - 8, -1), (-wd - 5, -14)]), cloth)
            b.poly(T([(-3, -30), (3, -30), (4, -2), (-4, -2)]), lite(cloth, 1.5), band=False)
            b.poly(T([(-wd - 3, -22), (wd + 3, -22), (wd + 3, -19), (-wd - 3, -19)]), hx('#8a6a44'))       # rope
            for (x, y) in ((-6, -12), (5, -8), (-2, -16)): b.line(T([(x, y)])[0], T([(x + 2, y + 5)])[0], DARK)
        else:
            # legs as part of body (thighs); feet separate
            b.poly(T([(-wd + 1, -16), (-1, -16), (-2, -2), (-wd - 1, -2)]), skin)
            b.poly(T([(1, -16), (wd - 1, -16), (wd + 1, -2), (2, -2)]), skin)
            b.poly(T([(-wd - 1 + hunch, -35), (wd + 1 + hunch, -35), (wd + 3, -22), (wd, -14), (-wd, -14), (-wd - 3, -22)]), skin)       # torso
            b.poly(T([(-wd + 3 + hunch, -30), (wd - 3 + hunch, -30), (wd - 3, -17), (-wd + 3, -17)]), belly)
            for yy in (-27, -23, -19):
                b.line(T([(-wd + 5 + hunch, yy)])[0], T([(wd - 5 + hunch, yy)])[0], lite(skin, 0.7))             # ribs
            for i in range(4):                                                                                    # spine ridge spikes
                b.poly(T([(-wd - 2 - i % 2, -33 + i * 5), (-wd - 6, -31 + i * 5), (-wd - 2, -29 + i * 5)]), horn, bevel=False, band=False)
            if spec.get('loin', True):
                b.poly(T([(-wd, -15), (wd, -15), (wd - 1, -9), (0, -6), (-wd + 1, -9)]), hx(spec.get('cloth', '#2a2024')))
    elif kind == 'robed':
        cloth = hx(spec['cloth']); trim = hx(spec.get('trim', '#c89a3a'))
        b.poly(T([(-7, -36), (7, -36), (11, -22), (15, -1), (-15, -1), (-11, -22)]), cloth)
        b.poly(T([(-3, -34), (3, -34), (5, -1), (-5, -1)]), lite(cloth, 0.7), band=False)
        b.poly(T([(-15, -4), (15, -4), (16, -1), (-16, -1)]), trim, band=False)
        b.poly(T([(-9, -37), (9, -37), (7, -31), (-7, -31)]), trim, band=False)
        for yy in (-24, -16):
            b.poly(T([(-12, yy), (12, yy), (12, yy + 2), (-12, yy + 2)]), lite(cloth, 1.4), band=False)
        # sigil
        b.line(T([(0, -28)])[0], T([(0, -18)])[0], acc); b.line(T([(-3, -25)])[0], T([(3, -25)])[0], acc); b.px(*T([(0, -29)])[0], (255, 240, 200))
    elif kind in ('knight', 'heavy'):
        hv = kind == 'heavy'
        w = 14 if hv else 10
        a1 = hx(spec.get('armor', '#5a5560'))
        b.poly(T([(-w + 1, -18), (-1, -18), (-2, -2), (-w, -2)]), lite(a1, 0.8))
        b.poly(T([(1, -18), (w - 1, -18), (w, -2), (2, -2)]), lite(a1, 0.8))
        b.poly(T([(-w - 2, -38), (w + 2, -38), (w + 4, -26), (w, -14), (-w, -14), (-w - 4, -26)]), a1 if not hv else skin)
        if hv:
            b.poly(T([(-w + 3, -33), (w - 3, -33), (w - 4, -18), (-w + 4, -18)]), belly)
            for (x, y) in ((-6, -27), (5, -22), (-2, -20)): b.line(T([(x, y)])[0], T([(x + 3, y + 5)])[0], hx(spec.get('crack', '#ff6a1a')))     # glowing cracks
            for i in range(5): b.poly(T([(-w - 3, -36 + i * 4), (-w - 8, -34 + i * 4), (-w - 3, -32 + i * 4)]), horn, bevel=False, band=False)
        else:
            b.poly(T([(-w + 2, -36), (w - 2, -36), (w - 3, -20), (-w + 3, -20)]), lite(a1, 1.25))
            b.poly(T([(-w - 2, -22), (w + 2, -22), (w + 2, -18), (-w - 2, -18)]), acc, band=False)
            for x in (-w + 1, w - 1): b.px(*T([(x, -30)])[0], (255, 220, 170))
        b.poly(T([(-w - 1, -16), (w + 1, -16), (w, -9), (0, -5), (-w, -9)]), hx(spec.get('cloth', '#2a2024')))
    p = b
    p.outline()
    parts['body'] = (p.image(), (cx, gy))

    # ---------------------------------------------------------------- head
    HW = int(40 * k) + 6
    extra = int(34 * k) if spec.get('antlers') else 0
    hh = Px(HW, HW + extra)
    hcx, hcy = HW // 2, HW - 6 + extra          # chin / neck point
    Hh = lambda pts: [(hcx + x * k, hcy + y * k) for x, y in pts]
    head = spec['head']
    if head == 'imp':
        horns(hh, hcx, hcy - 20 * k, k, spec.get('horns', 'curved'), horn)
        for sx in (-1, 1):                                                                                      # pointed ears
            hh.poly(Hh([(sx * 9, -16), (sx * 20, -20), (sx * 10, -8)]), skin)
        hh.poly(Hh([(-9, -24), (9, -24), (11, -12), (7, 0), (-7, 0), (-11, -12)]), skin)
        hh.poly(Hh([(-7, -9), (7, -9), (6, -2), (-6, -2)]), belly, band=False)
        for sx in (-1, 1):
            hh.rect(*[int(v) for v in (hcx + sx * 5 * k - 2, hcy - 17 * k, hcx + sx * 5 * k + 1, hcy - 15 * k)], eye)
            hh.line(Hh([(sx * 8, -20)])[0], Hh([(sx * 2, -18)])[0], DARK)
        for x in (-5, -2, 2, 5): hh.poly(Hh([(x - 1, -8), (x, -5), (x + 1, -8)]), (240, 232, 210), bevel=False, band=False)     # fangs
    elif head == 'skull':
        horns(hh, hcx, hcy - 20 * k, k, spec.get('horns', 'short'), horn)
        hh.poly(Hh([(-10, -24), (10, -24), (12, -14), (8, -8), (7, 0), (-7, 0), (-8, -8), (-12, -14)]), skin)
        for sx in (-1, 1):
            hh.poly(Hh([(sx * 7 - 3, -18), (sx * 7 + 3, -18), (sx * 7 + 3, -11), (sx * 7 - 3, -11)]), DARK, bevel=False, band=False)
            hh.px(hcx + sx * 7 * k, hcy - 15 * k, eye); hh.px(hcx + sx * 7 * k, hcy - 14 * k, eye)
        hh.poly(Hh([(-1, -10), (1, -10), (2, -6), (-2, -6)]), DARK, bevel=False, band=False)
        for x in range(-6, 7, 3): hh.line(Hh([(x, -4)])[0], Hh([(x, 0)])[0], DARK)
    elif head == 'hood':
        c = hx(spec['cloth'])
        hh.poly(Hh([(-13, 0), (-12, -18), (-6, -28), (0, -31), (6, -28), (12, -18), (13, 0)]), c)
        hh.poly(Hh([(-8, -5), (8, -5), (7, -22), (0, -26), (-7, -22)]), (10, 4, 16), bevel=False, band=False)
        for sx in (-1, 1):
            hh.rect(*[int(v) for v in (hcx + sx * 4 * k - 1, hcy - 15 * k, hcx + sx * 4 * k + 1, hcy - 14 * k)], eye)
        if spec.get('fangs'): [hh.px(hcx + x * k, hcy - 8 * k, (240, 232, 210)) for x in (-3, 0, 3)]
        horns(hh, hcx, hcy - 24 * k, k, spec.get('horns', 'none'), horn)
    elif head == 'helm':
        a1 = hx(spec.get('armor', '#5a5560'))
        horns(hh, hcx, hcy - 22 * k, k, spec.get('horns', 'ram'), horn)
        hh.poly(Hh([(-11, -26), (11, -26), (12, -10), (8, 0), (-8, 0), (-12, -10)]), a1)
        hh.poly(Hh([(-9, -17), (9, -17), (8, -12), (-8, -12)]), DARK, bevel=False, band=False)
        for sx in (-1, 1): hh.rect(*[int(v) for v in (hcx + sx * 4 * k - 1, hcy - 16 * k, hcx + sx * 4 * k + 1, hcy - 14 * k)], eye)
        hh.line(Hh([(0, -26)])[0], Hh([(0, -17)])[0], lite(a1, 0.6))
    elif head == 'brute':
        if spec.get('antlers'):
            for sx in (-1, 1):
                for (x0, y0, x1, y1, w) in ((8, -18, 14, -34, 4), (14, -34, 12, -52, 3), (12, -52, 8, -62, 2), (13, -42, 24, -50, 3), (24, -50, 30, -60, 2), (12, -28, 24, -30, 3), (24, -30, 32, -38, 2), (11, -58, 20, -66, 2)):
                    hh.thick(Hh([(sx * x0, y0)])[0], Hh([(sx * x1, y1)])[0], max(2, int(w * k * 0.7)), horn)
                for (x1, y1) in ((8, -62), (30, -60), (32, -38), (20, -66)):
                    hh.px(*Hh([(sx * x1, y1 - 1)])[0], acc); hh.px(*Hh([(sx * x1, y1 - 2)])[0], (255, 255, 200))
        else:
            horns(hh, hcx, hcy - 18 * k, k, spec.get('horns', 'ram'), horn)
        hh.poly(Hh([(-12, -18), (12, -18), (14, -8), (10, 0), (-10, 0), (-14, -8)]), skin)
        hh.poly(Hh([(-10, -3), (10, -3), (9, 2), (-9, 2)]), lite(skin, 0.6), band=False)
        for sx in (-1, 1):
            hh.poly(Hh([(sx * 4, -13), (sx * 9, -14), (sx * 8, -10), (sx * 4, -10)]), eye, bevel=False, band=False)
            hh.line(Hh([(sx * 10, -17)])[0], Hh([(sx * 3, -14)])[0], DARK)
        for x in (-7, -3, 3, 7): hh.poly(Hh([(x - 1, -3), (x, -8), (x + 1, -3)]), (240, 232, 210), bevel=False, band=False)
    hh.outline()
    parts['head'] = (hh.image(), (hcx, hcy))

    # ---------------------------------------------------------------- arm
    AW, AH = int(26 * k) + 6, int(40 * k) + 6
    a = Px(AW, AH)
    ax = AW // 2
    A_ = lambda pts: [(ax + x * k, 4 + y * k) for x, y in pts]
    ak = spec.get('arm', 'claw')
    if ak == 'claw':
        a.poly(A_([(-3, 0), (3, 0), (3, 13), (-3, 13)]), skin)
        a.poly(A_([(-3, 13), (3, 13), (4, 21), (-4, 21)]), skin)
        for sx in (-3, 0, 3): a.poly(A_([(sx - 1, 21), (sx + 1, 21), (sx + (1 if sx > 0 else -1 if sx < 0 else 0), 28)]), horn, bevel=False, band=False)
    elif ak == 'bone':
        a.thick(A_([(0, 0)])[0], A_([(0, 12)])[0], 3, skin); a.thick(A_([(0, 12)])[0], A_([(0, 24)])[0], 3, skin)
        a.poly(A_([(-3, 24), (3, 24), (4, 30), (-4, 30)]), skin)
    elif ak == 'sleeve':
        c = hx(spec['cloth'])
        a.poly(A_([(-5, 0), (5, 0), (7, 16), (9, 24), (-9, 24), (-7, 16)]), c)
        a.poly(A_([(-3, 24), (3, 24), (3, 31), (-3, 31)]), skin if kind != 'robed' else pal.skin)
        if spec.get('staff'):
            a.thick(A_([(0, 30)])[0], A_([(0, -4)])[0] if False else (ax, 1), 3, hx('#4a3424'))
    elif ak in ('plate', 'fist'):
        fh = ak == 'fist'
        a1 = hx(spec.get('armor', '#5a5560')) if not fh else skin
        w2 = 7 if fh else 5
        a.poly(A_([(-w2 - 3, -1), (w2 + 3, -1), (w2 + 4, 8), (-w2 - 4, 8)]), hx(spec.get('armor', '#5a5560')) if not fh else lite(skin, 1.1))
        a.poly(A_([(-w2, 8), (w2, 8), (w2 + 1, 20), (-w2 - 1, 20)]), a1)
        a.poly(A_([(-w2 - 2, 20), (w2 + 2, 20), (w2 + 3, 30), (0, 33), (-w2 - 3, 30)]), lite(a1, 1.1))
        if not fh: a.line(A_([(-w2, 14)])[0], A_([(w2, 14)])[0], acc)
        else:
            for sx in (-4, 0, 4): a.poly(A_([(sx - 1, 31), (sx + 1, 31), (sx, 36)]), horn, bevel=False, band=False)
    a.outline()
    parts['arm'] = (a.image(), (ax, 6))

    # ---------------------------------------------------------------- foot
    FW, FH = int(24 * k) + 6, int(14 * k) + 6
    f = Px(FW, FH)
    fx_ = FW // 2
    Fp = lambda pts: [(fx_ + x * k, 3 + y * k) for x, y in pts]
    if kind in ('robed', 'cultist'):
        f.poly(Fp([(-5, 0), (5, 0), (7, 7), (-7, 7)]), hx(spec.get('boot', '#241820')))
    elif kind in ('knight', 'heavy'):
        f.poly(Fp([(-6, 0), (6, 0), (8, 8), (-8, 8)]), lite(hx(spec.get('armor', '#5a5560')), 0.85))
        for sx in (-5, 0, 5): f.poly(Fp([(sx - 1, 8), (sx + 1, 8), (sx, 11)]), horn, bevel=False, band=False)
    else:
        f.poly(Fp([(-5, 0), (5, 0), (7, 6), (9, 9), (-7, 9), (-6, 6)]), skin)
        for sx in (-5, -1, 3): f.poly(Fp([(sx - 1, 9), (sx + 1, 9), (sx + 1, 12), (sx - 1, 12)]), horn, bevel=False, band=False)
    f.outline()
    parts['foot'] = (f.image(), (fx_, 3))

    # ---------------------------------------------------------------- tail / wings / shield
    rig = dict(neck=int(36 * k), sx=int(10 * k), sy=int(33 * k), hip=int(5 * k), top=int(60 * k), hx=0, wings=0, tail=False, shield=False, wy=int(30 * k), wx=int(4 * k))
    if kind == 'imp':
        t = Px(int(34 * k) + 6, int(22 * k) + 6)
        for fr in (0, 1):
            t = Px(int(34 * k) + 6, int(22 * k) + 6)
            Tp = lambda pts: [(3 + x * k, 11 * k + 3 + (y + (3 if fr else -3) * (x / 30.0)) * k) for x, y in pts]
            t.poly(Tp([(0, -2), (12, -4), (24, -2), (30, 2), (24, 6), (12, 0), (0, 2)]), skin)
            t.poly(Tp([(26, -3), (34, 2), (26, 7)]), acc, bevel=False, band=False)
            t.outline()
            parts['tail_%d' % fr] = (t.image(), (int(3 + 1 * k), int(11 * k + 3)))
        rig['tail'] = True
        rig['tx'] = int(7 * k)
        rig['ty'] = int(14 * k)
    if spec.get('wings'):
        parts.update(bat_wings(spec, pal, k))
        rig['wings'] = 1
        rig['wy'] = int(30 * k)
    if spec.get('shield'):
        sh = Px(int(24 * k) + 6, int(34 * k) + 6)
        s1 = hx(spec.get('shield_col', '#4a4650'))
        S_ = lambda pts: [(3 + x * k, 3 + y * k) for x, y in pts]
        sh.poly(S_([(0, 2), (22, 2), (22, 20), (11, 33), (0, 20)]), s1)
        sh.poly(S_([(3, 5), (19, 5), (19, 19), (11, 29), (3, 19)]), lite(s1, 1.3), band=False)
        sh.poly(S_([(8, 10), (14, 10), (14, 14), (11, 17), (8, 14)]), (230, 220, 190), bevel=False, band=False)
        sh.px(3 + 9 * k, 3 + 12 * k, DARK); sh.px(3 + 13 * k, 3 + 12 * k, DARK)
        for pts in ([(0, 2), (-3, -1), (3, 2)], [(22, 2), (25, -1), (19, 2)]):
            sh.poly(S_(pts), hx(spec.get('horn_col', '#d8caa6')), bevel=False, band=False)
        sh.outline()
        parts['shield'] = (sh.image(), (3, int(3 + 14 * k)))
        rig['shield'] = True
    rig['k'] = k
    return parts, rig


def bat_wings(spec, pal, k, frames=2, dim=None):
    """bat / demon wing (membrane stretched over finger bones), 2 flap frames; root at right edge, pointing left"""
    out = {}
    skin, belly = pal.skin, pal.belly
    L = int(30 * k * (dim or 1))
    W = L + 14
    for fr in range(frames):
        p = Px(W, int(L * 1.1) + 14)
        rx, ry = W - 6, int(L * 0.5) + 7
        lift = -10 if fr else 8
        tips = [(rx - L, ry - L * 0.55 + lift), (rx - L * 0.92, ry - L * 0.15 + lift * 0.5), (rx - L * 0.66, ry + L * 0.22 + lift * 0.2), (rx - L * 0.3, ry + L * 0.34)]
        pts = [(rx, ry - 3)] + tips + [(rx, ry + 3)]
        p.poly(pts, belly)
        mid = [(rx - (rx - tx) * 0.1, ry + (ty - ry) * 0.1) for tx, ty in tips]
        for (tx, ty) in tips:
            p.thick((rx, ry), (tx, ty), 2, skin, bevel=False)
        p.thick((rx, ry), tips[0], 3, skin)
        for i in range(len(tips) - 1):                      # scalloped membrane edge
            mx, my = (tips[i][0] + tips[i + 1][0]) / 2, (tips[i][1] + tips[i + 1][1]) / 2
            p.poly([tips[i], (mx + 2, my - 2), tips[i + 1], (rx - 6, ry + 1)], belly, bevel=True, band=False)
        for (tx, ty) in tips:
            p.px(tx, ty, pal.horn); p.px(tx - 1, ty, pal.horn)
        p.outline()
        out['wing1_%d' % fr] = p.crop((rx, ry))
    return out


# ===================================================================== quadruped hound ====================================
def hound(spec):
    k = spec.get('k', 1.0)
    pal = PAL[spec['pal']]
    skin, belly, horn, eye, metal, acc = pal.skin, pal.belly, pal.horn, pal.eye, pal.metal, pal.accent
    W, H = int(70 * k) + 8, int(40 * k) + 8
    cx, gy = W // 2, H - 6
    parts = {}
    b = Px(W, H)
    T = lambda pts: [(cx + x * k, gy + y * k) for x, y in pts]
    b.poly(T([(-26, -22), (-10, -26), (10, -26), (22, -20), (24, -12), (10, -8), (-10, -8), (-24, -12)]), skin)         # barrel torso
    b.poly(T([(-18, -13), (16, -13), (14, -8), (-16, -8)]), belly, band=False)
    for i in range(7):                                                                                                    # spine spikes
        b.poly(T([(-22 + i * 7, -25 - (i % 2)), (-20 + i * 7, -33 - (i % 2) * 2), (-17 + i * 7, -25 - (i % 2))]), horn, bevel=False, band=False)
    for x in (-14, -6, 2, 10): b.line(T([(x, -22)])[0], T([(x + 2, -14)])[0], lite(skin, 0.6))                          # ribs/stripes
    b.outline()
    parts['body'] = (b.image(), (cx, gy))
    # head (forward, with big jaw)
    HWd = int(46 * k) + 6
    h = Px(HWd, HWd)
    hcx, hcy = 10, HWd - 8
    Hh = lambda pts: [(hcx + x * k, hcy + y * k) for x, y in pts]
    for sx in (-1,):
        pass
    h.poly(Hh([(-6, -18), (2, -30), (8, -18)]), skin)                                                                  # ear
    h.poly(Hh([(-8, -18), (10, -20), (26, -12), (30, -6), (26, 0), (8, 2), (-8, -2)]), skin)                           # skull + snout
    h.poly(Hh([(8, 0), (28, 0), (30, 4), (24, 8), (8, 6)]), lite(skin, 0.75))                                          # lower jaw
    for x in (13, 18, 23): h.poly(Hh([(x - 1, 0), (x, 4), (x + 1, 0)]), (240, 232, 210), bevel=False, band=False)
    h.rect(*[int(v) for v in (hcx + 6 * k, hcy - 12 * k, hcx + 11 * k, hcy - 9 * k)], eye)
    h.poly(Hh([(-4, -20), (4, -26), (0, -16)]), horn, bevel=False, band=False)
    h.outline()
    parts['head'] = (h.image(), (hcx, hcy))
    # front leg (arm) / hind leg (foot)
    a = Px(int(18 * k) + 6, int(30 * k) + 6)
    ax = a.w // 2
    Ap = lambda pts: [(ax + x * k, 3 + y * k) for x, y in pts]
    a.poly(Ap([(-4, 0), (4, 0), (5, 12), (3, 22), (7, 26), (-6, 26), (-3, 22), (-4, 12)]), skin)
    for sx in (-4, 0, 4): a.poly(Ap([(sx - 1, 26), (sx + 1, 26), (sx, 30)]), horn, bevel=False, band=False)
    a.outline()
    parts['arm'] = (a.image(), (ax, 4))
    ft = Px(int(20 * k) + 6, int(24 * k) + 6)
    fx_ = ft.w // 2
    Fp = lambda pts: [(fx_ + x * k, 3 + y * k) for x, y in pts]
    ft.poly(Fp([(-5, 0), (5, 0), (6, 8), (3, 16), (8, 21), (-6, 21), (-3, 16), (-6, 8)]), lite(skin, 0.9))
    for sx in (-4, 0, 4): ft.poly(Fp([(sx - 1, 21), (sx + 1, 21), (sx, 24)]), horn, bevel=False, band=False)
    ft.outline()
    parts['foot'] = (ft.image(), (fx_, 4))
    for fr in (0, 1):
        t = Px(int(30 * k) + 6, int(20 * k) + 6)
        Tp = lambda pts: [(3 + x * k, 10 * k + 3 + (y + (4 if fr else -4) * (x / 26.0)) * k) for x, y in pts]
        t.poly(Tp([(0, -3), (14, -4), (26, 0), (14, 3), (0, 3)]), skin)
        t.poly(Tp([(22, -4), (30, 0), (22, 4)]), acc, bevel=False, band=False)
        t.outline()
        parts['tail_%d' % fr] = (t.image(), (3, int(10 * k + 3)))
    rig = dict(neck=int(22 * k), hx=int(24 * k), sx=int(17 * k), sy=int(16 * k), hip=int(-17 * k), top=int(40 * k), wings=0, tail=True, shield=False,
               tx=int(24 * k), ty=int(20 * k), wy=int(20 * k), wx=0, k=k, hound=True)
    return parts, rig


# ===================================================================== bomb / bloat ======================================
def bomb(spec):
    k = spec.get('k', 1.0)
    pal = PAL[spec['pal']]
    skin, belly, horn, eye, metal, acc = pal.skin, pal.belly, pal.horn, pal.eye, pal.metal, pal.accent
    W, H = int(50 * k) + 8, int(44 * k) + 8
    cx, gy = W // 2, H - 6
    parts = {}
    b = Px(W, H)
    T = lambda pts: [(cx + x * k, gy + y * k) for x, y in pts]
    b.poly(T([(-12, -34), (12, -34), (21, -24), (23, -12), (17, -4), (-17, -4), (-23, -12), (-21, -24)]), skin)          # bloated octagon
    b.poly(T([(-15, -26), (15, -26), (17, -12), (11, -6), (-11, -6), (-17, -12)]), belly, band=False)
    cr = acc
    for pts in (((-6, -26), (-2, -20), (-7, -14), (-3, -8)), ((7, -28), (4, -20), (9, -13)), ((0, -22), (3, -16), (0, -10))):
        for q0, q1 in zip(pts, pts[1:]): b.line(T([q0])[0], T([q1])[0], cr)                                              # glowing cracks
    for (x, y) in ((-14, -20), (13, -17), (-9, -9)): b.poly(T([(x - 2, y - 2), (x + 2, y - 2), (x + 2, y + 2), (x - 2, y + 2)]), lite(skin, 1.3), band=False)   # boils
    b.outline()
    parts['body'] = (b.image(), (cx, gy))
    HW = int(30 * k) + 6
    h = Px(HW, HW)
    hcx, hcy = HW // 2, HW - 6
    Hh = lambda pts: [(hcx + x * k, hcy + y * k) for x, y in pts]
    h.poly(Hh([(-9, -20), (9, -20), (11, -10), (8, 0), (-8, 0), (-11, -10)]), skin)
    for sx in (-1, 1):
        h.poly(Hh([(sx * 7 - 2, -15), (sx * 7 + 3, -15), (sx * 7 + 3, -9), (sx * 7 - 2, -9)]), DARK, bevel=False, band=False)
        h.px(hcx + sx * 7 * k, hcy - 12 * k, eye)
    h.poly(Hh([(-6, -6), (6, -6), (5, -1), (-5, -1)]), DARK, bevel=False, band=False)
    for x in (-4, -1, 2, 5): h.px(hcx + x * k, hcy - 5 * k, (240, 232, 210))
    h.poly(Hh([(-1, -20), (1, -20), (2, -28), (-2, -26)]), hx('#5a4630'), bevel=False, band=False)                       # fuse
    h.px(hcx, hcy - 29 * k, (255, 230, 120)); h.px(hcx + 1, hcy - 30 * k, (255, 150, 40)); h.px(hcx - 1, hcy - 30 * k, (255, 150, 40))
    h.outline()
    parts['head'] = (h.image(), (hcx, hcy))
    a = Px(int(14 * k) + 6, int(24 * k) + 6); ax = a.w // 2
    Ap = lambda pts: [(ax + x * k, 3 + y * k) for x, y in pts]
    a.poly(Ap([(-3, 0), (3, 0), (3, 16), (-3, 16)]), skin)
    for sx in (-3, 0, 3): a.poly(Ap([(sx - 1, 16), (sx + 1, 16), (sx, 22)]), horn, bevel=False, band=False)
    a.outline()
    parts['arm'] = (a.image(), (ax, 4))
    ft = Px(int(18 * k) + 6, int(12 * k) + 6); fx_ = ft.w // 2
    ft.poly([(fx_ - 5 * k, 3), (fx_ + 5 * k, 3), (fx_ + 7 * k, 3 + 8 * k), (fx_ - 7 * k, 3 + 8 * k)], skin)
    ft.outline()
    parts['foot'] = (ft.image(), (fx_, 3))
    rig = dict(neck=int(34 * k), sx=int(18 * k), sy=int(22 * k), hip=int(7 * k), top=int(56 * k), hx=0, wings=0, tail=False, shield=False, wy=0, wx=0, k=k)
    return parts, rig


# ===================================================================== flyers ============================================
def flyer(spec):
    """bat-like (kind='bat'), floating eyeball ('eye'), flame skull ('wisp')"""
    k = spec.get('k', 1.0)
    pal = PAL[spec['pal']]
    skin, belly, horn, eye, metal, acc = pal.skin, pal.belly, pal.horn, pal.eye, pal.metal, pal.accent
    kind = spec['kind']
    parts = {}
    W, H = int(44 * k) + 8, int(46 * k) + 8
    cx, gy = W // 2, H - 6
    b = Px(W, H)
    T = lambda pts: [(cx + x * k, gy + y * k) for x, y in pts]
    if kind == 'eye':
        b.poly(T([(-14, -42), (14, -42), (22, -30), (22, -14), (14, -2), (-14, -2), (-22, -14), (-22, -30)]), (236, 228, 214))
        for sx in (-1, 1):                                                                                              # tendrils
            for i in range(3):
                b.thick(T([(sx * 14, -8 + i * 2)])[0], T([(sx * (24 + i * 3), 4 + i * 4)])[0], 2, lite(skin, 0.8), bevel=False)
        b.poly(T([(-10, -34), (10, -34), (14, -22), (10, -10), (-10, -10), (-14, -22)]), eye)
        b.poly(T([(-4, -30), (4, -30), (5, -22), (4, -14), (-4, -14), (-5, -22)]), (14, 6, 20), bevel=False, band=False)
        b.px(*T([(-6, -30)])[0], (255, 255, 255)); b.px(*T([(-5, -29)])[0], (255, 255, 255))
        for pts in (((-20, -26), (-14, -22), (-18, -14)), ((18, -30), (12, -24)), ((-3, -41), (-1, -36), (-4, -32))):                  # veins
            for q0, q1 in zip(pts, pts[1:]): b.line(T([q0])[0], T([q1])[0], hx('#b23030'))
        horns(b, cx, gy - 40 * k, k, 'short', horn)
    elif kind == 'wisp':
        b.poly(T([(-10, -42), (10, -42), (13, -30), (10, -22), (-10, -22), (-13, -30)]), (236, 232, 220))              # skull
        b.poly(T([(-7, -22), (7, -22), (5, -16), (-5, -16)]), (210, 204, 192), band=False)
        for sx in (-1, 1):
            b.poly(T([(sx * 6 - 3, -36), (sx * 6 + 3, -36), (sx * 6 + 3, -29), (sx * 6 - 3, -29)]), DARK, bevel=False, band=False)
            b.px(*T([(sx * 6, -33)])[0], eye); b.px(*T([(sx * 6, -32)])[0], eye)
        for x in (-4, 0, 4): b.line(T([(x, -22)])[0], T([(x, -17)])[0], DARK)
        for i, (x, w_, yy) in enumerate(((0, 10, -18), (-3, 8, -12), (2, 6, -7), (-1, 4, -3))):                           # ghost-flame tail
            b.poly(T([(x - w_, yy), (x + w_, yy), (x + w_ - 2, yy + 6), (x - w_ + 2, yy + 6)]), acc if i % 2 == 0 else lite(acc, 1.25), bevel=False, band=False)
        b.poly(T([(-14, -36), (-10, -46), (-8, -38)]), acc, bevel=False, band=False); b.poly(T([(14, -36), (10, -46), (8, -38)]), acc, bevel=False, band=False)
    else:   # bat demon
        b.poly(T([(-9, -32), (9, -32), (12, -20), (8, -8), (-8, -8), (-12, -20)]), skin)
        b.poly(T([(-6, -28), (6, -28), (7, -16), (-7, -16)]), belly, band=False)
        for sx in (-1, 1): b.poly(T([(sx * 3, -8), (sx * 7, -8), (sx * 6, -1), (sx * 4, -1)]), horn, bevel=False, band=False)
    b.outline()
    parts['body'] = (b.image(), (cx, gy))
    HW = int(30 * k) + 6
    h = Px(HW, HW); hcx, hcy = HW // 2, HW - 6
    Hh = lambda pts: [(hcx + x * k, hcy + y * k) for x, y in pts]
    if kind == 'bat':
        for sx in (-1, 1): h.poly(Hh([(sx * 6, -14), (sx * 14, -26), (sx * 11, -10)]), skin)
        h.poly(Hh([(-9, -18), (9, -18), (10, -8), (6, 0), (-6, 0), (-10, -8)]), skin)
        for sx in (-1, 1): h.rect(*[int(v) for v in (hcx + sx * 4 * k - 1, hcy - 12 * k, hcx + sx * 4 * k + 1, hcy - 10 * k)], eye)
        for x in (-3, 3): h.poly(Hh([(x - 1, -3), (x, 1), (x + 1, -3)]), (240, 232, 210), bevel=False, band=False)
    h.outline()
    parts['head'] = (h.image(), (hcx, hcy)) if kind == 'bat' else (Image.new('RGBA', (2, 2), (0, 0, 0, 0)), (1, 1))
    a = Px(8, 8)
    parts['arm'] = (Image.new('RGBA', (2, 2), (0, 0, 0, 0)), (1, 1))
    parts['foot'] = (Image.new('RGBA', (2, 2), (0, 0, 0, 0)), (1, 1))
    rig = dict(neck=int(30 * k), sx=0, sy=int(24 * k), hip=0, top=int(46 * k), hx=0, wings=0, tail=False, shield=False, wy=int(24 * k), wx=0, k=k, nohead=(kind != 'bat'))
    if kind in ('bat', 'eye'):
        parts.update(bat_wings(spec, pal, k * (0.8 if kind == 'eye' else 1.0)))
        rig['wings'] = 1
    return parts, rig


# ===================================================================== dummy ============================================
def dummy():
    W, H = 52, 62
    p = Px(W, H); cx = W // 2
    wood, rope = hx('#8a6a3a'), hx('#b8a070')
    p.poly([(cx - 3, 20), (cx + 3, 20), (cx + 3, 58), (cx - 3, 58)], wood)
    p.poly([(cx - 20, 22), (cx + 20, 22), (cx + 20, 28), (cx - 20, 28)], wood)
    p.poly([(cx - 12, 26), (cx + 12, 26), (cx + 14, 46), (cx - 14, 46)], hx('#c8b078'))
    for yy in (30, 36, 42): p.line((cx - 12, yy), (cx + 12, yy + 1), hx('#a08850'))
    p.poly([(cx - 12, 44), (cx + 12, 44), (cx + 12, 47), (cx - 12, 47)], hx('#7a2a2a'))
    p.line((cx - 5, 30), (cx + 5, 40), hx('#8a1a1a')); p.line((cx + 5, 30), (cx - 5, 40), hx('#8a1a1a'))      # painted X
    p.poly([(cx - 10, 4), (cx + 10, 4), (cx + 12, 12), (cx + 8, 21), (cx - 8, 21), (cx - 12, 12)], hx('#d8c898'))
    for sx in (-1, 1): p.px(cx + sx * 4, 11, (30, 12, 12)); p.px(cx + sx * 4, 12, (30, 12, 12))
    p.line((cx - 4, 17), (cx + 4, 17), (80, 30, 30))
    p.poly([(cx - 12, 2), (cx - 8, -1 + 3), (cx - 6, 4)], hx('#6a4a2a'), bevel=False)
    p.outline()
    body = (p.image(), (cx, 59))
    e = (Image.new('RGBA', (2, 2), (0, 0, 0, 0)), (1, 1))
    parts = {'body': body, 'head': e, 'arm': e, 'foot': e}
    rig = dict(neck=0, sx=0, sy=30, hip=0, top=62, hx=0, wings=0, tail=False, shield=False, wy=0, wx=0, k=1, nohead=True)
    return parts, rig


# ===================================================================== roster ==============================================
ROSTER = {
    # ---- Charnel Reach (grove) ----
    'thornling':   dict(kind='imp', pal='imp', head='imp', horns='curved', k=0.9, arm='claw'),
    'gnashhare':   dict(plan='hound', pal='flesh', k=0.8),
    'sporespitter': dict(plan='bomb', pal='rot', k=0.95, spit=True),
    'barkguard':   dict(kind='knight', pal='bone', head='helm', horns='ram', k=1.0, armor='#6a6458', arm='plate', shield=True, shield_col='#5a5448', cloth='#2e2820', horn_col='#cfc2a0'),
    'puffbloom':   dict(plan='bomb', pal='imp', k=0.8),
    # ---- Profaned Cathedral ----
    'zealot':      dict(kind='cultist', pal='flesh', head='hood', cloth='#4a2830', arm='claw', fangs=True, k=0.95),
    'acolyte':     dict(kind='robed', pal='bone', head='hood', cloth='#3a2438', trim='#c8a040', arm='sleeve', staff=True, k=1.0, horns='short', fangs=True),
    'censerbat':   dict(plan='flyer', kind='bat', pal='flesh', k=0.85),
    'stoneward':   dict(kind='heavy', pal='ash', head='brute', horns='ram', arm='fist', k=1.25, armor='#6a6870', crack='#ff8a2a'),
    'cantor':      dict(kind='robed', pal='bone', head='skull', cloth='#2a1a2e', trim='#b02a3a', arm='sleeve', k=1.2, horns='long'),
    # ---- Furnace Pits (ashen) ----
    'emberimp':    dict(kind='imp', pal='ember', head='imp', horns='short', k=0.85, arm='claw', wings=True),
    'magmabrute':  dict(kind='heavy', pal='lava', head='brute', horns='ram', arm='fist', k=1.35, armor='#3a2a2a', crack='#ff7a10'),
    'cinderbomb':  dict(plan='bomb', pal='lava', k=0.85),
    'slagarcher':  dict(kind='skeleton', pal='ember', head='skull', horns='short', arm='bone', k=1.0, cloth='#3a2220'),
    'pyrecaller':  dict(kind='robed', pal='ember', head='hood', cloth='#5a1e14', trim='#ff9a2a', arm='sleeve', staff=True, k=1.05, horns='curved', fangs=True),
    # ---- Cocytus (frozen) ----
    'frostwolf':   dict(plan='hound', pal='frost', k=0.95),
    'rimeshield':  dict(kind='knight', pal='frost', head='helm', horns='long', k=1.05, armor='#46688a', arm='plate', shield=True, shield_col='#5a84a8', cloth='#223448', horn_col='#e4f4ff'),
    'rimemage':    dict(kind='robed', pal='frost', head='hood', cloth='#2c4a6a', trim='#9ae4ff', arm='sleeve', staff=True, k=1.0, horns='long', fangs=True),
    'snowwisp':    dict(plan='flyer', kind='wisp', pal='frost', k=0.9),
    'icegolem':    dict(kind='heavy', pal='frost', head='brute', horns='long', arm='fist', k=1.4, armor='#6a98b8', crack='#c8f4ff'),
    # ---- Void Throne (abyss) ----
    'shadestalker': dict(kind='skeleton', pal='void', head='skull', horns='long', arm='claw', k=1.05, cloth='#1a1226'),
    'voideye':     dict(plan='flyer', kind='eye', pal='void', k=0.95),
    'voidcaller':  dict(kind='robed', pal='void', head='hood', cloth='#241638', trim='#d04aff', arm='sleeve', staff=True, k=1.2, horns='long', fangs=True),
    'umbralbrute': dict(kind='heavy', pal='void', head='brute', horns='long', arm='fist', k=1.45, armor='#241a38', crack='#d04aff'),
    'maweater':    dict(plan='bomb', pal='void', k=0.95),
    'gloomguard':  dict(kind='knight', pal='void', head='helm', horns='long', k=1.15, armor='#2e2246', arm='plate', shield=True, shield_col='#3a2c58', cloth='#150e22', horn_col='#9a7ad0'),
    # ---- bosses (large) ----
    'b_stag':      dict(kind='heavy', pal='gore', head='brute', horns='long', arm='fist', k=2.0, armor='#3a2a28', crack='#ff4a2a', boss=True, antlers=True),
    'b_vulkar':    dict(kind='heavy', pal='magma', head='brute', horns='ram', arm='fist', k=2.2, armor='#4a2c24', crack='#ffb030', boss=True),
    'b_rime':      dict(kind='robed', pal='frost', head='skull', cloth='#244264', trim='#c8f4ff', arm='sleeve', k=2.0, horns='long', boss=True),
    'b_unblinking': dict(plan='flyer', kind='eye', pal='void', k=2.4, boss=True),
}


def seraphine():
    """the fallen choir-mother: robed demon body + the hero's feather-wing generator in black and blood red"""
    import pixel_hero as ph
    spec = dict(kind='robed', pal='void', head='hood', cloth='#1c1424', trim='#b0283a', arm='sleeve', k=1.9, horns='curved', fangs=False)
    parts, rig = humanoid(spec)
    fd = dict(wc1=hx('#1a1422'), wc2=hx('#4a3a5a'), wc3=hx('#c0283a'), wstyle='regal')
    for wi, (L, ba) in enumerate(((52, 66), (40, 28))):
        for fr in (0, 1):
            parts['wing%d_%d' % (wi + 1, fr)] = ph.wing(fd, L, ba, fr)
    hd = dict(F=None)
    fh = dict(halo=hx('#8a1a2a'))
    parts['halo'] = ph.halo(fh) if True else None
    rig['wings'] = 2
    rig['halo'] = True
    rig['hy'] = int(36 * 1.9 + 34)
    rig['wy'] = int(30 * 1.9)
    rig['wx'] = 6
    return parts, rig


def build(cid):
    if cid == 'b_seraphine': return seraphine()
    s = dict(ROSTER[cid])
    plan = s.get('plan')
    if plan == 'hound': return hound(s)
    if plan == 'bomb': return bomb(s)
    if plan == 'flyer': return flyer(s)
    return humanoid(s)


def make_all():
    out = {}
    for cid in ROSTER:
        parts, rig = build(cid)
        out[cid] = (parts, rig)
    out['b_seraphine'] = seraphine()
    out['dummy'] = dummy()
    return out


def lua_rig(rig):
    keys = ['neck', 'sx', 'sy', 'hip', 'top', 'hx', 'wings', 'wy', 'wx', 'tx', 'ty']
    bits = ['%s=%d' % (kk, rig.get(kk, 0)) for kk in keys]
    bits += ['size=1', 'px=true', 'tail=%s' % ('true' if rig.get('tail') else 'false'), 'shield=%s' % ('true' if rig.get('shield') else 'false'), 'halo=%s' % ('true' if rig.get('halo') else 'false'), 'wheels=0', 'sdx=6', 'sdy=8']
    if rig.get('hy'): bits.append('hy=%d' % rig['hy'])
    if rig.get('nohead'): bits.append('nohead=true')
    if rig.get('hound'): bits.append('hound=true')
    return ','.join(bits)


def preview(path, zoom=3):
    from pixel_hero import make_forms
    allp = make_all()
    names = list(allp)
    cols = 8
    cw, ch = 130, 120
    rows = (len(names) + cols - 1) // cols
    sheet = Image.new('RGBA', (cw * cols, ch * rows), (22, 14, 18, 255))
    for i, n in enumerate(names):
        parts, rig = allp[n]
        cell = Image.new('RGBA', (cw, ch), (0, 0, 0, 0))
        gx, gy = cw // 2, ch - 14

        def put(name, x, y, flip=False):
            if name not in parts: return
            im, pv = parts[name]
            if flip: im = im.transpose(Image.FLIP_LEFT_RIGHT); pv = (im.width - pv[0], pv[1])
            cell.alpha_composite(im, (int(round(x - pv[0])), int(round(y - pv[1]))))
        hover = 14 if rig.get('wings') or n in ('voideye', 'snowwisp') else 0
        gy2 = gy - hover
        if rig.get('wings'):
            for s_ in (-1, 1): put('wing1_0', gx + s_ * 3, gy2 - rig['wy'], flip=s_ > 0)
        if rig.get('tail'): put('tail_0', gx - rig.get('tx', 6), gy2 - rig.get('ty', 14))
        put('foot', gx - rig['hip'], gy2); put('foot', gx + rig['hip'], gy2)
        put('arm', gx - rig['sx'], gy2 - rig['sy'])
        put('body', gx, gy2)
        if not rig.get('nohead'): put('head', gx + rig.get('hx', 0), gy2 - rig['neck'])
        put('arm', gx + rig['sx'], gy2 - rig['sy'])
        if rig.get('shield'): put('shield', gx + rig['sx'] + 6, gy2 - rig['sy'] + 8)
        sheet.alpha_composite(cell, ((i % cols) * cw, (i // cols) * ch))
    sheet = sheet.resize((sheet.width * zoom // 2, sheet.height * zoom // 2), Image.NEAREST)
    sheet.save(path)


if __name__ == '__main__':
    import sys
    preview(sys.argv[1] if len(sys.argv) > 1 else 'demons.png')
