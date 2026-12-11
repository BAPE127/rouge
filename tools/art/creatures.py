"""Creature part generator: puppet-rig parts (body/head/arm/foot/tail/extra) with cartoon dark-fantasy styling."""
import math
from lib import *

BW, BH = 120, 120      # body canvas, pivot (60,108)
HW, HH = 120, 110      # head canvas, pivot (60,92)
AW, AH = 40, 64        # arm, pivot (20,10)
FW, FH = 44, 30        # foot, pivot (22,8)

# rig numbers per body type: neckY (in body canvas), shoulderX, shoulderY, hipX
BODY_RIG = {
    'blob': (40, 24, 56, 18), 'tall': (30, 22, 46, 14), 'bulk': (34, 34, 48, 22), 'robe': (30, 18, 46, 12),
    'wisp': (30, 16, 52, 0), 'golem': (30, 36, 46, 22), 'round': (30, 26, 60, 18), 'pear': (36, 24, 54, 16),
}

def body_part(sp):
    t, c1, c2, c3 = sp['body'], sp['c1'], sp['c2'], sp['c3']
    im = new(BW, BH); d = D(im)
    if t == 'blob':
        d.ell(60, 68, 36, 38, c1); d.ell(60, 78, 22, 24, c2)
    elif t == 'pear':
        d.ell(60, 74, 38, 32, c1); d.ell(60, 52, 26, 24, c1); d.ell(60, 80, 24, 20, c2)
    elif t == 'tall':
        d.rr(34, 24, 86, 108, 24, c1); d.rr(44, 52, 76, 104, 14, c2)
    elif t == 'bulk':
        d.rr(22, 30, 98, 108, 28, c1); d.ell(30, 42, 18, 16, c1); d.ell(90, 42, 18, 16, c1); d.rr(40, 56, 80, 104, 14, c2)
    elif t == 'robe':
        d.poly([(46, 26), (74, 26), (100, 108), (20, 108)], c1); d.ell(60, 34, 18, 14, c1)
        d.poly([(54, 40), (66, 40), (76, 108), (44, 108)], c2)
    elif t == 'wisp':
        d.ell(60, 54, 30, 30, c1); d.poly([(34, 64), (86, 64), (60, 112)], c1); d.ell(60, 58, 18, 18, c2)
    elif t == 'golem':
        d.rr(24, 28, 96, 108, 12, c1); d.rr(36, 44, 84, 96, 8, c2)
    elif t == 'round':
        d.ell(60, 66, 42, 42, c1); d.ell(60, 72, 26, 26, c2)
    deco = sp.get('deco', [])
    def detail(d):
        for e in deco:
            if e == 'stripes':
                for i in range(3):
                    d.line([(38 + i * 6, 52 + i * 12), (50 + i * 6, 46 + i * 12)], 3, c3)
                    d.line([(82 - i * 6, 52 + i * 12), (70 - i * 6, 46 + i * 12)], 3, c3)
            elif e == 'spots':
                for (x, y, r) in ((46, 60, 5), (74, 70, 6), (58, 88, 4), (80, 52, 3)):
                    d.ell(x, y, r, r, c3)
            elif e == 'runes':
                for k in range(3):
                    y = 56 + k * 14
                    d.line([(54, y), (60, y - 8), (66, y)], 2.5, c3)
                    d.line([(60, y - 8), (60, y + 4)], 2.5, c3)
            elif e == 'belt':
                d.rr(30, 76, 90, 84, 3, shade(c3, .8)); d.rr(54, 74, 66, 86, 3, c3)
            elif e == 'plates':
                d.rr(30, 40, 56, 60, 6, shade(c3, .9)); d.rr(64, 40, 90, 60, 6, shade(c3, .9))
                d.rr(40, 64, 80, 74, 4, shade(c3, .8))
            elif e == 'glowvein':
                d.line([(60, 40), (52, 58), (66, 72), (58, 98)], 3, c3)
                d.line([(66, 72), (80, 80)], 2.5, c3)
            elif e == 'cape':
                d.poly([(30, 36), (90, 36), (100, 108), (20, 108)], shade(c3, .55))
            elif e == 'scarf':
                d.rr(34, 36, 86, 48, 5, c3); d.poly([(76, 44), (90, 70), (80, 72), (70, 48)], c3)
            elif e == 'bandage':
                for i in range(4):
                    d.line([(36, 50 + i * 12), (84, 60 + i * 12)], 3, shade(c3, 1.0))
            elif e == 'cracks':
                d.line([(46, 40), (58, 60), (50, 78), (62, 96)], 2.5, c3)
                d.line([(58, 60), (76, 66)], 2.5, c3)
            elif e == 'frost':
                for (x, y) in ((40, 50), (78, 62), (52, 90)):
                    d.poly([(x, y - 7), (x + 4, y), (x, y + 7), (x - 4, y)], c3)
            elif e == 'fur':
                for i in range(7):
                    x = 36 + i * 8
                    d.poly([(x, 100), (x + 4, 110), (x + 8, 100)], c1)
    return finish(im, BW, BH, ow=2.4, detail=detail if deco else None)

def head_part(sp):
    t, c1, c2, c3 = sp['head'], sp['hc1'], sp['hc2'], sp['hc3']
    ec = sp['eye']; eyes = sp.get('eyes', 'dot')
    im = new(HW, HH); d = D(im)
    cx, cy = 60, 54
    # back appendages first
    if t in ('cat', 'wolf', 'imp'):
        k = 1.0 if t != 'imp' else 1.15
        for sx in (-1, 1):
            d.poly([(cx + sx * 14, cy - 20), (cx + sx * 36, cy - 52 * k), (cx + sx * 34, cy - 14)], c1)
            d.poly([(cx + sx * 20, cy - 22), (cx + sx * 33, cy - 42 * k), (cx + sx * 31, cy - 18)], c2)
    elif t == 'fox':
        for sx in (-1, 1):
            d.poly([(cx + sx * 10, cy - 22), (cx + sx * 40, cy - 58), (cx + sx * 36, cy - 10)], c1)
            d.poly([(cx + sx * 18, cy - 24), (cx + sx * 36, cy - 48), (cx + sx * 33, cy - 16)], c3)
    elif t == 'bunny':
        for sx in (-1, 1):
            d.ell(cx + sx * 18, cy - 44, 9, 28, c1); d.ell(cx + sx * 18, cy - 44, 4.5, 21, c2)
    elif t == 'bear':
        for sx in (-1, 1):
            d.ell(cx + sx * 30, cy - 24, 12, 12, c1); d.ell(cx + sx * 30, cy - 24, 6, 6, c2)
    elif t == 'ram':
        for sx in (-1, 1):
            d.ell(cx + sx * 34, cy - 8, 16, 18, c3); d.ell(cx + sx * 34, cy - 8, 8, 10, shade(c3, .6))
            d.ell(cx + sx * 38, cy + 6, 9, 9, c3)
    elif t == 'stag':
        for sx in (-1, 1):
            d.line([(cx + sx * 16, cy - 24), (cx + sx * 26, cy - 52), (cx + sx * 24, cy - 70)], 5, c3)
            d.line([(cx + sx * 26, cy - 50), (cx + sx * 44, cy - 62)], 4, c3)
            d.line([(cx + sx * 22, cy - 38), (cx + sx * 42, cy - 40)], 4, c3)
            d.line([(cx + sx * 25, cy - 62), (cx + sx * 14, cy - 76)], 3.5, c3)
    elif t == 'horned':
        for sx in (-1, 1):
            d.poly([(cx + sx * 22, cy - 18), (cx + sx * 48, cy - 34), (cx + sx * 40, cy - 6), (cx + sx * 30, cy - 12)], c3)
    elif t == 'owl':
        for sx in (-1, 1):
            d.poly([(cx + sx * 16, cy - 20), (cx + sx * 34, cy - 40), (cx + sx * 36, cy - 10)], c1)
    elif t == 'hood':
        d.poly([(cx - 40, cy + 28), (cx - 30, cy - 28), (cx, cy - 52), (cx + 30, cy - 28), (cx + 40, cy + 28)], c1)
    if t == 'human':
        hc = sp.get('cowl')
        if sp.get('hair', 'short') == 'long':
            d.poly([(cx - 34, cy - 6), (cx - 38, cy + 44), (cx - 12, cy + 34), (cx + 12, cy + 34), (cx + 38, cy + 44), (cx + 34, cy - 6)], c1)
        if hc:
            d.poly([(cx - 42, cy + 34), (cx - 34, cy - 30), (cx, cy - 54), (cx + 34, cy - 30), (cx + 42, cy + 34)], hc)
    # head base
    if t == 'human':
        d.ell(cx, cy, 32, 31, c1)             # hair mass
        d.ell(cx, cy + 5, 26, 26, c2)         # face
        d.poly([(cx - 30, cy - 4), (cx - 22, cy - 24), (cx, cy - 32), (cx + 22, cy - 24), (cx + 30, cy - 4), (cx + 12, cy - 12), (cx - 2, cy - 17), (cx - 14, cy - 10)], c1)   # fringe
        if sp.get('cowl'):
            d.ell(cx, cy + 5, 26, 26, c2)
            d.poly([(cx - 36, cy - 6), (cx - 28, cy - 30), (cx, cy - 46), (cx + 28, cy - 30), (cx + 36, cy - 6), (cx + 24, cy - 22), (cx, cy - 30), (cx - 24, cy - 22)], sp['cowl'])
    elif t == 'hood':
        d.ell(cx, cy + 2, 30, 30, c1)
    elif t == 'skull':
        d.ell(cx, cy - 2, 32, 30, c1); d.rr(cx - 20, cy + 14, cx + 20, cy + 36, 8, c1)
    elif t == 'eye':
        d.ell(cx, cy, 38, 36, c1)
    elif t == 'cap':
        d.ell(cx, cy + 14, 22, 20, c2); d.ell(cx, cy - 6, 48, 30, c1)
    elif t == 'bird':
        d.ell(cx, cy, 31, 30, c1)
    elif t in ('boar', 'wolf'):
        d.ell(cx, cy, 36, 31, c1)
    else:
        d.ell(cx, cy, 34, 31, c1)
    # snout / beak / muzzle
    if t in ('cat', 'fox', 'wolf', 'bear', 'bunny', 'boar'):
        d.ell(cx, cy + 14, 20 if t != 'fox' else 16, 14, c2)
    if t == 'fox' or t == 'wolf':
        d.poly([(cx - 14, cy + 6), (cx + 14, cy + 6), (cx, cy + 34)], c2)
    if t == 'boar':
        d.ell(cx - 22, cy + 18, 5, 8, c3); d.ell(cx + 22, cy + 18, 5, 8, c3)
        d.poly([(cx - 22, cy + 16), (cx - 36, cy + 4), (cx - 18, cy + 22)], shade(c3, 1.2))
        d.poly([(cx + 22, cy + 16), (cx + 36, cy + 4), (cx + 18, cy + 22)], shade(c3, 1.2))
    if t == 'bird':
        d.poly([(cx - 12, cy + 4), (cx + 12, cy + 4), (cx, cy + 34)], c3)
    if t == 'owl':
        d.ell(cx - 14, cy - 2, 17, 17, c2); d.ell(cx + 14, cy - 2, 17, 17, c2)
        d.poly([(cx - 5, cy + 8), (cx + 5, cy + 8), (cx, cy + 20)], c3)
    if t == 'imp':
        d.poly([(cx - 20, cy - 30), (cx - 14, cy - 44), (cx - 8, cy - 30)], c3)
        d.poly([(cx + 20, cy - 30), (cx + 14, cy - 44), (cx + 8, cy - 30)], c3)
    if t == 'hood':
        d.ell(cx, cy + 6, 21, 21, shade(c2, .35))
    if sp.get('crown'):
        d.poly([(cx - 24, cy - 26), (cx - 24, cy - 46), (cx - 12, cy - 34), (cx, cy - 52), (cx + 12, cy - 34), (cx + 24, cy - 46), (cx + 24, cy - 26)], sp['crown'])
    if sp.get('helm'):
        hc = sp['helm']
        d.ell(cx, cy - 8, 34, 28, hc); d.rr(cx - 6, cy - 34, cx + 6, cy + 20, 3, shade(hc, .8))
        d.rr(cx - 28, cy - 2, cx + 28, cy + 6, 2, shade(hc, .55))

    def detail(d):
        # eyes
        ey = cy + (-2 if t not in ('hood', 'human') else 4 if t == 'human' else 6)
        ex = 15 if t not in ('owl', 'eye', 'hood', 'human') else (14 if t == 'owl' else 12 if t == 'hood' else 11)
        if t == 'eye':
            d.ell(cx, cy, 24, 22, (245, 240, 230, 255)); d.ell(cx, cy, 14, 14, ec); d.ell(cx, cy, 6, 12, (10, 4, 16, 255))
            d.ell(cx - 5, cy - 6, 4, 4, (255, 255, 255, 255))
            return
        if eyes == 'glow':
            for sx in (-1, 1):
                d.ell(cx + sx * ex, ey, 8, 6, ec); d.ell(cx + sx * ex, ey, 4, 3, (255, 255, 255, 255))
        elif eyes == 'slit':
            for sx in (-1, 1):
                d.ell(cx + sx * ex, ey, 7, 8, ec); d.ell(cx + sx * ex, ey, 2, 7, (10, 4, 16, 255))
        elif eyes == 'big':
            for sx in (-1, 1):
                d.ell(cx + sx * ex, ey, 11, 12, (250, 246, 236, 255)); d.ell(cx + sx * ex + sx * -1, ey + 1, 6, 7, ec)
                d.ell(cx + sx * ex - 3, ey - 3, 2.5, 2.5, (255, 255, 255, 255))
        elif eyes == 'angry':
            for sx in (-1, 1):
                d.ell(cx + sx * ex, ey, 8, 8, (250, 246, 236, 255)); d.ell(cx + sx * ex, ey + 1, 4.5, 4.5, ec)
                d.line([(cx + sx * (ex + 10), ey - 12), (cx + sx * (ex - 8), ey - 5)], 4, (20, 10, 26, 255))
        elif eyes == 'hollow':
            for sx in (-1, 1):
                d.ell(cx + sx * ex, ey, 8, 10, (10, 4, 16, 255)); d.ell(cx + sx * ex, ey + 1, 3, 3, ec)
        else:  # dot
            for sx in (-1, 1):
                d.ell(cx + sx * ex, ey, 6, 7, (20, 10, 26, 255)); d.ell(cx + sx * ex - 2, ey - 2, 2, 2, (255, 255, 255, 255))
        # mouth
        m = sp.get('mouth', 'none')
        my = cy + (24 if t == 'human' else 20 if t in ('cat', 'bear', 'fox', 'bunny', 'wolf', 'boar', 'round', 'imp', 'horned', 'ram', 'stag', 'cap') else 22)
        if t == 'hood': my = cy + 22
        if t in ('bird', 'eye', 'owl'): m = 'none'
        if m == 'fang':
            d.line([(cx - 12, my), (cx, my + 5), (cx + 12, my)], 2.5, (20, 10, 26, 255))
            d.poly([(cx - 8, my + 2), (cx - 5, my + 10), (cx - 2, my + 4)], (250, 246, 236, 255))
            d.poly([(cx + 8, my + 2), (cx + 5, my + 10), (cx + 2, my + 4)], (250, 246, 236, 255))
        elif m == 'jag':
            pts = [(cx - 16, my)]
            for i in range(1, 8):
                pts.append((cx - 16 + i * 4.6, my + (6 if i % 2 else 0)))
            d.line(pts, 2.5, (20, 10, 26, 255))
        elif m == 'smile':
            d.arc(cx, my - 6, 12, 8, 20, 160, 2.5, (20, 10, 26, 255))
        elif m == 'o':
            d.ell(cx, my + 2, 5, 6, (20, 10, 26, 255))
        if t == 'skull' and m == 'none':
            for i in range(5):
                d.line([(cx - 12 + i * 6, my - 2), (cx - 12 + i * 6, my + 8)], 2, (40, 30, 40, 255))
        if sp.get('blush'):
            for sx in (-1, 1): d.ell(cx + sx * 24, cy + 10, 6, 3.5, sp['blush'])
        if sp.get('hmark') == 'scar':
            d.line([(cx + 14, cy - 18), (cx + 26, cy + 8)], 2.5, (250, 220, 220, 255))
        if sp.get('hmark') == 'rune':
            d.line([(cx, cy - 26), (cx, cy - 14)], 2.5, sp['c3']); d.line([(cx - 5, cy - 22), (cx + 5, cy - 18)], 2.5, sp['c3'])
    return finish(im, HW, HH, ow=2.4, detail=detail, blur=5.5)

def arm_part(sp):
    c1, c2 = sp['c1'], sp['c2']
    im = new(AW, AH); d = D(im)
    d.rr(10, 4, 30, 50, 9, sp.get('ac', c1))
    d.ell(20, 52, 9, 9, sp.get('hand', c2))
    return finish(im, AW, AH, ow=2.0, blur=3.5)

def foot_part(sp):
    c1 = sp.get('fc', sp['c1'])
    im = new(FW, FH); d = D(im)
    d.ell(22, 15, 16, 9, c1)
    return finish(im, FW, FH, ow=2.0, blur=3.0)

def tail_part(sp):
    c1, c3 = sp['c1'], sp['c3']
    w, h = 80, 70; im = new(w, h); d = D(im)
    t = sp['tail']
    if t == 'fluff':
        d.ell(42, 36, 32, 20, c1); d.ell(54, 34, 16, 12, sp['c2'])
    elif t == 'thin':
        d.line([(8, 34), (30, 48), (52, 30), (70, 36)], 7, c1); d.poly([(66, 30), (78, 36), (66, 44)], c3)
    elif t == 'spike':
        d.poly([(6, 30), (60, 18), (76, 34), (60, 50)], c1); d.poly([(40, 20), (48, 6), (54, 20)], c3)
    elif t == 'flame':
        d.poly([(6, 36), (40, 14), (74, 4), (56, 28), (76, 44), (40, 50)], c3)
    return finish(im, w, h, ow=2.0, blur=4.0)

def extra_part(sp):
    k = sp['extra']
    if k == 'wing':
        w, h = 110, 90; im = new(w, h); d = D(im)
        c1, c2 = sp['c1'], sp['c2']
        d.poly([(104, 46), (60, 10), (14, 22), (30, 38), (8, 52), (34, 58), (24, 74), (60, 62), (104, 52)], c1)
        d.poly([(98, 48), (62, 24), (34, 34), (60, 48)], c2)
        return finish(im, w, h, ow=2.2, blur=4.5), (100, 48)
    if k == 'shield':
        w, h = 76, 96; im = new(w, h); d = D(im)
        sc = sp['shield']
        d.rr(8, 6, 68, 74, 16, sc); d.poly([(8, 60), (68, 60), (38, 92)], sc)
        def det(d):
            d.rr(14, 12, 62, 68, 12, shade(sc, 1.25)); d.ell(38, 40, 9, 9, shade(sc, .6))
            d.line([(38, 16), (38, 80)], 3, shade(sc, .7))
        return finish(im, w, h, ow=2.4, blur=5, detail=det), (38, 48)
    if k == 'halo':
        w, h = 130, 50; im = new(w, h); d = D(im)
        d.ell(65, 25, 56, 17, sp['halo']); d.ell(65, 25, 44, 10, (0, 0, 0, 0))
        # punch hole
        arr = np.asarray(im).copy(); 
        hole = Image.new('L', im.size, 0); ImageDraw.Draw(hole).ellipse([(65 - 44) * S, (25 - 10) * S, (65 + 44) * S, (25 + 10) * S], fill=255)
        arr[..., 3] = np.where(np.asarray(hole) > 0, 0, arr[..., 3])
        im = Image.fromarray(arr, 'RGBA')
        return finish(im, w, h, ow=1.6, blur=2.5), (65, 25)
    if k == 'crown_spikes':
        w, h = 120, 70; im = new(w, h); d = D(im)
        for i in range(7):
            x = 14 + i * 15
            d.poly([(x - 7, 66), (x, 8 + (i % 2) * 14), (x + 7, 66)], sp['halo'])
        return finish(im, w, h, ow=2.0, blur=3.5), (60, 60)
    if k == 'orbs':
        w, h = 40, 40; im = new(w, h); d = D(im)
        d.ell(20, 20, 14, 14, sp['halo'])
        return finish(im, w, h, ow=1.8, blur=4), (20, 20)
    return None

def make_creature(sp):
    """returns dict of part-name -> (image, pivot) and rig numbers"""
    parts = {}
    parts['body'] = (body_part(sp), (60, 108))
    parts['head'] = (head_part(sp), (60, 92))
    parts['arm'] = (arm_part(sp), (20, 10))
    parts['foot'] = (foot_part(sp), (22, 8))
    if sp.get('tail'):
        parts['tail'] = (tail_part(sp), (8, 34))
    if sp.get('extra'):
        im, piv = extra_part(sp)
        parts['extra'] = (im, piv)
    neckY, shx, shy, hipx = BODY_RIG[sp['body']]
    rig = dict(neck=108 - neckY, sx=shx, sy=108 - shy, hip=hipx, size=sp.get('size', 1.0))
    return parts, rig
