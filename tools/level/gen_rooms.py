"""Authoring + validation for extra room layouts. Writes the 'extra' tables appended to src/data/rooms.lua.
Glyphs: . floor  # big prop  o small prop  P pillar  h hazard tile  x wall block.  Layout is 9 rows x 18 cols (interior)."""
import re, sys, os
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))

def rows(*r):
    assert len(r) == 9, r
    return [(x + '.' * 18)[:18] for x in r]      # authoring convenience: pad / trim to 18 columns

GENERIC = {
 'Pillared Hall': rows('..................', '..P..P..P..P..P..P', '..................', '..P..P..P..P..P..P', '..................', '..P..P..P..P..P..P', '..................', '..................', '..................'),
 'Walled Lanes': rows('..................', '.xxxxxx....xxxxxx.', '..................', '......xxxxxx......', '..................', '.xxxxxx....xxxxxx.', '..................', '..................', '..................'),
 'Checker Stones': rows('..................', '..o..o..o..o..o..o', '..................', '.o..o..o..o..o..o..', '..................', '..o..o..o..o..o..o', '..................', '..................', '..................'),
 'Split Courtyard': rows('..................', '........xx........', '........xx........', '..o.....xx.....o..', '..................', '..o.....xx.....o..', '........xx........', '..................', '..................'),
 'Corner Bastions': rows('..................', '.xx............xx.', '.x..............x.', '..................', '........PP........', '..................', '.x..............x.', '.xx............xx.', '..................'),
 'Gauntlet': rows('..................', '..xxxxxxxxxxxxxx..', '..................', '..................', '..xxxxxx..xxxxxx..', '..................', '..................', '..xxxxxx..xxxxxx..', '..................'),
 'Broken Ring': rows('..................', '......oooooo......', '....o........o....', '...o..........o...', '...o....PP....o...', '...o..........o...', '....o........o....', '......oo..oo......', '..................'),
 'Hazard Lanes': rows('..................', 'hhhhhhhh....hhhhhh', '..................', '..................', 'hhhh....hhhh....hh', '..................', '..................', 'hhhhhh....hhhhhhhh', '..................'),
 'Offset Walls': rows('..................', '..xxxx............', '..................', '............xxxx..', '..................', '..xxxx............', '..................', '............xxxx..', '..................'),
 'Altar of Skulls': rows('..................', '..................', '....o........o....', '......#....#......', '........hh........', '......#....#......', '....o........o....', '..................', '..................'),
}
REGION = {
 'grove': {
  'Rib Cage': rows('..................', '..#............#..', '..#..o......o..#..', '..#............#..', '.......#..#.......', '..#............#..', '..#..o......o..#..', '..#............#..', '..................'),
  'Bone Pits': rows('..................', '..hhh..........hh.', '..hhh....o.....hh.', '..................', '.....o..........o.', '.hh..............h', '.hh......hhh......', '.........hhh......', '..................'),
  'Skull Mounds': rows('..................', '.oo....oo....oo...', '.o.....o......o...', '..................', '.....oo......oo...', '.....o........o...', '..................', '.oo..............oo', '..................'),
  'Gutter Run': rows('..................', '.xxxxxxxx.xxxxxxx.', '.h..............h.', '.h.xxxxxxxxxxxx.h.', '.h..............h.', '.h.xxxxxxxxxxxx.h.', '.h..............h.', '.xxxxxxx..xxxxxxx.', '..................'),
 },
 'cathedral': {
  'Nave': rows('..................', '..P....P..P....P..', '..................', '..P....P..P....P..', '..................', '..P....P..P....P..', '..................', '..................', '..................'),
  'Side Chapels': rows('..................', '.xxx..........xxx.', '.x..............x.', '.x..............x.', '..................', '.x..............x.', '.x..............x.', '.xxx..........xxx.', '..................'),
  'Cross Hall': rows('..................', '........oo........', '..................', '..hh..........hh..', '.oo....hhhh....oo.', '..hh..........hh..', '..................', '..................', '..................'),
  'Crypt Cells': rows('..................', '.xx.xx.xx.xx.xx.xx', '.x..x..x..x..x..x.', '..................', '.xx.xx.xx.xx.xx.xx', '.x..x..x..x..x..x.', '..................', '..................', '..................'),
 },
 'ashen': {
  'Lava River': rows('..................', '..................', '..o.............o.', 'hhhh..........hhhh', 'hhhh..........hhhh', 'hhhh..........hhhh', '..................', '..................', '..................'),
  'Forge': rows('..................', '..hhhhhhhhhhhhhh..', '..h............h..', '..h....xxxx....h..', '..h....xxxx....h..', '..h............h..', '..hhhh......hhhh..', '..................', '..................'),
  'Furnace Ring': rows('..................', '......hhhhhh......', '....hh......hh....', '...h....PP....h...', '...h..........h...', '...h....PP....h...', '....hh......hh....', '......hh..hh......', '..................'),
  'Slag Islands': rows('hhhhhhhhhhhhhhhhhh', 'h....hhh....hh...h', 'h....hhh..o.hh...h', 'hh..........h....h', 'hhh..............h', 'hh.....hh........h', 'h......hh....hhhhhh', 'h.............hhhhh', '..................'),
 },
 'frozen': {
  'Ice Maze': rows('..................', '.xxxxx.......xxxx.', '.....x...xx.......', '.xx..x...xx..xxxx.', '.xx.......x.......', '.....xxxx.x..xxxx.', '.xx.......x.......', '.xx..xxx.........', '..................'),
  'Pillar Field': rows('..................', '.o..o..o..o..o..o.', '..................', '..o..o..o..o..o..o', '..................', '.o..o..o..o..o..o.', '..................', '..................', '..................'),
  'Frozen Lake': rows('..................', '..o............o..', '....hhhhhhhhhh....', '....hhhhhhhhhh....', '....hhhhhhhhhh....', '....hhhhhhhhhh....', '..o............o..', '..................', '..................'),
  'Glacier Split': rows('..................', '........xx........', '.........xx.......', '..........xx......', '..o........xx.....', '...........xx.....', '..o........xx.....', '..................', '..................'),
 },
 'abyss': {
  'Void Islands': rows('hhhhhhhhhhhhhhhhhh', 'h....hhhhhh....hhh', 'h....hhhhhh....hhh', 'hhh...hhhh...hhhhh', 'hhhh..........hhhh', 'hhhh..........hhhh', 'hhhh...hhhh...hhhh', '...................', '..................'),
  'Eye Ring': rows('..................', '.....hhhhhhhh.....', '....h........h....', '...h....PP....h...', '...h..........h...', '...h....PP....h...', '....h........h....', '.....hh....hh.....', '..................'),
  'Fractured Floor': rows('..................', '..h...o....h...h..', '......h.....o.....', '.o....h..h......h.', '..h.........o.....', '....h.......h...h.', '.o....o...h.......', '..h..........h....', '..................'),
  'Throne Steps': rows('..................', '.xx..............xx', '.xxxx..........xxxx', '..xxxxxx....xxxxxx.', '..................', '.........PP.......', '..................', '..................', '..................'),
 },
}

def validate(name, lay):
    sol = set('#oPx')
    # spawn cell + door clear
    grid = lay
    def ch(r, c): return grid[r - 1][c - 1]
    assert ch(9, 9) not in sol and ch(9, 10) not in sol, ('spawn blocked', name)
    assert ch(1, 9) not in sol and ch(1, 10) not in sol, ('door blocked', name)
    assert ch(8, 9) not in sol and ch(8, 10) not in sol, ('spawn approach blocked', name)
    seen = set(); st = [(9, 9)]
    while st:
        r, c = st.pop()
        if (r, c) in seen or not (1 <= r <= 9 and 1 <= c <= 18) or ch(r, c) in sol: continue
        seen.add((r, c)); st += [(r + 1, c), (r - 1, c), (r, c + 1), (r, c - 1)]
    free = {(r, c) for r in range(1, 10) for c in range(1, 19) if ch(r, c) not in sol}
    miss = free - seen
    assert not miss, ('unreachable', name, sorted(miss)[:6])
    assert (1, 9) in seen, ('door unreachable', name)

def lua_layout(name, lay):
    return '    {name = %r, %s},' % (name, ', '.join('"%s"' % r for r in lay))

def check_all():
    bad = []
    items = [(n, l) for n, l in GENERIC.items()] + [(rg + ':' + n, l) for rg, d in REGION.items() for n, l in d.items()]
    for n, l in items:
        try: validate(n, l)
        except AssertionError as e: bad.append(e.args[0])
    for b in bad: print('BAD', b)
    return not bad

def main():
    if not check_all(): sys.exit(1)
    out = ['', '-- ===== extra layouts (generated by tools/level/gen_rooms.py; 18x9, validated for reachability) =====']
    out.append('R.extra = {')
    for n, l in GENERIC.items(): validate(n, l); out.append(lua_layout(n, l))
    out.append('}')
    out.append('R.region = {')
    for rg, d in REGION.items():
        out.append('  %s = {' % rg)
        for n, l in d.items(): validate(rg + ':' + n, l); out.append('  ' + lua_layout(n, l))
        out.append('  },')
    out.append('}')
    p = os.path.join(ROOT, 'src', 'data', 'rooms.lua')
    src = open(p).read()
    src = re.sub(r'\n-- ===== extra layouts.*?\n(?=return R)', '\n', src, flags=re.S)
    src = src.replace('return R', '\n'.join(out) + '\nreturn R', 1) if 'R.extra' not in src else src
    open(p, 'w').write(src)
    print('ok', len(GENERIC), 'generic +', sum(len(v) for v in REGION.values()), 'regional')

main()
