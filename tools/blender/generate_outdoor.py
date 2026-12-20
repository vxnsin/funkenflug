"""Erzeugt alle Außenwelt-Modelle: Häuser, Pflanzen, Straße, Fahrzeuge und Props (Pixel-Look, 32 px/m).

Aufruf (aus dem Repo-Wurzelordner):
    Blender -b -P tools/blender/generate_outdoor.py [-- name1 name2 ...]

Schreibt assets/models/aussen_*.glb, haus_*.glb, ... und assets/blender/outdoor.blend.
Ursprung = Mitte am Boden, Vorderseite/Eingang = +Y (wird in Godot zu -Z).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pixlib import MODELS, model, run  # noqa: E402


# ---------------------------------------------------------------- Hilfen für Gebäude
_BLD = [10.0, 10.0]


def bld(w, d):
    """Merkt sich die Grundfläche des aktuellen Gebäudes, damit window() die Wandebene kennt."""
    _BLD[0], _BLD[1] = w, d


def window(m, side, pos, z, w=0.9, h=1.2, frame="weiss", glass="glas", sill=True):
    """Fenster auf einer Wand. side: '+y' vorn, '-y' hinten, '+x', '-x'. pos = Lage entlang der Wand."""
    ox = {"+y": (1, 0), "-y": (1, 0), "+x": (0, 1), "-x": (0, 1)}[side]
    nx = {"+y": (0, 1), "-y": (0, -1), "+x": (1, 0), "-x": (-1, 0)}[side]

    plane = _BLD[1] / 2 if side in ("+y", "-y") else _BLD[0] / 2

    def p(along, out):
        out += plane
        return (ox[0] * along + nx[0] * out, ox[1] * along + nx[1] * out)

    horizontal = side in ("+y", "-y")
    sw, sd = (w, 0.08) if horizontal else (0.08, w)
    # Rahmen
    x, y = p(pos, 0.0)
    m.box(sw + 0.1 * (1 if horizontal else 0), sd + 0.1 * (0 if horizontal else 1), h + 0.1, x, y, z - 0.05, frame)
    # Glas, leicht erhaben
    x, y = p(pos, 0.03)
    gw, gd = (w - 0.12, 0.05) if horizontal else (0.05, w - 0.12)
    m.box(gw, gd, h - 0.12, x, y, z + 0.06, glass)
    # Kreuz
    x, y = p(pos, 0.05)
    m.box(0.05 if horizontal else 0.03, 0.03 if horizontal else 0.05, h - 0.1, x, y, z + 0.05, frame)
    if sill:
        x, y = p(pos, 0.07)
        m.box(w + 0.2 if horizontal else 0.16, 0.16 if horizontal else w + 0.2, 0.06, x, y, z - 0.11, "beton")


def door(m, x, y, w=1.1, h=2.2, mat_leaf="dunkelholz", canopy=True, side="+y"):
    """Haustür an der Vorderseite (+y)."""
    m.box(w + 0.2, 0.2, h + 0.1, x, y, 0, "beton")
    m.box(w, 0.1, h, x, y + 0.04, 0, mat_leaf)
    m.box(0.03, 0.12, 0.2, x + w / 2 - 0.15, y + 0.09, 1.0, "chrom")
    m.box(w + 0.8, 0.9, 0.05, x, y + 0.4, h + 0.15, "dunkelgrau") if canopy else None
    m.box(w + 0.6, 0.7, 0.12, x, y + 0.45, 0.0, "beton")  # Stufe


def house(m, w, d, floors, fh, wall, roof_mat, roof="gable", trim="weiss", chimney=True, win_cols=None,
          door_x=0.0, base="beton"):
    """Wohnhaus mit Fenstern auf allen Seiten, Eingang vorn."""
    bld(w, d)
    H = floors * fh
    m.box(w, d, 0.5, 0, 0, 0, base)
    m.box(w, d, H - 0.5, 0, 0, 0.5, wall)
    m.box(w + 0.06, d + 0.06, 0.1, 0, 0, fh, trim)       # Geschossband
    cols = win_cols or max(2, int(w // 2.6))
    step = w / cols
    for f in range(floors):
        z = f * fh + 1.0 + (0.3 if f == 0 else 0)
        for c in range(cols):
            xx = -w / 2 + step * (c + 0.5)
            if f == 0 and abs(xx - door_x) < 1.0:
                continue
            window(m, "+y", xx, z)
            window(m, "-y", xx, z)
        for c in range(max(1, int(d // 2.8))):
            yy = -d / 2 + (d / max(1, int(d // 2.8))) * (c + 0.5)
            window(m, "+x", yy, z)
            window(m, "-x", yy, z)
    door(m, door_x, d / 2, w=1.1, h=2.2)
    # Dach
    if roof == "gable":
        m.gable(w + 0.8, d + 0.8, min(w, d) * 0.45, 0, 0, H, roof_mat, ridge="x" if w >= d else "y")
        if chimney:
            m.box(0.6, 0.6, 1.6, w * 0.25, 0, H + 0.6, "ziegel")
            m.box(0.7, 0.7, 0.1, w * 0.25, 0, H + 2.2, "dunkelgrau")
    elif roof == "flat":
        m.box(w + 0.3, d + 0.3, 0.25, 0, 0, H, "beton")
        m.box(w - 0.4, d - 0.4, 0.1, 0, 0, H + 0.25, roof_mat)


# ---------------------------------------------------------------- Häuser (verschiedene Typen)
@model("haus_wohn_ziegel")
def _(m): house(m, 8, 7, 2, 3.0, "ziegel", "dach_grau", "gable", win_cols=3, door_x=-1.5)


@model("haus_wohn_creme")
def _(m): house(m, 9, 7, 2, 3.0, "putz_creme", "dach_rot", "gable", win_cols=3, door_x=2.0)


@model("haus_wohn_gelb")
def _(m): house(m, 7, 7, 2, 3.0, "putz_gelb", "dach_braun", "gable", win_cols=2, door_x=0.0)


@model("haus_wohn_blau")
def _(m): house(m, 6.5, 8, 3, 2.9, "putz_blau", "dach_rot", "gable", win_cols=2, door_x=1.0, chimney=False)


@model("haus_wohn_gruen")
def _(m): house(m, 10, 7, 2, 3.0, "putz_gruen", "dach_grau", "gable", win_cols=4, door_x=-2.0)


@model("haus_flachdach_modern")
def _(m):
    house(m, 9, 8, 2, 3.2, "weiss", "dach_grau", "flat", win_cols=3, door_x=2.5, chimney=False)
    m.box(4.0, 0.2, 1.7, -1.5, 4.1, 0.9, "fassade_glas")   # große Glasfront
    m.box(4.1, 0.25, 0.1, -1.5, 4.1, 2.6, "dunkelgrau")


@model("haus_reihenhaus")
def _(m):
    bld(15.0, 8.0)
    cols = ["putz_rosa", "putz_gelb", "putz_blau"]
    for i, c in enumerate(cols):
        x0 = (i - 1) * 5.0
        m.box(5.0, 8, 0.5, x0, 0, 0, "beton")
        m.box(5.0, 8, 6.0, x0, 0, 0.5, c)
        m.box(5.04, 8.04, 0.1, x0, 0, 3.0, "weiss")
        for f in range(2):
            z = f * 3.0 + 1.0 + (0.3 if f == 0 else 0)
            for dx in ((-1.1, 1.1) if f == 1 else (1.1,)):
                window(m, "+y", x0 + dx, z, w=1.0, h=1.3)
            window(m, "-y", x0, z, w=1.0, h=1.3)
        door(m, x0 - 1.1, 4.0, w=1.0)
    m.gable(15.2, 8.8, 2.8, 0, 0, 6.5, "dach_rot", ridge="x")
    for i in range(3):
        m.box(0.6, 0.6, 1.4, (i - 1) * 5.0 + 1.2, 0, 8.3, "ziegel")


@model("haus_hochhaus")
def _(m):
    bld(12, 12)
    m.box(12, 12, 1.0, 0, 0, 0, "beton")
    m.box(12, 12, 28, 0, 0, 1.0, "beton")
    for f in range(8):
        z = 2.0 + f * 3.4
        for c in range(4):
            xx = -4.5 + c * 3.0
            for s in ("+y", "-y"):
                window(m, s, xx, z, w=1.8, h=1.6, frame="dunkelgrau", glass="fassade_glas", sill=False)
            for s in ("+x", "-x"):
                window(m, s, xx, z, w=1.8, h=1.6, frame="dunkelgrau", glass="fassade_glas", sill=False)
    door(m, 0, 6.0, w=2.2, h=2.5, mat_leaf="fassade_glas")
    m.box(12.3, 12.3, 0.4, 0, 0, 29.0, "dunkelgrau")
    m.box(3, 3, 2, 2, 2, 29.4, "grau")


@model("haus_buero_hq")
def _(m):
    """Firmenzentrale BrandNeu Versand GmbH."""
    W, D = 16.0, 10.0
    bld(W, D)
    m.box(W, D, 0.6, 0, 0, 0, "beton")
    m.box(W, D, 10.2, 0, 0, 0.6, "weiss")
    m.box(W + 0.4, D + 0.4, 0.4, 0, 0, 10.8, "dunkelgrau")
    # Fensterband mit Glas
    for f in range(3):
        z = 1.5 + f * 3.2
        for c in range(6):
            xx = -6.5 + c * 2.6
            if f == 0 and abs(xx) < 1.5:
                continue
            for s in ("+y", "-y"):
                window(m, s, xx, z, w=2.0, h=1.7, frame="dunkelgrau", glass="fassade_glas", sill=False)
        for c in range(3):
            for s in ("+x", "-x"):
                window(m, s, -3.0 + c * 3.0, z, w=2.0, h=1.7, frame="dunkelgrau", glass="fassade_glas", sill=False)
    # Eingang mit Vordach und Glastür
    m.box(3.2, 0.3, 3.0, 0, D / 2, 0.6, "fassade_glas")
    m.box(0.12, 0.34, 3.0, 0, D / 2, 0.6, "dunkelgrau")
    m.box(5.5, 2.4, 0.2, 0, D / 2 + 1.1, 3.8, "rot")
    for sx in (-1, 1):
        m.box(0.2, 0.2, 3.3, sx * 2.6, D / 2 + 2.1, 0.6, "dunkelgrau")
    m.box(5.5, 2.4, 0.12, 0, D / 2 + 1.1, 0.0, "beton")
    # Schild-Band (hier legt Godot ein Label3D darüber)
    m.box(10.0, 0.2, 1.1, 0, D / 2 + 0.08, 8.9, "rot")
    m.box(9.6, 0.22, 0.8, 0, D / 2 + 0.09, 9.05, "dunkelrot")
    # Dachaufbauten
    m.box(3.0, 3.0, 1.6, -4, 0, 11.2, "grau")
    m.box(1.2, 1.2, 1.0, 4, 1, 11.2, "metall")
    m.cyl(0.05, 4.0, 6.5, -2, 11.2, "dunkelgrau", seg=6)


@model("haus_lagerhalle")
def _(m):
    """Logistikzentrum: lange Halle mit Rolltoren und Rampe."""
    W, D, H = 30.0, 18.0, 8.0
    m.box(W, D, 0.8, 0, 0, 0, "beton")
    m.box(W, D, H - 0.8, 0, 0, 0.8, "wellblech")
    m.box(W + 0.4, D + 0.4, 0.5, 0, 0, H, "dunkelgrau")
    m.gable(W + 0.6, D + 0.6, 1.6, 0, 0, H + 0.5, "dach_grau", ridge="x")
    for i in range(5):
        x = -11.0 + i * 5.5
        m.box(4.0, 0.3, 4.2, x, D / 2, 0.8, "grau")
        for k in range(8):
            m.box(3.9, 0.34, 0.04, x, D / 2, 1.0 + k * 0.5, "dunkelgrau")
        m.box(4.4, 0.34, 0.3, x, D / 2, 5.0, "gelb")
        m.box(0.3, 0.34, 4.5, x - 2.1, D / 2, 0.8, "gelb")
        m.box(0.3, 0.34, 4.5, x + 2.1, D / 2, 0.8, "gelb")
        m.box(5.0, 3.0, 0.9, x, D / 2 + 1.6, 0.0, "beton")   # Laderampe
    for c in range(12):
        xx = -13.5 + c * 2.45
        m.box(1.3, 0.1, 0.6, xx, D / 2 + 0.03, 6.4, "fassade_glas")
        m.box(1.3, 0.1, 0.6, xx, -D / 2 - 0.03, 6.4, "fassade_glas")
    m.box(2.2, 0.3, 2.4, 13.0, D / 2, 0.8, "gruen")   # Personaleingang
    m.box(1.6, 0.34, 2.0, 13.0, D / 2, 0.8, "dunkelgruen")
    m.box(9.0, 0.3, 1.2, -4.0, D / 2 + 0.05, 5.8, "blau")   # Beschriftungsfläche


@model("haus_feuerwache")
def _(m):
    W, D = 20.0, 12.0
    bld(W, D)
    m.box(W, D, 0.5, 0, 0, 0, "beton")
    m.box(W, D, 6.5, 0, 0, 0.5, "ziegel")
    m.box(W + 0.3, D + 0.3, 0.3, 0, 0, 7.0, "weiss")
    m.box(W - 0.2, D - 0.2, 0.2, 0, 0, 7.3, "dach_grau")
    for i in range(3):
        x = -5.5 + i * 5.5
        m.box(4.4, 0.3, 4.4, x, D / 2, 0.5, "weiss")
        m.box(3.9, 0.34, 3.9, x, D / 2, 0.7, "rot")
        for k in range(6):
            m.box(3.9, 0.36, 0.05, x, D / 2, 0.9 + k * 0.6, "dunkelrot")
        m.box(3.0, 0.36, 0.5, x, D / 2, 3.9, "glas")
    # Schlauchturm
    m.box(3.2, 3.2, 11.0, W / 2 - 1.2, 0, 0.5, "ziegel")
    m.box(3.5, 3.5, 0.3, W / 2 - 1.2, 0, 11.5, "weiss")
    m.cyl(2.3, 1.8, W / 2 - 1.2, 0, 11.8, "dach_grau", seg=4, r2=0.0, rot=(0, 0, math.pi / 4))
    for z in (3.0, 6.0, 9.0):
        window(m, "+y", W / 2 - 1.2, z, w=0.8, h=1.2)
    m.box(7.0, 0.3, 1.0, -4.0, D / 2 + 0.05, 5.5, "weiss")
    m.box(1.2, 0.2, 1.2, 0.5, D / 2 + 0.1, 5.4, "rot")
    for i in range(4):
        window(m, "-y", -7.5 + i * 5.0, 3.0, w=1.4, h=1.4)


@model("haus_berufsschule")
def _(m):
    W, D = 26.0, 11.0
    bld(W, D)
    m.box(W, D, 0.5, 0, 0, 0, "beton")
    m.box(W, D, 10.0, 0, 0, 0.5, "putz_gelb")
    m.box(W + 0.4, D + 0.4, 0.3, 0, 0, 10.5, "weiss")
    m.box(W, D, 0.2, 0, 0, 10.8, "dach_grau")
    for f in range(3):
        z = 1.4 + f * 3.2
        for c in range(9):
            xx = -11.0 + c * 2.75
            if f == 0 and abs(xx) < 2.0:
                continue
            for s in ("+y", "-y"):
                window(m, s, xx, z, w=1.6, h=1.5)
    m.box(4.0, 1.0, 4.0, 0, D / 2 + 0.3, 0.5, "weiss")
    door(m, 0, D / 2 + 0.8, w=2.2, h=2.6, mat_leaf="blau")
    m.cyl(0.07, 8.0, 5.0, D / 2 + 1.5, 0, "silber", seg=6)       # Fahnenmast
    m.box(1.3, 0.04, 0.8, 5.7, D / 2 + 1.5, 7.0, "rot")
    m.box(3.0, 0.1, 0.6, 0, D / 2 + 0.05, 7.4, "blau")


@model("haus_kiosk")
def _(m):
    m.box(3.5, 2.8, 0.3, 0, 0, 0, "beton")
    m.box(3.3, 2.6, 2.4, 0, 0, 0.3, "putz_gruen")
    m.box(3.9, 3.2, 0.2, 0, 0, 2.7, "rot")
    m.box(3.0, 0.1, 1.0, 0, 1.35, 1.2, "glas")
    m.box(3.2, 0.5, 0.06, 0, 1.55, 1.15, "holz")
    m.box(3.9, 0.2, 0.5, 0, 1.6, 2.4, "gelb")


@model("haus_garage")
def _(m):
    m.box(3.2, 6.0, 2.6, 0, 0, 0, "beton")
    m.box(3.6, 6.4, 0.2, 0, 0, 2.6, "dach_grau")
    m.box(2.6, 0.1, 2.2, 0, 3.0, 0.0, "grau")
    for k in range(5):
        m.box(2.6, 0.12, 0.05, 0, 3.0, 0.3 + k * 0.45, "dunkelgrau")


@model("haus_gartenhaus")
def _(m):
    m.box(2.7, 2.3, 0.2, 0, 0, 0.0, "beton")                       # Fundament
    m.box(2.4, 2.0, 2.0, 0, 0, 0.2, "holz")
    m.gable(2.8, 2.4, 0.9, 0, 0, 2.2, "dach_braun", ridge="x")
    m.box(0.8, 0.1, 1.6, 0, 1.0, 0.2, "dunkelholz")
    m.box(0.5, 0.1, 0.5, 0.8, 1.02, 1.0, "glas")


@model("haus_bushaltestelle")
def _(m):
    for sx in (-1, 1):
        m.box(0.08, 0.08, 2.4, sx * 1.4, 0, 0, "dunkelgrau")
    m.box(3.0, 1.5, 0.1, 0, 0.0, 2.4, "grau")
    m.box(2.8, 0.04, 1.8, 0, -0.7, 0.4, "glas")
    m.box(0.04, 1.4, 1.8, -1.4, 0, 0.4, "glas")
    m.box(1.8, 0.4, 0.06, 0, -0.5, 0.55, "holz")
    m.box(0.5, 0.05, 0.6, 1.8, 0.2, 1.8, "gelb")
    m.cyl(0.03, 2.4, 1.8, 0.2, 0, "grau", seg=6)


# ---------------------------------------------------------------- Pflanzen
@model("natur_baum_laub")
def _(m):
    m.cyl(0.22, 2.8, 0, 0, 0, "stamm", seg=6, r2=0.17)
    for (x, y, z, s) in [(0, 0, 2.4, 2.6), (0.7, 0.3, 3.3, 1.9), (-0.7, -0.2, 3.5, 1.7), (0.1, -0.6, 4.2, 1.5)]:
        m.box(s, s, s * 0.85, x, y, z, "blatt", rot=(0.1 * x, 0.1 * y, 0.4 * z))


@model("natur_baum_tanne")
def _(m):
    m.cyl(0.18, 1.2, 0, 0, 0, "stamm", seg=6)
    for i, r in enumerate([1.6, 1.3, 1.0, 0.7]):
        m.cyl(r, 1.3, 0, 0, 0.9 + i * 0.95, "tanne", seg=6, r2=0.05)


@model("natur_baum_birke")
def _(m):
    m.cyl(0.14, 3.6, 0, 0, 0, "birke", seg=6, r2=0.1)
    for k in range(5):
        m.box(0.06, 0.06, 0.4, 0.07, 0.0, 0.5 + k * 0.6, "schwarz")
    for (x, y, z, s) in [(0, 0, 3.0, 1.8), (0.5, 0.2, 3.8, 1.3), (-0.4, -0.2, 3.9, 1.2)]:
        m.box(s, s, s * 0.9, x, y, z, "gras_hell", rot=(0, 0.1 * z, 0.3 * z))


@model("natur_busch")
def _(m):
    for (x, y, s) in [(0, 0, 0.9), (0.55, 0.2, 0.7), (-0.5, -0.15, 0.7)]:
        m.box(s, s, s * 0.8, x, y, 0, "blatt", rot=(0, 0, x))


@model("natur_hecke")
def _(m):
    m.box(2.0, 0.6, 1.1, 0, 0, 0, "blatt")
    m.box(1.9, 0.5, 0.15, 0, 0, 1.1, "gras_hell")


@model("natur_blumenbeet")
def _(m):
    m.box(2.0, 0.9, 0.2, 0, 0, 0, "erde")
    for i, c in enumerate(["rot", "gelb", "pink", "weiss", "lila", "orange", "rot", "gelb"]):
        x = -0.85 + (i % 4) * 0.55
        y = -0.22 + (i // 4) * 0.45
        m.box(0.08, 0.08, 0.28, x, y, 0.2, "blatt")
        m.box(0.2, 0.2, 0.12, x, y, 0.45, c)


@model("natur_felsen")
def _(m):
    m.box(1.4, 1.1, 0.8, 0, 0, 0, "beton", rot=(0, 0, 0.4))
    m.box(0.9, 0.8, 0.6, 0.4, 0.3, 0.5, "grau", rot=(0.1, 0.1, 0.9))


@model("natur_teich")
def _(m):
    m.cyl(3.0, 0.15, 0, 0, 0, "kies", seg=12)
    m.cyl(2.7, 0.12, 0, 0, 0.08, "wasser", seg=12)


# ---------------------------------------------------------------- Straße und Boden (Kacheln 4 x 4 m)
@model("strasse_gerade")
def _(m):
    m.box(8, 4, 0.05, 0, 0, -0.05, "asphalt")
    m.box(8, 0.12, 0.052, 0, 0, -0.05, "linie_gelb")
    for i in range(4):
        m.box(1.0, 0.1, 0.052, -3.0 + i * 2.0, 1.0, -0.05, "linie")
        m.box(1.0, 0.1, 0.052, -3.0 + i * 2.0, -1.0, -0.05, "linie")


@model("strasse_kreuzung")
def _(m):
    m.box(8, 8, 0.05, 0, 0, -0.05, "asphalt")
    for i in range(6):
        m.box(0.8, 0.5, 0.052, -1.5 + i * 0.6, 3.4, -0.05, "linie")
        m.box(0.8, 0.5, 0.052, -1.5 + i * 0.6, -3.4, -0.05, "linie")
        m.box(0.5, 0.8, 0.052, 3.4, -1.5 + i * 0.6, -0.05, "linie")
        m.box(0.5, 0.8, 0.052, -3.4, -1.5 + i * 0.6, -0.05, "linie")


@model("strasse_buergersteig")
def _(m):
    m.box(8, 0.2, 0.18, 0, -1.4, -0.05, "beton")
    m.box(8, 2.6, 0.12, 0, 0.0, -0.05, "pflaster")


@model("strasse_parkplatz")
def _(m):
    m.box(10, 5.5, 0.05, 0, 0, -0.05, "asphalt")
    for i in range(5):
        m.box(0.1, 4.5, 0.052, -4.0 + i * 2.0, 0.4, -0.05, "linie")
    m.box(10, 0.1, 0.052, 0, -1.85, -0.05, "linie")


@model("boden_rasen")
def _(m):
    m.box(8, 8, 0.1, 0, 0, -0.1, "gras")
    for i in range(14):
        m.box(0.08, 0.08, 0.14, ((i * 37) % 70) / 10 - 3.5, ((i * 53) % 70) / 10 - 3.5, 0.0, "gras_hell")


@model("boden_pflaster")
def _(m):
    m.box(8, 8, 0.1, 0, 0, -0.1, "pflaster")


@model("boden_kies")
def _(m):
    m.box(8, 8, 0.08, 0, 0, -0.08, "kies")


@model("strasse_zebrastreifen")
def _(m):
    m.box(4, 4, 0.05, 0, 0, -0.05, "asphalt")
    for i in range(7):
        m.box(0.5, 3.0, 0.052, -1.8 + i * 0.6, 0, -0.05, "linie")


# ---------------------------------------------------------------- Straßenmöbel und Außen-Props
@model("prop_laterne")
def _(m):
    m.cyl(0.09, 4.4, 0, 0, 0, "dunkelgrau", seg=6)
    m.box(0.9, 0.08, 0.08, 0.4, 0, 4.4, "dunkelgrau")
    m.box(0.4, 0.22, 0.12, 0.8, 0, 4.3, "gelb")


@model("prop_ampel")
def _(m):
    m.cyl(0.07, 3.2, 0, 0, 0, "dunkelgrau", seg=6)
    m.box(0.3, 0.2, 0.9, 0, 0.15, 2.3, "schwarz")
    for i, c in enumerate(["gruen", "gelb", "rot"]):
        m.box(0.16, 0.05, 0.16, 0, 0.27, 2.35 + i * 0.28, c)


@model("prop_verkehrsschild_stop")
def _(m):
    m.cyl(0.03, 2.2, 0, 0, 0, "grau", seg=6)
    m.cyl(0.35, 0.04, 0, 0.04, 1.85, "rot", seg=8, rot=(math.pi / 2, 0, math.pi / 8))
    m.box(0.4, 0.05, 0.08, 0, 0.08, 2.17, "weiss")


@model("prop_verkehrsschild_feuerwehr")
def _(m):
    m.cyl(0.03, 2.2, 0, 0, 0, "grau", seg=6)
    m.box(0.6, 0.04, 0.6, 0, 0.04, 1.65, "blau")
    m.box(0.5, 0.05, 0.5, 0, 0.05, 1.7, "weiss")
    m.box(0.35, 0.06, 0.1, 0, 0.06, 1.9, "rot")


@model("prop_sammelplatz_schild")
def _(m):
    m.cyl(0.04, 2.6, 0, 0, 0, "grau", seg=6)
    m.box(1.0, 0.05, 1.0, 0, 0.04, 1.6, "gruen")
    m.box(0.9, 0.06, 0.9, 0, 0.05, 1.65, "dunkelgruen")
    for i in range(4):
        a = i * math.pi / 2
        m.box(0.28, 0.07, 0.08, math.cos(a) * 0.22, 0.06, 2.1 + math.sin(a) * 0.22 - 0.5, "weiss", rot=(0, -a, 0))
    m.box(0.3, 0.07, 0.3, 0, 0.06, 1.8, "weiss")


@model("prop_bank_aussen")
def _(m):
    m.box(1.6, 0.5, 0.06, 0, 0, 0.45, "holz")
    m.box(1.6, 0.06, 0.45, 0, -0.22, 0.5, "holz")
    for sx in (-1, 1):
        m.box(0.06, 0.45, 0.45, sx * 0.7, 0, 0, "dunkelgrau")


@model("prop_muelltonne")
def _(m):
    m.box(0.6, 0.7, 1.0, 0, 0, 0, "dunkelgruen")
    m.box(0.64, 0.74, 0.08, 0, 0, 1.0, "schwarz")
    m.cyl(0.05, 0.06, 0.25, 0.4, 0.15, "schwarz", seg=6, rot=(0, math.pi / 2, 0))


@model("prop_gelbe_tonne")
def _(m):
    m.box(0.6, 0.7, 1.0, 0, 0, 0, "gelb")
    m.box(0.64, 0.74, 0.08, 0, 0, 1.0, "dunkelgrau")


@model("prop_briefkasten")
def _(m):
    m.cyl(0.04, 1.1, 0, 0, 0, "grau", seg=6)
    m.box(0.4, 0.3, 0.5, 0, 0, 1.1, "gelb")
    m.box(0.28, 0.05, 0.04, 0, 0.16, 1.4, "schwarz")


@model("prop_zaun")
def _(m):
    for i in range(5):
        m.box(0.08, 0.04, 1.1, -1.6 + i * 0.8, 0, 0, "hellholz")
    m.box(3.4, 0.04, 0.08, 0, 0.03, 0.3, "holz")
    m.box(3.4, 0.04, 0.08, 0, 0.03, 0.8, "holz")


@model("prop_zaun_metall")
def _(m):
    for sx in (-1, 1):
        m.box(0.08, 0.08, 2.0, sx * 1.5, 0, 0, "dunkelgrau")
    m.box(3.0, 0.03, 0.05, 0, 0, 1.9, "dunkelgrau")
    m.box(3.0, 0.03, 0.05, 0, 0, 0.1, "dunkelgrau")
    for i in range(14):
        m.box(0.03, 0.03, 1.8, -1.4 + i * 0.215, 0, 0.1, "grau")


@model("prop_tor_firma")
def _(m):
    for sx in (-1, 1):
        m.box(0.3, 0.3, 2.4, sx * 2.7, 0, 0, "dunkelgrau")
        m.box(2.4, 0.06, 2.0, sx * 1.3, 0, 0.1, "grau")
        for i in range(12):
            m.box(0.04, 0.08, 1.9, sx * 1.3 - 1.1 + i * 0.2, 0.0, 0.1, "dunkelgrau")
    m.box(5.7, 0.3, 0.2, 0, 0, 2.4, "dunkelgrau")


@model("prop_ueberflurhydrant")
def _(m):
    m.cyl(0.14, 0.9, 0, 0, 0, "rot", seg=8)
    m.cyl(0.17, 0.08, 0, 0, 0.9, "dunkelrot", seg=8)
    m.cyl(0.06, 0.1, 0.18, 0, 0.5, "grau", seg=6, rot=(0, math.pi / 2, 0))
    m.cyl(0.06, 0.1, -0.18, 0, 0.5, "grau", seg=6, rot=(0, math.pi / 2, 0))
    m.cyl(0.05, 0.15, 0, 0.17, 0.4, "grau", seg=6, rot=(math.pi / 2, 0, 0))


@model("prop_fahrradstaender")
def _(m):
    for i in range(5):
        x = -0.8 + i * 0.4
        m.box(0.04, 0.04, 0.5, x, 0, 0.0, "grau")
        m.box(0.04, 0.5, 0.04, x, 0.15, 0.0, "grau")
    m.box(2.0, 0.04, 0.04, 0, 0, 0.5, "grau")


@model("prop_fahrrad")
def _(m):
    r = 0.33
    for y in (-0.52, 0.52):                                       # Räder stehen auf dem Boden
        m.hcyl(r, 0.05, 0, y, r, "schwarz", seg=12, axis="x")
        m.hcyl(r - 0.07, 0.055, 0, y, r, "grau", seg=12, axis="x")
        m.hcyl(0.05, 0.07, 0, y, r, "silber", seg=6, axis="x")
    # Rahmen (Rautenform aus schrägen Rohren)
    m.box(0.045, 0.62, 0.045, 0, 0.02, 0.72, "rot")                      # Oberrohr
    m.box(0.045, 0.045, 0.62, 0, 0.18, 0.33, "rot", rot=(-0.62, 0, 0))   # Unterrohr
    m.box(0.045, 0.045, 0.5, 0, -0.26, 0.33, "rot", rot=(0.25, 0, 0))    # Sattelrohr
    m.box(0.045, 0.5, 0.04, 0, -0.27, 0.33, "rot")                       # Kettenstrebe
    m.box(0.045, 0.045, 0.45, 0, 0.47, 0.33, "rot", rot=(0.3, 0, 0))     # Gabel
    m.box(0.045, 0.045, 0.2, 0, -0.33, 0.78, "silber")                   # Sattelstütze
    m.box(0.14, 0.26, 0.05, 0, -0.34, 0.95, "schwarz")                   # Sattel
    m.box(0.045, 0.045, 0.22, 0, 0.36, 0.76, "silber")                   # Vorbau
    m.box(0.5, 0.045, 0.045, 0, 0.36, 0.97, "schwarz")                   # Lenker
    m.hcyl(0.07, 0.03, 0.02, -0.02, 0.33, "dunkelgrau", seg=8, axis="x") # Kettenblatt


@model("prop_poller")
def _(m):
    m.cyl(0.1, 0.9, 0, 0, 0, "grau", seg=6)
    m.cyl(0.101, 0.12, 0, 0, 0.6, "rot", seg=6)


@model("prop_altglas_container")
def _(m):
    m.box(1.2, 1.2, 1.5, 0, 0, 0, "dunkelgruen")
    m.cyl(0.3, 0.1, 0, 0.62, 1.1, "schwarz", seg=8, rot=(math.pi / 2, 0, 0))
    m.box(1.2, 1.25, 0.1, 0, 0, 1.5, "gruen")


@model("prop_baustellenabsperrung")
def _(m):
    for sx in (-1, 1):
        m.box(0.05, 0.4, 0.9, sx * 0.8, 0, 0, "grau")
    for i in range(3):
        m.box(1.8, 0.04, 0.18, 0, 0.0, 0.5 + i * 0.22, "weiss" if i % 2 else "rot")


@model("prop_flaggenmast")
def _(m):
    m.cyl(0.08, 8.0, 0, 0, 0, "silber", seg=6)
    m.box(1.4, 0.04, 0.9, 0.75, 0, 7.0, "rot")
    m.box(1.4, 0.05, 0.3, 0.75, 0, 7.3, "gelb")


@model("prop_litfasssaeule")
def _(m):
    m.cyl(0.6, 0.15, 0, 0, 0, "dunkelgrau", seg=10)
    m.cyl(0.55, 2.2, 0, 0, 0.15, "gelb", seg=10)
    m.cyl(0.6, 0.2, 0, 0, 2.35, "dunkelgrau", seg=10, r2=0.4)
    for i in range(5):
        a = i * math.tau / 5
        m.box(0.4, 0.04, 0.6, math.cos(a) * 0.55, math.sin(a) * 0.55, 0.9 + (i % 2) * 0.3, ["rot", "weiss", "blau", "gruen", "orange"][i], rot=(0, 0, a - math.pi / 2))


@model("prop_sandkasten")
def _(m):
    m.box(2.4, 2.4, 0.3, 0, 0, 0, "holz")
    m.box(2.0, 2.0, 0.28, 0, 0, 0.05, "sand")


@model("prop_brunnen")
def _(m):
    m.cyl(1.4, 0.5, 0, 0, 0, "beton", seg=10)
    m.cyl(1.2, 0.45, 0, 0, 0.1, "wasser", seg=10)
    m.cyl(0.25, 1.2, 0, 0, 0, "beton", seg=8)
    m.cyl(0.6, 0.15, 0, 0, 1.1, "beton", seg=8)


@model("prop_firmenschild_standfuss")
def _(m):
    m.box(0.3, 0.3, 0.3, 0, 0, 0, "beton")
    m.box(2.4, 0.2, 1.4, 0, 0, 0.3, "rot")
    m.box(2.2, 0.22, 1.2, 0, 0, 0.4, "dunkelrot")


@model("prop_grill")
def _(m):
    # Kugelgrill: drei Beine, Schale, Rost, Deckel hängt seitlich
    for i in range(3):
        a = i * math.tau / 3
        m.box(0.04, 0.04, 0.62, math.cos(a) * 0.24, math.sin(a) * 0.24, 0.0, "dunkelgrau")
    m.box(0.5, 0.04, 0.04, 0, 0, 0.2, "dunkelgrau")
    m.cyl(0.2, 0.08, 0, 0, 0.56, "schwarz", seg=10, r2=0.32)
    m.cyl(0.32, 0.18, 0, 0, 0.64, "schwarz", seg=10, r2=0.34)
    m.cyl(0.3, 0.02, 0, 0, 0.8, "silber", seg=10)
    m.box(0.12, 0.04, 0.04, 0.38, 0, 0.74, "holz")                  # Griff


@model("prop_eroller")
def _(m):
    r = 0.11
    for y in (-0.42, 0.42):
        m.hcyl(r, 0.06, 0, y, r, "schwarz", seg=10, axis="x")
        m.hcyl(0.05, 0.07, 0, y, r, "silber", seg=6, axis="x")
    m.box(0.16, 0.82, 0.06, 0, 0, 0.12, "dunkelgrau")          # Trittbrett mit Akku
    m.box(0.12, 0.5, 0.03, 0, -0.05, 0.18, "schwarz")
    m.box(0.04, 0.04, 0.95, 0, 0.42, 0.14, "dunkelgrau", rot=(-0.12, 0, 0))   # Lenkstange
    m.box(0.46, 0.04, 0.04, 0, 0.53, 1.06, "schwarz")
    m.box(0.07, 0.03, 0.05, 0, 0.54, 0.98, "gruen")             # Display


# ---------------------------------------------------------------- Fahrzeuge
# Alle Räder stehen auf dem Boden (Mitte auf Höhe Radius) und sitzen in den Radkästen.
def wheels(m, xs, ys, r, width=0.26, rim="silber"):
    for x in xs:
        for y in ys:
            m.hcyl(r, width, x, y, r, "schwarz", seg=10, axis="x")
            m.hcyl(r * 0.55, width + 0.02, x, y, r, rim, seg=8, axis="x")


def car(m, body, length=4.0, glass="glas"):
    L, W = length, 1.8
    r = 0.32
    m.box(W, L, 0.5, 0, 0, 0.3, body)                                  # Unterbau
    m.box(W - 0.22, L * 0.46, 0.44, 0, -0.15, 0.8, body)              # Kabine
    m.box(W - 0.3, L * 0.46 + 0.04, 0.32, 0, -0.15, 0.85, glass)      # Front- und Heckscheibe
    m.box(W - 0.18, L * 0.46 - 0.34, 0.3, 0, -0.15, 0.86, glass)      # Seitenfenster
    m.box(0.02, 0.04, 0.3, W / 2 - 0.09, -0.15, 0.86, body)           # Mittelholm
    m.box(0.02, 0.04, 0.3, -(W / 2 - 0.09), -0.15, 0.86, body)
    m.box(W - 0.24, L * 0.46 - 0.04, 0.05, 0, -0.15, 1.24, body)      # Dach
    wheels(m, (W / 2 - 0.13, -(W / 2 - 0.13)), (L * 0.32, -L * 0.3), r)
    for sx in (-1, 1):
        m.box(0.36, 0.05, 0.12, sx * 0.58, L / 2, 0.58, "gelb")      # Scheinwerfer
        m.box(0.36, 0.05, 0.12, sx * 0.58, -L / 2, 0.6, "rot")       # Rücklichter
        m.box(0.1, 0.12, 0.08, sx * (W / 2 + 0.04), L * 0.2, 0.85, body)   # Spiegel
        m.box(0.02, 0.9, 0.03, sx * (W / 2 + 0.005), -0.1, 0.55, "dunkelgrau")  # Türgriff-Linie
    m.box(W - 0.1, 0.08, 0.16, 0, L / 2 + 0.02, 0.32, "dunkelgrau")  # Stoßstangen
    m.box(W - 0.1, 0.08, 0.16, 0, -L / 2 - 0.02, 0.32, "dunkelgrau")
    m.box(0.7, 0.04, 0.14, 0, L / 2 + 0.01, 0.55, "dunkelgrau")      # Kühlergrill
    m.box(0.46, 0.04, 0.1, 0, -L / 2 - 0.01, 0.48, "weiss")          # Nummernschild


@model("fahrzeug_auto_rot")
def _(m): car(m, "rot")


@model("fahrzeug_auto_blau")
def _(m): car(m, "blau")


@model("fahrzeug_auto_weiss")
def _(m): car(m, "weiss")


@model("fahrzeug_auto_gruen")
def _(m): car(m, "dunkelgruen", length=4.2)


def van(m, body, stripe, length=5.2, W=2.0):
    L = length
    r = 0.36
    m.box(W, L - 0.9, 1.95, 0, -0.45, 0.32, body)                     # Laderaum + Kabine
    m.box(W, 0.9, 0.75, 0, L / 2 - 0.45, 0.32, body)                  # Motorhaube
    m.box(W - 0.24, 0.05, 0.7, 0, L / 2 - 0.9 + 0.01, 1.15, "glas")   # Frontscheibe
    m.box(W + 0.02, 0.8, 0.55, 0, L / 2 - 1.35, 1.25, "glas")         # Seitenfenster Fahrerhaus
    m.box(W + 0.02, L - 0.9, 0.22, 0, -0.45, 0.75, stripe)            # Streifen
    wheels(m, (W / 2 - 0.15, -(W / 2 - 0.15)), (L / 2 - 0.65, -L / 2 + 0.9), r)
    for sx in (-1, 1):
        m.box(0.36, 0.05, 0.14, sx * 0.65, L / 2, 0.72, "gelb")
        m.box(0.2, 0.05, 0.3, sx * 0.8, -L / 2 + 0.03, 0.8, "rot")
        m.box(0.08, 0.16, 0.2, sx * (W / 2 + 0.05), L / 2 - 1.0, 1.25, "dunkelgrau")
    m.box(W - 0.05, 0.1, 0.18, 0, L / 2 + 0.03, 0.34, "dunkelgrau")
    m.box(W - 0.05, 0.1, 0.18, 0, -L / 2 - 0.0, 0.34, "dunkelgrau")
    m.box(0.02, 1.2, 1.5, W / 2 + 0.005, -0.6, 0.5, "dunkelgrau")     # Schiebetür-Fuge
    return L


@model("fahrzeug_transporter")
def _(m):
    van(m, "weiss", "gelb")


@model("fahrzeug_krankenwagen")
def _(m):
    L = van(m, "weiss", "rot", length=5.6, W=2.1)
    for sx in (-1, 1):                                                  # rotes Kreuz an beiden Seiten
        m.box(0.03, 0.7, 0.2, sx * 1.06, -0.9, 1.35, "rot")
        m.box(0.03, 0.2, 0.7, sx * 1.06, -0.9, 1.1, "rot")
    m.box(1.3, 0.3, 0.14, 0, L / 2 - 1.2, 2.27, "blau")                # Blaulichtbalken
    m.box(0.9, 0.04, 0.14, 0, L / 2 - 0.9, 1.88, "blau")


@model("fahrzeug_lkw")
def _(m):
    W = 2.5
    m.box(W - 0.3, 9.0, 0.35, 0, -0.6, 0.62, "dunkelgrau")             # Rahmen
    m.box(W, 2.2, 2.3, 0, 3.0, 0.75, "blau")                           # Fahrerhaus
    m.box(W - 0.3, 0.05, 0.95, 0, 4.11, 1.85, "glas")                  # Frontscheibe
    m.box(W + 0.02, 0.9, 0.7, 0, 3.4, 1.95, "glas")                    # Seitenfenster
    m.box(W - 0.2, 0.06, 0.4, 0, 4.12, 0.95, "dunkelgrau")             # Kühlergrill
    m.box(W, 6.8, 2.7, 0, -1.6, 1.0, "weiss")                          # Koffer-Aufbau
    m.box(W + 0.02, 6.8, 0.4, 0, -1.6, 1.9, "gelb")                    # Firmenstreifen
    wheels(m, (W / 2 - 0.2, -(W / 2 - 0.2)), (3.1, -2.8, -4.0), 0.5, width=0.36)
    for sx in (-1, 1):
        m.box(0.4, 0.05, 0.18, sx * 0.85, 4.12, 1.0, "gelb")
        m.box(0.1, 0.25, 0.35, sx * (W / 2 + 0.06), 3.9, 2.0, "dunkelgrau")
        m.box(0.3, 0.05, 0.25, sx * 0.9, -5.01, 1.1, "rot")
    m.box(W, 0.12, 0.2, 0, 4.15, 0.62, "dunkelgrau")


@model("fahrzeug_feuerwehr")
def _(m):
    W = 2.5
    m.box(W - 0.3, 8.0, 0.35, 0, 0, 0.6, "dunkelgrau")                 # Rahmen
    m.box(W, 1.9, 2.2, 0, 3.0, 0.75, "rot")                            # Fahrerhaus
    m.box(W - 0.3, 0.05, 0.85, 0, 3.96, 1.85, "glas")                  # Frontscheibe
    m.box(W + 0.02, 0.8, 0.7, 0, 3.3, 1.9, "glas")                     # Seitenfenster
    # Geräteaufbau mit offenem Geräteraum G3 (y = -0.2) auf beiden Seiten; die Rollläden davor baut das Spiel
    m.box(W, 3.1, 2.3, 0, -2.4, 0.75, "rot")
    m.box(W, 1.5, 2.3, 0, 1.2, 0.75, "rot")
    m.box(W, 1.3, 0.45, 0, -0.2, 0.75, "rot")
    m.box(W, 1.3, 0.35, 0, -0.2, 2.7, "rot")
    m.box(W - 1.2, 1.3, 1.5, 0, -0.2, 1.2, "dunkelgrau")               # Trennwand innen
    for sx in (-1, 1):
        x_in = sx * (W / 2 - 0.3)
        m.box(0.6, 1.3, 0.03, x_in, -0.2, 1.2, "metall")                 # Boden (Riffelblech)
        m.box(0.6, 1.3, 0.03, x_in, -0.2, 1.88, "metall")                # Fachboden
        m.box(0.6, 0.03, 1.5, x_in, -0.835, 1.2, "hellgrau")             # Seitenwände
        m.box(0.6, 0.03, 1.5, x_in, 0.435, 1.2, "hellgrau")
        for y in (-0.86, 0.46):                                          # Alu-Rahmen
            m.box(0.05, 0.05, 1.55, sx * (W / 2 + 0.005), y, 1.18, "silber")
        m.box(0.05, 1.37, 0.05, sx * (W / 2 + 0.005), -0.2, 1.16, "silber")
        m.box(0.08, 1.2, 0.12, sx * (W / 2 + 0.03), -0.2, 2.72, "dunkelgrau")  # Rollladenkasten
        # Druckabgang der Pumpe (B-Anschluss) unter Geräteraum G2
        m.box(0.06, 0.5, 0.36, sx * (W / 2 + 0.02), -1.7, 0.78, "dunkelgrau")
        m.hcyl(0.05, 0.14, sx * (W / 2 + 0.09), -1.7, 0.96, "metall", seg=10, axis="x")
        m.hcyl(0.065, 0.04, sx * (W / 2 + 0.17), -1.7, 0.96, "silber", seg=10, axis="x")
        m.box(0.03, 0.18, 0.03, sx * (W / 2 + 0.06), -1.7, 1.08, "rot")         # Ventilhebel
    for sx in (-1, 1):
        for y in (-3.2, -1.7, 1.2):                                    # Rollläden
            m.box(0.03, 1.3, 1.5, sx * (W / 2 + 0.01), y, 1.2, "hellgrau")
            for k in range(5):
                m.box(0.035, 1.3, 0.03, sx * (W / 2 + 0.015), y, 1.3 + k * 0.28, "grau")
        m.box(0.4, 0.05, 0.18, sx * 0.85, 3.97, 1.0, "gelb")
        m.box(0.1, 0.25, 0.35, sx * (W / 2 + 0.06), 3.8, 2.0, "dunkelgrau")
    m.box(W + 0.02, 7.8, 0.12, 0, -0.05, 1.0, "weiss")                 # weißer Streifen
    m.box(1.4, 0.35, 0.16, 0, 3.0, 2.95, "blau")                       # Blaulicht
    # Leiter auf dem Dach
    for sx in (-0.45, 0.45):
        m.box(0.08, 6.0, 0.08, sx, -0.8, 3.12, "hellgrau")
    for k in range(13):
        m.box(0.9, 0.05, 0.05, 0, -3.7 + k * 0.48, 3.13, "grau")
    m.box(0.8, 0.8, 0.12, 0, -3.4, 3.05, "dunkelgrau")                 # Drehkranz
    wheels(m, (W / 2 - 0.2, -(W / 2 - 0.2)), (3.0, -1.6, -2.9), 0.5, width=0.36)
    m.box(W, 0.12, 0.2, 0, 4.0, 0.62, "dunkelgrau")


run("outdoor.blend", cols=10, gap=14.0)
