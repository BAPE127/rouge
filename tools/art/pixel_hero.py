"""Pixel-art generator for the ten evolution forms of the hero.

Style rules (deliberately NOT the soft blob style used by the old creature generator):
  * everything is drawn at final resolution: 1 atlas pixel == 1 canvas pixel, no blur, no anti-aliasing
  * angular silhouettes only: polygons, no ellipses / rounded rectangles
  * every polygon gets a bevel (light top-left edge, dark bottom-right edge, dithered lower shadow band)
  * selective outline: the outline pixel is a very dark version of the colour it surrounds
  * wings are baked per pair and per flap frame (no arbitrary-angle rotation of pixel art); wheels are baked
    in 4 rotation frames
"""
import math
import numpy as np
from PIL import Image, ImageDraw

OUT = (14, 8, 24)


def hx(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def ramp(c):
    r, g, b = c
    dark = (int(r * .42 + 8), int(g * .40 + 6), int(b * .52 + 26))
    light = (min(255, int(r * 1.16 + 24)), min(255, int(g * 1.14 + 20)), min(255, int(b * 1.06 + 12)))
    hl = (min(255, int(r * 1.3 + 66)), min(255, int(g * 1.28 + 60)), min(255, int(b * 1.2 + 46)))
    deep = (int(r * .24 + 6), int(g * .22 + 4), int(b * .34 + 20))
    return deep, dark, c, light, hl


class Px:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.a = np.zeros((h, w, 4), np.uint8)

    # ---- masks -------------------------------------------------------------------------
    def _mask(self, pts):
        im = Image.new('L', (self.w, self.h), 0)
        ImageDraw.Draw(im).polygon([(round(x), round(y)) for x, y in pts], fill=255)
        return np.asarray(im) > 0

    def _put(self, m, col, a=255):
        self.a[m] = (col[0], col[1], col[2], a)

    # ---- drawing -----------------------------------------------------------------------
    def poly(self, pts, col, bevel=True, band=True):
        """filled polygon with pixel-art bevel shading"""
        m = self._mask(pts)
        if not m.any():
            return m
        deep, dark, mid, light, hl = ramp(col)
        self._put(m, mid)
        ys = np.where(m.any(axis=1))[0]
        y0, y1 = ys[0], ys[-1]
        hgt = y1 - y0 + 1
        if band and hgt >= 8:
            yy, xx = np.mgrid[0:self.h, 0:self.w]
            b1 = m & (yy >= y0 + hgt * 0.60) & ((xx + yy) % 2 == 0)
            b2 = m & (yy >= y0 + hgt * 0.80)
            self._put(b1, dark)
            self._put(b2, dark)
            b3 = m & (yy >= y0 + hgt * 0.80) & ((xx + yy) % 2 == 1) & (yy >= y0 + hgt * 0.9)
            self._put(b3, deep)
        if bevel:
            up = np.zeros_like(m); up[1:] = m[:-1]
            lf = np.zeros_like(m); lf[:, 1:] = m[:, :-1]
            dn = np.zeros_like(m); dn[:-1] = m[1:]
            rt = np.zeros_like(m); rt[:, :-1] = m[:, 1:]
            le = m & (~up | ~lf)
            de = m & (~dn | ~rt) & ~le
            self._put(de, dark)
            self._put(le, light)
            self._put(m & ~up & ~lf, hl)
        return m

    def flat(self, pts, col):
        m = self._mask(pts)
        self._put(m, col)
        return m

    def px(self, x, y, col, a=255):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < self.w and 0 <= y < self.h:
            self.a[y, x] = (col[0], col[1], col[2], a)

    def rect(self, x0, y0, x1, y1, col):
        self.a[max(0, int(y0)):int(y1) + 1, max(0, int(x0)):int(x1) + 1] = (col[0], col[1], col[2], 255)

    def line(self, p0, p1, col):
        im = Image.new('L', (self.w, self.h), 0)
        ImageDraw.Draw(im).line([(round(p0[0]), round(p0[1])), (round(p1[0]), round(p1[1]))], fill=255, width=1)
        self._put(np.asarray(im) > 0, col)

    def thick(self, p0, p1, wd, col, bevel=True):
        """thick angular stroke as a polygon"""
        dx, dy = p1[0] - p0[0], p1[1] - p0[1]
        L = math.hypot(dx, dy) or 1
        nx, ny = -dy / L * wd / 2, dx / L * wd / 2
        return self.poly([(p0[0] + nx, p0[1] + ny), (p1[0] + nx, p1[1] + ny), (p1[0] - nx, p1[1] - ny), (p0[0] - nx, p0[1] - ny)], col, bevel=bevel, band=False)

    def outline(self):
        a = self.a[..., 3] > 0
        out = np.zeros_like(a)
        col = np.zeros((self.h, self.w, 3), np.float32)
        cnt = np.zeros((self.h, self.w), np.float32)
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            sh = np.zeros_like(a); shc = np.zeros_like(col)
            ys, ye = (max(0, dy), self.h + min(0, dy)); xs, xe = (max(0, dx), self.w + min(0, dx))
            sh[ys - dy:ye - dy, xs - dx:xe - dx] = a[ys:ye, xs:xe]
            shc[ys - dy:ye - dy, xs - dx:xe - dx] = self.a[ys:ye, xs:xe, :3]
            m = sh & ~a
            col[m] += shc[m]; cnt[m] += 1; out |= m
        cnt[cnt == 0] = 1
        c = (col / cnt[..., None]) * 0.20 + np.array(OUT, np.float32) * 0.55
        self.a[out, :3] = np.clip(c[out], 0, 255).astype(np.uint8)
        self.a[out, 3] = 255

    def noise_dither(self, m, col, every=3):
        yy, xx = np.mgrid[0:self.h, 0:self.w]
        self._put(m & ((xx * 7 + yy * 13) % every == 0), col)

    def image(self):
        return Image.fromarray(self.a, 'RGBA')

    def crop(self, pivot):
        """crop to content (+1px pad for outline), returns (image, pivot)"""
        al = self.a[..., 3] > 0
        ys, xs = np.where(al)
        y0, y1, x0, x1 = max(0, ys.min() - 1), min(self.h, ys.max() + 2), max(0, xs.min() - 1), min(self.w, xs.max() + 2)
        return Image.fromarray(self.a[y0:y1, x0:x1], 'RGBA'), (pivot[0] - x0, pivot[1] - y0)


def mirror_pts(pts, cx):
    return [(2 * cx - x, y) for x, y in pts]


# ================================================================== parts ==================================================
SKIN = hx('#d9a47a')
SKIN_LIGHT = hx('#f0c9a0')

# per-form design -------------------------------------------------------------------------------------------------
F = {}


def form(i, **k):
    k.setdefault('skin', SKIN)
    k.setdefault('arm', 'sleeve')
    k.setdefault('wings', [])
    k.setdefault('wstyle', 'feather')
    k.setdefault('deco', [])
    k.setdefault('hair', 'short')
    k.setdefault('eyes', 'glow')
    k.setdefault('head', None)
    k.setdefault('wheels', [])
    F[i] = k


form(0, body='rags', c1=hx('#6a5840'), c2=hx('#8c7656'), c3=hx('#c2a56a'), hair='messy', hc=hx('#7a6a58'), eyes='dot', head='cowl', cowl=hx('#4c4034'), beard=hx('#8d867a'),
     boots=hx('#3a2e22'), arm='rags', deco=['rope', 'patch'], skin=hx('#cf9c74'))
form(1, body='robe', c1=hx('#e6e0cc'), c2=hx('#fbf6e4'), c3=hx('#e0b84e'), hair='curl', hc=hx('#f0dc94'), boots=hx('#b89a58'), halo=hx('#ffe9a0'),
     wings=[(22, 56)], wstyle='feather', wc1=hx('#d4cebb'), wc2=hx('#f8f3e2'), wc3=hx('#e0b84e'), arm='sleeve', deco=['sash'], skin=SKIN_LIGHT)
form(2, body='plate', c1=hx('#b4bccd'), c2=hx('#e4e8f2'), c3=hx('#e0b040'), hair='long', hc=hx('#dcc176'), boots=hx('#68708a'), halo=hx('#ffe07a'),
     wings=[(34, 62)], wstyle='feather', wc1=hx('#c0c7d6'), wc2=hx('#f1f3fa'), wc3=hx('#e0b040'), arm='plate', deco=['gorget'], skin=SKIN_LIGHT)
form(3, body='plate', c1=hx('#ece4c8'), c2=hx('#fffaea'), c3=hx('#d9a01e'), hair='long', hc=hx('#e8c658'), crown=hx('#e5a824'), boots=hx('#9a7418'), halo=hx('#ffd458'),
     wings=[(36, 60)], wstyle='armor', wc1=hx('#ece4c8'), wc2=hx('#fffaf0'), wc3=hx('#e5a824'), arm='plate', deco=['gorget', 'tabard'], skin=SKIN_LIGHT)
form(4, body='heavy', c1=hx('#8b97b3'), c2=hx('#ced5e8'), c3=hx('#e0b040'), hair='short', hc=hx('#c9aa52'), head='helm', helm=hx('#a6b0c8'), boots=hx('#4a5472'), halo=hx('#ffd458'),
     wings=[(36, 60)], wstyle='armor', wc1=hx('#b4bdd2'), wc2=hx('#eef0f8'), wc3=hx('#e0b040'), arm='heavy', deco=['gorget', 'tabard'], shield=hx('#c9a240'), skin=SKIN_LIGHT)
form(5, body='robe', c1=hx('#f6f2e4'), c2=hx('#ffffff'), c3=hx('#ffe784'), hair='flow', hc=hx('#f4dc8a'), boots=hx('#c8ba88'), halo=hx('#fff0a0'),
     wings=[(40, 64), (30, 30)], wstyle='feather', wc1=hx('#f4efe0'), wc2=hx('#ffffff'), wc3=hx('#ffe784'), arm='sleeve', deco=['veins', 'sash'], skin=SKIN_LIGHT, circlet=hx('#ffe784'))
form(6, body='regal', c1=hx('#34449a'), c2=hx('#e8d8a8'), c3=hx('#f0c850'), hair='flow', hc=hx('#f2e0a0'), crown=hx('#f0c850'), boots=hx('#7a5a18'), halo=hx('#ffe07a'),
     wings=[(40, 66), (32, 30)], wstyle='regal', wc1=hx('#e6dab6'), wc2=hx('#fffaf0'), wc3=hx('#f0c850'), arm='plate', deco=['runes', 'tabard'], skin=SKIN_LIGHT)
form(7, body='heavy', c1=hx('#c8903a'), c2=hx('#f4dc98'), c3=hx('#ffffff'), hair='short', hc=hx('#fff0b8'), head='helm', helm=hx('#e0b050'), boots=hx('#7a5418'), halo=hx('#ffd458'),
     wings=[(36, 62), (28, 26)], wstyle='armor', wc1=hx('#e6c880'), wc2=hx('#fff5d8'), wc3=hx('#ffffff'), arm='heavy', deco=['eye', 'gorget'], skin=SKIN_LIGHT,
     wheels=[(36, 'gold')])
form(8, body='regal', c1=hx('#262c6c'), c2=hx('#5a68c0'), c3=hx('#ffe07a'), hair='flow', hc=hx('#fff0b8'), boots=hx('#161a40'), halo=hx('#ffe07a'),
     wings=[(40, 66), (32, 30)], wstyle='eyed', wc1=hx('#323c8c'), wc2=hx('#7e8ee0'), wc3=hx('#ffe07a'), arm='sleeve', deco=['stars', 'veins'], skin=SKIN_LIGHT, thirdeye=hx('#ffe07a'),
     wheels=[(38, 'gold'), (28, 'gold')])
form(9, body='regal', c1=hx('#fff6dc'), c2=hx('#ffffff'), c3=hx('#ff9a2a'), hair='flame', hc=hx('#ffffff'), boots=hx('#e88a28'), halo=hx('#ffc040'),
     wings=[(42, 68), (36, 36), (30, 6)], wstyle='flame', wc1=hx('#ffeab0'), wc2=hx('#ffffff'), wc3=hx('#ff8a1a'), arm='plate', deco=['veins', 'flames'], skin=hx('#fff0dc'),
     wheels=[(40, 'fire'), (30, 'fire')])


# ---------------------------------------------------------------- body ------------------------------------------------------
BW, BH, CX, GROUND = 60, 46, 30, 44


def body(f):
    p = Px(BW, BH)
    c1, c2, c3 = f['c1'], f['c2'], f['c3']
    st = f['body']
    cx = CX
    if st == 'rags':
        # layered tattered tunic over rough trousers
        p.poly([(cx - 8, 30), (cx + 8, 30), (cx + 9, 42), (cx - 9, 42)], hx('#4a3c2c'))                       # trousers
        p.line((cx, 31), (cx, 41), (30, 22, 14))
        p.poly([(cx - 10, 4), (cx + 10, 4), (cx + 13, 12), (cx + 12, 24), (cx + 14, 31), (cx + 11, 40), (cx + 8, 36), (cx + 5, 41), (cx + 2, 36), (cx - 2, 40), (cx - 5, 35),
                (cx - 8, 41), (cx - 12, 33), (cx - 13, 24), (cx - 12, 12)], c1)
        p.poly([(cx - 6, 4), (cx + 6, 4), (cx + 2, 11), (cx - 2, 11)], hx('#3a2e22'), bevel=False)               # neckline
        p.poly([(cx - 11, 5), (cx - 4, 5), (cx + 9, 26), (cx + 5, 28), (cx - 11, 8)], c3, band=False)           # strap
        p.poly([(cx - 12, 23), (cx + 12, 23), (cx + 12, 26), (cx - 12, 26)], hx('#7a5a36'))                      # rope belt
        p.poly([(cx - 3, 22), (cx + 3, 22), (cx + 3, 28), (cx - 3, 28)], hx('#a07a46'))
        for (x, y) in ((cx - 9, 14), (cx + 7, 31), (cx - 4, 34)):
            p.poly([(x, y), (x + 5, y), (x + 5, y + 4), (x, y + 4)], c2, band=False)                            # patches
            p.line((x, y), (x + 5, y + 4), (60, 44, 28))
        for (x, y) in ((cx - 7, 17), (cx + 4, 16), (cx + 8, 20)):
            p.line((x, y), (x + 2, y + 5), (36, 26, 16))                                                          # tears
    elif st == 'robe':
        p.poly([(cx - 8, 4), (cx + 8, 4), (cx + 10, 14), (cx + 15, 41), (cx - 15, 41), (cx - 10, 14)], c1)
        p.poly([(cx - 3, 10), (cx + 3, 10), (cx + 5, 41), (cx - 5, 41)], c2)                                        # front panel
        for x in (cx - 11, cx - 7, cx + 7, cx + 11):
            p.line((x, 20), (x + (x - cx) // 5, 40), ramp(c1)[1])                                                    # pleats
        p.poly([(cx - 15, 38), (cx + 15, 38), (cx + 16, 41), (cx - 16, 41)], c3, band=False)                        # hem trim
        p.poly([(cx - 9, 4), (cx - 1, 4), (cx, 9)], c3, band=False); p.poly([(cx + 9, 4), (cx + 1, 4), (cx, 9)], c3, band=False)   # collar
        if 'sash' in f['deco']:
            p.poly([(cx - 10, 19), (cx + 10, 19), (cx + 11, 23), (cx - 11, 23)], c3)
            p.poly([(cx + 2, 22), (cx + 6, 22), (cx + 9, 36), (cx + 5, 34)], c3)
            p.poly([(cx - 6, 22), (cx - 2, 22), (cx - 5, 34), (cx - 9, 36)], c3)
            p.px(cx, 21, (255, 250, 220))
        if 'veins' in f['deco']:
            for pts in (((cx - 2, 12), (cx - 4, 20), (cx - 2, 28), (cx - 5, 38)), ((cx + 3, 14), (cx + 5, 24), (cx + 4, 34))):
                for a, b in zip(pts, pts[1:]):
                    p.line(a, b, c3)
    elif st in ('plate', 'heavy'):
        hv = st == 'heavy'
        w = 13 if hv else 11
        # greaves/skirt
        p.poly([(cx - 9, 30), (cx + 9, 30), (cx + 10, 42), (cx - 10, 42)], f['boots'] if False else ramp(c1)[1])
        for k, dx in enumerate((-11, -4, 3)):                                                                          # tassets
            p.poly([(cx + dx - 1, 27), (cx + dx + 8, 27), (cx + dx + 7, 38 - (k % 2) * 2), (cx + dx + 3, 41 - (k % 2) * 2), (cx + dx, 38 - (k % 2) * 2)], c1)
            p.line((cx + dx + 1, 30), (cx + dx + 6, 30), c3)
        # cuirass
        p.poly([(cx - w, 4), (cx + w, 4), (cx + w + 2, 13), (cx + w - 2, 25), (cx - w + 2, 25), (cx - w - 2, 13)], c1)
        p.poly([(cx - 4, 6), (cx + 4, 6), (cx + 3, 20), (cx, 23), (cx - 3, 20)], c2)                              # sternum plate
        p.line((cx, 7), (cx, 21), ramp(c1)[1])
        p.poly([(cx - w + 1, 24), (cx + w - 1, 24), (cx + w - 1, 28), (cx - w + 1, 28)], ramp(c1)[1], bevel=True, band=False)   # belt
        p.poly([(cx - 3, 23), (cx + 3, 23), (cx + 3, 29), (cx - 3, 29)], c3)                                     # buckle
        p.px(cx, 26, (255, 255, 230))
        for x in (cx - w + 3, cx + w - 3):
            p.px(x, 9, c3); p.px(x, 18, c3)                                                                       # rivets
        p.line((cx - w + 1, 5), (cx - 4, 5), c3); p.line((cx + 4, 5), (cx + w - 1, 5), c3)
        if 'tabard' in f['deco']:
            p.poly([(cx - 3, 27), (cx + 3, 27), (cx + 4, 41), (cx, 44), (cx - 4, 41)], c2)
            p.line((cx, 30), (cx, 40), c3)
        if 'eye' in f['deco']:
            p.poly([(cx - 5, 13), (cx, 10), (cx + 5, 13), (cx, 16)], (255, 250, 230), bevel=False, band=False)
            p.rect(cx - 1, 12, cx, 14, c3); p.px(cx, 13, (30, 20, 40))
        if 'gorget' in f['deco']:
            p.poly([(cx - 8, 3), (cx + 8, 3), (cx + 9, 7), (cx, 10), (cx - 9, 7)], c2)
            p.line((cx - 8, 7), (cx - 1, 9), c3)
    elif st == 'regal':
        p.poly([(cx - 9, 4), (cx + 9, 4), (cx + 11, 14), (cx + 16, 41), (cx - 16, 41), (cx - 11, 14)], c1)
        p.poly([(cx - 4, 8), (cx + 4, 8), (cx + 6, 42), (cx - 6, 42)], c2)                                         # tabard
        p.poly([(cx - 10, 4), (cx - 3, 4), (cx - 7, 24), (cx - 11, 14)], c3, band=False)                          # lapels
        p.poly([(cx + 10, 4), (cx + 3, 4), (cx + 7, 24), (cx + 11, 14)], c3, band=False)
        p.poly([(cx - 11, 22), (cx + 11, 22), (cx + 12, 26), (cx - 12, 26)], c3)
        p.px(cx, 24, (255, 250, 220)); p.px(cx - 1, 24, (255, 250, 220))
        p.poly([(cx - 16, 38), (cx + 16, 38), (cx + 17, 42), (cx - 17, 42)], c3, band=False)
        if 'runes' in f['deco']:
            for k, y in enumerate((12, 17, 30, 35)):
                p.line((cx - 2, y), (cx, y - 3), c3); p.line((cx, y - 3), (cx + 2, y), c3); p.line((cx, y - 3), (cx, y + 1), c3)
        if 'stars' in f['deco']:
            for (x, y) in ((cx - 11, 18), (cx + 10, 22), (cx - 8, 33), (cx + 12, 36), (cx - 13, 28), (cx + 6, 15), (cx - 5, 40)):
                p.px(x, y, (255, 240, 170)); p.px(x - 1, y, c3); p.px(x + 1, y, c3); p.px(x, y - 1, c3); p.px(x, y + 1, c3)
        if 'veins' in f['deco']:
            for pts in (((cx - 8, 14), (cx - 10, 24), (cx - 13, 36)), ((cx + 8, 14), (cx + 10, 26), (cx + 14, 38))):
                for a, b in zip(pts, pts[1:]):
                    p.line(a, b, c3)
        if 'flames' in f['deco']:
            for k in range(8):
                x0 = cx - 17 + k * 4.4
                p.poly([(x0, 43), (x0 + 2.2, 34 - (k % 3) * 3), (x0 + 4.4, 43)], (255, 150, 40) if k % 2 else (255, 205, 80), bevel=False, band=False)
            p.poly([(cx - 4, 11), (cx, 6), (cx + 4, 11), (cx + 2, 18), (cx, 20), (cx - 2, 18)], c3, bevel=False)
            p.poly([(cx - 2, 12), (cx, 9), (cx + 2, 12), (cx, 17)], (255, 244, 190), bevel=False, band=False)
    p.outline()
    return p.image(), (CX, GROUND)


# ---------------------------------------------------------------- head ------------------------------------------------------
HW, HH, HCX, HCHIN = 34, 34, 17, 29


def head(f):
    p = Px(HW, HH)
    cx = HCX
    skin = f['skin']
    hc = f['hc']
    hair = f['hair']
    # ---- back hair / cowl ----
    if f.get('head') == 'cowl':
        p.poly([(cx - 13, 30), (cx - 15, 14), (cx - 10, 5), (cx, 1), (cx + 10, 5), (cx + 15, 14), (cx + 13, 30)], f['cowl'])
    elif hair in ('long', 'flow'):
        L = 33 if hair == 'flow' else 29
        p.poly([(cx - 11, 8), (cx + 11, 8), (cx + 13, L - 6), (cx + 10, L), (cx + 6, L - 5), (cx + 3, L), (cx, L - 5), (cx - 3, L), (cx - 6, L - 5), (cx - 10, L), (cx - 13, L - 6)], hc)
    elif hair == 'flame':
        for k, (dx, h) in enumerate(((-12, 14), (-8, 20), (-4, 24), (0, 26), (4, 24), (8, 20), (12, 14))):
            p.poly([(cx + dx - 3, 14), (cx + dx, 14 - h * 0.35 - 6), (cx + dx + 3, 14)], (255, 232, 160) if k % 2 else (255, 255, 255), bevel=False, band=False)
    # ---- face ----
    face = [(cx - 8, 8), (cx + 8, 8), (cx + 9, 14), (cx + 7, 21), (cx + 4, 26), (cx - 4, 26), (cx - 7, 21), (cx - 9, 14)]
    helm = f.get('head') == 'helm'
    if not helm:
        p.poly(face, skin)
        # cheek shade + nose
        p.line((cx - 7, 20), (cx - 4, 25), ramp(skin)[1]); p.line((cx + 7, 20), (cx + 4, 25), ramp(skin)[1])
        p.px(cx, 17, ramp(skin)[1]); p.px(cx, 18, ramp(skin)[1]); p.px(cx - 1, 19, ramp(skin)[1])
    # ---- hair on top ----
    if f.get('head') == 'cowl':
        p.poly([(cx - 10, 8), (cx + 10, 8), (cx + 8, 4), (cx, 2), (cx - 8, 4)], f['cowl'], band=False)
        p.poly([(cx - 9, 8), (cx - 5, 12), (cx - 8, 14)], f['cowl'], band=False); p.poly([(cx + 9, 8), (cx + 5, 12), (cx + 8, 14)], f['cowl'], band=False)
        p.poly([(cx - 8, 22), (cx + 8, 22), (cx + 6, 29), (cx + 2, 33), (cx - 2, 33), (cx - 6, 29)], f['beard'])
        p.line((cx - 3, 24), (cx - 4, 30), ramp(f['beard'])[1]); p.line((cx + 3, 24), (cx + 4, 30), ramp(f['beard'])[1])
    elif not helm:
        if hair == 'curl':
            p.poly([(cx - 10, 12), (cx - 9, 5), (cx - 4, 2), (cx + 4, 2), (cx + 9, 5), (cx + 10, 12), (cx + 6, 9), (cx + 1, 11), (cx - 3, 8), (cx - 7, 10)], hc)
            for dx in (-10, 10):
                p.poly([(cx + dx - 2, 10), (cx + dx + 2, 10), (cx + dx + 3, 17), (cx + dx, 19), (cx + dx - 3, 17)], hc)
        elif hair == 'flame':
            p.poly([(cx - 10, 12), (cx - 8, 4), (cx - 3, 2), (cx + 3, 2), (cx + 8, 4), (cx + 10, 12), (cx + 5, 9), (cx, 11), (cx - 5, 9)], hc)
        else:
            tall = 0 if hair == 'short' else 1
            p.poly([(cx - 10, 13), (cx - 9, 5 - tall), (cx - 4, 2), (cx + 4, 2), (cx + 9, 5 - tall), (cx + 10, 13), (cx + 8, 9), (cx + 3, 11), (cx - 2, 8), (cx - 6, 11)], hc)
    else:
        hm = f['helm']
        p.poly([(cx - 11, 22), (cx - 12, 9), (cx - 7, 3), (cx + 7, 3), (cx + 12, 9), (cx + 11, 22), (cx + 7, 27), (cx - 7, 27)], hm)
        for x in (-3, 0, 3): p.line((cx + x, 20), (cx + x, 25), ramp(hm)[1])
        p.poly([(cx - 2, 3), (cx + 2, 3), (cx + 4, -1 + 2), (cx, 0), (cx - 4, 1)], f['c3'], bevel=False, band=False)
        p.poly([(cx - 1, 0), (cx + 1, 0), (cx + 3, 9), (cx - 3, 9)], f['c3'], band=False)                          # crest
        p.poly([(cx - 9, 11), (cx + 9, 11), (cx + 8, 16), (cx - 8, 16)], hx('#14101e'), bevel=False, band=False)  # visor slit
        p.line((cx - 7, 8), (cx + 7, 8), f['c3'])
    # ---- crown / circlet ----
    if f.get('crown'):
        cr = f['crown']
        spikes = [(-9, 6), (-5, 10), (0, 12), (5, 10), (9, 6)] if f['c3'] != hx('#d9a01e') else [(-8, 5), (-4, 8), (0, 10), (4, 8), (8, 5)]
        p.poly([(cx - 10, 9)] + [(cx + dx, 9 - h) for dx, h in spikes] + [(cx + 10, 9), (cx + 10, 12), (cx - 10, 12)], cr)
        p.px(cx, 7, (255, 80, 90)); p.px(cx, 10, (255, 255, 220))
    if f.get('circlet'):
        p.poly([(cx - 9, 9), (cx + 9, 9), (cx + 9, 11), (cx - 9, 11)], f['circlet'], band=False)
        p.poly([(cx - 1, 6), (cx + 1, 6), (cx + 2, 10), (cx - 2, 10)], (255, 250, 230), band=False)
    if f.get('thirdeye'):
        p.poly([(cx - 2, 8), (cx, 6), (cx + 2, 8), (cx, 10)], f['thirdeye'], bevel=False, band=False)
        p.px(cx, 8, (40, 20, 60))
    # ---- eyes / brows ----
    dark = (22, 12, 30)
    ey = 14
    if not helm:
        if f['eyes'] == 'dot':
            for sx in (-1, 1):
                p.rect(cx + sx * 4 - (1 if sx > 0 else 0), ey, cx + sx * 4 + (0 if sx > 0 else 0) + (1 if sx > 0 else 0), ey + 1, dark)
                p.px(cx + sx * 5, ey - 2, dark); p.px(cx + sx * 4, ey - 2, dark); p.px(cx + sx * 3, ey - 1, dark)       # stern brows
            p.line((cx - 4, 22), (cx + 4, 22), (80, 40, 40))
        else:
            gl = (255, 244, 180) if f['c3'] != hx('#ff9a2a') else (255, 255, 255)
            sock = (96, 56, 40)
            for sx in (-1, 1):
                p.rect(cx + sx * 4 - 2, ey - 1, cx + sx * 4 + 2, ey + 2, sock)
                p.rect(cx + sx * 4 - 1, ey, cx + sx * 4 + 1, ey + 1, gl)
                p.px(cx + sx * 4, ey, (255, 255, 255))
                for k in range(-2, 3):
                    p.px(cx + sx * 4 + k, ey - 2 + (1 if abs(k) == 2 else 0) * (1 if sx * k > 0 else 0), dark)
    else:
        for sx in (-1, 1):
            p.rect(cx + sx * 5 - 2, 13, cx + sx * 5 + 1, 14, (255, 244, 180))
    p.outline()
    return p.image(), (HCX, HCHIN)


# ---------------------------------------------------------------- limbs ------------------------------------------------------
def arm(f):
    p = Px(20, 36)
    cx = 10
    c1, c2, c3 = f['c1'], f['c2'], f['c3']
    kind = f['arm']
    skin = f['skin']
    # sleeve / upper arm
    if kind == 'rags':
        p.poly([(cx - 4, 4), (cx + 4, 4), (cx + 5, 17), (cx - 5, 17)], c1)
        for y in (6, 10, 14):
            p.line((cx - 5, y), (cx + 4, y + 2), hx('#a89a78'))                                                       # bandage wraps
        p.poly([(cx - 4, 17), (cx + 4, 17), (cx + 3, 24), (cx - 3, 24)], hx('#a89a78'))
        p.poly([(cx - 3, 24), (cx + 3, 24), (cx + 3, 30), (cx - 3, 30)], skin)
    elif kind in ('plate', 'heavy'):
        big = kind == 'heavy'
        p.poly([(cx - 4, 4), (cx + 4, 4), (cx + 4, 17), (cx - 4, 17)], ramp(c1)[1])
        p.poly([(cx - 5, 17), (cx + 5, 17), (cx + 5, 25), (cx - 4, 27), (cx - 5, 25)], c1)                       # vambrace
        p.line((cx - 5, 20), (cx + 5, 20), c3)
        p.poly([(cx - 4, 26), (cx + 4, 26), (cx + 4, 33), (cx, 35), (cx - 4, 33)], c2)                           # gauntlet
        p.line((cx - 3, 29), (cx + 3, 29), ramp(c2)[1])
        w = 9 if big else 7
        p.poly([(cx - w, 3), (cx + w - 2, 1), (cx + w, 7), (cx + w - 2, 12), (cx - w + 1, 12), (cx - w - 1, 7)], c1)  # pauldron
        p.line((cx - w + 1, 6), (cx + w - 2, 5), c3)
        p.px(cx - 2, 9, c3); p.px(cx + 2, 9, c3)
        if big:
            p.poly([(cx - 2, 1), (cx + 2, 1), (cx + 1, -2 + 3), (cx, 0), (cx - 1, 1)], c3, bevel=False, band=False)
            p.poly([(cx - 1, 0), (cx + 1, 0), (cx, -3 + 3)], c3, bevel=False, band=False)
    else:   # sleeve
        p.poly([(cx - 5, 4), (cx + 5, 4), (cx + 6, 20), (cx + 8, 26), (cx - 8, 26), (cx - 6, 20)], c1)            # flared sleeve
        p.poly([(cx - 8, 24), (cx + 8, 24), (cx + 8, 27), (cx - 8, 27)], c3, band=False)
        p.poly([(cx - 3, 27), (cx + 3, 27), (cx + 3, 33), (cx - 3, 33)], skin)
        p.poly([(cx - 6, 3), (cx + 6, 3), (cx + 5, 7), (cx - 5, 7)], c3, band=False)
    p.outline()
    return p.image(), (10, 6)


def boot(f):
    p = Px(22, 14)
    b = f['boots']
    p.poly([(4, 1), (14, 1), (15, 8), (19, 10), (19, 12), (3, 12), (3, 8)], b)
    p.line((5, 4), (13, 4), ramp(b)[3])
    p.poly([(3, 11), (19, 11), (19, 13), (3, 13)], ramp(b)[1], bevel=False, band=False)
    p.outline()
    return p.image(), (8, 4)


def shield(f):
    p = Px(26, 34)
    c = f['shield']
    p.poly([(2, 2), (24, 2), (24, 18), (13, 32), (2, 18)], c)
    p.poly([(5, 5), (21, 5), (21, 17), (13, 28), (5, 17)], ramp(c)[3], band=False)
    p.thick((13, 6), (13, 26), 3, f['c3'], bevel=False)
    p.thick((7, 13), (19, 13), 3, f['c3'], bevel=False)
    p.px(13, 13, (255, 255, 230))
    for (x, y) in ((4, 4), (22, 4), (4, 16), (22, 16)):
        p.px(x, y, (255, 240, 180))
    p.outline()
    return p.image(), (3, 14)


# ---------------------------------------------------------------- wings ------------------------------------------------------
def wing(f, L, ba, frame):
    """one wing (pointing left) with its root at the right edge; ba = bone angle in degrees (0 = left, 90 = up)"""
    L = int(L * 1.05)
    W = int(L * 1.5) + 24
    p = Px(W, W)
    rx, ry = W - 8, W // 2 + (4 if ba < 40 else 0)
    ba = ba - (9 if frame else 0)
    c1, c2, c3 = f['wc1'], f['wc2'], f['wc3']
    st = f['wstyle']
    u = lambda a: (-math.cos(math.radians(a)), -math.sin(math.radians(a)))
    bd = u(ba)
    wrist = (rx + bd[0] * L * 0.62, ry + bd[1] * L * 0.62)
    n = 6 if st != 'regal' else 7

    def kite(root, a, ln, wd, col, tipcol=None):
        d = u(a); nx, ny = -d[1], d[0]
        mid = (root[0] + d[0] * ln * 0.42, root[1] + d[1] * ln * 0.42)
        tip = (root[0] + d[0] * ln, root[1] + d[1] * ln)
        sh = [(root[0] + nx * wd * .45, root[1] + ny * wd * .45), (mid[0] + nx * wd, mid[1] + ny * wd), (tip[0], tip[1]), (mid[0] - nx * wd, mid[1] - ny * wd), (root[0] - nx * wd * .45, root[1] - ny * wd * .45)]
        p.poly(sh, col, band=False)
        if tipcol is not None:
            t0 = (root[0] + d[0] * ln * 0.72, root[1] + d[1] * ln * 0.72)
            p.poly([(t0[0] + nx * wd * .62, t0[1] + ny * wd * .62), tip, (t0[0] - nx * wd * .62, t0[1] - ny * wd * .62)], tipcol, bevel=False, band=False)
        # shaft highlight
        p.line((root[0] + d[0] * 2, root[1] + d[1] * 2), (root[0] + d[0] * ln * 0.8, root[1] + d[1] * ln * 0.8), ramp(col)[3])
        return tip

    rows = ((1.0, c1, 7.0), (0.64, c2, 6.2), (0.36, c1, 5.0))
    for ri, (lf, col, wd) in enumerate(rows):
        for i in range(n):
            t = i / (n - 1)
            root = (rx + (wrist[0] - rx) * t, ry + (wrist[1] - ry) * t)
            a = (ba - 130) + 70 * t + (6 if ri else 0)
            ln = L * lf * (0.55 + 0.45 * math.sin(math.pi * (0.1 + 0.85 * t) ** 0.9))
            if st == 'armor' and ri == 0:
                kite(root, a, ln, wd, col, f['wc3'])
            elif st == 'flame' and ri == 0:
                kite(root, a, ln, wd, col, (255, 150, 40) if i % 2 else (255, 205, 80))
            elif st == 'regal' and ri == 0:
                kite(root, a, ln, wd, col, f['wc3'] if i % 3 == 0 else None)
            else:
                kite(root, a, ln, wd, col)
    # leading-edge bone
    bone = {'armor': hx('#b4bdd2'), 'regal': f['wc3'], 'flame': f['wc3']}.get(st, ramp(c1)[1])
    p.thick((rx, ry), wrist, 3, bone)
    p.poly([(wrist[0] - 2, wrist[1] - 2), (wrist[0] + 2, wrist[1] - 2), (wrist[0], wrist[1] - 6)], f['wc3'], bevel=False, band=False)   # wing claw
    if st == 'eyed':
        for t, lf in ((0.25, 0.30), (0.5, 0.38), (0.75, 0.34)):
            root = (rx + (wrist[0] - rx) * t, ry + (wrist[1] - ry) * t)
            a = (ba - 130) + 70 * t
            d = u(a)
            ex, ey = root[0] + d[0] * L * lf, root[1] + d[1] * L * lf
            p.rect(ex - 2, ey - 1, ex + 2, ey + 1, (250, 246, 236)); p.rect(ex - 1, ey - 1, ex + 1, ey + 1, f['wc3']); p.px(ex, ey, (24, 12, 30))
    if st == 'flame':
        for k in range(10):
            t = k / 9
            root = (rx + (wrist[0] - rx) * t, ry + (wrist[1] - ry) * t)
            a = (ba - 130) + 70 * t
            d = u(a)
            ln = L * 1.02 * (0.55 + 0.45 * math.sin(math.pi * (0.1 + 0.85 * t) ** 0.9))
            fx_, fy_ = root[0] + d[0] * ln, root[1] + d[1] * ln
            p.px(fx_ + d[0] * 2, fy_ + d[1] * 2, (255, 230, 120)); p.px(fx_ + d[0] * 3, fy_ + d[1] * 3 - 1, (255, 150, 40))
    p.outline()
    return p.crop((rx, ry))


# ---------------------------------------------------------------- halo / wheels ----------------------------------------------
def halo(f):
    c = f['halo']
    p = Px(44, 16)
    cx, cy = 22, 8
    pts_o = [(cx + 18 * math.cos(a), cy + 5.5 * math.sin(a)) for a in [i * math.pi / 8 for i in range(16)]]
    pts_i = [(cx + 13 * math.cos(a), cy + 3 * math.sin(a)) for a in [i * math.pi / 8 for i in range(16)]]
    p.flat(pts_o, c)
    m_in = p._mask(pts_i)
    p.a[m_in] = 0
    ys, xs = np.where(p.a[..., 3] > 0)
    deep, dark, mid, light, hl = ramp(c)
    for y, x in zip(ys, xs):
        if y <= cy - 3:
            p.px(x, y, hl)
        elif y >= cy + 3:
            p.px(x, y, dark)
        else:
            p.px(x, y, mid)
    p.px(cx - 14, cy - 3, (255, 255, 255)); p.px(cx - 13, cy - 3, (255, 255, 255))
    if f is F[9]:
        for k in range(7):
            a = -math.pi + k * math.pi / 6
            x0, y0 = cx + 20 * math.cos(a), cy + 7 * math.sin(a)
            p.px(x0, y0 - 1, (255, 190, 70)); p.px(x0, y0 - 2, (255, 120, 30))
    p.outline()
    return p.image(), (22, 8)


def wheel(R, kind, frame):
    N = R * 2 + 8
    p = Px(N, N)
    c = N / 2 - 0.5
    rot = frame * (math.pi / 16)
    ro, ri = R, R - 7
    col = hx('#f0c050') if kind == 'gold' else hx('#ff9a2a')
    seg = 24
    for k in range(seg):
        a0, a1 = rot + k * 2 * math.pi / seg, rot + (k + 1) * 2 * math.pi / seg
        quad = [(c + ro * math.cos(a0), c + ro * math.sin(a0)), (c + ro * math.cos(a1), c + ro * math.sin(a1)), (c + ri * math.cos(a1), c + ri * math.sin(a1)), (c + ri * math.cos(a0), c + ri * math.sin(a0))]
        p.poly(quad, col if k % 2 == 0 else ramp(col)[3], band=False, bevel=False)
    for k in range(4):
        a = rot + k * math.pi / 2 + math.pi / 4
        p.line((c + ri * math.cos(a), c + ri * math.sin(a)), (c - ri * math.cos(a), c - ri * math.sin(a)), ramp(col)[1])
    for k in range(8):
        a = rot + k * math.pi / 4
        ex, ey = c + (R - 3.5) * math.cos(a), c + (R - 3.5) * math.sin(a)
        p.rect(ex - 2, ey - 1, ex + 2, ey + 1, (255, 252, 240)); p.rect(ex - 1, ey - 1, ex + 1, ey + 1, (255, 140, 30) if kind == 'fire' else (60, 90, 220)); p.px(ex, ey, (20, 10, 30))
        if kind == 'fire':
            p.poly([(c + (R + 1) * math.cos(a - .12), c + (R + 1) * math.sin(a - .12)), (c + (R + 4) * math.cos(a), c + (R + 4) * math.sin(a)), (c + (R + 1) * math.cos(a + .12), c + (R + 1) * math.sin(a + .12))], (255, 210, 90), bevel=False, band=False)
    p.outline()
    return p.image(), (N // 2, N // 2)


# ================================================================== assemble ==============================================
RIG = dict(neck=GROUND - 3, sx=11, sy=GROUND - 9, hip=6)


def make_forms():
    out = {}
    for i in range(10):
        f = F[i]
        parts = {}
        parts['body'] = body(f)
        parts['head'] = head(f)
        parts['arm'] = arm(f)
        parts['foot'] = boot(f)
        if f.get('shield'): parts['shield'] = shield(f)
        if f.get('halo'): parts['halo'] = halo(f)
        for wi, (L, ba) in enumerate(f['wings']):
            for fr in (0, 1):
                parts['wing%d_%d' % (wi + 1, fr)] = wing(f, L, ba, fr)
        for wi, (R, kind) in enumerate(f['wheels']):
            for fr in range(4):
                parts['wheel%d_%d' % (wi + 1, fr)] = wheel(R, kind, fr)
        rig = dict(RIG)
        rig['lua'] = 'neck=%d,sx=%d,sy=%d,hip=%d,size=1,tail=false,px=true,wings=%d,halo=%s,wheels=%d,shield=%s,top=%d' % (
            RIG['neck'], RIG['sx'], RIG['sy'], RIG['hip'], len(f['wings']), 'true' if f.get('halo') else 'false', len(f['wheels']), 'true' if f.get('shield') else 'false', RIG['neck'] + 26)
        out['p_form%d' % i] = (parts, rig)
    return out


def preview(path, zoom=4):
    """static idle assembly of every form (mirrors the in-game puppet layout)"""
    forms = make_forms()
    cw, ch = 150, 130
    sheet = Image.new('RGBA', (cw * 5, ch * 2), (22, 16, 22, 255))
    for i in range(10):
        parts, rig = forms['p_form%d' % i]
        cell = Image.new('RGBA', (cw, ch), (0, 0, 0, 0))
        gx, gy = cw // 2, ch - 14

        def put(name, x, y, flip=False):
            im, pv = parts[name]
            if flip: im = im.transpose(Image.FLIP_LEFT_RIGHT); pv = (im.width - pv[0], pv[1])
            cell.alpha_composite(im, (int(round(x - pv[0])), int(round(y - pv[1]))))
        for wi in range(len(F[i]['wheels'])):
            put('wheel%d_0' % (wi + 1), gx, gy - 28)
        for wi in range(len(F[i]['wings']) - 1, -1, -1):
            for s in (-1, 1):
                put('wing%d_0' % (wi + 1), gx + s * 3, gy - RIG['sy'] - 0, flip=s > 0)
        put('foot', gx - RIG['hip'], gy); put('foot', gx + RIG['hip'], gy)
        put('arm', gx - RIG['sx'], gy - RIG['sy'])
        put('body', gx, gy)
        put('head', gx, gy - RIG['neck'])
        put('arm', gx + RIG['sx'], gy - RIG['sy'])
        if 'shield' in parts: put('shield', gx + RIG['sx'] + 4, gy - RIG['sy'] + 10)
        if 'halo' in parts: put('halo', gx, gy - RIG['neck'] - 35)
        sheet.alpha_composite(cell, ((i % 5) * cw, (i // 5) * ch))
    sheet = sheet.resize((sheet.width * zoom // 2, sheet.height * zoom // 2), Image.NEAREST)
    sheet.save(path)


if __name__ == '__main__':
    import sys
    preview(sys.argv[1] if len(sys.argv) > 1 else 'preview.png')
