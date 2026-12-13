"""Procedural audio: SFX (wav) + music loops (ogg via ffmpeg). Pure numpy."""
import os, sys, math, wave, subprocess, random
import numpy as np

SR = 22050
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
SFX = os.path.join(ROOT, 'assets', 'sfx'); MUS = os.path.join(ROOT, 'assets', 'music')
os.makedirs(SFX, exist_ok=True); os.makedirs(MUS, exist_ok=True)
rng = np.random.RandomState(7)

def T(d): return np.arange(int(d * SR)) / SR
def env(n, a=0.005, d=0.1, s=0.0, r=0.1, curve=2.0):
    """ADSR-ish: attack a, decay d to level s, release r at end; n samples"""
    e = np.ones(n, np.float32); na = max(1, int(a * SR)); nd = max(1, int(d * SR)); nr = max(1, int(r * SR))
    e[:na] = np.linspace(0, 1, na) ** 1.5
    if na + nd < n:
        e[na:na + nd] = s + (1 - s) * (1 - np.linspace(0, 1, nd)) ** curve
        e[na + nd:] = s
    else:
        k = n - na; e[na:] = (1 - np.linspace(0, 1, k)) ** curve
    if nr < n: e[-nr:] *= np.linspace(1, 0, nr)
    return e
def sine(f, t, ph=0): return np.sin(2 * np.pi * np.cumsum(np.broadcast_to(f, t.shape)) / SR + ph) if np.ndim(f) else np.sin(2 * np.pi * f * t + ph)
def saw(f, t): 
    ph = np.cumsum(np.broadcast_to(f, t.shape)) / SR if np.ndim(f) else f * t
    return 2 * (ph % 1.0) - 1
def square(f, t, pw=0.5):
    ph = np.cumsum(np.broadcast_to(f, t.shape)) / SR if np.ndim(f) else f * t
    return np.where((ph % 1.0) < pw, 1.0, -1.0)
def noise(n): return rng.uniform(-1, 1, n).astype(np.float32)
def fft_filter(x, lo=0, hi=SR / 2, order=1):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR)
    g = np.ones_like(f)
    if lo > 0: g *= 1 / (1 + (lo / np.maximum(f, 1e-3)) ** (2 * order))
    if hi < SR / 2: g *= 1 / (1 + (f / hi) ** (2 * order))
    return np.fft.irfft(X * g, len(x)).astype(np.float32)
def sweep(f0, f1, t, curve=1.0):
    u = (t / t[-1]) ** curve if len(t) > 1 else t
    return f0 + (f1 - f0) * u
def msum(it):
    return mixv(*list(it))
def mixv(*layers):
    n = max(len(l) for l in layers); out = np.zeros(n, np.float32)
    for l in layers: out[:len(l)] += l
    return out
def norm(x, peak=0.9):
    m = np.max(np.abs(x)) + 1e-9; return (x / m * peak).astype(np.float32)
def delay(x, ms, fb=0.4, n=3):
    out = x.copy(); d = int(ms / 1000 * SR)
    pad = np.zeros(d * n, np.float32); out = np.concatenate([out, pad])
    for i in range(1, n + 1): out[d * i:d * i + len(x)] += x * (fb ** i)
    return out
def save(path, x, peak=0.9):
    x = norm(x, peak); d = (np.clip(x, -1, 1) * 32767).astype('<i2')
    with wave.open(path, 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(d.tobytes())
def fadeout(x, ms=15):
    n = min(len(x), int(ms / 1000 * SR)); x[-n:] *= np.linspace(1, 0, n); return x
def midi(n): return 440.0 * 2 ** ((n - 69) / 12)

# ---------------- SFX building blocks ----------------
def whoosh(dur, f0, f1, q=0.0, vol=1.0):
    t = T(dur); n = noise(len(t)); out = np.zeros(len(t), np.float32)
    # swept band-pass via a few overlapping fixed bands
    for i, fc in enumerate(np.geomspace(max(f0, 60), max(f1, 60), 6)):
        band = fft_filter(n, fc * 0.6, fc * 1.6)
        c = (i + .5) / 6; w = np.exp(-((t / dur - c) ** 2) / 0.02)
        out += band * w
    return out * env(len(t), 0.02, dur * .5, 0.0, 0.1) * vol
def thump(dur=0.18, f0=140, f1=40, vol=1.0):
    t = T(dur); return sine(sweep(f0, f1, t, .5), t) * env(len(t), .001, dur * .8, 0, .02, 3) * vol
def noise_burst(dur=0.1, lo=200, hi=6000, vol=1.0, dec=3):
    t = T(dur); return fft_filter(noise(len(t)), lo, hi) * env(len(t), .001, dur, 0, .01, dec) * vol
def tone(f, dur, wave_='sine', vol=1.0, a=.005, d=None, s=0.0, r=.05):
    t = T(dur); w = {'sine': sine, 'saw': saw, 'square': square}[wave_](f, t)
    return w * env(len(t), a, d if d else dur, s, r) * vol
def chime(f, dur=0.6, vol=1.0):
    t = T(dur); y = np.zeros(len(t), np.float32)
    for k, (m, a) in enumerate(((1, 1), (2.01, .5), (3.02, .3), (4.2, .15))): y += sine(f * m, t) * a * np.exp(-t * (3 + k * 2.5))
    return y * vol * env(len(t), .002, dur, 0, .05)
def arp(notes, step, dur, wave_='sine', vol=1.0):
    out = np.zeros(int((step * len(notes) + dur) * SR), np.float32)
    for i, f in enumerate(notes):
        s = tone(f, dur, wave_, vol, a=.003, d=dur, r=.05); o = int(i * step * SR); out[o:o + len(s)] += s
    return out

def slash_snd(base, dur=0.22, vol=1.0, body=0.4):
    return mixv(whoosh(dur, base * 2.5, base * 9, vol=vol), thump(dur * .6, base * .8, base * .3, body))

def make_sfx():
    S = {}
    S['swing_sword'] = slash_snd(300, .2)
    S['swing_great'] = slash_snd(150, .38, 1.0, .8)
    S['swing_dagger'] = slash_snd(520, .11, .8, .1)
    S['swing_axe'] = slash_snd(200, .3, 1.0, .6)
    S['swing_spear'] = mixv(whoosh(.22, 700, 2500, vol=.9), tone(220, .12, 'saw', .15, d=.12))
    S['swing_scythe'] = mixv(whoosh(.34, 180, 1800, vol=1.0), tone(sweep(300, 120, T(.3)), .3, 'sine', .25) if False else thump(.3, 120, 60, .3))
    S['swing_magic'] = mixv(arp([660, 880, 1320], .04, .16, 'sine', .5), whoosh(.18, 900, 3000, vol=.35))
    S['hit_light'] = mixv(noise_burst(.09, 300, 5000, .9), thump(.1, 180, 60, .7))
    S['hit_heavy'] = mixv(noise_burst(.22, 80, 3000, 1.0, 2.5), thump(.3, 120, 32, 1.1), tone(70, .25, 'saw', .2, d=.25))
    S['hit_crit'] = mixv(noise_burst(.15, 400, 9000, .9), thump(.2, 200, 50, .9), chime(1568, .5, .5), chime(2093, .4, .3))
    S['hit_block'] = mixv(noise_burst(.12, 1500, 9000, .9), tone(sweep(1200, 800, T(.2)), .2, 'square', .15, d=.2))
    S['armor_break'] = mixv(noise_burst(.35, 600, 8000, 1.0), thump(.3, 220, 70, .9), chime(900, .5, .35))
    S['kill'] = mixv(noise_burst(.25, 100, 2500, .8, 2), thump(.3, 100, 30, .9), tone(sweep(400, 90, T(.28)), .28, 'saw', .18, d=.28) if False else thump(.2, 300, 80, .4))
    S['dodge'] = whoosh(.2, 500, 3500, vol=.8)
    S['perfect_dodge'] = mixv(whoosh(.25, 400, 5000), chime(1760, .8, .5), chime(2637, .6, .3))
    S['hurt'] = mixv(thump(.22, 220, 60, 1.0), noise_burst(.15, 150, 2500, .6))
    S['player_die'] = mixv(thump(.9, 160, 24, 1.0), tone(sweep(400, 60, T(.9)), .9, 'saw', .35, d=.9), noise_burst(.5, 80, 1500, .5))
    S['enemy_swing'] = whoosh(.18, 250, 1400, vol=.8)
    S['enemy_shoot'] = mixv(tone(sweep(900, 300, T(.15)), .15, 'square', .3, d=.15), noise_burst(.08, 1000, 6000, .4))
    S['enemy_explode'] = mixv(noise_burst(.7, 40, 2500, 1.0, 2), thump(.6, 90, 22, 1.2))
    S['enemy_summon'] = mixv(arp([220, 277, 330, 415], .05, .3, 'saw', .3), whoosh(.4, 200, 1200, vol=.4))
    S['telegraph'] = mixv(tone(sweep(300, 900, T(.25)), .25, 'saw', .22, a=.05, d=.25))
    S['special_wave'] = mixv(whoosh(.35, 250, 2800, vol=1.0), thump(.3, 200, 60, .6), chime(660, .5, .3))
    S['special_throw'] = mixv(whoosh(.22, 800, 4000, vol=.9), chime(1200, .25, .25))
    S['special_slam'] = mixv(thump(.5, 110, 26, 1.3), noise_burst(.5, 60, 2500, 1.0, 2))
    S['special_pull'] = mixv(whoosh(.5, 3000, 200, vol=.9), tone(sweep(200, 700, T(.5)), .5, 'saw', .2, a=.1, d=.5))
    S['special_nova'] = mixv(chime(523, .9, .6), chime(784, .8, .4), noise_burst(.4, 200, 6000, .6, 2), thump(.4, 130, 40, .7))
    S['special_leap'] = mixv(whoosh(.3, 400, 1600, vol=.8), thump(.35, 150, 50, .8))
    S['spell_cast'] = mixv(chime(880, .4, .5), whoosh(.2, 900, 4000, vol=.4))
    S['rune_tick'] = mixv(chime(1200, .25, .6), noise_burst(.03, 4000, 9000, .2))
    S['ult_ready'] = mixv(arp([523, 659, 784, 1047, 1319], .06, .5, 'sine', .6), chime(2093, .9, .3))
    S['ignite'] = mixv(noise_burst(.25, 500, 6000, .5), tone(sweep(400, 900, T(.2)), .2, 'saw', .1, d=.2))
    S['freeze'] = mixv(chime(2400, .5, .5), noise_burst(.15, 3000, 9000, .5))
    S['shock'] = mixv(noise_burst(.12, 2000, 9000, .9), tone(sweep(2000, 200, T(.12)), .12, 'square', .3, d=.12))
    S['rune_combo'] = mixv(arp([392, 494, 587, 784, 988, 1175], .05, .7, 'sine', .6), whoosh(.5, 300, 5000, vol=.4))
    S['boss_roar'] = mixv(tone(sweep(120, 50, T(1.3)), 1.3, 'saw', .6, a=.1, d=1.3), noise_burst(1.3, 60, 1200, .6, 1.2), thump(.6, 80, 25, 1.0))
    S['boss_warning'] = mixv(tone(110, 1.2, 'saw', .4, a=.2, d=1.2), tone(165, 1.2, 'saw', .25, a=.4, d=1.2), thump(.5, 70, 30, 1.0))
    S['boss_phase'] = mixv(thump(.7, 100, 24, 1.1), noise_burst(.7, 100, 4000, .8, 1.6), chime(220, 1.0, .5))
    S['door_open'] = mixv(noise_burst(.6, 60, 900, .8, 1.4), thump(.3, 80, 40, .6))
    S['chest_open'] = mixv(noise_burst(.2, 400, 4000, .5), chime(784, .6, .5), chime(1175, .6, .3))
    S['coin'] = mixv(chime(1568, .25, .6), chime(2093, .3, .4))
    S['heal'] = arp([523, 659, 784, 1047], .05, .35, 'sine', .6)
    S['buy'] = mixv(chime(1318, .3, .5), chime(1760, .4, .4))
    S['error'] = tone(130, .22, 'square', .4, d=.22)
    S['menu_move'] = mixv(tone(900, .04, 'sine', .5, d=.04), noise_burst(.02, 4000, 9000, .1))
    S['menu_select'] = mixv(chime(880, .25, .6), chime(1320, .2, .4))
    S['menu_back'] = tone(sweep(600, 300, T(.1)), .1, 'sine', .5, d=.1)
    S['equip'] = mixv(noise_burst(.12, 500, 5000, .6), thump(.1, 260, 100, .6), chime(1046, .3, .3))
    S['upgrade'] = mixv(arp([392, 523, 659, 784, 1047], .06, .6, 'sine', .6), thump(.3, 120, 50, .6))
    S['shrine'] = mixv(chime(440, 1.2, .6), chime(660, 1.1, .4), whoosh(.8, 300, 1500, vol=.3))
    S['victory'] = mixv(arp([392, 494, 587, 784, 988, 1175, 1568], .12, 1.2, 'sine', .6), thump(.5, 100, 40, .7))
    S['defeat'] = mixv(arp([392, 349, 311, 262, 196], .22, 1.4, 'sine', .5), tone(65, 2.0, 'saw', .35, a=.2, d=2.0))
    S['loot_common'] = chime(784, .3, .6)
    S['loot_uncommon'] = mixv(chime(880, .35, .6), chime(1100, .3, .4))
    S['loot_rare'] = arp([659, 880, 1100], .07, .5, 'sine', .7)
    S['loot_epic'] = mixv(arp([523, 659, 784, 1047], .07, .7, 'sine', .7), whoosh(.4, 500, 4000, vol=.3))
    S['loot_legendary'] = mixv(arp([392, 523, 659, 784, 1047, 1319], .075, .9, 'sine', .7), thump(.4, 130, 50, .8), whoosh(.7, 300, 5000, vol=.5), chime(2093, 1.2, .3))
    S['loot_mythic'] = mixv(arp([261, 392, 523, 659, 784, 1047, 1319, 1568], .08, 1.2, 'sine', .7), thump(.6, 90, 28, 1.1), noise_burst(.8, 100, 6000, .6, 1.6), whoosh(1.0, 200, 7000, vol=.6), chime(2637, 1.6, .4))
    # ---- ultimates: unique charge + release per id ----
    U = {
        # id: (scale root midi, scale type, timbre, release character)
        'cataclysm': (57, [0, 3, 7, 10], 'saw', 'boom'), 'judgment': (64, [0, 4, 7, 11], 'sine', 'rain'),
        'singularity': (45, [0, 1, 5, 6], 'saw', 'implode'), 'inferno': (52, [0, 3, 5, 7], 'saw', 'fire'),
        'frost': (72, [0, 2, 7, 9], 'sine', 'shatter'), 'spear': (60, [0, 4, 7, 12], 'square', 'pierce'),
        'bloodmoon': (50, [0, 3, 6, 9], 'sine', 'drain'), 'storm': (62, [0, 2, 5, 9], 'square', 'zap'),
        'legion': (55, [0, 3, 7, 12], 'saw', 'choir'), 'fracture': (69, [0, 6, 7, 13], 'sine', 'tick'),
        'worldbreaker': (38, [0, 7, 12, 19], 'saw', 'quake'), 'eclipse': (48, [0, 1, 7, 8], 'sine', 'dark'),
    }
    for uid, (root, sc, tm, rel) in U.items():
        notes = [midi(root + 12 + s) for s in sc] + [midi(root + 24 + s) for s in sc]
        dur = 1.4; t = T(dur)
        rise = np.zeros(len(t), np.float32)
        for i, f in enumerate(notes):
            on = 0.08 * i; m = np.clip((t - on) / 0.1, 0, 1) * np.exp(-0.0 * t)
            w = {'sine': sine, 'saw': saw, 'square': square}[tm](f, t)
            rise += w * m * 0.18
        rise = rise * (np.linspace(0.15, 1, len(t)) ** 1.6)
        sw = whoosh(dur, 200, 4000, vol=0.5) * (np.linspace(0.1, 1, len(t)) ** 2)
        S['ult_charge_' + uid] = mixv(rise * 0.8, sw, chime(midi(root + 36), 1.2, .15))
        r = 1.6; tr = T(r)
        base = mixv(thump(.7, 150, 26, 1.1), noise_burst(.9, 60, 4000, .7, 2))
        if rel == 'boom': extra = mixv(noise_burst(1.4, 40, 2500, .8, 1.6), chime(midi(root + 24), 1.4, .5))
        elif rel == 'rain': extra = mixv(msum((np.pad(chime(midi(root + 36 + k % 4 * 2), .5, .35), (int(k * .08 * SR), 0)) for k in range(12))))
        elif rel == 'implode': extra = mixv(tone(sweep(900, 40, T(.9)), .9, 'saw', .45, d=.9), thump(.4, 60, 20, 1.0))
        elif rel == 'fire': extra = mixv(noise_burst(1.4, 100, 2500, .9, 1.2), whoosh(1.2, 300, 1500, vol=.7))
        elif rel == 'shatter': extra = mixv(noise_burst(.7, 3000, 10000, .9, 2), msum((np.pad(chime(midi(root + 24 + k * 3), .4, .35), (int(k * .05 * SR), 0)) for k in range(8))))
        elif rel == 'pierce': extra = mixv(whoosh(.8, 500, 6000, vol=1.0), tone(sweep(300, 1800, T(.5)), .5, 'saw', .3, d=.5))
        elif rel == 'drain': extra = mixv(tone(sweep(200, 600, T(1.0)), 1.0, 'sine', .5, a=.2, d=1.0), whoosh(1.0, 3000, 300, vol=.5))
        elif rel == 'zap': extra = mixv(msum((np.pad(mixv(noise_burst(.12, 1500, 9000, .8), tone(sweep(2500, 300, T(.1)), .1, 'square', .3, d=.1)), (int(k * .1 * SR), 0)) for k in range(8))))
        elif rel == 'choir': extra = mixv(msum((tone(midi(root + 12 + s), 1.4, 'saw', .22, a=.2, d=1.4) for s in sc)), whoosh(1.0, 300, 3000, vol=.3))
        elif rel == 'tick': extra = mixv(msum((np.pad(tone(1500 - k * 100, .05, 'square', .3, d=.05), (int(k * .09 * SR), 0)) for k in range(12))), chime(midi(root + 24), 1.4, .4))
        elif rel == 'quake': extra = mixv(thump(1.0, 60, 18, 1.4), noise_burst(1.3, 30, 1200, .9, 1.2))
        else: extra = mixv(tone(midi(root), 1.6, 'sine', .6, a=.3, d=1.6), tone(midi(root) * 1.01, 1.6, 'sine', .5, a=.3, d=1.6), whoosh(1.4, 1200, 150, vol=.6))
        S['ult_release_' + uid] = mixv(base, extra, chime(midi(root + 36), 1.4, .25))
    import gen_hell_sfx; gen_hell_sfx.retheme(S)
    for k, v in S.items(): save(os.path.join(SFX, k + '.wav'), v, 0.85)
    print('sfx', len(S))

# ---------------- music ----------------
SCALES = {'minor': [0, 2, 3, 5, 7, 8, 10], 'phrygian': [0, 1, 3, 5, 7, 8, 10], 'dorian': [0, 2, 3, 5, 7, 9, 10], 'harm': [0, 2, 3, 5, 7, 8, 11], 'lydian': [0, 2, 4, 6, 7, 9, 11]}

def render_track(root, scale, bpm, bars, prog, kind, seed, pad_wave='saw', lead=True):
    """kind: 'amb' (pad+bells) | 'cmb' (drums+bass+arps) | 'boss' (everything, heavier)"""
    r = np.random.RandomState(seed)
    beat = 60.0 / bpm; total = bars * 4 * beat; n = int(total * SR)
    out = np.zeros(n + int(4 * SR), np.float32)
    sc = SCALES[scale]
    def deg(d, octv=0): return root + sc[d % 7] + 12 * (d // 7) + 12 * octv
    def add(x, tpos):
        o = int(tpos * SR); out[o:o + len(x)] += x[:max(0, len(out) - o)]
    for b in range(bars):
        ch = prog[b % len(prog)]; t0 = b * 4 * beat
        tri = [deg(ch), deg(ch + 2), deg(ch + 4)]
        if kind in ('amb', 'boss'):
            for i, m in enumerate(tri):
                d = 4 * beat * 1.15; t = T(d)
                y = (saw(midi(m - 12) * (1 + 0.003 * i), t) + saw(midi(m - 12) * 0.996, t)) * 0.5 if pad_wave == 'saw' else sine(midi(m - 12), t)
                y = fft_filter(y.astype(np.float32), 0, 900 + 300 * (b % 3), 1) * env(len(t), .8, d * .7, .6, 1.0, 1.0) * (0.10 if kind == 'amb' else 0.07)
                add(y, t0)
        if kind == 'amb':
            for k in range(3):
                if r.rand() < .7:
                    m = deg(ch + r.choice([0, 2, 4, 7, 9]), 1)
                    add(chime(midi(m + 12), 2.2, 0.13), t0 + r.choice([0, 1, 2, 2.5, 3]) * beat)
        else:
            # bass
            for s in range(8):
                if kind == 'cmb' and s % 2 == 1 and r.rand() < .5: continue
                m = deg(ch, -2); d = beat * .5; t = T(d)
                y = fft_filter(saw(midi(m), t), 0, 500, 1) * env(len(t), .005, d, .2, .05) * 0.28
                add(y, t0 + s * beat * .5)
            # drums
            for s in range(16):
                tp = t0 + s * beat * .25
                if s % 4 == 0: add(thump(.22, 130, 38, .75), tp)
                if s in (4, 12): add(mixv(noise_burst(.16, 250, 6000, .5, 2.5), thump(.1, 220, 120, .25)), tp)
                if s % 2 == 0 and (kind == 'boss' or s % 4 == 2): add(noise_burst(.04, 6000, 10000, .22, 3), tp)
                if kind == 'boss' and s in (10, 15): add(mixv(noise_burst(.1, 150, 3000, .3, 3), thump(.2, 90, 40, .6)), tp)
            # arp
            pat = [0, 2, 4, 7, 4, 2, 5, 3] if kind == 'cmb' else [0, 4, 2, 7, 5, 4, 2, 0]
            for s in range(8 if kind == 'cmb' else 16):
                st = beat * (.5 if kind == 'cmb' else .25)
                m = deg(ch + pat[s % 8], 1); y = tone(midi(m), st * 1.3, 'square', .09, a=.003, d=st * 1.3, r=.04)
                add(fft_filter(y, 0, 3200, 1), t0 + s * st)
            if lead and kind == 'boss' and b % 2 == 0:
                for q, dd in enumerate([0, 2, 4, 3]):
                    m = deg(ch + dd, 2); y = tone(midi(m), beat * 1.9, 'saw', .1, a=.01, d=beat * 1.9, s=.3, r=.1)
                    add(fft_filter(y, 0, 2500, 1), t0 + q * beat)
    # loop-wrap tail
    tail = out[n:]; out = out[:n].copy(); out[:len(tail)] += tail[:len(out)]
    out = delay(out, beat * 1000 * .75, .28, 2)[:n] if kind != 'cmb' else out
    return norm(out, .8)

def write_ogg(name, x):
    p = os.path.join(MUS, name + '.wav'); save(p, x, .9)
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', p, '-c:a', 'libvorbis', '-q:a', '3', os.path.join(MUS, name + '.ogg')], check=True)
    os.remove(p)

def make_music():
    import gen_hell_music; return gen_hell_music.make_all()   # hell re-theme; the old light-fantasy generator below is kept for reference only
    regions = {  # root, scale, bpm, prog
        'grove': (50, 'dorian', 92, [0, 5, 3, 4]), 'cathedral': (52, 'harm', 84, [0, 3, 5, 4]),
        'ashen': (45, 'phrygian', 100, [0, 1, 0, 6]), 'frozen': (57, 'lydian', 80, [0, 4, 3, 5]),
        'abyss': (43, 'phrygian', 88, [0, 5, 1, 0]),
    }
    for i, (k, (rt, sc, bpm, pr)) in enumerate(regions.items()):
        bars = 8
        write_ogg('amb_' + k, render_track(rt, sc, bpm, bars, pr, 'amb', 10 + i)); write_ogg('cmb_' + k, render_track(rt, sc, bpm + 28, bars, pr, 'cmb', 20 + i)); print('music', k, flush=True)
    for i, (k, (rt, sc, bpm, pr)) in enumerate(regions.items()):
        write_ogg('boss_%d' % (i + 1), render_track(rt - 5, 'phrygian' if i % 2 == 0 else 'harm', 128 + i * 6, 8, [0, 6, 5, 4] if i % 2 == 0 else [0, 5, 6, 4], 'boss', 40 + i)); print('boss', i, flush=True)
    write_ogg('hub', render_track(48, 'dorian', 72, 8, [0, 3, 4, 0], 'amb', 90, 'sine'))
    write_ogg('title', render_track(45, 'harm', 66, 8, [0, 5, 3, 4], 'amb', 91))
    print('music done')

if __name__ == '__main__':
    what = sys.argv[1] if len(sys.argv) > 1 else 'all'
    if what in ('all', 'sfx'): make_sfx()
    if what in ('all', 'music'): make_music()
