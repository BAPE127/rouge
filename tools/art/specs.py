from lib import hexc as H

def sp(**k):
    for key in ('c1', 'c2', 'c3', 'hc1', 'hc2', 'hc3', 'eye', 'ac', 'fc', 'hand', 'crown', 'helm', 'halo', 'shield', 'blush'):
        if key in k and isinstance(k[key], str): k[key] = H(k[key])
    k.setdefault('hc1', k['c1']); k.setdefault('hc2', k['c2']); k.setdefault('hc3', k['c3'])
    return k

CREATURES = {
 # ---------------- players ----------------
 'p_reaper': sp(body='robe', c1='#2c2a3e', c2='#4a4666', c3='#b04cff', head='hood', hc1='#2c2a3e', hc2='#8a86a8', hc3='#d9d2c0', eye='#ff4a6a', eyes='glow', deco=['cape'], size=1.0, tail=None, ac='#2c2a3e', hand='#d9d2c0', fc='#1d1b2b'),
 'p_runeblade': sp(body='tall', c1='#e8803a', c2='#f6e4c8', c3='#5ad7ff', head='fox', hc1='#e8803a', hc2='#f6e4c8', hc3='#2a1d3a', eye='#5ad7ff', eyes='big', deco=['scarf','runes'], tail='fluff', mouth='smile', size=1.0, ac='#d76d2c', hand='#f6e4c8', fc='#3a2a4a'),
 'p_shadowstalker': sp(body='tall', c1='#5a3d8a', c2='#8a6cc2', c3='#ff5ad0', head='cat', hc1='#3b2a5e', hc2='#8a6cc2', hc3='#ff5ad0', eye='#fff04a', eyes='slit', deco=['belt','stripes'], tail='thin', mouth='fang', size=0.95, ac='#3b2a5e', hand='#8a6cc2', fc='#241a3a'),
 'p_warden': sp(body='bulk', c1='#7a5a3a', c2='#a68460', c3='#8fa0b8', head='bear', hc1='#7a5a3a', hc2='#a68460', hc3='#8fa0b8', eye='#2a1a10', eyes='angry', deco=['plates','belt'], helm='#8fa0b8', size=1.15, ac='#8fa0b8', hand='#6a4a2a', fc='#4a5a70', mouth='none'),
 'p_tempest': sp(body='robe', c1='#2a5a8a', c2='#4a8ac8', c3='#ffe04a', head='owl', hc1='#8a6a4a', hc2='#e8d8b0', hc3='#ffe04a', eye='#7aefff', eyes='big', deco=['runes','belt'], size=0.95, ac='#2a5a8a', hand='#e8d8b0', fc='#1a3a5a'),
 'p_vanguard': sp(body='tall', c1='#8a2a2a', c2='#c8a040', c3='#e8e8f0', head='boar', hc1='#6a4a3a', hc2='#c8a888', hc3='#e8e0c0', eye='#ffcf4a', eyes='angry', deco=['plates','belt'], helm='#c8a040', size=1.05, ac='#8a2a2a', hand='#c8a888', fc='#4a1a1a', mouth='fang'),
 # ---------------- grove ----------------
 'thornling': sp(body='blob', c1='#4a8a3a', c2='#8ac060', c3='#e8e05a', head='imp', hc1='#4a8a3a', hc2='#8ac060', hc3='#e8e05a', eye='#ffe04a', eyes='angry', deco=['spots'], mouth='fang', size=0.72, ac='#3a6a2a', hand='#8ac060', fc='#2a4a22'),
 'gnashhare': sp(body='pear', c1='#9a6a4a', c2='#e8d0b0', c3='#c03030', head='bunny', hc1='#9a6a4a', hc2='#e8d0b0', hc3='#c03030', eye='#ff3a3a', eyes='angry', mouth='fang', deco=['stripes'], size=0.7, tail='fluff', ac='#8a5a3a', hand='#e8d0b0', fc='#5a3a2a'),
 'sporespitter': sp(body='blob', c1='#8a5aa8', c2='#d8b8e8', c3='#ffd84a', head='cap', hc1='#b0407a', hc2='#e8d8c0', hc3='#ffe8a0', eye='#2a1a30', eyes='big', mouth='o', deco=['spots'], size=0.78, ac='#8a5aa8', hand='#d8b8e8', fc='#5a3a78'),
 'barkguard': sp(body='bulk', c1='#6a4a2a', c2='#9a7a4a', c3='#4a8a3a', head='boar', hc1='#6a4a2a', hc2='#9a7a4a', hc3='#e8e0c0', eye='#ffcf4a', eyes='angry', deco=['plates','cracks'], extra='shield', shield='#7a5a30', size=0.95, ac='#6a4a2a', hand='#9a7a4a', fc='#3a2a1a'),
 'puffbloom': sp(body='round', c1='#e8d070', c2='#fff2b0', c3='#e83a3a', head='round', hc1='#e8d070', hc2='#fff2b0', hc3='#e83a3a', eye='#e83a3a', eyes='dot', mouth='o', deco=['spots'], size=0.68, ac='#d8b850', hand='#fff2b0', fc='#a08030'),
 # ---------------- cathedral ----------------
 'acolyte': sp(body='robe', c1='#5a3a8a', c2='#e8d8a0', c3='#ffd84a', head='hood', hc1='#5a3a8a', hc2='#e8d8a0', hc3='#ffd84a', eye='#7aefff', eyes='glow', deco=['runes'], size=0.85, ac='#5a3a8a', hand='#e8d8c0', fc='#3a2a5a'),
 'censerbat': sp(body='pear', c1='#6a5a7a', c2='#b8a8c8', c3='#ffcf4a', head='cat', hc1='#6a5a7a', hc2='#b8a8c8', hc3='#ffcf4a', eye='#ffcf4a', eyes='glow', mouth='fang', extra='wing', size=0.66, ac='#6a5a7a', hand='#b8a8c8', fc='#4a3a5a'),
 'stoneward': sp(body='golem', c1='#8a8a96', c2='#b8b8c4', c3='#7aefff', head='horned', hc1='#8a8a96', hc2='#b8b8c4', hc3='#6a6a78', eye='#7aefff', eyes='glow', deco=['cracks','plates'], size=1.1, ac='#7a7a86', hand='#b8b8c4', fc='#5a5a66', mouth='jag'),
 'cantor': sp(body='robe', c1='#d8d0b8', c2='#fff6dc', c3='#c8a030', head='skull', hc1='#e8e0cc', hc2='#fff6dc', hc3='#c8a030', eye='#ffcf4a', eyes='hollow', deco=['belt'], crown='#c8a030', size=1.0, ac='#d8d0b8', hand='#e8e0cc', fc='#8a8068'),
 'zealot': sp(body='tall', c1='#a82a3a', c2='#e8c0a0', c3='#f0f0f0', head='fox', hc1='#d8d0c0', hc2='#f0f0f0', hc3='#a82a3a', eye='#ff3a4a', eyes='angry', deco=['bandage'], tail='thin', mouth='fang', size=0.8, ac='#a82a3a', hand='#e8c0a0', fc='#5a1a2a'),
 # ---------------- ashen depths ----------------
 'emberimp': sp(body='wisp', c1='#e8602a', c2='#ffc84a', c3='#ffe8a0', head='imp', hc1='#e8602a', hc2='#ffc84a', hc3='#4a2a2a', eye='#fff0a0', eyes='angry', mouth='fang', extra='wing', size=0.64, tail='flame', ac='#e8602a', hand='#ffc84a', fc='#a8401a'),
 'magmabrute': sp(body='golem', c1='#4a3a3a', c2='#6a4a3a', c3='#ff7a2a', head='horned', hc1='#4a3a3a', hc2='#6a4a3a', hc3='#2a1a1a', eye='#ffb02a', eyes='angry', deco=['cracks','glowvein'], size=1.2, ac='#4a3a3a', hand='#ff7a2a', fc='#2a1a1a', mouth='jag'),
 'cinderbomb': sp(body='round', c1='#3a2a2a', c2='#5a3a30', c3='#ff6a1a', head='round', hc1='#3a2a2a', hc2='#5a3a30', hc3='#ff6a1a', eye='#ff9a2a', eyes='glow', mouth='jag', deco=['cracks'], size=0.72, ac='#3a2a2a', hand='#ff6a1a', fc='#1a1010'),
 'slagarcher': sp(body='tall', c1='#8a7a6a', c2='#c8b8a0', c3='#ff7a2a', head='skull', hc1='#d8c8b0', hc2='#fff0d8', hc3='#ff7a2a', eye='#ff9a2a', eyes='hollow', deco=['belt','cracks'], size=0.9, ac='#8a7a6a', hand='#d8c8b0', fc='#4a3a2a'),
 'pyrecaller': sp(body='robe', c1='#a82a1a', c2='#ff8a2a', c3='#ffe06a', head='hood', hc1='#a82a1a', hc2='#ffb04a', hc3='#ffe06a', eye='#ffe06a', eyes='glow', deco=['runes'], size=0.95, ac='#a82a1a', hand='#ffb04a', fc='#5a1a10'),
 # ---------------- frozen reliquary ----------------
 'frostwolf': sp(body='pear', c1='#b8d8f0', c2='#f0faff', c3='#4a8ae8', head='wolf', hc1='#b8d8f0', hc2='#f0faff', hc3='#4a8ae8', eye='#4ae8ff', eyes='slit', mouth='fang', tail='fluff', deco=['frost'], size=0.82, ac='#98b8d8', hand='#f0faff', fc='#6a88a8'),
 'rimeshield': sp(body='bulk', c1='#6a88b8', c2='#a8c8e8', c3='#e8faff', head='horned', hc1='#a8c8e8', hc2='#e8faff', hc3='#6a88b8', eye='#4ae8ff', eyes='glow', deco=['plates','frost'], extra='shield', shield='#98c8e8', size=1.0, ac='#6a88b8', hand='#a8c8e8', fc='#3a5888', helm='#8ab0d0'),
 'rimemage': sp(body='robe', c1='#3a68b8', c2='#a8e0ff', c3='#e8faff', head='owl', hc1='#d8f0ff', hc2='#a8c8e8', hc3='#3a68b8', eye='#4ae8ff', eyes='glow', deco=['frost'], size=0.9, ac='#3a68b8', hand='#a8e0ff', fc='#2a4888'),
 'snowwisp': sp(body='wisp', c1='#d8f0ff', c2='#ffffff', c3='#8ac8ff', head='round', hc1='#d8f0ff', hc2='#ffffff', hc3='#8ac8ff', eye='#4a8ae8', eyes='big', mouth='o', size=0.62, ac='#d8f0ff', hand='#ffffff', fc='#a8c8e8', extra='wing'),
 'icegolem': sp(body='golem', c1='#7ab8e8', c2='#c8ecff', c3='#ffffff', head='horned', hc1='#7ab8e8', hc2='#c8ecff', hc3='#e8faff', eye='#ffffff', eyes='glow', deco=['cracks','frost'], size=1.25, ac='#6aa8d8', hand='#c8ecff', fc='#4a78a8', mouth='jag'),
 # ---------------- abyssal sanctum ----------------
 'shadestalker': sp(body='tall', c1='#2a1a3a', c2='#4a2a6a', c3='#c04aff', head='cat', hc1='#2a1a3a', hc2='#4a2a6a', hc3='#c04aff', eye='#c04aff', eyes='glow', mouth='jag', tail='thin', size=0.9, ac='#2a1a3a', hand='#c04aff', fc='#150a20'),
 'voideye': sp(body='wisp', c1='#3a2a5a', c2='#6a4a9a', c3='#ff4ae0', head='eye', hc1='#4a2a6a', hc2='#8a6aba', hc3='#ff4ae0', eye='#ff4ae0', eyes='dot', size=0.78, extra='wing', ac='#3a2a5a', hand='#6a4a9a', fc='#1a1030'),
 'voidcaller': sp(body='robe', c1='#1a1030', c2='#3a2060', c3='#e04aff', head='skull', hc1='#4a3a6a', hc2='#8a6aba', hc3='#e04aff', eye='#e04aff', eyes='hollow', deco=['runes'], crown='#6a3aa0', size=1.0, ac='#1a1030', hand='#8a6aba', fc='#0a0518'),
 'umbralbrute': sp(body='bulk', c1='#2a2040', c2='#4a3a6a', c3='#8a4aff', head='ram', hc1='#2a2040', hc2='#4a3a6a', hc3='#6a5a8a', eye='#c04aff', eyes='glow', deco=['plates','glowvein'], size=1.25, ac='#2a2040', hand='#4a3a6a', fc='#140c24', mouth='jag'),
 'maweater': sp(body='round', c1='#4a1a5a', c2='#8a2a8a', c3='#ff4aa0', head='round', hc1='#4a1a5a', hc2='#8a2a8a', hc3='#ff4aa0', eye='#ff4aa0', eyes='glow', mouth='jag', deco=['spots'], size=0.8, ac='#4a1a5a', hand='#ff4aa0', fc='#2a0a3a'),
 'gloomguard': sp(body='bulk', c1='#3a3a5a', c2='#5a5a8a', c3='#a04aff', head='horned', hc1='#3a3a5a', hc2='#5a5a8a', hc3='#8a8ab0', eye='#a04aff', eyes='glow', deco=['plates','runes'], extra='shield', shield='#4a4a7a', size=1.05, ac='#3a3a5a', hand='#5a5a8a', fc='#1a1a30', helm='#4a4a7a'),
 # ---------------- minions / misc ----------------
 'phantom': sp(body='robe', c1='#7aefff', c2='#c8faff', c3='#ffffff', head='hood', hc1='#7aefff', hc2='#e8ffff', hc3='#ffffff', eye='#ffffff', eyes='glow', size=0.85, ac='#7aefff', hand='#c8faff', fc='#7aefff'),
 'dummy': sp(body='tall', c1='#b8935a', c2='#d8b878', c3='#c03030', head='round', hc1='#b8935a', hc2='#d8b878', hc3='#c03030', eye='#2a1a10', eyes='dot', mouth='smile', deco=['belt'], size=1.0, ac='#b8935a', hand='#d8b878', fc='#6a4a2a'),
 # ---------------- bosses ----------------
 'b_stag': sp(body='bulk', c1='#4a3a2a', c2='#6a8a4a', c3='#e8d8a0', head='stag', hc1='#5a4a30', hc2='#8a7a5a', hc3='#d8c8a0', eye='#8aff4a', eyes='glow', deco=['fur','cracks'], size=2.2, ac='#4a3a2a', hand='#6a8a4a', fc='#2a2018', mouth='jag', tail='fluff'),
 'b_seraphine': sp(body='robe', c1='#e8e0f0', c2='#fff8e0', c3='#ffd84a', head='hood', hc1='#e8e0f0', hc2='#fff8e0', hc3='#ffd84a', eye='#ffd84a', eyes='glow', deco=['runes','belt'], extra='halo', halo='#ffd84a', size=2.0, ac='#e8e0f0', hand='#fff8e0', fc='#c8c0d8'),
 'b_vulkar': sp(body='golem', c1='#3a2a2a', c2='#5a3a30', c3='#ff6a1a', head='horned', hc1='#3a2a2a', hc2='#5a3a30', hc3='#2a1a1a', eye='#ffb02a', eyes='angry', deco=['cracks','glowvein','plates'], size=2.3, ac='#3a2a2a', hand='#ff6a1a', fc='#1a1010', mouth='jag', crown='#ff6a1a'),
 'b_rime': sp(body='robe', c1='#6aa8e8', c2='#e8faff', c3='#ffffff', head='wolf', hc1='#e8faff', hc2='#a8d8ff', hc3='#4a8ae8', eye='#4ae8ff', eyes='slit', deco=['frost'], extra='crown_spikes', halo='#a8e0ff', size=2.0, ac='#6aa8e8', hand='#e8faff', fc='#4a78b8', mouth='fang'),
 'b_unblinking': sp(body='wisp', c1='#2a1a4a', c2='#5a3a8a', c3='#ff4ae0', head='eye', hc1='#3a2a5a', hc2='#8a6aba', hc3='#ff4ae0', eye='#ff4ae0', eyes='dot', extra='wing', size=2.4, ac='#2a1a4a', hand='#5a3a8a', fc='#0a0518'),
}

