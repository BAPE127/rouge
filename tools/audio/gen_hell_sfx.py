"""Hell re-theme for SFX: wetter/crunchier demon impacts, growling roars, holy choir+bell layers on heavenly magic.
make_sfx() in gen_audio.py calls retheme(S) just before writing; file names are unchanged so the game loads them as before."""
import numpy as np
import gen_audio as G
from gen_audio import T, mixv, noise_burst, thump, tone, chime, whoosh, sweep, midi, sine, saw, env, SR
import gen_hell_music as M


def crunch(dur=.18, vol=1.0):                       # gristle / bone snap: distorted band noise + short click
    n = M.dist(M.bp(noise_burst(dur, 200, 6000, 1.0, 3), 300, 3500), 3.5)
    return mixv(n * .8, noise_burst(.012, 2500, 9000, .8, 6)) * vol


def splat(dur=.3, vol=1.0):                         # wet low slap
    t = T(dur); return (M.lp(G.noise(len(t)), 700) * np.exp(-t * 14) * 1.6 + sine(sweep(220, 70, t), t) * np.exp(-t * 16)) * vol


def growl(dur=1.3, f=70, vol=1.0):                  # throat: saw through moving formants + amplitude rasp
    t = T(dur); f0 = sweep(f * 1.4, f * .8, t)
    y = saw(f0, t) + saw(f0 * 1.01, t) * .8
    y = M.bp(y, 250, 900) * 1.0 + M.bp(y, 1100, 2200) * .5 + M.lp(y, 180) * .8
    y = M.dist(y * (0.6 + 0.4 * np.sin(2 * np.pi * 28 * t)), 3)
    return y * env(len(t), .06, dur * .5, .55, dur * .4, 1.5) * vol


def holy_layer(root, dur=1.6, vol=1.0):             # choir triad + tolling bell
    y = np.zeros(int(dur * SR), np.float32)
    for k, d in enumerate((0, 4, 7)):
        c = M.choir(midi(root + d), dur, 'a' if k % 2 == 0 else 'o', 1.0); y[:len(c)] += c[:len(y)] * .5
    b = M.bell(midi(root + 12), dur, 1.0, dark=False); y[:len(b)] += b[:len(y)] * .6
    return y * vol


def retheme(S):
    S['hit_light'] = mixv(crunch(.12, .9), thump(.1, 180, 60, .7))
    S['hit_heavy'] = mixv(crunch(.28, 1.0), splat(.35, .8), thump(.32, 120, 32, 1.2))
    S['hit_crit'] = mixv(crunch(.18, .9), thump(.2, 200, 50, .9), M.bell(midi(96), .9, .5, False), chime(midi(103), .6, .25))   # bright holy ring over bone crack
    S['kill'] = mixv(splat(.4, 1.0), crunch(.22, .7), thump(.3, 100, 30, .9), growl(.35, 110, .35))
    S['enemy_explode'] = mixv(noise_burst(.8, 40, 2500, 1.0, 2), thump(.7, 90, 22, 1.3), splat(.5, .8))
    S['enemy_summon'] = mixv(growl(.6, 90, .5), M.drone(midi(36), .7, .5, 4), whoosh(.4, 200, 1200, vol=.4))
    S['enemy_swing'] = mixv(whoosh(.18, 200, 1200, vol=.8), crunch(.05, .25))
    S['hurt'] = mixv(thump(.24, 220, 60, 1.0), noise_burst(.15, 150, 2500, .6), growl(.25, 130, .3))
    S['boss_roar'] = mixv(growl(1.6, 55, 1.0), thump(.7, 80, 22, 1.1), noise_burst(1.3, 60, 1200, .4, 1.2))
    S['boss_warning'] = mixv(M.bell(midi(33), 2.4, 1.0), M.drone(midi(33), 1.8, .6, 4), thump(.6, 70, 28, 1.0))
    S['boss_phase'] = mixv(thump(.8, 100, 22, 1.2), growl(1.0, 60, .8), noise_burst(.7, 100, 4000, .8, 1.6), M.bell(midi(45), 1.6, .5))
    S['player_die'] = mixv(thump(1.0, 160, 24, 1.0), M.choir(midi(57), 1.6, 'o', .35), noise_burst(.5, 80, 1500, .5), M.bell(midi(45), 2.0, .5))
    S['defeat'] = mixv(M.bell(midi(45), 3.0, .8), M.drone(midi(33), 2.4, .6), G.arp([392, 349, 311, 262, 196], .24, 1.5, 'sine', .35))
    S['door_open'] = mixv(noise_burst(.9, 50, 700, .9, 1.4), thump(.4, 70, 30, .8), tone(sweep(90, 60, T(.8)), .8, 'saw', .2, d=.8))   # grinding stone
    S['chest_open'] = mixv(noise_burst(.25, 300, 3500, .5), chime(784, .6, .5), M.bell(midi(79), 1.0, .3, False))
    S['loot_epic'] = mixv(G.arp([523, 659, 784, 1047], .07, .7, 'sine', .7), M.bell(midi(84), 1.2, .35, False))
    S['loot_legendary'] = mixv(S['loot_legendary'], M.choir(midi(60), 1.4, 'a', .4), M.bell(midi(84), 1.8, .5, False))
    S['loot_mythic'] = mixv(S['loot_mythic'], holy_layer(48, 1.8, .7), M.bell(midi(91), 2.4, .5, False))
    S['victory'] = mixv(S['victory'], holy_layer(55, 2.0, .6))
    S['ult_ready'] = mixv(S['ult_ready'], M.choir(midi(72), .9, 'a', .45))
    S['perfect_dodge'] = mixv(S['perfect_dodge'], M.bell(midi(96), .8, .35, False))
    for uid, root in (('cataclysm', 57), ('judgment', 64), ('singularity', 45), ('inferno', 52), ('frost', 72), ('spear', 60), ('bloodmoon', 50),
                      ('storm', 62), ('legion', 55), ('fracture', 69), ('worldbreaker', 38), ('eclipse', 48)):
        S['ult_charge_' + uid] = mixv(S['ult_charge_' + uid], M.choir(midi(root + 12), 1.4, 'o', .5))                       # heaven answers the rune
        S['ult_release_' + uid] = mixv(S['ult_release_' + uid], holy_layer(root, 1.7, .55))
    return S
