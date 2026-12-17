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


@music("theme_menu")
def _():
    # Em - C - G - D, dann Em - C - Am - B7: kämpferisch und hell
    prog = [("E", "min"), ("C", "maj"), ("G", "maj"), ("D", "maj"), ("E", "min"), ("C", "maj"), ("A", "min"), ("B", "dom7")] * 2
    a = song(138, prog[:8], LEAD_A, "eighths", "updown", DR_ROCK, lead_duty=0.25, lead_vol=0.26)
    b = song(138, prog[8:], LEAD_B, "walk", "up", DR_ROCK, lead_duty=0.5, lead_vol=0.24)
    return a + b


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
