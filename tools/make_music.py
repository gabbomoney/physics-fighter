#!/usr/bin/env python3
"""The music of the game: one band (drums, bass, muted guitars, big toms), many pieces.

Every piece is sixteen bars in two halves and loops without a seam. Also the voices of the
crowd. Older sounds are in make_sounds.py and are not touched.
Usage: python3 tools/make_music.py [name ...]   -> assets/sound/*.wav
"""
import os, sys
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt, fftconvolve

SR = 24000
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'sound')
def t_(sec): return np.arange(int(sec * SR)) / SR
def sos(kind, f): return butter(2, f, kind, fs=SR, output='sos')
def low(x, f): return sosfilt(sos('low', f), x)
def high(x, f): return sosfilt(sos('high', f), x)
def band(x, lo, hi): return sosfilt(sos('band', [lo, min(hi, SR * .47)]), x)
def unit(x): return x / (np.abs(x).max() + 1e-9)

class Band:
    def __init__(self, seed, bpm, key):
        self.r = np.random.default_rng(seed); self.beat = 60 / bpm; self.key = key
        self.n = int(64 * self.beat * SR); self.x = np.zeros(self.n); self.wet = np.zeros(self.n)
        t = t_(.34); f = 47 + 113 * np.exp(-t / .022)
        self.kick = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / .09)
        t = t_(.22); self.snare = unit(band(self.r.standard_normal(len(t)), 900, 7500) * np.exp(-t / .05) + .9 * np.sin(2 * np.pi * 190 * t) * np.exp(-t / .045))
        self.hat = unit(high(self.r.standard_normal(int(.05 * SR)), 7500) * np.exp(-t_(.05) / .013))
        self.ride = unit(high(self.r.standard_normal(int(.30 * SR)), 6000) * np.exp(-t_(.30) / .09))
        self.crash = unit(high(self.r.standard_normal(int(1.6 * SR)), 3500) * np.exp(-t_(1.6) / .45))
        self.toms = [self.tom(h) for h in (150, 112, 84, 62)]
    def tom(self, hz):
        t = t_(.6); f = hz * (1 + .55 * np.exp(-t / .03))
        return unit(np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / .16) + .22 * band(self.r.standard_normal(len(t)), 200, 1800) * np.exp(-t / .02))
    def put(self, layer, b, g, wet=0.):
        i = int(b * self.beat * SR) % self.n; k = np.arange(len(layer))
        np.add.at(self.x, (i + k) % self.n, layer * g)
        if wet: np.add.at(self.wet, (i + k) % self.n, layer * g * wet)
    def string(self, f, sec, mute):
        k = max(int(SR / f), 2); buf = low(self.r.standard_normal(k), 5200); out = np.zeros(int(sec * SR))
        for i in range(0, len(out), k):
            out[i:i + k] = buf[:len(out[i:i + k])]; buf = mute * .5 * (buf + np.roll(buf, 1))
        return out
    def hz(self, note): return 82.41 * 2 ** ((self.key + note) / 12)
    def chord(self, note, beats, mute, drive=5.):
        f = self.hz(note); sec = beats * self.beat; y = sum(self.string(q, sec, mute) for q in (f, f * 1.498, f * 2.003))
        y = band(np.tanh(unit(y) * drive), 90, 3600); y *= np.minimum(np.arange(len(y))[::-1] / 500, 1); return unit(y)
    def lead(self, note, beats, drive=2.2):
        y = self.string(self.hz(note) * 2, beats * self.beat, .9985); y = band(np.tanh(unit(y) * drive), 160, 4200)
        y *= np.minimum(np.arange(len(y))[::-1] / 900, 1); return unit(y)
    def bass(self, note, beats):
        t = t_(beats * self.beat); f = self.hz(note) / 2; e = np.minimum(t / .004, 1) * np.minimum((beats * self.beat - t) / .03, 1)
        return np.tanh(2 * np.sin(2 * np.pi * f * t) + .6 * np.sin(4 * np.pi * f * t)) * e
    def drone(self, note, beats):
        t = t_(beats * self.beat); f = self.hz(note) / 2; y = sum(np.tanh(3 * np.sin(2 * np.pi * f * d * t + p)) for d, p in ((1, 0), (1.004, 1), (1.498, 2)))
        return unit(low(y, 420)) * np.minimum(t / 1.2, 1) * np.minimum((beats * self.beat - t) / 1.2, 1)
    def done(self, name, loud=.8):
        t = t_(.5); ir = low(self.r.standard_normal(len(t)), 3000) * np.exp(-t / .12); ir /= np.sqrt((ir ** 2).sum())
        w = fftconvolve(self.wet, ir); tail = np.zeros(self.n); tail += w[:self.n]; tail[:len(w) - self.n] += w[self.n:]
        x = self.x + tail * .5
        f = np.fft.rfft(x); hz = np.fft.rfftfreq(len(x), 1 / SR); x = np.fft.irfft(f * (1 - .42 * np.exp(-(hz / 95) ** 4)), len(x))      # Room for what a phone can play.
        save(name, unit(np.tanh(x * 1.1)) * loud)

def save(name, x): wavfile.write(os.path.join(OUT, name + '.wav'), SR, (np.clip(x, -1, 1) * 32000).astype(np.int16))

def piece(name, seed, bpm, key, roots, kicks, snares, chug, basses, hats=.5, riff=None, riff2=None, toms=None, ride=False, held=True, drums=.95, guitars=.24, drone=0., lead=.16, loud=.8):
    """kicks, snares, chug, basses: positions in a bar of four beats. Lists of two = first and second half."""
    b = Band(seed, bpm, key); half = lambda v, bar: v[bar // 8] if isinstance(v, tuple) else v
    for bar in range(16):
        o = bar * 4; root = roots[bar % len(roots)]; last = bar % 8 == 7
        for k in half(kicks, bar): b.put(b.kick, o + k, drums)
        for k in half(snares, bar): b.put(b.snare, o + k, .5 * drums, .25)
        if bar % 8 == 0: b.put(b.crash, o, .16, .3)
        if last:
            for k in range(6): b.put(b.toms[min(k // 2 + 1, 3)] if toms else b.snare, o + 2.5 + k * .25, (.5 if toms else .2) + .04 * k, .2)
        if hats:
            for k in range(int(4 / hats)): b.put(b.ride if ride and bar >= 8 else b.hat, o + k * hats, (.12 if k % 2 else .19) * (.6 if ride and bar >= 8 else 1))
        for k, which in (half(toms, bar) if toms else ()): b.put(b.toms[which], o + k, .62, .35)
        if held: b.put(b.chord(root, 1.7, .996), o, guitars, .15)
        for k in half(chug, bar): b.put(b.chord(root, .34, .97), o + k, guitars * .9)
        for k, l in half(basses, bar): b.put(b.bass(root, l), o + k, .34)
        if drone and bar % 4 == 0: b.put(b.drone(roots[0], 16), o, drone)
        line = riff if bar < 8 else (riff2 or riff)
        if line and (bar % 4 in (2, 3) or bar >= 8):
            for k, note, l in line[bar % len(line)]: b.put(b.lead(note, l), o + k, lead, .4)
    b.done(name, loud)

E8 = [k * .5 for k in range(8)]
TRACKS = {
 # Boxing: the same corner of the same city, different nights.
 'music_1': lambda: piece('music_1', 11, 92, -2, [0, 0, 3, 3, 5, 5, 3, 7], ([0, .75, 2.5], [0, .75, 1.5, 2.5]), [1, 3], ([1.5, 1.75, 3.5], [1.5, 1.75, 2.5, 3, 3.5]), [(0, .7), (.75, .6), (2.5, .5), (3.25, .6)], .5,
    riff=[[(0, 12, .9), (1, 15, .5), (1.5, 12, .5), (2.5, 10, 1.2)], [(0, 7, 1.4), (2, 10, .5), (2.5, 12, 1.4)]]),
 'music_2': lambda: piece('music_2', 12, 112, 0, [0, 0, -2, -2, 3, 3, 5, 5], ([0, 1, 2, 3], [0, .5, 1.5, 2, 3]), [1, 3], (E8[1:], [.5, 1, 1.5, 2.5, 3, 3.5]), [(k, .45) for k in E8], .25, held=False,
    riff=[[(0, 12, .5), (.5, 12, .5), (1.5, 15, .5), (2, 17, 1.5)], [(0, 15, .5), (.5, 12, 1), (2, 10, 1.6)]]),
 'music_3': lambda: piece('music_3', 13, 104, 2, [0, 0, 0, 3, 5, 5, 3, -2], ([0, 1.75, 2.25], [0, 1.25, 1.75, 2.25, 3.5]), [1, 3], ([.75, 1.75, 2.25, 3.25], [.5, .75, 1.75, 2.25, 2.75, 3.25]), [(0, .6), (.75, .4), (1.75, .4), (2.25, .8), (3.25, .6)], .5, ride=True,
    riff=[[(0, 12, .7), (.75, 10, .7), (1.75, 7, .7), (2.5, 10, 1.2)], [(0, 12, 1.2), (1.5, 15, .7), (2.25, 12, 1.5)]]),
 'music_4': lambda: piece('music_4', 14, 80, -4, [0, 0, 1, 1, 0, 0, 3, 1], ([0, 2.25], [0, .5, 2.25, 2.75]), [2], ([.75, 1.25, 3.25], [.75, 1, 1.25, 3, 3.25, 3.5]), [(0, 1.4), (1.5, .4), (2.25, 1.2), (3.5, .4)], .5, guitars=.27,
    riff=[[(0, 12, 1.4), (2, 13, .8), (3, 12, .9)], [(0, 7, 2.2), (2.5, 8, 1.2)]]),
 # The arena: the same guitars behind war drums.
 'arena_1': lambda: piece('arena_1', 21, 96, -2, [0, 0, 0, 0, 3, 3, 1, 1], ([0, 2], [0, 1.5, 2, 3.5]), ([], [3]), ([], [1, 1.5, 3, 3.5]), [(0, 1.6), (2, 1.6)], 0, held=True, drone=.13,
    toms=([(0, 3), (.75, 2), (1.5, 1), (2, 3), (2.75, 2), (3, 1), (3.5, 0)], [(0, 3), (.5, 2), (.75, 2), (1.5, 1), (2, 3), (2.5, 2), (2.75, 2), (3.25, 0), (3.5, 0)]),
    riff=[[(0, 12, 1.5), (2, 13, .9), (3, 12, .9)], [(0, 10, 1.5), (2, 8, .9), (3, 7, .9)]]),
 'arena_2': lambda: piece('arena_2', 22, 108, 1, [0, 0, 1, 1, 0, 0, -2, -2], ([0, 1.5, 3], [0, 1, 1.5, 3]), ([2], [2]), ([.5, 1, 2.5], [.5, 1, 2, 2.5, 3.5]), [(0, .9), (1.5, .9), (3, .9)], .5, drone=.10,
    toms=([(0, 3), (1.5, 3), (2.5, 1), (3, 2), (3.5, 1)], [(0, 3), (.5, 1), (1, 1), (1.5, 3), (2.5, 0), (3, 2), (3.25, 1), (3.5, 0)]),
    riff=[[(0, 12, .7), (.75, 13, .7), (1.5, 16, .9), (2.5, 13, 1.2)], [(0, 12, 1.4), (1.5, 8, .7), (2.25, 7, 1.6)]]),
 'arena_3': lambda: piece('arena_3', 23, 88, -3, [0, 0, 3, 3, 0, 0, 5, 1], ([0], [0, 2.5]), ([2], [2]), ([], [.5, .75, 1.5, 2.5, 2.75, 3.5]), [(0, 1.9), (2, 1.9)], 0, drone=.16, guitars=.26,
    toms=([(0, 3), (1, 3), (1.75, 2), (2, 3), (3, 3), (3.25, 1), (3.5, 1), (3.75, 0)], [(0, 3), (.5, 3), (1, 2), (1.5, 1), (2, 3), (2.5, 3), (3, 1), (3.5, 0), (3.75, 0)]),
    riff=[[(0, 0, 1.9), (2, 1, 1.9)], [(0, 3, 1.4), (1.5, 1, .9), (2.5, 0, 1.5)]], riff2=[[(0, 12, .9), (1, 13, .9), (2, 15, 1.9)], [(0, 13, .9), (1, 12, .9), (2, 8, 1.9)]]),
 # Giants, and everybody after the fiftieth man.
 'giant': lambda: piece('giant', 31, 124, -4, [0, 0, 1, 0, 0, 0, 3, 1], ([0, .5, 2, 2.5], E8), [1, 3], (E8, [k * .25 for k in range(16) if k % 4 != 3]), [(k, .45) for k in E8], .5, held=False, drone=.10, guitars=.22, ride=True,
    toms=([(0, 3), (1.5, 2), (3.5, 1)], [(0, 3), (.75, 2), (1.5, 2), (2, 3), (3.25, 1), (3.5, 0)]),
    riff=[[(0, 12, .9), (1, 13, .9), (2, 12, .5), (2.5, 8, 1.4)], [(0, 7, 1.4), (1.5, 8, .4), (2, 12, 1.9)]]),
 # The menus: the band before the doors open.
 'menu': lambda: piece('menu', 41, 84, 0, [0, 0, 3, 3, -4, -4, -2, -2], ([0, 2.5], [0, 1.5, 2.5]), ([], [2]), [], [(0, 1.8), (2.5, .5), (3, .9)], .5, held=True, guitars=.20, lead=.36, drums=.42, loud=.66,
    riff=[[(0, 12, .9), (1, 7, .9), (2, 10, .9), (3, 7, .9)], [(0, 15, .9), (1, 10, .9), (2, 12, 1.9)]]),
}

# --- The crowd ---------------------------------------------------------------------------------
def people(sec, count, seed, pitch, vowel, attack, release, hiss=.35, spread=.25):
    """Many throats at once: each with its pitch, its delay, its wobble. One alone would be a ghost;
    a hundred, under their own breath, are a stand."""
    r = np.random.default_rng(seed); t = t_(sec); out = np.zeros(len(t))
    for _ in range(count):
        late = abs(r.normal(0, .10)); f0 = r.choice([118, 135, 150, 170, 196, 225, 260]) * r.uniform(.92, 1.1)
        glide = pitch[0] + (pitch[1] - pitch[0]) * np.clip((t - late) / (sec * .8), 0, 1)
        f = f0 * glide * (1 + .02 * np.sin(2 * np.pi * r.uniform(4, 7) * t + r.uniform(0, 6)) + .012 * low(r.standard_normal(len(t)), 9) * 14)
        ph = np.cumsum(f) / SR + r.uniform(0, 1); saw = 2 * (ph % 1) - 1; saw += .5 * r.standard_normal(len(t))
        v = sum(g * band(saw, c * r.uniform(1 - spread * .4, 1 + spread * .4) * .86, c * 1.16) for c, g in vowel)
        e = np.clip((t - late) / attack, 0, 1) ** .7 * np.clip((sec - t - r.uniform(0, release * .6)) / release, 0, 1); out += v / (v.std() + 1e-9) * e * r.uniform(.4, 1)
    out = unit(out); n = band(r.standard_normal(len(t)), 350, 5200); e = np.clip(t / attack, 0, 1) * np.clip((sec - t) / release, 0, 1)
    return unit(out + hiss * unit(n * (1 + .35 * unit(low(r.standard_normal(len(t)), 6)))) * e)
def stand(x, seed, wet=.55):
    r = np.random.default_rng(seed); t = t_(1.1); ir = low(r.standard_normal(len(t)), 2600) * np.exp(-t / .24); ir /= np.sqrt((ir ** 2).sum())
    w = fftconvolve(x, ir)[:len(x) + int(.5 * SR)]; y = np.zeros(len(w)); y[:len(x)] = x; y = y + wet * w; f = int(.25 * SR); y[-f:] *= np.linspace(1, 0, f); return unit(low(y, 6500))
A = [(720, 1), (1180, .75), (2500, .3)]; O = [(480, 1), (860, .7), (2400, .2)]; U = [(330, 1), (800, .5), (2200, .15)]
def claps(sec, seed, people_):
    r = np.random.default_rng(seed); x = np.zeros(int(sec * SR))
    for _ in range(people_):
        p = r.uniform(.1, .5)
        while p < sec - .1:
            n = 700; tone = r.uniform(900, 2100); c = band(r.standard_normal(n), tone * .7, tone * 1.7) * np.exp(-np.arange(n) / r.uniform(40, 90)); i = int(p * SR); m = min(n, len(x) - i); x[i:i + m] += unit(c)[:m] * r.uniform(.3, 1) * (1 - p / sec); p += r.uniform(.17, .3)
    return unit(x)
def roar(i): return unit(stand(people(2.6 + .2 * i, 70, 500 + i, (1.0, 1.28 - .05 * i), A, .22, 1.4), i) + .28 * np.pad(claps(2.6 + .2 * i, 600 + i, 34), (0, int(.5 * SR)))) * .86
def ooh(i): return stand(people(1.15, 55, 700 + i, (1.12, .80), [O, O, U, A][i], .07, .7, .25), 40 + i) * .72
def chant(i):
    """DRU - SO, DRU - SO, DRU - SO."""
    x = np.zeros(int(5.2 * SR)); r = np.random.default_rng(900 + i)
    for k in range(3 + i % 2):
        o = k * 1.18; d = band(r.standard_normal(int(.03 * SR)), 180, 1600) * np.linspace(1, 0, int(.03 * SR)); s = high(r.standard_normal(int(.13 * SR)), 4300) * np.hanning(int(.13 * SR))
        for layer, at, g in ((unit(d), o, .5), (people(.42, 60, 1000 + i * 10 + k, (1, 1.02), U, .03, .16, .15), o + .02, .9), (unit(s), o + .40, .20), (people(.52, 60, 1100 + i * 10 + k, (1.02, .97), O, .03, .26, .15), o + .50, 1.)):
            j = int(at * SR); m = min(len(layer), len(x) - j); x[j:j + m] += layer[:m] * g
    return stand(x[:int((1.2 * (3 + i % 2) + .3) * SR)], 60 + i, .7) * .85
CROWD = {**{f'roar_{i}': (lambda i=i: save(f'roar_{i}', roar(i))) for i in range(4)}, **{f'ooh_{i}': (lambda i=i: save(f'ooh_{i}', ooh(i))) for i in range(4)}, **{f'chant_{i}': (lambda i=i: save(f'chant_{i}', chant(i))) for i in range(2)}}

if __name__ == '__main__':
    todo = {**TRACKS, **CROWD}
    for name in sys.argv[1:] or todo: todo[name](); print(name)
