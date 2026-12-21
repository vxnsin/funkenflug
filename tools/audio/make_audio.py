"""Erzeugt alle Sounds und Musikstücke im 8-Bit-Stil (Rechteck, Dreieck, Rauschen) mit reinem Python.

Aufruf:  python3 tools/audio/make_audio.py [name ...]
Schreibt WAV-Dateien (22050 Hz, mono, 8 Bit) nach assets/audio/sfx/ und assets/audio/music/.
Alles ist selbst komponiert, es werden keine fremden Aufnahmen benutzt.
"""
import math
import os
import random
import struct
import sys
import wave

SR = 22050
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SFX_DIR = os.path.join(ROOT, "assets", "audio", "sfx")
MUS_DIR = os.path.join(ROOT, "assets", "audio", "music")
os.makedirs(SFX_DIR, exist_ok=True)
os.makedirs(MUS_DIR, exist_ok=True)
rng = random.Random(42)


# ---------------------------------------------------------------- Grundbausteine
def freq(name):
    """'A4' -> Hz. Unterstützt # und b."""
    names = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
    n = names[name[0]]
    i = 1
    if name[i] == "#":
        n += 1; i += 1
    elif name[i] == "b":
        n -= 1; i += 1
    octave = int(name[i:])
    return 440.0 * 2 ** ((n + (octave - 4) * 12 - 9) / 12.0)


def wave_val(kind, ph, duty=0.5):
    if kind == "square":
        return 1.0 if ph < duty else -1.0
    if kind == "tri":
        return 4.0 * abs(ph - 0.5) - 1.0
    if kind == "saw":
        return 2.0 * ph - 1.0
    return 0.0


def tone(f, dur, kind="square", duty=0.5, vol=0.5, slide=0.0, attack=0.003, decay=6.0, vibrato=0.0):
    """Ein Ton. decay: je größer, desto schneller verklingt er. slide in Hz pro Sekunde."""
    n = int(dur * SR)
    out = []
    ph = 0.0
    for i in range(n):
        t = i / SR
        fr = f + slide * t
        if vibrato:
            fr *= 1.0 + 0.012 * math.sin(t * 6.0 * math.tau * vibrato)
        ph = (ph + fr / SR) % 1.0
        a = min(1.0, t / attack) if attack else 1.0
        rel = min(1.0, (dur - t) / 0.01)
        env = a * math.exp(-decay * t / max(dur, 0.01)) * max(rel, 0.0)
        out.append(wave_val(kind, ph, duty) * vol * env)
    return out


def noise(dur, vol=0.5, decay=5.0, lp=1.0, slide=0.0):
    """Rauschen mit einfachem Tiefpass (lp 0..1, kleiner = dumpfer)."""
    n = int(dur * SR)
    out = []
    y = 0.0
    for i in range(n):
        t = i / SR
        x = rng.uniform(-1, 1)
        k = max(0.02, min(1.0, lp + slide * t))
        y += (x - y) * k
        out.append(y * vol * math.exp(-decay * t / max(dur, 0.01)))
    return out


def silence(dur):
    return [0.0] * int(dur * SR)


def mix(*tracks):
    n = max(len(t) for t in tracks)
    out = [0.0] * n
    for t in tracks:
        for i, v in enumerate(t):
            out[i] += v
    return out


def cat(*tracks):
    out = []
    for t in tracks:
        out += t
    return out


def at(track, start, into):
    """Schreibt track ab Zeit start (s) in into (Liste wird verlängert)."""
    s = int(start * SR)
    if len(into) < s + len(track):
        into.extend([0.0] * (s + len(track) - len(into)))
    for i, v in enumerate(track):
        into[s + i] += v


def save(path, samples, peak=0.9):
    m = max(1e-9, max(abs(v) for v in samples))
    g = min(1.0, peak / m) if m > peak else 1.0
    data = bytearray()
    for v in samples:
        q = int(max(-1.0, min(1.0, v * g)) * 127) + 128
        data.append(q)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(1)
        w.setframerate(SR)
        w.writeframes(bytes(data))


# ---------------------------------------------------------------- Soundeffekte
def arp(notes, step, kind="square", vol=0.4, dur=None, duty=0.5, decay=5.0):
    out = []
    for i, n in enumerate(notes):
        at(tone(freq(n), dur or step * 1.4, kind, duty, vol, decay=decay), i * step, out)
    return out


SFX = {}


def sfx(name):
    def d(fn):
        SFX[name] = fn
        return fn
    return d


@sfx("ui_hover")
def _(): return tone(1400, 0.035, "square", 0.25, 0.25, decay=4)


@sfx("ui_click")
def _(): return arp(["E5", "B5"], 0.045, "square", 0.35, 0.06, 0.25)


@sfx("ui_back")
def _(): return arp(["B4", "E4"], 0.05, "square", 0.35, 0.07, 0.5)


@sfx("ui_confirm")
def _(): return arp(["C5", "E5", "G5", "C6"], 0.05, "square", 0.35, 0.08, 0.25)


@sfx("ui_error")
def _(): return mix(tone(110, 0.22, "square", 0.5, 0.4, slide=-60, decay=3), tone(116, 0.22, "square", 0.5, 0.3, slide=-60, decay=3))


@sfx("dialog_blip")
def _(): return tone(520, 0.045, "square", 0.5, 0.22, decay=3)


@sfx("dialog_blip_high")
def _(): return tone(780, 0.045, "square", 0.5, 0.22, decay=3)


@sfx("dialog_blip_low")
def _(): return tone(330, 0.05, "square", 0.5, 0.25, decay=3)


@sfx("interact")
def _(): return mix(arp(["B5", "E6"], 0.06, "square", 0.3, 0.2, 0.5, 4.0), tone(247, 0.1, "tri", vol=0.3))


@sfx("pickup")
def _(): return arp(["E5", "G5", "B5", "E6", "G6"], 0.045, "square", 0.3, 0.1, 0.25)


@sfx("stamp")
def _():
    thump = mix(tone(90, 0.12, "tri", vol=0.7, slide=-300, decay=8), noise(0.08, 0.4, 10, 0.3))
    out = list(thump)
    at(arp(["G5", "C6", "E6", "G6"], 0.06, "square", 0.28, 0.18, 0.25, 3.0), 0.12, out)
    return out


@sfx("door_open")
def _(): return mix(noise(0.3, 0.3, 3.0, 0.15, 0.4), tone(180, 0.3, "saw", vol=0.2, slide=120, decay=3), tone(90, 0.12, "tri", vol=0.4, slide=-100))


@sfx("door_close")
def _(): return cat(noise(0.08, 0.3, 4, 0.2), mix(tone(70, 0.16, "tri", vol=0.8, slide=-180, decay=7), noise(0.12, 0.5, 9, 0.12)))


@sfx("door_locked")
def _(): return cat(tone(200, 0.05, "square", 0.5, 0.35, decay=3), silence(0.04), tone(160, 0.07, "square", 0.5, 0.35, decay=3))


@sfx("step_1")
def _(): return noise(0.07, 0.35, 8, 0.12)


@sfx("step_2")
def _(): return noise(0.07, 0.33, 8, 0.16)


@sfx("step_3")
def _(): return noise(0.07, 0.3, 8, 0.1)


@sfx("spray")
def _():
    # lange Rauschsprühung, als Schleife nutzbar
    return noise(1.0, 0.45, 0.0, 0.85)


@sfx("fire_loop")
def _():
    out = noise(2.0, 0.22, 0.0, 0.08)
    for i in range(24):
        at(noise(0.03, 0.45, 8, 0.8), rng.uniform(0, 1.9), out)
    return out


@sfx("alarm_loop")
def _():
    return cat(tone(880, 0.25, "square", 0.5, 0.35, decay=0.3), tone(660, 0.25, "square", 0.5, 0.35, decay=0.3)) * 2


@sfx("martinshorn_loop")
def _():
    # Tatü-Tata: zwei Töne im Wechsel (etwa a' und d''), mit etwas Vibrato wie ein echtes Horn
    def horn(f):
        return mix(tone(f, 0.62, "square", 0.35, 0.32, attack=0.02, decay=0.15, vibrato=0.5),
                   tone(f * 2, 0.62, "tri", vol=0.12, attack=0.02, decay=0.15))
    return cat(horn(440), horn(587)) * 2


@sfx("fanfare")
def _():
    a = arp(["C5", "C5", "C5", "G5"], 0.13, "square", 0.32, 0.12, 0.5, 2.0)
    b = mix(tone(freq("C6"), 0.7, "square", 0.5, 0.3, decay=1.5, vibrato=0.6), tone(freq("E5"), 0.7, "tri", vol=0.25, decay=1.5), tone(freq("G4"), 0.7, "tri", vol=0.2, decay=1.5))
    return cat(a, silence(0.04), b)


@sfx("ringtone_loop")
def _():
    # FireOS-Klingelton: zwei schnelle Glocken-Triller (wie ein Telefon), darüber ein kleines Glockenspiel-Motiv
    def trill(dur):
        parts = []
        n = int(dur / 0.04)
        for i in range(n):
            f = 1320 if i % 2 == 0 else 1660
            parts.append(mix(tone(f, 0.04, "tri", vol=0.32, decay=0.5), tone(f * 2, 0.04, "square", 0.5, 0.06, decay=1.0)))
        return cat(*parts)
    bell = arp(["G5", "C6", "E6", "G6"], 0.11, "tri", 0.42, 0.3, 0.5, 2.5)
    return cat(mix(trill(0.9), bell), silence(0.22), trill(0.9), silence(1.3))


@sfx("smoke_detector")
def _():
    one = cat(tone(3100, 0.12, "square", 0.5, 0.25, decay=0.2), silence(0.06))
    return one * 3


@sfx("phone_dial")
def _(): return arp(["E5", "G5", "E5", "G5", "C6"], 0.06, "square", 0.25, 0.05, 0.5, 2.0)


@sfx("success")
def _(): return arp(["C5", "E5", "G5", "C6", "G5", "C6", "E6", "G6"], 0.09, "square", 0.3, 0.14, 0.25, 3.0)


@sfx("fail")
def _(): return arp(["G4", "E4", "C4", "G3"], 0.13, "square", 0.3, 0.22, 0.5, 3.0)


@sfx("os_boot")
def _():
    out = []
    at(arp(["C4", "G4", "C5", "E5", "G5", "C6"], 0.11, "tri", 0.5, 0.2, 0.5, 2.0), 0.0, out)
    at(arp(["C4", "E4", "G4"], 0.0001, "square", 0.2, 1.4, 0.25, 2.0), 0.55, out)
    return out


@sfx("os_shutdown")
def _(): return arp(["G5", "E5", "C5", "G4", "C4"], 0.1, "tri", 0.5, 0.18, 0.5, 2.0)


@sfx("window_open")
def _(): return arp(["C5", "G5"], 0.035, "square", 0.25, 0.05, 0.25, 4.0)


@sfx("window_close")
def _(): return arp(["G5", "C5"], 0.035, "square", 0.25, 0.05, 0.25, 4.0)


@sfx("key_tick")
def _(): return mix(tone(1800, 0.02, "square", 0.5, 0.2, decay=4), noise(0.015, 0.2, 6, 0.6))


@sfx("mail")
def _(): return arp(["E6", "C6", "G6"], 0.08, "tri", 0.5, 0.1, 0.5, 3.0)


@sfx("loading_done")
def _(): return arp(["G5", "C6", "E6", "G6"], 0.06, "square", 0.28, 0.12, 0.25, 3.0)


@sfx("extinguish_hiss")
def _(): return noise(0.5, 0.4, 3.0, 0.7, -0.5)


@sfx("whoosh")
def _(): return noise(0.25, 0.3, 4.0, 0.1, 2.5)


# ---------------------------------------------------------------- Musik
NOTE_IDX = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]


def chord_notes(root, kind, octave):
    ri = NOTE_IDX.index(root)
    iv = {"min": [0, 3, 7], "maj": [0, 4, 7], "dom7": [0, 4, 7, 10], "min7": [0, 3, 7, 10], "dim": [0, 3, 6]}[kind]
    res = []
    for i in iv:
        s = ri + i
        res.append(NOTE_IDX[s % 12] + str(octave + s // 12))
    return res


def drums(bars, bpm, pattern):
    spb = 60.0 / bpm
    out = []
    for bar in range(bars):
        for step, kind in pattern:
            t = (bar * 4 + step) * spb
            if kind == "k":
                at(mix(tone(150, 0.14, "tri", vol=0.7, slide=-700, decay=7), noise(0.02, 0.2, 5)), t, out)
            elif kind == "s":
                at(mix(noise(0.14, 0.5, 6, 0.55), tone(220, 0.07, "tri", vol=0.3, decay=5)), t, out)
            elif kind == "h":
                at(noise(0.04, 0.22, 7, 0.9), t, out)
            elif kind == "o":
                at(noise(0.16, 0.2, 4, 0.9), t, out)
    return out


def song(bpm, prog, lead_pats, bass_style, arp_style, drum_pattern, lead_kind="square", lead_duty=0.25,
         lead_vol=0.28, arp_vol=0.12, bass_vol=0.3, lead_octave=5, repeats=1, swing=0.0):
    """prog: Liste (Wurzel, Art) je ein Takt. lead_pats: Liste von Takt-Mustern [(Akkordton-Index, Beats, Oktavversatz)]"""
    spb = 60.0 / bpm
    bars = len(prog)
    L, A, B = [], [], []
    for bi, (root, kind) in enumerate(prog):
        t0 = bi * 4 * spb
        ch = chord_notes(root, kind, lead_octave)
        # Melodie
        pat = lead_pats[bi % len(lead_pats)]
        t = 0.0
        for (idx, beats, oct_off) in pat:
            if idx is not None:
                nn = ch[idx % len(ch)]
                f = freq(nn) * (2 ** oct_off) * (2 ** (idx // len(ch)))
                at(tone(f, beats * spb * 0.92, lead_kind, lead_duty, lead_vol, decay=2.2, vibrato=0.6 if beats >= 1.5 else 0), t0 + t * spb, L)
            t += beats
        # Arpeggio (Sechzehntel)
        ac = chord_notes(root, kind, lead_octave - 1)
        order = {"up": [0, 1, 2, 1], "updown": [0, 1, 2, 3 if len(ac) > 3 else 1, 2, 1], "wide": [0, 2, 1, 2]}[arp_style]
        for s in range(16):
            n = ac[order[s % len(order)] % len(ac)]
            at(tone(freq(n), spb * 0.2, "square", 0.125, arp_vol, decay=4), t0 + s * 0.25 * spb, A)
        # Bass
        bn = chord_notes(root, kind, 2)[0]
        bf = freq(bn)
        if bass_style == "eighths":
            for s in range(8):
                f = bf * (2 if s % 4 == 3 else 1)
                at(tone(f, spb * 0.45, "tri", 0.5, bass_vol, decay=1.5), t0 + s * 0.5 * spb, B)
        elif bass_style == "walk":
            fifth = bf * 1.5
            for s, f in enumerate([bf, bf, fifth, bf, bf * 2, bf, fifth, bf * 1.26]):
                at(tone(f, spb * 0.47, "tri", 0.5, bass_vol, decay=1.5), t0 + s * 0.5 * spb, B)
        else:  # halbe Noten
            for s in range(2):
                at(tone(bf, spb * 1.9, "tri", 0.5, bass_vol, decay=1.0), t0 + s * 2 * spb, B)
    D = drums(bars, bpm, drum_pattern) if drum_pattern else []
    tracks = [x for x in (L, A, B, D) if x]
    return mix(*tracks)


MUSIC = {}


def music(name):
    def d(fn):
        MUSIC[name] = fn
        return fn
    return d


H = 0.5  # halbe Beats
LEAD_A = [
    [(2, 1, 0), (1, 0.5, 0), (2, 0.5, 0), (3, 1, 0), (2, 1, 0)],
    [(0, 1.5, 1), (2, 0.5, 0), (1, 1, 0), (0, 1, 0)],
    [(2, 0.5, 0), (3, 0.5, 0), (2, 1, 0), (1, 1, 0), (None, 1, 0)],
    [(0, 1, 1), (2, 1, 1), (1, 1, 1), (0, 1, 1)],
]
LEAD_B = [
    [(0, 0.5, 1), (1, 0.5, 1), (2, 0.5, 1), (1, 0.5, 1), (0, 1, 1), (2, 1, 0)],
    [(1, 0.5, 1), (2, 0.5, 1), (3, 1, 1), (2, 1, 1), (0, 1, 1)],
    [(2, 1, 1), (3, 0.5, 1), (2, 0.5, 1), (1, 1, 1), (0, 1, 1)],
    [(0, 2, 1), (None, 0.5, 0), (2, 0.5, 0), (1, 0.5, 0), (0, 0.5, 0)],
]
DR_ROCK = [(0, "k"), (0.5, "h"), (1, "s"), (1.5, "h"), (2, "k"), (2.5, "h"), (3, "s"), (3.5, "h"), (3.75, "k")]
DR_CALM = [(0, "k"), (1, "h"), (2, "s"), (3, "h"), (3.5, "h")]


# ---------------------------------------------------------------- Nu-Metal-Stück (Drop D, 150 BPM)
def gtr(f, dur, vol=0.5, mute=True):
    """Verzerrte Gitarre aus Sägezahn, Rechteck und Oktave. mute=True: kurzer, gedämpfter Anschlag (Palm Mute)."""
    n = int(dur * SR)
    out = []
    p1 = p2 = p3 = 0.0
    k = 3.2 if mute else 1.6
    for i in range(n):
        t = i / SR
        p1 = (p1 + f / SR) % 1.0
        p2 = (p2 + f * 1.006 / SR) % 1.0
        p3 = (p3 + f * 2.0 / SR) % 1.0
        x = (2 * p1 - 1) * 0.5 + (1.0 if p2 < 0.5 else -1.0) * 0.28 + (2 * p3 - 1) * 0.18
        env = min(1.0, t / 0.0015) * math.exp(-k * t / max(dur, 0.01)) * min(1.0, (dur - t) / 0.006)
        out.append(x * env * vol)
    return out


def power(root_hz, dur, vol=0.4, mute=False):
    return mix(gtr(root_hz, dur, vol, mute), gtr(root_hz * 1.4983, dur, vol * 0.85, mute), gtr(root_hz * 2.0, dur, vol * 0.7, mute))


def distort(track, drive=2.6, gain=0.55):
    return [math.tanh(v * drive) * gain for v in track]


D2 = 73.416
BPM_M = 100
SL = 60.0 / BPM_M / 4.0   # Länge eines Sechzehntels


def semi(base, n):
    return base * 2 ** (n / 12.0)


# Nu-Metal-Riffs (Drop D, synkopiert, mit Pausen): 0 = tiefes D
V1 = [0, 0, None, 0, None, 0, None, None, 3, None, 3, None, 0, None, 0, 0]
V2 = [0, 0, None, 0, None, 0, None, None, 5, None, 5, None, 3, 3, None, None]
V3 = [0, None, None, None, None, None, None, None, None, None, None, None, 0, 0, 3, 5]
BD = [0, None, None, None, None, None, 0, 0, None, None, None, None, 3, None, None, None]
BD2 = [0, None, None, 0, None, None, None, None, 5, None, None, 5, None, 3, None, 0]


def pre_pattern(shift):
    return [shift if (i % 4) != 3 or i == 15 else shift + 12 for i in range(16)]


def drum_bar(style, fill=False):
    out = []

    def hit(kind, slot, vol=1.0):
        t = slot * SL
        if kind == "k":
            at(mix(tone(135, 0.13, "tri", vol=0.85 * vol, slide=-800, decay=7), noise(0.015, 0.35 * vol, 6, 0.9)), t, out)
        elif kind == "s":
            at(mix(noise(0.17, 0.62 * vol, 6, 0.6), tone(190, 0.09, "tri", vol=0.4 * vol, decay=5)), t, out)
        elif kind == "h":
            at(noise(0.035, 0.2 * vol, 7, 0.95), t, out)
        elif kind == "c":
            at(noise(1.1, 0.34 * vol, 3.2, 0.95), t, out)
        elif kind == "t":
            at(tone(165 - slot * 3, 0.16, "tri", vol=0.6 * vol, slide=-160, decay=5), t, out)
    if style == "verse":
        for s_ in (0, 2, 6, 10):
            hit("k", s_)
        for s_ in (4, 12):
            hit("s", s_)
        for s_ in range(0, 16, 2):
            hit("h", s_, 0.8)
    elif style == "pre":
        for s_ in range(0, 16, 2):
            hit("k", s_)
        for s_ in (4, 12):
            hit("s", s_)
        for s_ in (12, 13, 14, 15):
            hit("s", s_, 0.8)
        for s_ in range(0, 16, 2):
            hit("h", s_, 0.7)
    elif style == "chorus":
        for s_ in (0, 3, 6, 8, 11, 14):
            hit("k", s_)
        for s_ in (4, 12):
            hit("s", s_)
        hit("c", 0)
        hit("c", 8, 0.7)
        for s_ in range(0, 16, 2):
            hit("h", s_, 0.5)
    elif style == "break":
        for s_ in (0, 3, 6, 8):
            hit("k", s_)
        hit("s", 8)
        hit("c", 0, 0.9)
        for s_ in (12, 14):
            hit("k", s_)
    elif style.startswith("soft"):
        lvl = 0.35 + 0.15 * int(style[4:])
        for s_ in (0, 8):
            hit("k", s_, lvl)
        for s_ in range(0, 16, 2):
            hit("h", s_, lvl * 0.7)
        if style == "soft3":
            hit("s", 12, 0.5)
    elif style == "intro":
        for s_ in (0, 4, 8, 10, 12, 14):
            hit("k", s_)
        for s_ in (4, 12):
            hit("s", s_)
        hit("c", 0)
    if fill:
        for i, s_ in enumerate((12, 13, 14, 15)):
            hit("t", s_, 0.9)
            hit("s", s_, 0.45)
    return out


@music("theme_menu")
def _():
    # Aufbau: Intro (nur beim ersten Mal), Strophe, Aufbau, Refrain, Strophe, Aufbau, Refrain, langer Breakdown,
    # Refrain, Breakdown. Die Schleife springt danach zurück an den Anfang der ersten Strophe (MENU_LOOP_BARS).
    sections = []
    sections += [("soft", [0, 1, 2, 3], None)]   # ruhiger Anfang: nur Arpeggio, Bass, leise Drums
    sections += [("verse", [V1, V2, V1, V3], None)]
    sections += [("pre", [pre_pattern(0), pre_pattern(3), pre_pattern(5), pre_pattern(7)], None)]
    sections += [("chorus", [8, 11, 15, 10], "chorus")]   # Wurzeln der Powerchords: Bb, D#?, siehe unten
    sections += [("verse", [V1, V2, V1, V3], None)]
    sections += [("pre", [pre_pattern(0), pre_pattern(3), pre_pattern(5), pre_pattern(7)], None)]
    sections += [("chorus", [8, 11, 15, 10], "chorus")]
    sections += [("break", [BD, BD, BD2, BD2, BD, BD, BD2, BD2], None)]
    sections += [("chorus", [8, 11, 15, 10], "chorus")]
    sections += [("break", [BD, BD, BD2, BD2, BD, BD, BD2, BD2], "lead")]
    G, BASS, DR, LEAD = [], [], [], []
    bar_i = 0
    chorus_n = 0
    for kind, bars, extra in sections:
        for bi, b in enumerate(bars):
            t0 = bar_i * 16 * SL
            last = bi == len(bars) - 1
            if kind == "soft":
                # leises Arpeggio über Dm - Bb - F - C, wird von Takt zu Takt etwas lauter
                chords = [["D4", "F4", "A4", "D5"], ["A#3", "D4", "F4", "A#4"], ["F4", "A4", "C5", "F5"], ["C4", "E4", "G4", "C5"]][bi]
                for si in range(16):
                    nn = chords[[0, 1, 2, 3, 2, 1][si % 6] if si % 8 < 6 else (si % 4)]
                    at(tone(freq(nn), SL * 1.6, "square", 0.25, 0.07 + 0.02 * bi, decay=3.0), t0 + si * SL, LEAD)
                root = [0, -4, 3, -2][bi]
                at(tone(semi(D2, root), SL * 15, "tri", vol=0.18 + 0.06 * bi, decay=0.8), t0, BASS)
                at(drum_bar("soft%d" % bi, fill=last), t0, DR)
            elif kind == "chorus":
                root = [0 + 12, -4 + 12, 3 + 12, -2 + 12][bi]       # Dm, Bb, F, C (eine Oktave höher, offen)
                f = semi(D2, root)
                at(power(f, SL * 6.0, 0.42), t0, G)
                at(power(f, SL * 2.0, 0.42, True), t0 + 6 * SL, G)
                at(power(f, SL * 6.0, 0.42), t0 + 8 * SL, G)
                at(power(f, SL * 2.0, 0.42, True), t0 + 14 * SL, G)
                for slot in (0, 8):
                    at(tone(semi(D2, root - 12 + 12), SL * 7.5, "tri", vol=0.38, decay=1.6), t0 + slot * SL, BASS)
                # Leadmelodie
                mel = [[("A4", 0, 8), ("D5", 8, 4), ("C5", 12, 4)], [("D5", 0, 8), ("F5", 8, 4), ("E5", 12, 4)],
                       [("C5", 0, 6), ("A4", 6, 2), ("C5", 8, 8)], [("G4", 0, 4), ("E5", 4, 4), ("D5", 8, 4), ("C5", 12, 4)]][bi]
                for n_, st, ln in mel:
                    at(tone(freq(n_), SL * ln * 0.95, "square", 0.25, 0.2, decay=1.8, vibrato=0.7), t0 + st * SL, LEAD)
                    at(tone(freq(n_) * 0.5, SL * ln * 0.95, "square", 0.5, 0.09, decay=1.8), t0 + st * SL, LEAD)
                at(drum_bar("chorus", fill=last), t0, DR)
            else:
                if kind == "pre":
                    pat = b
                    mute = True
                else:
                    pat = b
                    mute = True
                for si, nn in enumerate(pat):
                    if nn is None:
                        continue
                    f = semi(D2, nn)
                    # gleiche Töne hintereinander kurz halten, damit es "chuggt"
                    at(mix(gtr(f, SL * 0.92, 0.5, mute), gtr(f * 1.4983, SL * 0.92, 0.32, mute)), t0 + si * SL, G)
                    at(tone(f * 0.5 if nn > 7 else f, SL * 0.9, "tri", vol=0.4, decay=3.0), t0 + si * SL, BASS)
                style = {"intro": "intro", "verse": "verse", "pre": "pre", "break": "break"}[kind]
                at(drum_bar(style, fill=last and kind in ("pre", "break")), t0, DR)
                # zweite Hälfte des Breakdowns: Leadstimme darüber, beim zweiten Breakdown von Anfang an
                if kind == "break" and (bi >= 4 or extra == "lead"):
                    mel = [[("D5", 0, 6), ("F5", 6, 2), ("E5", 8, 4), ("D5", 12, 4)], [("A5", 0, 8), ("G5", 8, 4), ("F5", 12, 4)],
                           [("F5", 0, 6), ("E5", 6, 2), ("D5", 8, 4), ("C5", 12, 4)], [("D5", 0, 12), ("A4", 12, 4)]][bi % 4]
                    for n_, st, ln in mel:
                        at(tone(freq(n_), SL * ln * 0.95, "square", 0.25, 0.17, decay=1.6, vibrato=0.8), t0 + st * SL, LEAD)
                        at(tone(freq(n_) * 2, SL * ln * 0.95, "tri", 0.5, 0.06, decay=1.6), t0 + st * SL, LEAD)
                if kind == "verse" and last:
                    # Plattenteller-Scratches vor dem Aufbau
                    for si, (f0, sl) in enumerate([(1400, -9000), (500, 7000), (1200, -8000), (600, 9000), (1500, -12000), (400, 10000)]):
                        at(tone(f0, SL * 0.9, "square", 0.5, 0.16, slide=sl, decay=2.5), t0 + (4 + si * 2) * SL, LEAD)
                if kind == "pre":
                    # steigende Sechzehntel-Arpeggios als Spannung
                    for si in range(16):
                        nn = ["A4", "D5", "F5", "A5"][si % 4]
                        at(tone(freq(nn), SL * 0.8, "square", 0.125, 0.05 + 0.012 * bi, decay=4), t0 + si * SL, LEAD)
            bar_i += 1
    out = mix(distort(G, 2.8, 0.62), BASS, DR, LEAD)
    out = [math.tanh(v * 1.25) * 0.8 for v in out]   # Lautheit anheben, Spitzen (Becken) weich begrenzen
    # Nahtlose Schleife: alles, was über das Ende hinausklingt (Becken, Akkorde), kommt an den Anfang zurück
    # (sonst wird das Stück am Ende hart abgeschnitten und der Neustart klingt "mitten drin").
    loop_len = int(bar_i * 16 * SL * SR)
    loop_start = int(MENU_LOOP_BARS * 16 * SL * SR)   # Schleife beginnt an der ersten Strophe, das ruhige Intro kommt nur einmal
    tail = out[loop_len:]
    out = out[:loop_len]
    for i, v in enumerate(tail):
        if loop_start + i < len(out):
            out[loop_start + i] += v
    fade = int(0.004 * SR)
    for i in range(fade):          # winzige Einblendung am Anfang und Ausblendung am Ende gegen Klicks
        out[i] *= i / fade
        out[-1 - i] *= i / fade
    print("theme_menu: %.1f s, Schleife ab %.2f s" % (len(out) / SR, loop_start / SR))
    return out


MENU_LOOP_BARS = 4


@music("theme_lobby")
def _():
    prog = [("C", "maj"), ("A", "min"), ("F", "maj"), ("G", "maj"), ("C", "maj"), ("E", "min"), ("F", "maj"), ("G", "dom7")] * 2
    pats = [
        [(0, 1, 0), (2, 1, 0), (1, 1, 0), (2, 1, 0)],
        [(2, 1.5, 0), (1, 0.5, 0), (0, 1, 0), (None, 1, 0)],
        [(1, 1, 0), (2, 1, 0), (3, 1, 0), (2, 1, 0)],
        [(0, 2, 1), (2, 1, 0), (1, 1, 0)],
    ]
    return song(96, prog, pats, "half", "wide", DR_CALM, lead_kind="tri", lead_duty=0.5, lead_vol=0.34, arp_vol=0.1, bass_vol=0.3, lead_octave=5)


@music("theme_os")
def _():
    prog = [("A", "min7"), ("D", "min7"), ("G", "dom7"), ("C", "maj")] * 3
    pats = [
        [(2, 1.5, 0), (None, 0.5, 0), (0, 1, 0), (1, 1, 0)],
        [(1, 1, 0), (2, 1, 0), (3, 2, 0)],
    ]
    return song(78, prog, pats, "half", "updown", [(0, "k"), (2, "s"), (1, "h"), (3, "h")], lead_kind="tri", lead_vol=0.3, arp_vol=0.09, bass_vol=0.26, lead_octave=4)


@music("theme_feier")
def _():
    # Abschlussfeier: fröhlich, schnell, Dur, mit Partytrommeln
    prog = [("C", "maj"), ("G", "maj"), ("A", "min"), ("F", "maj"), ("C", "maj"), ("F", "maj"), ("G", "dom7"), ("C", "maj")] * 2
    pats = [
        [(0, 0.5, 0), (1, 0.5, 0), (2, 0.5, 0), (0, 0.5, 1), (2, 1, 0), (1, 1, 0)],
        [(2, 0.5, 0), (1, 0.5, 0), (0, 1, 0), (2, 1, 0), (None, 1, 0)],
        [(0, 0.5, 1), (2, 0.5, 0), (1, 0.5, 0), (2, 0.5, 0), (0, 2, 1)],
        [(1, 1, 0), (2, 0.5, 0), (3, 0.5, 0), (2, 1, 0), (0, 1, 1)],
    ]
    return song(138, prog, pats, "walk", "up", DR_ROCK, lead_kind="square", lead_duty=0.25, lead_vol=0.27, arp_vol=0.1, bass_vol=0.3, lead_octave=5)


# ---------------------------------------------------------------- Eine eigene Musik je Mission
# Jedes Stück: Teil A (8 Takte) + Teil B (8 Takte), zweimal → 32 Takte, nahtlose Schleife.
def mission_song(bpm, a, b, pats_a, pats_b, bass, arp_style, drum, **kw):
    part_a = song(bpm, a, pats_a, bass, arp_style, drum, **kw)
    part_b = song(bpm, b, pats_b, bass, arp_style, drum, **kw)
    bar = int(4 * 60.0 / bpm * SR)
    la, lb = bar * len(a), bar * len(b)
    out = [0.0] * (2 * (la + lb))
    pos = 0
    for part, ln in ((part_a, la), (part_b, lb), (part_a, la), (part_b, lb)):
        for i, v in enumerate(part):
            j = (pos + i) % len(out)  # Nachklang am Ende läuft weich in den Anfang
            out[j] += v
        pos += ln
    return out


DR_MARCH = [(0, "k"), (0.5, "h"), (1, "s"), (1.75, "s"), (2, "k"), (2.5, "h"), (3, "s"), (3.5, "h")]
DR_DRIVE = [(0, "k"), (0.5, "k"), (1, "s"), (1.5, "h"), (2, "k"), (2.5, "k"), (3, "s"), (3.25, "s"), (3.5, "h"), (3.75, "h")]
DR_SNEAK = [(0, "k"), (1.5, "h"), (2, "s"), (3, "h"), (3.75, "h")]
DR_NIGHT = [(0, "k"), (2.5, "k"), (3, "s")]


@music("theme_m0")  # Grundlagen: locker, freundlich
def _():
    a = [("D", "maj"), ("B", "min"), ("G", "maj"), ("A", "maj")] * 2
    b = [("G", "maj"), ("A", "maj"), ("F#", "min"), ("B", "min"), ("G", "maj"), ("E", "min"), ("A", "maj"), ("A", "dom7")]
    pa = [[(0, 1, 0), (1, 1, 0), (2, 1, 0), (1, 1, 0)], [(2, 1.5, 0), (1, 0.5, 0), (0, 2, 0)]]
    pb = [[(2, 0.5, 0), (1, 0.5, 0), (0, 1, 0), (2, 1, 0), (0, 1, 1)], [(0, 2, 1), (2, 1, 0), (None, 1, 0)]]
    return mission_song(104, a, b, pa, pb, "half", "wide", DR_CALM, lead_kind="tri", lead_vol=0.32, arp_vol=0.09, bass_vol=0.28, lead_octave=5)


@music("theme_m1")  # Branddreieck: neugierig, Rätsel-Stimmung
def _():
    a = [("F", "maj"), ("D", "min"), ("A#", "maj"), ("C", "maj")] * 2
    b = [("D", "min"), ("A", "min"), ("A#", "maj"), ("F", "maj"), ("G", "min"), ("A", "min"), ("A#", "maj"), ("C", "dom7")]
    pa = [[(0, 0.5, 0), (2, 0.5, 0), (1, 1, 0), (2, 0.5, 0), (0, 0.5, 1), (2, 1, 0)], [(1, 1, 0), (0, 1, 0), (None, 1, 0), (2, 1, 0)]]
    pb = [[(0, 1, 1), (2, 1, 0), (1, 1.5, 0), (None, 0.5, 0)], [(2, 0.5, 0), (3, 0.5, 0), (2, 0.5, 0), (1, 0.5, 0), (0, 2, 0)]]
    return mission_song(110, a, b, pa, pb, "eighths", "up", DR_CALM, lead_kind="square", lead_duty=0.5, lead_vol=0.22, arp_vol=0.08, bass_vol=0.26, lead_octave=5)


@music("theme_m2")  # Gefahren-Detektiv: schleichend, Moll
def _():
    a = [("A", "min"), ("A", "min7"), ("F", "maj"), ("E", "maj")] * 2
    b = [("D", "min"), ("A", "min"), ("D", "min"), ("E", "maj"), ("F", "maj"), ("D", "min"), ("B", "dim"), ("E", "dom7")]
    pa = [[(0, 0.5, 0), (None, 0.5, 0), (0, 0.5, 0), (1, 0.5, 0), (2, 1, 0), (None, 1, 0)], [(2, 0.5, 0), (1, 0.5, 0), (0, 1, 0), (None, 2, 0)]]
    pb = [[(2, 1, 0), (None, 0.5, 0), (1, 0.5, 0), (0, 1, 0), (1, 1, 0)], [(0, 0.5, 1), (2, 0.5, 0), (1, 0.5, 0), (0, 0.5, 0), (None, 2, 0)]]
    return mission_song(92, a, b, pa, pb, "walk", "wide", DR_SNEAK, lead_kind="tri", lead_vol=0.34, arp_vol=0.07, bass_vol=0.32, lead_octave=4)


@music("theme_m3")  # Akku-Alarm: elektrisch, angespannt
def _():
    a = [("E", "min"), ("C", "maj"), ("D", "maj"), ("B", "min")] * 2
    b = [("C", "maj"), ("D", "maj"), ("E", "min"), ("E", "min"), ("A", "min"), ("C", "maj"), ("B", "maj"), ("B", "dom7")]
    pa = [[(0, 0.25, 1), (0, 0.25, 0), (2, 0.5, 0), (1, 0.5, 0), (2, 0.5, 0), (0, 1, 1), (None, 1, 0)], [(2, 0.5, 0), (2, 0.5, 0), (1, 1, 0), (0, 2, 0)]]
    pb = [[(0, 0.5, 1), (2, 0.5, 0), (0, 0.5, 1), (1, 0.5, 1), (2, 2, 0)], [(1, 0.5, 0), (2, 0.5, 0), (3, 1, 0), (2, 1, 0), (1, 1, 0)]]
    return mission_song(132, a, b, pa, pb, "eighths", "updown", DR_ROCK, lead_kind="square", lead_duty=0.125, lead_vol=0.22, arp_vol=0.1, bass_vol=0.3, lead_octave=5)


@music("theme_m4")  # Fettbrand: Küche, hüpfend
def _():
    a = [("G", "maj"), ("C", "maj"), ("D", "maj"), ("G", "maj")] * 2
    b = [("E", "min"), ("C", "maj"), ("G", "maj"), ("D", "maj"), ("C", "maj"), ("D", "maj"), ("E", "min"), ("D", "dom7")]
    pa = [[(0, 0.5, 0), (1, 0.5, 0), (2, 0.5, 0), (1, 0.5, 0), (0, 1, 1), (2, 1, 0)], [(2, 0.5, 0), (None, 0.5, 0), (2, 0.5, 0), (1, 0.5, 0), (0, 2, 0)]]
    pb = [[(1, 1, 0), (2, 0.5, 0), (1, 0.5, 0), (0, 1, 0), (2, 1, 0)], [(0, 0.5, 1), (2, 0.5, 0), (0, 0.5, 1), (1, 0.5, 1), (0, 2, 1)]]
    return mission_song(122, a, b, pa, pb, "walk", "up", DR_ROCK, lead_kind="square", lead_duty=0.25, lead_vol=0.24, arp_vol=0.08, bass_vol=0.3, lead_octave=5)


@music("theme_m5")  # Ernstfall: dringend, schnell
def _():
    a = [("D", "min"), ("D", "min"), ("A#", "maj"), ("C", "maj")] * 2
    b = [("G", "min"), ("A#", "maj"), ("D", "min"), ("C", "maj"), ("G", "min"), ("A", "maj"), ("D", "min"), ("A", "dom7")]
    pa = [[(0, 0.5, 1), (0, 0.5, 1), (2, 0.5, 0), (0, 0.5, 1), (1, 1, 1), (0, 1, 1)], [(2, 1, 0), (1, 1, 0), (0, 0.5, 0), (1, 0.5, 0), (2, 1, 0)]]
    pb = [[(0, 1.5, 1), (2, 0.5, 0), (1, 1, 1), (0, 1, 1)], [(2, 0.5, 0), (1, 0.5, 0), (2, 0.5, 0), (0, 0.5, 1), (2, 2, 0)]]
    return mission_song(150, a, b, pa, pb, "eighths", "updown", DR_DRIVE, lead_kind="saw", lead_vol=0.18, arp_vol=0.09, bass_vol=0.32, lead_octave=5)


@music("theme_m6")  # Fluchtweg-Check: zielstrebiger Marsch
def _():
    a = [("A#", "maj"), ("F", "maj"), ("G", "min"), ("D#", "maj")] * 2
    b = [("D#", "maj"), ("F", "maj"), ("D", "min"), ("G", "min"), ("D#", "maj"), ("C", "min"), ("F", "maj"), ("F", "dom7")]
    pa = [[(0, 1, 0), (0, 0.5, 0), (1, 0.5, 0), (2, 1, 0), (0, 1, 1)], [(2, 1, 0), (1, 1, 0), (0, 2, 0)]]
    pb = [[(2, 0.5, 0), (2, 0.5, 0), (1, 0.5, 0), (2, 0.5, 0), (0, 2, 1)], [(1, 1, 0), (2, 1, 0), (0, 1, 1), (None, 1, 0)]]
    return mission_song(116, a, b, pa, pb, "half", "up", DR_MARCH, lead_kind="square", lead_duty=0.5, lead_vol=0.2, arp_vol=0.08, bass_vol=0.3, lead_octave=5)


@music("theme_m7")  # Brandschutzhelfer: heldenhaft
def _():
    a = [("C", "maj"), ("G", "maj"), ("A", "min"), ("F", "maj")] * 2
    b = [("F", "maj"), ("G", "maj"), ("E", "min"), ("A", "min"), ("F", "maj"), ("G", "maj"), ("C", "maj"), ("G", "dom7")]
    pa = [[(0, 1.5, 1), (2, 0.5, 0), (0, 1, 1), (1, 1, 1)], [(2, 1, 1), (1, 1, 1), (0, 2, 1)]]
    pb = [[(0, 0.5, 1), (1, 0.5, 1), (2, 1, 1), (1, 1, 1), (0, 1, 1)], [(2, 2, 1), (1, 1, 1), (0, 1, 1)]]
    return mission_song(126, a, b, pa, pb, "eighths", "updown", DR_ROCK, lead_kind="square", lead_duty=0.25, lead_vol=0.22, arp_vol=0.09, bass_vol=0.3, lead_octave=4)


@music("theme_m8")  # Nachtschicht: dunkel, geheimnisvoll
def _():
    a = [("F#", "min"), ("D", "maj"), ("F#", "min"), ("C#", "maj")] * 2
    b = [("B", "min"), ("D", "maj"), ("E", "maj"), ("F#", "min"), ("B", "min"), ("G#", "dim"), ("C#", "maj"), ("C#", "dom7")]
    pa = [[(0, 2, 0), (2, 1, 0), (1, 1, 0)], [(2, 1.5, 0), (None, 0.5, 0), (1, 2, 0)]]
    pb = [[(0, 1, 1), (2, 1, 0), (1, 2, 0)], [(2, 0.5, 0), (1, 0.5, 0), (0, 3, 0)]]
    return mission_song(84, a, b, pa, pb, "half", "updown", DR_NIGHT, lead_kind="tri", lead_vol=0.32, arp_vol=0.07, bass_vol=0.3, lead_octave=4)


@music("theme_m9")  # Räumungsübung: Schulhof, lebhaft und ordentlich
def _():
    a = [("E", "maj"), ("B", "maj"), ("C#", "min"), ("A", "maj")] * 2
    b = [("A", "maj"), ("B", "maj"), ("G#", "min"), ("C#", "min"), ("F#", "min"), ("B", "maj"), ("E", "maj"), ("B", "dom7")]
    pa = [[(0, 0.5, 1), (1, 0.5, 1), (2, 1, 1), (1, 0.5, 1), (0, 0.5, 1), (2, 1, 0)], [(2, 1, 1), (0, 1, 1), (1, 2, 1)]]
    pb = [[(2, 0.5, 0), (1, 0.5, 0), (0, 1, 1), (2, 1, 0), (1, 1, 0)], [(0, 1, 1), (1, 1, 1), (2, 2, 1)]]
    return mission_song(120, a, b, pa, pb, "eighths", "up", DR_MARCH, lead_kind="square", lead_duty=0.125, lead_vol=0.2, arp_vol=0.08, bass_vol=0.3, lead_octave=5)


@music("theme_m10")  # Erste Hilfe: ruhig, warm, konzentriert
def _():
    a = [("G", "maj"), ("E", "min"), ("C", "maj"), ("D", "maj")] * 2
    b = [("C", "maj"), ("D", "maj"), ("B", "min"), ("E", "min"), ("A", "min"), ("D", "maj"), ("G", "maj"), ("D", "dom7")]
    pa = [[(0, 1.5, 1), (1, 0.5, 1), (2, 2, 0)], [(1, 1, 1), (0, 1, 1), (2, 2, 0)]]
    pb = [[(2, 1, 0), (1, 1, 0), (0, 2, 1)], [(0, 0.5, 1), (1, 0.5, 1), (2, 1, 1), (1, 2, 1)]]
    return mission_song(98, a, b, pa, pb, "half", "updown", DR_SNEAK, lead_kind="tri", lead_vol=0.3, arp_vol=0.08, bass_vol=0.28, lead_octave=5)


@music("jingle_mission")
def _():
    return arp(["E5", "G5", "B5", "E6", "D6", "B5", "G5", "E5", "G5", "B5", "E6", "G6"], 0.12, "square", 0.3, 0.18, 0.25, 3.0)


if __name__ == "__main__":
    only = sys.argv[1:]
    for name, fn in SFX.items():
        if not only or name in only:
            save(os.path.join(SFX_DIR, name + ".wav"), fn(), 0.85)
    for name, fn in MUSIC.items():
        if not only or name in only:
            save(os.path.join(MUS_DIR, name + ".wav"), fn(), 0.8)
    print("ok")
