#!/usr/bin/env python3
"""Builds every sound of the game from scratch (numpy + scipy), several takes of each.

A blow is layered as a foley artist would: weight (low thump), skin or leather (short
filtered noise), sometimes bone (a dry crack), then the room. Every take draws its own
numbers, so no two are alike. Usage: python3 tools/make_sounds.py  -> assets/sound/*.wav
"""
import os, sys
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt, fftconvolve

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'sound')
rng = np.random.default_rng(7)
u = rng.uniform

def t_(sec): return np.arange(int(sec * SR)) / SR
def noise(n): return rng.standard_normal(n)
def band(x, lo, hi, order=2):
    return sosfilt(butter(order, [lo, min(hi, SR * .47)], 'band', fs=SR, output='sos'), x)
def low(x, f, order=2): return sosfilt(butter(order, f, 'low', fs=SR, output='sos'), x)
def high(x, f, order=2): return sosfilt(butter(order, f, 'high', fs=SR, output='sos'), x)
def env(t, attack, decay): return np.minimum(t / attack, 1) * np.exp(-np.maximum(t - attack, 0) / decay)
def at(x, layer, sec, gain=1.0):
    i = int(sec * SR); m = min(len(layer), len(x) - i)
    if m > 0: x[i:i + m] += layer[:m] * gain
    return x
def rms1(x): return x / (np.abs(x).max() + 1e-9)

def room(size=.35, dark=3200):
    t = t_(size); ir = low(noise(len(t)), dark) * np.exp(-t / (size * .22))
    for _ in range(7): ir[int(u(.006, .045) * SR)] += u(-3, 3)
    return ir / np.sqrt((ir ** 2).sum())
ROOM = room()

def finish(x, wet=.16, drive=1.6, peak=.92):
    x = high(x, 28)
    x = rms1(x) * drive
    x = np.tanh(x) + 0
    w = fftconvolve(x, ROOM)
    y = np.zeros(len(w)); y[:len(x)] = x; y += w * wet
    k = np.flatnonzero(np.abs(y) > np.abs(y).max() * .002)[-1] + 1
    y = y[:k]; f = min(600, len(y)); y[-f:] *= np.linspace(1, 0, f)
    return rms1(y) * peak

def thump(sec, f0, f1, fall, decay):
    t = t_(sec); f = f1 + (f0 - f1) * np.exp(-t / fall)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * env(t, .0015, decay)
def skin(sec, lo, hi, decay, hits=3):
    """A slap is never one contact: a few micro contacts in some milliseconds."""
    t = t_(sec); x = np.zeros(len(t)); p = 0.0
    for i in range(hits):
        b = band(noise(len(t)), lo * u(.85, 1.2), hi * u(.85, 1.15)) * env(t, .0004, decay * u(.6, 1.2))
        at(x, b, p, u(.5, 1) if i else 1); p += u(.0015, .007)
    return rms1(x)
def crack():
    t = t_(.06); x = np.zeros(len(t))
    for _ in range(rng.integers(2, 5)):
        f = u(1100, 3200); at(x, np.sin(2 * np.pi * f * t + u(0, 6)) * np.exp(-t / u(.002, .006)), u(0, .012), u(.4, 1))
    return rms1(x + .5 * high(noise(len(t)), 2500) * np.exp(-t / .002))
def breath(sec, form, decay, hiss=.3):
    t = t_(sec); n = noise(len(t)); x = sum(band(n, f * .88, f * 1.12) * g for f, g in form)
    return rms1(x + hiss * high(n, 3500) * x.std()) * env(t, .012, decay)

def punch(kind, i):
    """kind: jab, head, heavy, body, belly / glove = leather instead of skin"""
    glove = kind.endswith('_g'); k = kind[:-2] if glove else kind
    x = np.zeros(int(.6 * SR))
    if k == 'jab':
        at(x, thump(.12, u(230, 300), u(100, 130), .012, .022), 0, .7); at(x, skin(.08, 700, 4200, .009, 2), 0, .8)
    elif k == 'head':
        at(x, thump(.2, u(190, 250), u(70, 95), .016, u(.035, .05)), 0, 1.); at(x, skin(.12, 500, 3600, u(.011, .018), 3), 0, .85); at(x, crack(), .001, u(.1, .3))
    elif k == 'heavy':
        at(x, thump(.45, u(170, 220), u(44, 56), .028, u(.09, .13)), 0, 1.5); at(x, skin(.16, 350, 3000, u(.018, .028), 5), 0, .9)
        at(x, crack(), u(.0, .004), u(.45, .8)); at(x, low(noise(int(.25 * SR)), 300) * env(t_(.25), .004, .05), .004, 2.)
    elif k == 'body':
        at(x, thump(.25, u(130, 170), u(58, 74), .02, u(.05, .07)), 0, 1.3); at(x, skin(.1, 250, 1500, .016, 3), 0, .55)
    elif k == 'belly':
        at(x, thump(.3, u(110, 140), u(48, 60), .03, u(.07, .09)), 0, 1.4); at(x, skin(.12, 200, 1100, .02, 3), 0, .5)
        at(x, breath(.3, [(u(480, 620), 1), (u(1000, 1300), .6), (2500, .25)], u(.06, .1)), u(.03, .05), .38)
    if glove:
        x = low(x, u(1500, 2100), 1); at(x, skin(.09, 180, 900, .02, 2), 0, .7); at(x, band(noise(int(.05 * SR)), 2500, 5200) * env(t_(.05), .001, .008), .002, .07)
    return finish(x, wet=.2 if k == 'heavy' else .13, drive=2.4 if k == 'heavy' else 1.7)

def block(i):
    x = np.zeros(int(.35 * SR)); at(x, thump(.14, u(260, 340), u(120, 160), .01, .022), 0, .9); at(x, skin(.09, 400, 2200, .012, 4), 0, .8)
    at(x, skin(.06, 300, 1500, .01, 2), u(.018, .035), .35); return finish(x, .12)
def swing(sec, lo, hi, i):
    t = t_(sec); c = u(.45, .6); e = np.exp(-((t / sec - c) / u(.16, .22)) ** 2)
    n = noise(len(t)); a = band(n, lo * .7, lo * 1.5); b = band(n, hi * .7, hi * 1.4)
    return finish((a / a.std() * (1 - .6 * e) + b / b.std() * .6 * e) * e, .05, .8)
def step(i):
    x = np.zeros(int(.25 * SR)); at(x, thump(.1, u(110, 150), u(55, 75), .012, .025), 0, 1); at(x, band(noise(int(.09 * SR)), 300, 2400) * env(t_(.09), .006, .02), .004, .10)
    return finish(x, .1, 1.)
def fall(i):
    x = np.zeros(int(1.1 * SR)); p = 0
    for g in (1., .75, .45, .25):
        at(x, thump(.4, u(110, 140), u(38, 50), .03, u(.08, .12)), p, g * 1.4); at(x, skin(.15, 200, 1600, .025, 5), p, g * .45); p += u(.06, .15)
    return finish(x, .3, 2.)
def rattle(i):
    t = t_(.9); x = np.zeros(len(t))
    for _ in range(34):
        f = u(1400, 6200); at(x, np.sin(2 * np.pi * f * t[:4000]) * np.exp(-t[:4000] / u(.008, .05)), abs(rng.normal(0, .16)), u(.1, 1))
    at(x, thump(.3, 140, 70, .02, .06), 0, 4); return finish(x, .25, 1.)
def exhale(i):
    t = t_(.16); n = noise(len(t)); return finish(band(n, u(2600, 3400), u(6000, 8000)) * env(t, u(.012, .025), u(.025, .045)) + .5 * breath(.16, [(u(700, 900), 1), (1700, .6)], .04, 0) * .2, .08, .7)
def grunt(i):
    return finish(breath(.38, [(u(420, 560), 1), (u(950, 1250), .7), (u(2300, 2700), .3)], u(.07, .12), .15), .15, 1.1)

def bell():
    x = np.zeros(int(3.2 * SR)); t = t_(2.4)
    parts = [(1, 1, 1.3), (1.004, .6, 1.2), (2.01, .55, .8), (2.98, .5, .55), (4.12, .4, .35), (5.43, .3, .22), (6.8, .25, .12)]
    ding = sum(a * np.sin(2 * np.pi * 716 * f * t + u(0, 6)) * np.exp(-t / d) for f, a, d in parts) + high(noise(len(t)), 3000) * np.exp(-t / .003)
    for p in (0, .28, .56): at(x, ding, p, 1)
    return finish(x, .25, 1.2, .8)

def applause(sec, people):
    """Clapping hands and nothing else: synthetic voices sound like ghosts."""
    x = np.zeros(int((sec + .4) * SR))
    for _ in range(people):
        t0, beat, tone, g = u(0, .35), u(.17, .27), u(900, 2100), u(.25, 1.); stop = sec * u(.55, 1.)
        while t0 < stop:
            n = 1100; c = band(noise(n), tone * .7, tone * 1.7) * np.exp(-np.arange(n) / u(70, 150)); at(x, c / np.abs(c).max(), t0, g * u(.7, 1) * (1 - t0 / sec) ** .5)
            t0 += beat * u(.88, 1.12)
    w = fftconvolve(x, ROOM)[:len(x)]; y = low(.55 * x + .5 * w, 7500); y[-6000:] *= np.linspace(1, 0, 6000)
    return rms1(np.tanh(y / y.std() * .3)) * .8

def music():
    """Eight bars of drums, bass and muted power chords at 100 bpm. Loops without a seam."""
    beat = .6; n = int(32 * beat * SR); x = np.zeros(n)
    def put(layer, b, g):
        i = int(b * beat * SR) % n; m = min(len(layer), n - i); x[i:i + m] += layer[:m] * g; x[:len(layer) - m] += layer[m:] * g
    def string(f, sec, mute):
        k = int(SR / f); buf = low(noise(k), 5200); out = np.zeros(int(sec * SR))
        for i in range(0, len(out), k):
            out[i:i + k] = buf[:len(out[i:i + k])]; buf = mute * .5 * (buf + np.roll(buf, 1))
        return out
    def chord(note, sec, mute):
        f = 82.41 * 2 ** (note / 12); y = sum(string(q, sec, mute) for q in (f, f * 1.498, f * 2.003))
        y = np.tanh(rms1(y) * 5); y = band(y, 90, 3600); y *= np.minimum(np.arange(len(y))[::-1] / 900, 1); return rms1(y)
    kick = thump(.32, 160, 47, .022, .09); t = t_(.22)
    snare = rms1(band(noise(len(t)), 900, 7500) * np.exp(-t / .05) + .9 * np.sin(2 * np.pi * 190 * t) * np.exp(-t / .045))
    hat = rms1(high(noise(int(.05 * SR)), 7500) * np.exp(-t_(.05) / .013))
    roots = [0, 0, 3, 5, 0, 0, 7, 5]
    for bar in range(8):
        o = bar * 4; root = roots[bar]
        for b in (0, 1.5, 2.5) + ((3.75,) if bar % 2 else ()): put(kick, o + b, .95)
        for b in (1, 3): put(snare, o + b, .5)
        if bar == 7:
            for k in range(4): put(snare, o + 3 + k * .25, .22 + .08 * k)
        for k in range(8): put(hat, o + k * .5, .13 if k % 2 else .20)
        put(chord(root, .95, .996), o, .26)
        for b in (1.5, 2, 2.5, 3.5): put(chord(root + (3 if b == 3.5 and bar % 4 == 3 else 0), .20, .97), o + b, .22)
        for b, l in ((0, .8), (1.5, .3), (2.5, .5), (3.5, .25)):
            tt = t_(l); f = 41.2 * 2 ** (root / 12); put(np.tanh(2 * np.sin(2 * np.pi * f * tt) + .6 * np.sin(4 * np.pi * f * tt)) * np.minimum(tt / .004, 1) * np.minimum((l - tt) / .03, 1), o + b, .34)
    return rms1(np.tanh(x * 1.1)) * .8

def save(name, x):
    wavfile.write(os.path.join(OUT, name + '.wav'), SR, (np.clip(x, -1, 1) * 32000).astype(np.int16))

os.makedirs(OUT, exist_ok=True)
for kind in ('jab', 'head', 'heavy', 'body', 'belly'):
    for i in range(6):
        save(f'{kind}_{i}', punch(kind, i)); save(f'{kind}_glove_{i}', punch(kind + '_g', i))
for i in range(6):
    save(f'block_{i}', block(i)); save(f'swing_{i}', swing(u(.16, .22), 500, 1500, i)); save(f'swing_heavy_{i}', swing(u(.28, .36), 220, 800, i))
    save(f'step_{i}', step(i)); save(f'exhale_{i}', exhale(i)); save(f'grunt_{i}', grunt(i))
for i in range(3):
    save(f'slip_{i}', swing(u(.24, .3), 300, 900, i)); save(f'fall_{i}', fall(i)); save(f'rattle_{i}', rattle(i))
    save(f'cheer_{i}', applause(2.4, 45))
save('bell', bell()); save('music', music())

# The arena. Drawn last, so that every older sound keeps its numbers.
def ring(sec, base, partials, decay):
    """Struck metal: partials that do not line up, the high ones dying first."""
    t = t_(sec); x = np.zeros(len(t))
    for k, (f, a) in enumerate(partials):
        hz = base * f * u(.985, 1.015); x += a * np.sin(2 * np.pi * hz * t + u(0, 6)) * np.exp(-t / (decay / (1 + .55 * k)))
        x += a * .5 * np.sin(2 * np.pi * hz * u(1.002, 1.006) * t) * np.exp(-t / (decay / (1 + .7 * k)))
    return rms1(x)
BLADE = [(1, .7), (2.76, 1), (5.40, .8), (8.93, .5), (11.3, .3)]
PLATE = [(1, 1), (1.59, .8), (2.14, .7), (2.65, .5), (3.5, .4), (4.9, .25)]
def clash(i):
    x = np.zeros(int(.9 * SR)); at(x, ring(.8, u(560, 760), BLADE, u(.13, .22)), 0, .8); at(x, high(noise(1800), 3500) * np.exp(-np.arange(1800) / SR / .004), 0, .9)
    at(x, ring(.4, u(900, 1300), BLADE, .06), u(.02, .05), .35); at(x, thump(.12, 300, 140, .01, .02), 0, .5); return finish(x, .22, 1.5)
def shield(i):
    x = np.zeros(int(.6 * SR)); at(x, thump(.3, u(210, 260), u(85, 110), .015, .06), 0, 1.3); at(x, skin(.1, 500, 2600, .012, 3), 0, .7)
    at(x, ring(.4, u(310, 420), PLATE, .07), 0, .45); return finish(x, .2, 1.9)
def clank(i):
    x = np.zeros(int(.7 * SR)); at(x, ring(.6, u(420, 620), PLATE, u(.07, .12)), 0, .9); at(x, high(noise(1500), 2500) * np.exp(-np.arange(1500) / SR / .005), 0, .7)
    at(x, thump(.2, 180, 80, .015, .035), 0, .9); return finish(x, .18, 1.8)
def slash(i):
    x = np.zeros(int(.5 * SR)); t = t_(.16); at(x, band(noise(len(t)), 1800, u(6000, 8500)) * np.exp(-((t - .05) / .03) ** 2), 0, .5)
    at(x, skin(.14, 250, 1700, .03, 6), .035, 1.); at(x, thump(.2, 120, 55, .02, .05), .035, .8); at(x, low(noise(int(.2 * SR)), 900) * env(t_(.2), .01, .05), .06, .6)
    return finish(x, .12, 1.9)
for i in range(5):
    save(f'clash_{i}', clash(i)); save(f'shield_{i}', shield(i)); save(f'clank_{i}', clank(i)); save(f'slash_{i}', slash(i))
print(len(os.listdir(OUT)), 'files')
