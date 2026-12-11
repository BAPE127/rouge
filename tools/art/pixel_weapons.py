"""Holy pixel-art weapons, drawn pointing +x with the grip at the pivot (drawn 1 atlas px = 2 world units, no rescale)."""
from PIL import Image
from pixel_hero import Px, hx

STEEL = hx('#d8e0ec'); GOLD = hx('#e8b84a'); WOOD = hx('#5a3a28'); HOLY = (200, 240, 255)


def blade_glow(p, pts):
    for (x, y) in pts: p.px(x, y, (255, 255, 255))


def sword():
    p = Px(40, 16); cy = 8
    p.poly([(0, cy - 2), (3, cy - 3), (3, cy + 3), (0, cy + 2)], GOLD, band=False)              # pommel
    p.poly([(3, cy - 1), (9, cy - 1), (9, cy + 1), (3, cy + 1)], WOOD, band=False)              # grip
    p.poly([(9, cy - 6), (12, cy - 6), (12, cy + 6), (9, cy + 6)], GOLD, band=False)           # crossguard
    p.poly([(12, cy - 3), (32, cy - 3), (39, cy), (32, cy + 3), (12, cy + 3)], STEEL)          # blade
    p.line((13, cy), (34, cy), (255, 255, 255)); p.line((13, cy + 1), (30, cy + 1), HOLY)
    p.px(10, cy, (120, 220, 255)); p.px(39, cy, (255, 255, 255))
    p.outline(); return p.crop((1, cy))


def greatsword():
    p = Px(60, 20); cy = 10
    p.poly([(0, cy - 3), (4, cy - 3), (4, cy + 3), (0, cy + 3)], GOLD, band=False)
    p.poly([(4, cy - 1), (13, cy - 1), (13, cy + 1), (4, cy + 1)], WOOD, band=False)
    p.poly([(13, cy - 9), (17, cy - 8), (17, cy + 8), (13, cy + 9)], GOLD, band=False)
    p.poly([(17, cy - 5), (50, cy - 5), (59, cy), (50, cy + 5), (17, cy + 5)], STEEL)
    p.line((18, cy), (54, cy), (255, 255, 255)); p.line((18, cy - 2), (46, cy - 2), HOLY); p.line((18, cy + 2), (46, cy + 2), (150, 190, 220))
    for x in (24, 32, 40): p.px(x, cy - 1, (255, 224, 120)); p.px(x, cy + 1, (255, 224, 120))
    p.px(15, cy, (120, 220, 255))
    p.outline(); return p.crop((2, cy))


def dagger():
    p = Px(24, 12); cy = 6
    p.poly([(0, cy - 2), (3, cy - 2), (3, cy + 2), (0, cy + 2)], GOLD, band=False)
    p.poly([(3, cy - 1), (7, cy - 1), (7, cy + 1), (3, cy + 1)], WOOD, band=False)
    p.poly([(7, cy - 4), (9, cy - 4), (9, cy + 4), (7, cy + 4)], GOLD, band=False)
    p.poly([(9, cy - 2), (19, cy - 2), (23, cy), (19, cy + 2), (9, cy + 2)], STEEL)
    p.line((10, cy), (21, cy), (255, 255, 255))
    p.outline(); return p.crop((1, cy))


def axe():
    p = Px(44, 34); cy = 17
    p.poly([(0, cy - 1), (30, cy - 1), (30, cy + 1), (0, cy + 1)], WOOD, band=False)
    p.poly([(0, cy - 2), (3, cy - 2), (3, cy + 2), (0, cy + 2)], GOLD, band=False)
    p.poly([(22, cy - 3), (26, cy - 14), (36, cy - 16), (42, cy - 9), (38, cy), (42, cy + 9), (36, cy + 16), (26, cy + 14), (22, cy + 3)], STEEL)
    p.poly([(22, cy - 3), (28, cy - 8), (30, cy), (28, cy + 8), (22, cy + 3)], hx('#9aa8bc'), band=False)
    p.line((40, cy - 8), (41, cy), (255, 255, 255)); p.line((41, cy), (40, cy + 8), (255, 255, 255)); p.px(33, cy - 9, (255, 224, 120)); p.px(33, cy + 9, (255, 224, 120))
    p.outline(); return p.crop((1, cy))


def spear():
    p = Px(80, 14); cy = 7
    p.poly([(0, cy - 2), (3, cy - 2), (3, cy + 2), (0, cy + 2)], GOLD, band=False)
    p.poly([(3, cy - 1), (60, cy - 1), (60, cy + 1), (3, cy + 1)], WOOD, band=False)
    p.poly([(58, cy - 3), (62, cy - 3), (62, cy + 3), (58, cy + 3)], GOLD, band=False)
    p.poly([(62, cy - 3), (72, cy - 4), (79, cy), (72, cy + 4), (62, cy + 3)], STEEL)
    p.line((63, cy), (77, cy), (255, 255, 255)); p.px(79, cy, (255, 255, 255)); p.px(58, cy - 4, (255, 224, 120)); p.px(58, cy + 4, (255, 224, 120))
    p.outline(); return p.crop((1, cy))


def scythe():
    p = Px(54, 46); 
    p.thick((2, 40), (34, 14), 3, WOOD, bevel=False)
    p.poly([(0, 42), (4, 36), (6, 40), (3, 44)], GOLD, band=False)
    blade = [(32, 14), (40, 4), (50, 4), (53, 14), (49, 28), (45, 20), (41, 15), (36, 18)]
    p.poly(blade, STEEL)
    p.poly([(33, 15), (37, 11), (41, 16), (37, 18)], hx('#8a7ac0'), band=False)
    p.line((42, 7), (50, 8), (255, 255, 255)); p.line((50, 8), (51, 15), (255, 255, 255)); p.px(48, 22, (255, 224, 120))
    p.outline(); return p.crop((3, 41))


def staff():
    p = Px(50, 20); cy = 10
    p.poly([(0, cy - 1), (34, cy - 1), (34, cy + 1), (0, cy + 1)], WOOD, band=False)
    p.poly([(0, cy - 2), (3, cy - 2), (3, cy + 2), (0, cy + 2)], GOLD, band=False)
    p.thick((32, cy), (38, cy - 6), 2, GOLD, bevel=False); p.thick((32, cy), (38, cy + 6), 2, GOLD, bevel=False)
    p.poly([(38, cy), (42, cy - 5), (48, cy), (42, cy + 5)], hx('#9ad8ff'))
    p.poly([(41, cy), (43, cy - 2), (45, cy), (43, cy + 2)], (255, 255, 255), bevel=False, band=False)
    p.px(48, cy - 2, (255, 255, 230)); p.px(36, cy - 7, (255, 224, 120))
    p.outline(); return p.crop((1, cy))


MAKERS = dict(sword=sword, greatsword=greatsword, dagger=dagger, axe=axe, spear=spear, scythe=scythe, staff=staff)


def make(kind): return MAKERS[kind]()
