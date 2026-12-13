"""Pixel-art icons (24x24 atlas px, raw): equipment slots, currencies, map nodes, rune tablets, pickups."""
from PIL import Image
from pixel_hero import Px, hx

N = 24
STEEL = hx('#b8c2d0'); STEEL_D = hx('#6a7488'); GOLD = hx('#e8b84a'); BONE = hx('#d8cdb0'); BLOOD = hx('#c02a3a'); WOOD = hx('#7a4a2a')


def P(): return Px(N, N)


def fin(p):
    p.outline(); return p.image()


def px_list(p, pts, col):
    for (x, y) in pts: p.px(x, y, col)


# ---------------------------------------------------------------- equipment ---------------------------------------------------
def helm():
    p = P()
    p.poly([(5, 20), (5, 9), (8, 4), (16, 4), (19, 9), (19, 20), (15, 20), (15, 15), (9, 15), (9, 20)], STEEL)
    p.rect(8, 10, 16, 12, (12, 8, 16)); p.px(10, 11, (255, 90, 50)); p.px(14, 11, (255, 90, 50))       # visor slit with ember eyes
    p.poly([(11, 3), (13, 3), (13, 9), (11, 9)], GOLD, band=False)                                      # crest
    p.poly([(4, 10), (2, 5), (6, 8)], BONE, bevel=False, band=False); p.poly([(20, 10), (22, 5), (18, 8)], BONE, bevel=False, band=False)
    return fin(p)


def chest():
    p = P()
    p.poly([(4, 21), (4, 7), (9, 4), (15, 4), (20, 7), (20, 21)], STEEL)
    p.poly([(1, 11), (1, 6), (6, 5), (6, 12)], STEEL_D); p.poly([(23, 11), (23, 6), (18, 5), (18, 12)], STEEL_D)   # pauldrons
    p.rect(11, 6, 12, 19, GOLD); p.rect(8, 9, 15, 10, GOLD)                                                         # holy cross
    p.rect(5, 17, 18, 18, STEEL_D)
    return fin(p)


def gloves():
    p = P()
    p.poly([(6, 21), (5, 12), (18, 12), (18, 21)], STEEL)
    for i, x in enumerate((6, 9, 12, 15)): p.poly([(x, 12), (x, 6 - (i % 2)), (x + 2, 6 - (i % 2)), (x + 2, 12)], STEEL)
    p.poly([(2, 15), (6, 11), (7, 16), (3, 18)], STEEL_D)
    p.rect(5, 18, 18, 20, GOLD)
    return fin(p)


def boots():
    p = P()
    p.poly([(7, 3), (14, 3), (14, 15), (21, 17), (21, 21), (6, 21), (6, 15)], STEEL)
    p.rect(6, 3, 14, 5, GOLD); p.rect(5, 19, 21, 20, STEEL_D)
    p.px(15, 17, (255, 255, 255)); p.poly([(21, 17), (23, 19), (21, 20)], STEEL_D, bevel=False, band=False)
    return fin(p)


def amulet():
    p = P()
    for i in range(7): p.px(4 + i, 2 + i, GOLD); p.px(20 - i, 2 + i, GOLD)
    p.poly([(12, 9), (17, 14), (12, 21), (7, 14)], GOLD)
    p.poly([(12, 11), (15, 14), (12, 18), (9, 14)], (220, 40, 90), bevel=False, band=False); p.px(11, 13, (255, 200, 210))
    return fin(p)


def ring():
    p = P()
    p.poly([(5, 14), (8, 9), (16, 9), (19, 14), (16, 20), (8, 20)], GOLD)
    p.poly([(9, 14), (11, 12), (13, 12), (15, 14), (13, 17), (11, 17)], (0, 0, 0), bevel=False, band=False)
    p.a[14:18, 10:14, 3] = 0; p.a[12:14, 11:13, 3] = 0
    p.poly([(12, 3), (16, 7), (12, 11), (8, 7)], (110, 230, 255)); p.px(11, 6, (255, 255, 255))
    return fin(p)


def relic():
    p = P()
    p.poly([(12, 1), (19, 10), (12, 22), (5, 10)], hx('#9a6cff')); p.poly([(12, 1), (14, 10), (12, 22), (10, 10)], hx('#d8c4ff'), bevel=False, band=False)
    p.px(12, 0, (255, 255, 255)); px_list(p, [(2, 8), (21, 12), (3, 17), (20, 4)], GOLD)
    return fin(p)


# ---------------------------------------------------------------- currencies / pickups ----------------------------------------
def heart():
    p = P()
    rows = ['.xxx..xxx.', 'xxxxxxxxxx', 'xxxxxxxxxx', 'xxxxxxxxxx', '.xxxxxxxx.', '..xxxxxx..', '...xxxx...', '....xx....']
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch == 'x': p.px(7 + i * 1.0 - 0 + 0, 7 + j, (220, 40, 70))
    p2 = P()
    p2.poly([(12, 21), (3, 11), (3, 6), (7, 3), (12, 7), (17, 3), (21, 6), (21, 11)], (220, 40, 70))
    p2.px(6, 6, (255, 200, 210)); p2.px(7, 5, (255, 200, 210)); p2.px(7, 7, (255, 160, 180))
    return fin(p2)


def shard():
    p = P()
    p.poly([(12, 1), (18, 8), (15, 22), (9, 22), (6, 8)], hx('#a458ff'))
    p.poly([(12, 1), (15, 9), (13, 22), (15, 22), (18, 8)], hx('#6a2ac8'), bevel=False, band=False)
    p.line((11, 6), (12, 17), (245, 220, 255)); p.px(12, 3, (255, 255, 255))
    return fin(p)


def coin():
    p = P()
    p.poly([(7, 3), (17, 3), (21, 7), (21, 17), (17, 21), (7, 21), (3, 17), (3, 7)], GOLD)
    p.poly([(8, 6), (16, 6), (18, 8), (18, 16), (16, 18), (8, 18), (6, 16), (6, 8)], hx('#b88a2a'), bevel=False, band=False)
    p.rect(11, 8, 12, 16, (255, 236, 160)); p.rect(9, 11, 14, 12, (255, 236, 160))
    return fin(p)


def ember():
    p = P()
    p.poly([(12, 1), (19, 12), (16, 21), (8, 21), (5, 12), (9, 9)], hx('#ff6a1a'))
    p.poly([(12, 8), (16, 14), (14, 20), (10, 20), (8, 14)], hx('#ffb040'), bevel=False, band=False)
    p.poly([(12, 13), (14, 17), (12, 20), (10, 17)], hx('#fff0a0'), bevel=False, band=False)
    return fin(p)


def potion():
    p = P()
    p.poly([(9, 1), (15, 1), (15, 8), (9, 8)], hx('#c8a070'), band=False); p.rect(8, 1, 16, 2, hx('#6a4a30'))
    p.poly([(9, 8), (15, 8), (20, 14), (20, 20), (16, 22), (8, 22), (4, 20), (4, 14)], (220, 40, 70))
    p.poly([(7, 15), (17, 15), (19, 19), (17, 21), (7, 21), (5, 19)], (255, 90, 110), bevel=False, band=False)
    p.px(8, 12, (255, 220, 225)); p.px(7, 14, (255, 220, 225)); p.rect(11, 8, 12, 12, (255, 255, 255))
    return fin(p)


# ---------------------------------------------------------------- map nodes ---------------------------------------------------
def n_combat():
    p = P()
    p.thick((4, 20), (19, 4), 3, STEEL); p.thick((20, 20), (5, 4), 3, STEEL)
    p.poly([(2, 17), (6, 21), (4, 23), (1, 20)], GOLD, band=False); p.poly([(22, 17), (18, 21), (20, 23), (23, 20)], GOLD, band=False)
    p.rect(3, 19, 6, 20, WOOD); p.rect(17, 19, 20, 20, WOOD)
    return fin(p)


def n_elite():
    p = P()
    p.poly([(5, 14), (4, 7), (8, 3), (16, 3), (20, 7), (19, 14), (16, 16), (16, 20), (8, 20), (8, 16)], BONE)
    p.poly([(3, 8), (0, 2), (6, 5)], hx('#ff9a3a'), bevel=False, band=False); p.poly([(21, 8), (24, 2), (18, 5)], hx('#ff9a3a'), bevel=False, band=False)
    p.poly([(6, 9), (10, 9), (10, 13), (6, 12)], (20, 6, 8), bevel=False, band=False); p.poly([(18, 9), (14, 9), (14, 13), (18, 12)], (20, 6, 8), bevel=False, band=False)
    p.px(8, 11, (255, 60, 40)); p.px(16, 11, (255, 60, 40)); p.rect(11, 14, 12, 15, (40, 20, 20))
    for x in (9, 11, 13, 15): p.px(x, 18, (40, 24, 24))
    return fin(p)


def n_shop():
    p = P()
    p.poly([(5, 21), (4, 13), (8, 8), (16, 8), (20, 13), (19, 21)], hx('#a8743a'))
    p.poly([(8, 8), (10, 3), (14, 3), (16, 8)], hx('#8a5a2a'), band=False); p.rect(8, 7, 16, 8, hx('#e8d8a0'))
    p.poly([(9, 12), (15, 12), (17, 16), (15, 19), (9, 19), (7, 16)], GOLD, bevel=False, band=False); p.rect(11, 13, 12, 18, hx('#7a5a1a'))
    return fin(p)


def n_heal():
    p = P()
    p.poly([(12, 1), (22, 11), (12, 22), (2, 11)], hx('#3aa86a'))
    p.poly([(12, 4), (19, 11), (12, 19), (5, 11)], hx('#6ae89a'), bevel=False, band=False)
    p.rect(11, 6, 12, 16, (255, 255, 255)); p.rect(7, 10, 16, 11, (255, 255, 255))
    p.rect(8, 0, 15, 0, GOLD)                                                                                       # halo
    return fin(p)


def n_treasure():
    p = P()
    p.poly([(2, 21), (2, 11), (22, 11), (22, 21)], hx('#7a4a2a'))
    p.poly([(2, 11), (4, 4), (20, 4), (22, 11)], hx('#9a6a3a'))
    for x in (4, 11, 18): p.rect(x, 4, x + 1, 21, STEEL_D)
    p.poly([(10, 10), (14, 10), (14, 16), (10, 16)], GOLD, band=False); p.px(12, 13, (30, 16, 8))
    p.px(8, 2, (255, 230, 120)); p.px(16, 1, (255, 230, 120))
    return fin(p)


def n_boss():
    p = P()
    p.poly([(2, 20), (2, 7), (7, 12), (12, 2), (17, 12), (22, 7), (22, 20)], hx('#d8283a'))
    p.poly([(2, 20), (22, 20), (22, 17), (2, 17)], GOLD, band=False)
    p.px(12, 8, (255, 230, 120)); p.px(6, 13, (255, 230, 120)); p.px(18, 13, (255, 230, 120)); p.px(12, 3, (255, 255, 255))
    p.poly([(0, 6), (1, 1), (4, 5)], BONE, bevel=False, band=False); p.poly([(24, 6), (23, 1), (20, 5)], BONE, bevel=False, band=False)
    return fin(p)


def n_event():
    p = P()
    p.poly([(7, 2), (17, 2), (21, 7), (21, 12), (14, 16), (14, 18), (10, 18), (10, 14), (16, 11), (16, 8), (12, 6), (8, 8), (8, 9), (3, 9), (3, 7)], hx('#7a8cff'))
    p.rect(10, 20, 13, 22, hx('#7a8cff'))
    return fin(p)


# ---------------------------------------------------------------- rune tablets (dark stone tile + glowing glyph) ---------------
GLYPHS = {
    'fire':      ['....x.....', '...xx.....', '..xxx.x...', '..xxxxxx..', '.xxxxxxxx.', '.xxx..xxx.', '.xx....xx.', '.xxx..xxx.', '..xxxxxx..', '...xxxx...'],
    'ice':       ['....xx....', '.x..xx..x.', '..x.xx.x..', '...xxxx...', 'xxxxxxxxxx', 'xxxxxxxxxx', '...xxxx...', '..x.xx.x..', '.x..xx..x.', '....xx....'],
    'lightning': ['.....xxxx.', '....xxxx..', '...xxxx...', '..xxxxxxx.', '.....xxx..', '....xxx...', '...xxx....', '..xxx.....', '..xx......', '.x........'],
    'blood':     ['....xx....', '....xx....', '...xxxx...', '..xxxxxx..', '.xxxxxxxx.', '.xxxxxxxx.', '.xxxxxxxx.', '..xxxxxx..', '...xxxx...', '..........'],
    'shadow':    ['..xxxxx...', '.xxxx.....', 'xxxx......', 'xxxx......', 'xxxx......', 'xxxx......', 'xxxx......', '.xxxx.....', '..xxxxxx..', '....xxxxx.'],
    'arcane':    ['....xx....', '....xx....', '..xxxxxx..', 'xxxxxxxxxx', '.xxxxxxxx.', '..xxxxxx..', '.xxxxxxxx.', 'xxxx..xxxx', 'xx......xx', '..........'],
    'celestial': ['x...xx...x', '.x..xx..x.', '..xxxxxx..', '.xxxxxxxx.', 'xxxxxxxxxx', 'xxxxxxxxxx', '.xxxxxxxx.', '..xxxxxx..', '.x..xx..x.', 'x...xx...x'],
    'nature':    ['......xxx.', '....xxxxxx', '..xxxxxxx.', '.xxxxxxx..', '.xxxxxx...', 'xxxxxx....', 'xxxx......', 'xx.x......', 'x..x......', '....x.....'],
}
RUNE_COL = {'fire': '#ff7a2a', 'ice': '#8ae8ff', 'lightning': '#ffe84a', 'blood': '#e0283e', 'shadow': '#b070ff', 'arcane': '#8a9aff', 'celestial': '#ffe9a0', 'nature': '#6ae070'}


def rune(kind):
    p = P()
    p.poly([(3, 22), (2, 5), (6, 1), (18, 1), (22, 5), (21, 22)], hx('#2a2430'))          # stone tablet
    p.rect(4, 3, 19, 3, hx('#4a4252')); p.rect(3, 6, 3, 20, hx('#4a4252'))
    col = hx(RUNE_COL[kind]); hi = tuple(min(255, c + 90) for c in col); lo = tuple(c // 3 for c in col)
    for j, row in enumerate(GLYPHS[kind]):
        for i, ch in enumerate(row):
            if ch == 'x':
                p.px(7 + i, 7 + j, col)
    for j, row in enumerate(GLYPHS[kind]):
        for i, ch in enumerate(row):
            if ch == 'x' and (j == 0 or GLYPHS[kind][j - 1][i] == '.'): p.px(7 + i, 7 + j, hi)
            elif ch == 'x' and (j == 9 or GLYPHS[kind][j + 1][i] == '.'): p.px(7 + i, 7 + j, lo)
    return fin(p)


MAKERS = dict(helm=helm, chest=chest, gloves=gloves, boots=boots, amulet=amulet, ring=ring, relic=relic, heart=heart, shard=shard, coin=coin, ember=ember,
              potion=potion, n_combat=n_combat, n_elite=n_elite, n_shop=n_shop, n_heal=n_heal, n_treasure=n_treasure, n_boss=n_boss, n_event=n_event)


def make_all():
    out = {k: f() for k, f in MAKERS.items()}
    for k in GLYPHS: out['ricon.' + k] = rune(k)
    return out


def preview(path):
    ic = make_all()
    sheet = Image.new('RGBA', (N * 8 + 60, N * 4 + 40), (16, 10, 14, 255))
    for i, (k, im) in enumerate(ic.items()):
        sheet.alpha_composite(im, (6 + (i % 8) * (N + 6), 6 + (i // 8) * (N + 6)))
    sheet.resize((sheet.width * 5, sheet.height * 5), Image.NEAREST).save(path)


if __name__ == '__main__':
    import sys
    preview(sys.argv[1] if len(sys.argv) > 1 else 'icons.png')
