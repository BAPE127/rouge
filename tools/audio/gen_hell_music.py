"""Hell-themed music engine (pure numpy). Replaces the old light-fantasy pad/arp tracks.
Each region has its own palette: Charnel Reach (dirge + bone clacks), Profaned Cathedral (tolling bells + choir), Furnace Pits (anvils + war drums),
Cocytus (glass bells + wind + sparse choir), Void Throne (sub drones + heartbeat + dissonant clusters). Bosses add double-kick riffs and choir stabs.
The hub is a warm holy sanctuary; the title is a slow choir + tolling bell with a distorted riff underneath."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
import gen_audio as G
from gen_audio import SR, T, env, sine, saw, square, noise, fft_filter, mixv, norm, delay, midi, whoosh, thump, noise_burst, chime, tone

SC = {'phryg': [0, 1, 3, 5, 7, 8, 10], 'phrygdom': [0, 1, 4, 5, 7, 8, 10], 'locrian': [0, 1, 3, 5, 6, 8, 10], 'harm': [0, 2, 3, 5, 7, 8, 11],
      'minor': [0, 2, 3, 5, 7, 8, 10], 'dorian': [0, 2, 3, 5, 7, 9, 10], 'lydian': [0, 2, 4, 6, 7, 9, 11], 'ionian': [0, 2, 4, 5, 7, 9, 11]}


def dist(x, drive=4.0):
    return np.tanh(x * drive).astype(np.float32) / np.tanh(drive)


def lp(x, hi): return fft_filter(x.astype(np.float32), 0, hi, 1)


def bp(x, lo, hi): return fft_filter(x.astype(np.float32), lo, hi, 1)


VOWELS = {'a': (800, 1200), 'o': (500, 900), 'u': (320, 800), 'e': (500, 1900)}


def choir(f, dur, vowel='o', vol=1.0, rr=None):
    """detuned saw stack through two vowel formants = a breathy 'ooh/aah' pad"""
    t = T(dur)
    y = np.zeros(len(t), np.float32)
    for k, dt in enumerate((-0.012, -0.004, 0.0, 0.005, 0.013)):
        y += saw(f * (1 + dt), t) * (0.5 if k % 2 else 0.35)
    y = y * (1 + 0.15 * sine(5.2 + 0.4 * k, t))                                            # slow vibrato-ish shimmer in level
    f1, f2 = VOWELS[vowel]
    y = bp(y, f1 * 0.7, f1 * 1.4) * 1.0 + bp(y, f2 * 0.75, f2 * 1.3) * 0.6 + lp(y, 300) * 0.4
    y = y * env(len(t), dur * 0.35, dur * 0.4, 0.8, dur * 0.35, 1.0)
    return y * vol


def bell(f, dur=3.0, vol=1.0, dark=True):
    t = T(dur); y = np.zeros(len(t), np.float32)
    for r, a, d in ((1, 1, 1.0), (2.0, .5, 1.4), (2.76, .7, 1.6), (4.07, .35, 2.2), (5.4, .3, 2.6), (8.93, .15, 3.5)):
        y += sine(f * r , t) * a * np.exp(-t * d * (0.9 if dark else 1.6))
    return y * vol * env(len(t), .002, dur, 0, .1)


def anvil(vol=1.0):
    t = T(.9); y = np.zeros(len(t), np.float32)
    for f, a, d in ((420, 1, 5), (987, .8, 6), (1580, .6, 7), (2410, .4, 9), (3330, .3, 11)):
        y += sine(f, t) * a * np.exp(-t * d)
    n = noise_burst(.07, 1500, 9000, 1.1, 4); y[:len(n)] += n
    return y * vol


def kick(vol=1.0):
    t = T(.28); return sine(np.linspace(160, 40, len(t)), t) * np.exp(-t * 9) * vol


def snare(vol=1.0):
    n = noise_burst(.22, 400, 7000, .9, 2.4); b = thump(.12, 240, 140, .5)
    return mixv(dist(n, 2.5) * 0.8, b) * vol


def tom(f=90, vol=1.0):
    t = T(.5); return sine(np.linspace(f * 1.6, f, len(t)), t) * np.exp(-t * 7) * vol


def drone(f, dur, vol=1.0, dirt=3.0):
    t = T(dur)
    y = saw(f, t) + saw(f * 1.004, t) * .8 + saw(f * 0.5, t) * .6
    y = dist(lp(y * 0.4, 700), dirt) * 0.7 + sine(f * 0.5, t) * 0.5
    return y * env(len(t), dur * .3, dur * .4, .85, dur * .3, 1.0) * vol


def wind(dur, vol=1.0, lo=300, hi=2400):
    t = T(dur); n = noise(len(t))
    y = bp(n, lo, hi)
    return y * (0.55 + 0.45 * sine(0.17, t)) * env(len(t), dur * .3, dur * .3, .8, dur * .3, 1.0) * vol


def clack(vol=1.0):
    return mixv(noise_burst(.03, 1800, 8000, 1.0, 6), tone(320, .05, 'square', .3, d=.05)) * vol


def riff_note(m, dur, vol=1.0, fifth=True):
    t = T(dur)
    y = saw(midi(m), t) + saw(midi(m) * 1.003, t) * .7
    if fifth: y += saw(midi(m + 7), t) * .6 + saw(midi(m + 12), t) * .3
    y = dist(lp(y * 0.35, 1900), 6.0)
    return y * env(len(t), .004, dur * .9, .35, .04, 2.0) * vol


def render(spec, kind, seed):
    r = np.random.RandomState(seed)
    root, scale, bpm, bars, prog = spec['root'], SC[spec['scale']], spec['bpm'], spec.get('bars', 8), spec['prog']
    lay = spec['layers']
    beat = 60.0 / bpm; n = int(bars * 4 * beat * SR)
    out = np.zeros(n + int(6 * SR), np.float32)

    def deg(d, o=0): return root + scale[d % 7] + 12 * (d // 7) + 12 * o

    def add(x, tp, vol=1.0):
        o = int(tp * SR)
        if o >= len(out): return
        x = x[:len(out) - o]; out[o:o + len(x)] += x * vol

    heavy = kind in ('cmb', 'boss')
    for b in range(bars):
        ch = prog[b % len(prog)]; t0 = b * 4 * beat
        d4 = 4 * beat * 1.25
        # ---- sustained layers --------------------------------------------------------------------------
        if 'drone' in lay: add(drone(midi(deg(ch, -2)), d4, 1.0), t0, 0.22 if not heavy else 0.12)
        if 'cluster' in lay and b % 2 == 1:                                          # dissonant minor-2nd cluster swell
            for o_ in (0, 1, 6):
                add(drone(midi(deg(ch, -1) + o_), d4, 1.0, 2.0), t0, 0.07)
        if 'choir' in lay and (kind == 'amb' or kind == 'boss' or b % 2 == 0):
            vow = 'o' if b % 2 == 0 else 'a'
            for d_ in (0, 2, 4):
                add(choir(midi(deg(ch + d_, -1)), d4, vow, 1.0), t0, 0.11 if kind == 'amb' else 0.075)
            if 'choir_hi' in lay:
                add(choir(midi(deg(ch + 4, 0)), d4, 'a', 1.0), t0 + beat * 2, 0.06)
        if 'wind' in lay: add(wind(d4, 1.0, spec.get('wind', (300, 2400))[0], spec.get('wind', (300, 2400))[1]), t0, 0.16)
        if 'bell' in lay:
            for k in range(2 if kind == 'amb' else 1):
                m = deg(ch + (0, 4, 2, 7)[(b + k) % 4], 1)
                add(bell(midi(m), 3.2, 1.0), t0 + (0 if k == 0 else 2.0 * beat), 0.15)
        if 'glass' in lay:
            for k in range(3):
                if r.rand() < .65: add(chime(midi(deg(ch + r.choice([0, 2, 4, 7]), 2)), 2.4, 1.0), t0 + r.choice([0, 1, 1.5, 2, 3]) * beat, 0.13)
        if 'heart' in lay:
            for s in range(4):
                add(tom(48, 1.0), t0 + s * beat, 0.5 if s % 2 == 0 else 0.3)
                add(tom(46, 1.0), t0 + s * beat + beat * 0.28, 0.35 if s % 2 == 0 else 0.2)
        if 'clack' in lay:
            for k in range(4):
                if r.rand() < .55: add(clack(1.0), t0 + r.choice([0.5, 1.25, 2, 2.75, 3.5]) * beat, 0.2)
        if 'whisper' in lay and b % 2 == 0:
            add(wind(d4, 1.0, 2500, 7000), t0, 0.12)
        # ---- driving layers ----------------------------------------------------------------------------
        if heavy and 'riff' in lay:
            pat = spec['riff']                                    # list of (step16, degree offset, len16)
            for (s, dd, ln) in pat:
                m = deg(ch + dd, -2) if spec.get('riffoct', 0) == 0 else deg(ch + dd, -1)
                add(riff_note(m, ln * beat * .25, 1.0), t0 + s * beat * .25, 0.17 if kind == 'cmb' else 0.2)
        if heavy and 'drums' in lay:
            style = spec.get('drums', 'rock')
            for s in range(16):
                tp = t0 + s * beat * .25
                if style == 'rock':
                    if s in (0, 6, 10) or (kind == 'boss' and s in (3, 14)): add(kick(1.0), tp, 0.7)
                    if s in (4, 12): add(snare(1.0), tp, 0.55)
                    if s % 2 == 0 and kind == 'boss': add(noise_burst(.04, 6000, 10000, .22, 3), tp, 0.5)
                elif style == 'march':                                       # war-drum march: toms and anvil
                    if s % 4 == 0: add(tom(70, 1.0), tp, 0.7)
                    if s in (4, 12): add(snare(1.0), tp, 0.5)
                    if s in (2, 10) and kind == 'boss': add(tom(90, 1.0), tp, 0.5)
                    if 'anvil' in lay and s in (0, 8): add(anvil(1.0), tp, 0.35)
                elif style == 'double':                                      # double-kick
                    if s % 2 == 0 or s in (3, 7, 11, 15): add(kick(1.0), tp, 0.55)
                    if s in (4, 12): add(snare(1.0), tp, 0.6)
                    if s in (0, 8): add(anvil(1.0), tp, 0.18)
                elif style == 'slow':
                    if s in (0, 10): add(tom(60, 1.0), tp, 0.8)
                    if s == 8: add(snare(1.0), tp, 0.4)
        if 'anvil' in lay and kind == 'amb' and b % 2 == 0:
            add(anvil(1.0), t0 + 1 * beat, 0.25)
            add(anvil(1.0), t0 + 3 * beat, 0.18)
        if kind == 'boss' and 'stab' in lay and b % 2 == 0:
            for d_ in (0, 2, 4):
                add(choir(midi(deg(ch + d_, 0)), beat * 1.6, 'a', 1.0), t0 + 2 * beat, 0.09)
    tail = out[n:].copy(); out = out[:n].copy(); out[:len(tail)] += tail[:len(out)]                # loop-wrap tail
    wet = np.zeros(n, np.float32)                                                                  # circular echo so the loop seam is seamless
    d = int(beat * .75 * SR)
    for i in range(1, 4): wet += np.roll(out, d * i) * (0.32 ** i)
    out = (out * 0.8 + wet * 0.7).astype(np.float32)
    out = lp(out, 2600 if kind == 'amb' else 3400)                                                 # keep it dark: no fizzy highs
    fade = int(0.01 * SR); out[:fade] *= np.linspace(0, 1, fade); out[-fade:] *= np.linspace(1, 0, fade)
    return norm(out, .8)


# ----------------------------------------------------------------------------------------------------------------------
RIFF_A = [(0, 0, 2), (2, 0, 2), (4, 0, 2), (6, 1, 2), (8, 0, 2), (10, 0, 2), (12, 3, 2), (14, 1, 2)]       # chugging phrygian gallop
RIFF_B = [(0, 0, 3), (3, 0, 1), (4, 0, 2), (6, 5, 2), (8, 0, 3), (11, 0, 1), (12, 4, 2), (14, 3, 2)]
RIFF_C = [(0, 0, 4), (4, 1, 2), (6, 0, 2), (8, 0, 4), (12, 5, 2), (14, 4, 2)]

REGIONS = {
    'grove':     dict(root=38, scale='phryg', bpm=76, prog=[0, 0, 1, 0, 3, 1, 0, 6],
                      amb=['drone', 'choir', 'clack', 'wind'], cmb=['drone', 'riff', 'drums', 'clack'], riff=RIFF_C, drums='slow', wind=(200, 1500)),
    'cathedral': dict(root=41, scale='harm', bpm=72, prog=[0, 3, 0, 4, 5, 3, 1, 0],
                      amb=['drone', 'choir', 'choir_hi', 'bell'], cmb=['drone', 'choir', 'bell', 'riff', 'drums'], riff=RIFF_B, drums='rock'),
    'ashen':     dict(root=36, scale='phrygdom', bpm=96, prog=[0, 0, 1, 0, 6, 5, 1, 0],
                      amb=['drone', 'anvil', 'wind', 'cluster'], cmb=['drone', 'riff', 'drums', 'anvil'], riff=RIFF_A, drums='march', wind=(100, 900)),
    'frozen':    dict(root=45, scale='minor', bpm=64, prog=[0, 5, 3, 4, 0, 5, 1, 4],
                      amb=['choir', 'glass', 'wind', 'drone'], cmb=['drone', 'glass', 'riff', 'drums', 'choir'], riff=RIFF_C, riffoct=1, drums='slow', wind=(1200, 6000)),
    'abyss':     dict(root=33, scale='locrian', bpm=58, prog=[0, 1, 0, 5, 0, 1, 6, 0],
                      amb=['drone', 'cluster', 'heart', 'whisper'], cmb=['drone', 'cluster', 'heart', 'riff', 'drums'], riff=RIFF_C, drums='slow'),
}
BOSSES = [  # (region key, root shift, scale, bpm, prog, riff, drums, extra layers)
    ('grove', 38, 'phryg', 132, [0, 1, 0, 6, 0, 3, 1, 0], RIFF_A, 'double', ['choir', 'stab']),
    ('cathedral', 41, 'harm', 124, [0, 5, 4, 3, 0, 5, 6, 4], RIFF_B, 'rock', ['choir', 'choir_hi', 'stab', 'bell']),
    ('ashen', 36, 'phrygdom', 118, [0, 1, 0, 6, 5, 1, 0, 0], RIFF_A, 'march', ['anvil', 'choir', 'stab']),
    ('frozen', 40, 'phryg', 128, [0, 4, 3, 5, 0, 1, 6, 4], RIFF_B, 'double', ['choir', 'choir_hi', 'stab', 'glass']),
    ('abyss', 33, 'locrian', 140, [0, 1, 0, 6, 0, 5, 1, 0], RIFF_A, 'double', ['choir', 'stab', 'cluster', 'heart']),
]


def make_all(only=None):
    def w(name, x):
        if only and name not in only: return
        G.write_ogg(name, x); print('music', name, flush=True)
    for i, (k, s) in enumerate(REGIONS.items()):
        base = dict(root=s['root'], scale=s['scale'], bpm=s['bpm'], prog=s['prog'], riff=s['riff'], drums=s['drums'], riffoct=s.get('riffoct', 0), wind=s.get('wind', (300, 2400)), bars=8)
        if only and ('amb_' + k) not in only and ('cmb_' + k) not in only: continue
        w('amb_' + k, render(dict(base, layers=s['amb']), 'amb', 100 + i))
        w('cmb_' + k, render(dict(base, bpm=s['bpm'] + 30, layers=s['cmb']), 'cmb', 120 + i))
    for i, (k, root, sc, bpm, prog, riff, dr, extra) in enumerate(BOSSES):
        if only and ('boss_%d' % (i + 1)) not in only: continue
        spec = dict(root=root, scale=sc, bpm=bpm, prog=prog, riff=riff, drums=dr, bars=8, wind=(300, 2400), layers=['drone', 'riff', 'drums'] + extra)
        w('boss_%d' % (i + 1), render(spec, 'boss', 140 + i))
    hub = dict(root=48, scale='dorian', bpm=66, prog=[0, 3, 4, 0, 5, 3, 4, 0], bars=8, layers=['choir', 'choir_hi', 'bell', 'glass'], wind=(500, 3000))
    w('hub', render(hub, 'amb', 160))
    title = dict(root=36, scale='phryg', bpm=60, prog=[0, 1, 0, 5, 0, 3, 1, 0], bars=8, layers=['drone', 'choir', 'choir_hi', 'bell', 'heart', 'wind'], wind=(200, 1800))
    w('title', render(title, 'amb', 161))


if __name__ == '__main__':
    make_all(set(sys.argv[1:]) or None)
