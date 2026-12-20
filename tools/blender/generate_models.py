"""Erzeugt alle Innenraum-Modelle für "Lass nichts anbrennen" (Pixel-Look, 32 px/m).

Aufruf (aus dem Repo-Wurzelordner):
    Blender -b -P tools/blender/generate_models.py [-- name1 name2 ...]

Schreibt assets/models/<kategorie>_<name>.glb und assets/blender/props.blend.
Ursprung = Mitte am Boden, 1 Einheit = 1 m, Blickrichtung/Vorderseite = +Y (wird in Godot zu -Z).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pixlib import MODELS, model, run  # noqa: E402


# ---------------------------------------------------------------- Feuerlöscher
def extinguisher(m, label, horn=False, body="rot", scale=1.0):
    m.cyl(0.085, 0.42, 0, 0, 0.02, body, seg=10)
    m.cyl(0.085, 0.05, 0, 0, 0.44, body, seg=10, r2=0.04)
    m.cyl(0.087, 0.12, 0, 0, 0.17, label, seg=10)
    m.cyl(0.03, 0.06, 0, 0, 0.49, "schwarz", seg=8)                   # Ventilhals
    m.box(0.09, 0.07, 0.05, 0.0, 0, 0.53, "dunkelgrau")                 # Ventilkopf
    m.box(0.16, 0.035, 0.03, -0.02, 0, 0.585, "schwarz")                # Handhebel oben
    m.box(0.12, 0.03, 0.02, -0.03, 0, 0.545, "schwarz")                 # Tragegriff
    m.box(0.012, 0.05, 0.012, -0.055, 0, 0.565, "gelb")                 # Sicherungsstift
    # Schlauchanschluss seitlich am Ventilkopf
    m.hcyl(0.02, 0.04, 0.06, 0, 0.555, "metall", seg=8, axis="x")
    # Schlauch: vom Ventil in einem Bogen außen am Behälter herunter bis zur Düse/Horn
    if horn:
        end = (0.135, 0, 0.27)
        m.tube([(0.075, 0, 0.555), (0.11, 0, 0.55), (0.14, 0, 0.50), (0.145, 0, 0.40), end], 0.014, "schwarz")
        m.cyl(0.018, 0.04, 0.135, 0, 0.24, "dunkelgrau", seg=8)                       # Griff am Horn
        m.cyl(0.05, 0.14, 0.135, 0, 0.10, "schwarz", seg=8, r2=0.02)                  # Schneehorn (unten weit)
    else:
        end = (0.105, 0, 0.21)
        m.tube([(0.075, 0, 0.555), (0.11, 0, 0.55), (0.125, 0, 0.49), (0.11, 0, 0.40), end], 0.012, "schwarz")
        m.cyl(0.017, 0.07, 0.105, 0, 0.14, "dunkelgrau", seg=8)                       # Löschpistole
        m.cyl(0.011, 0.025, 0.105, 0, 0.115, "schwarz", seg=8)                        # Düse
    m.box(0.03, 0.05, 0.03, end[0] - 0.012, 0, end[2] - 0.12 if not horn else 0.15, "dunkelgrau")  # Halteclip am Behälter
    m.cyl(0.05, 0.02, 0, 0, 0.0, "dunkelgrau", seg=10)  # Standfuß


@model("item_feuerloescher_abc")
def _(m): extinguisher(m, "blau")


@model("item_feuerloescher_schaum")
def _(m): extinguisher(m, "creme")


@model("item_feuerloescher_co2")
def _(m): extinguisher(m, "schwarz", horn=True)


@model("item_feuerloescher_fett")
def _(m): extinguisher(m, "gelb")


@model("item_feuerloescher_metall")
def _(m): extinguisher(m, "grau")


@model("item_feuerloescher_wasser")
def _(m): extinguisher(m, "gruen")


@model("item_loeschdecke")
def _(m):
    m.box(0.20, 0.07, 0.22, 0, 0, 0.0, "rot")
    m.box(0.16, 0.075, 0.05, 0, 0, 0.14, "weiss")
    m.box(0.02, 0.08, 0.08, 0, 0, 0.0, "schwarz")


@model("moebel_feuerloescher_halter")
def _(m):
    m.box(0.30, 0.02, 0.60, 0, 0, 0.45, "dunkelgrau")
    m.box(0.20, 0.10, 0.03, 0, 0.06, 0.62, "schwarz")
    m.box(0.20, 0.10, 0.03, 0, 0.06, 0.95, "schwarz")


@model("moebel_wandhydrant")
def _(m):
    m.box(0.70, 0.22, 0.80, 0, 0, 0.55, "rot")
    m.box(0.62, 0.02, 0.72, 0, 0.115, 0.59, "dunkelrot")
    m.cyl(0.22, 0.06, 0, 0.14, 0.75, "grau", seg=12, rot=(math.pi / 2, 0, 0))
    m.box(0.05, 0.03, 0.30, 0.3, 0.13, 0.78, "chrom")


# ---------------------------------------------------------------- Türen (Rahmen und Blatt getrennt, Blatt dreht sich um die Angel)
# Rahmen: Ursprung Mitte am Boden. Blatt: Ursprung an der Angel (x=0), Blatt reicht nach +x.
DOORS = {
    # name: (Breite, Höhe, Rahmenmaterial)
    "buero": (0.9, 2.05, "hellholz"),
    "brandschutz": (0.95, 2.05, "dunkelgrau"),
    "flucht": (1.0, 2.05, "dunkelgruen"),
    "glas": (0.9, 2.1, "dunkelgrau"),
}


def _frame(m, w, h, mt, depth=0.14):
    t = 0.07
    m.box(t, depth, h, -w / 2 - t / 2, 0, 0, mt)
    m.box(t, depth, h, w / 2 + t / 2, 0, 0, mt)
    m.box(w + 2 * t, depth, t, 0, 0, h, mt)
    m.box(w + 0.02, depth * 0.9, 0.02, 0, 0, 0.0, "dunkelgrau")  # Schwelle


for _n, (_w, _h, _f) in DOORS.items():
    MODELS["tuer_rahmen_" + _n] = (lambda w, h, f: (lambda m: _frame(m, w, h, f)))(_w, _h, _f)


@model("tuer_blatt_buero")
def _(m):
    w, h = DOORS["buero"][:2]
    m.box(w, 0.05, h, w / 2, 0, 0, "holz")
    m.box(0.30, 0.056, 0.60, w / 2, 0, 1.1, "dunkelholz")
    m.box(0.30, 0.056, 0.60, w / 2, 0, 0.25, "dunkelholz")
    m.box(0.02, 0.08, 0.02, w - 0.08, 0, 1.0, "chrom")
    m.box(0.12, 0.02, 0.02, w - 0.13, 0.045, 1.0, "chrom")
    m.box(0.03, 0.06, 0.12, 0.0, 0, 0.3, "chrom")
    m.box(0.03, 0.06, 0.12, 0.0, 0, 1.6, "chrom")


@model("tuer_blatt_brandschutz")
def _(m):
    w, h = DOORS["brandschutz"][:2]
    m.box(w, 0.07, h, w / 2, 0, 0, "hellgrau")
    m.box(0.30, 0.075, 0.14, w / 2, 0, 1.55, "rot")
    m.box(0.24, 0.078, 0.02, w / 2, 0, 1.60, "weiss")
    m.box(0.12, 0.02, 0.02, w - 0.13, 0.05, 1.0, "schwarz")
    m.box(0.02, 0.1, 0.02, w - 0.08, 0.02, 1.0, "schwarz")
    m.box(0.30, 0.04, 0.06, w * 0.6, -0.06, 2.0, "dunkelgrau")  # Türschließer
    m.box(0.20, 0.02, 0.02, w * 0.6 + 0.12, -0.07, 2.03, "silber")
    m.box(0.04, 0.08, 0.10, 0.0, 0, 0.3, "dunkelgrau")
    m.box(0.04, 0.08, 0.10, 0.0, 0, 1.7, "dunkelgrau")


@model("tuer_blatt_flucht")
def _(m):
    w, h = DOORS["flucht"][:2]
    m.box(w, 0.07, h, w / 2, 0, 0, "gruen")
    m.box(w - 0.22, 0.02, 0.05, w / 2, 0.045, 1.0, "chrom")  # Panikstange
    m.box(0.30, 0.075, 0.30, w / 2, 0, 1.6, "dunkelgruen")
    m.box(0.22, 0.078, 0.22, w / 2, 0, 1.64, "weiss")
    m.box(0.04, 0.08, 0.10, 0.0, 0, 0.3, "dunkelgruen")


@model("tuer_blatt_glas")
def _(m):
    w, h = DOORS["glas"][:2]
    m.box(w, 0.05, h, w / 2, 0, 0, "grau")
    m.box(w - 0.18, 0.052, 1.40, w / 2, 0, 0.45, "glas")
    m.box(0.02, 0.08, 0.40, w - 0.08, 0, 0.9, "chrom")


@model("tuer_keil")
def _(m):
    m.box(0.12, 0.06, 0.05, 0, 0, 0, "holz")
    m.box(0.06, 0.06, 0.03, 0.03, 0, 0.05, "holz")


@model("moebel_fenster")
def _(m):
    m.box(1.2, 0.10, 0.06, 0, 0, 0.9, "weiss")
    m.box(1.2, 0.10, 0.06, 0, 0, 2.0, "weiss")
    m.box(0.06, 0.10, 1.16, -0.57, 0, 0.9, "weiss")
    m.box(0.06, 0.10, 1.16, 0.57, 0, 0.9, "weiss")
    m.box(0.04, 0.08, 1.1, 0, 0, 0.93, "weiss")
    m.box(1.1, 0.02, 1.1, 0, 0, 0.93, "glas")
    m.box(1.3, 0.14, 0.04, 0, 0.03, 0.86, "weiss")   # Fensterbank


@model("moebel_ventilator_stand")
def _(m):
    m.cyl(0.14, 0.03, 0, 0, 0, "dunkelgrau", seg=10)
    m.cyl(0.02, 0.85, 0, 0, 0.03, "metall", seg=6)
    m.box(0.12, 0.14, 0.14, 0, 0, 0.88, "dunkelgrau")
    m.hcyl(0.15, 0.015, 0, 0.09, 0.95, "metall", seg=12, axis="y")


@model("moebel_ventilator_blatt")
def _(m):
    # Rotor mit Ursprung in der Mitte, dreht sich um die Y-Achse (Blender) = Blickrichtung
    for i in range(4):
        a = i * math.pi / 2
        m.box(0.12, 0.012, 0.13, math.cos(a) * 0.075, 0, math.sin(a) * 0.075 - 0.0, "hellblau", rot=(0, a + 0.4, 0))
    m.hcyl(0.025, 0.04, 0, 0, 0.0, "schwarz", seg=8, axis="y")


# ---------------------------------------------------------------- Büro
@model("moebel_schreibtisch")
def _(m):
    m.box(1.4, 0.7, 0.04, 0, 0, 0.72, "hellholz")
    for sx in (-1, 1):
        m.box(0.04, 0.6, 0.72, sx * 0.66, 0, 0, "dunkelgrau")
    m.box(1.28, 0.02, 0.35, 0, -0.3, 0.37, "dunkelgrau")
    m.box(0.35, 0.5, 0.5, 0.5, 0, 0.22, "grau")
    for z in (0.28, 0.45, 0.62):
        m.box(0.30, 0.01, 0.12, 0.5, 0.255, z - 0.06, "dunkelgrau")


@model("moebel_buerostuhl")
def _(m):
    m.cyl(0.04, 0.35, 0, 0, 0.08, "dunkelgrau", seg=6)
    for i in range(5):
        a = i * math.tau / 5
        m.box(0.28, 0.04, 0.03, math.cos(a) * 0.14, math.sin(a) * 0.14, 0.05, "schwarz", rot=(0, 0, a))
        m.cyl(0.03, 0.04, math.cos(a) * 0.27, math.sin(a) * 0.27, 0.0, "schwarz", seg=6)
    m.box(0.46, 0.46, 0.08, 0, 0, 0.43, "blau")
    m.box(0.44, 0.07, 0.52, 0, -0.21, 0.53, "blau")
    m.box(0.05, 0.38, 0.04, 0.27, 0, 0.62, "schwarz")
    m.box(0.05, 0.38, 0.04, -0.27, 0, 0.62, "schwarz")


@model("moebel_aktenschrank")
def _(m):
    m.box(0.5, 0.6, 1.4, 0, 0, 0, "grau")
    for z in (0.05, 0.40, 0.75, 1.10):
        m.box(0.46, 0.02, 0.30, 0, 0.31, z, "hellgrau")
        m.box(0.14, 0.03, 0.025, 0, 0.335, z + 0.2, "schwarz")


@model("moebel_regal")
def _(m):
    for sx in (-1, 1):
        m.box(0.04, 0.35, 1.9, sx * 0.48, 0, 0, "dunkelholz")
    for z in (0.0, 0.45, 0.90, 1.35, 1.86):
        m.box(1.0, 0.35, 0.04, 0, 0, z, "holz")
    m.box(0.96, 0.02, 1.86, 0, -0.17, 0.02, "dunkelholz")


@model("moebel_drucker")
def _(m):
    m.box(0.55, 0.45, 0.30, 0, 0, 0, "hellgrau")
    m.box(0.50, 0.40, 0.10, 0, 0, 0.30, "grau")
    m.box(0.30, 0.20, 0.01, 0, 0.1, 0.405, "weiss")
    m.box(0.20, 0.08, 0.02, 0.13, 0.19, 0.34, "dunkelgrau")
    m.box(0.08, 0.02, 0.04, -0.15, 0.226, 0.2, "gruen")


@model("moebel_whiteboard")
def _(m):
    m.box(1.6, 0.04, 1.0, 0, 0, 1.0, "grau")
    m.box(1.52, 0.045, 0.92, 0, 0, 1.04, "weiss")
    m.box(0.5, 0.06, 0.03, 0, 0.04, 0.97, "dunkelgrau")


@model("moebel_pflanze")
def _(m):
    m.cyl(0.18, 0.32, 0, 0, 0, "orange", seg=8, r2=0.14)
    m.cyl(0.15, 0.02, 0, 0, 0.30, "erde", seg=8)
    for i in range(6):
        a = i * math.tau / 6
        m.cyl(0.02, 0.5, math.cos(a) * 0.06, math.sin(a) * 0.06, 0.32, "blatt", seg=4, r2=0.14,
              rot=(math.sin(a) * 0.5, -math.cos(a) * 0.5, 0))


@model("moebel_deckenlampe")
def _(m):
    m.box(0.6, 0.6, 0.04, 0, 0, 0.0, "hellgrau")
    m.box(0.54, 0.54, 0.01, 0, 0, -0.005, "weiss")


@model("moebel_heizluefter")
def _(m):
    m.box(0.30, 0.16, 0.30, 0, 0, 0, "orange")
    m.box(0.26, 0.01, 0.20, 0, 0.085, 0.05, "dunkelgrau")
    m.box(0.10, 0.04, 0.03, 0, 0.0, 0.30, "schwarz")
    m.box(0.30, 0.04, 0.02, 0, -0.1, 0.0, "schwarz")


@model("moebel_steckdosenleiste")
def _(m):
    m.box(0.42, 0.06, 0.035, 0, 0, 0, "weiss")
    for i in range(5):
        m.box(0.05, 0.062, 0.025, -0.16 + i * 0.08, 0, 0.005, "schwarz")
    m.box(0.04, 0.02, 0.02, 0.24, 0, 0.01, "rot")
    m.hcyl(0.006, 0.5, 0.45, 0, 0.012, "schwarz", seg=4)


@model("moebel_kaffeemaschine")
def _(m):
    m.box(0.26, 0.30, 0.04, 0, 0, 0, "schwarz")
    m.box(0.26, 0.10, 0.34, 0, -0.10, 0, "schwarz")
    m.box(0.26, 0.28, 0.06, 0, 0.0, 0.30, "schwarz")
    m.cyl(0.07, 0.16, 0, 0.07, 0.04, "glas", seg=8)
    m.cyl(0.072, 0.06, 0, 0.07, 0.04, "dunkelgrau", seg=8)
    m.box(0.03, 0.02, 0.03, 0.09, -0.04, 0.2, "rot")


@model("moebel_wasserkocher")
def _(m):
    m.cyl(0.08, 0.2, 0, 0, 0.02, "weiss", seg=8, r2=0.07)
    m.cyl(0.09, 0.03, 0, 0, 0.0, "schwarz", seg=8)
    m.box(0.02, 0.05, 0.14, 0.09, 0, 0.06, "schwarz")
    m.box(0.04, 0.03, 0.03, 0, 0.0, 0.23, "schwarz")


@model("moebel_papierstapel")
def _(m):
    for i in range(14):
        m.box(0.21 + (i % 3) * 0.005, 0.30, 0.012, ((i * 7) % 5 - 2) * 0.004, ((i * 3) % 5 - 2) * 0.004, i * 0.012, "weiss")


@model("moebel_kartons_stapel")
def _(m):
    # Ordentlich gestapelte Versandkartons mit Klebeband
    for x in (-0.125, 0.125):
        m.box(0.245, 0.4, 0.28, x, 0, 0, "karton")
        m.box(0.06, 0.402, 0.282, x, 0, 0.0, "hellholz")
        m.box(0.235, 0.38, 0.26, x, 0, 0.28, "karton")
        m.box(0.06, 0.382, 0.262, x, 0, 0.28, "hellholz")
    m.box(0.32, 0.32, 0.22, 0.02, 0.01, 0.54, "karton")
    m.box(0.06, 0.322, 0.222, 0.02, 0.01, 0.54, "hellholz")


@model("moebel_papierkorb")
def _(m):
    m.cyl(0.14, 0.34, 0, 0, 0, "dunkelgrau", seg=10, r2=0.17)
    m.cyl(0.17, 0.02, 0, 0, 0.33, "schwarz", seg=10)


@model("moebel_laptop")
def _(m):
    m.box(0.32, 0.22, 0.015, 0, 0, 0, "silber")
    m.box(0.30, 0.01, 0.2, 0, -0.105, 0.0, "silber", rot=(-0.3, 0, 0))
    m.box(0.27, 0.005, 0.17, 0, -0.095, 0.01, "schwarz", rot=(-0.3, 0, 0))


@model("moebel_monitor")
def _(m):
    m.box(0.55, 0.04, 0.33, 0, 0, 0.17, "schwarz")
    m.box(0.52, 0.012, 0.30, 0, 0.021, 0.185, "hellblau")
    m.box(0.05, 0.04, 0.14, 0, 0, 0.03, "dunkelgrau")
    m.box(0.22, 0.16, 0.02, 0, 0, 0.0, "dunkelgrau")


@model("moebel_whiteboard_tafelstift")
def _(m):
    m.hcyl(0.008, 0.13, 0, 0, 0.008, "blau", seg=6)


@model("moebel_wasserspender")
def _(m):
    m.box(0.32, 0.32, 0.95, 0, 0, 0, "weiss")
    m.cyl(0.13, 0.40, 0, 0, 0.95, "glas", seg=10)
    m.box(0.06, 0.04, 0.05, -0.04, 0.17, 0.72, "blau")
    m.box(0.06, 0.04, 0.05, 0.04, 0.17, 0.72, "rot")


# ---------------------------------------------------------------- Küche
@model("moebel_herd")
def _(m):
    m.box(0.6, 0.6, 0.9, 0, 0, 0, "weiss")
    m.box(0.58, 0.58, 0.02, 0, 0, 0.9, "schwarz")
    for x, y in ((-0.14, -0.14), (0.14, -0.14), (-0.14, 0.14), (0.14, 0.14)):
        m.cyl(0.08, 0.01, x, y, 0.92, "dunkelgrau", seg=10)
    m.box(0.50, 0.02, 0.38, 0, 0.30, 0.20, "schwarz")
    m.box(0.50, 0.02, 0.04, 0, 0.30, 0.78, "silber")
    for i in range(4):
        m.cyl(0.02, 0.03, -0.18 + i * 0.12, 0.31, 0.83, "schwarz", seg=6, rot=(math.pi / 2, 0, 0))


@model("moebel_fritteuse")
def _(m):
    m.box(0.4, 0.45, 0.30, 0, 0, 0, "chrom")
    m.box(0.34, 0.32, 0.12, 0, 0.0, 0.30, "schwarz")
    m.box(0.30, 0.28, 0.01, 0, 0, 0.42, "gelb")
    m.box(0.20, 0.03, 0.03, 0, 0.22, 0.2, "schwarz")


@model("moebel_topf_oel")
def _(m):
    m.cyl(0.13, 0.14, 0, 0, 0, "silber", seg=12)
    m.cyl(0.115, 0.01, 0, 0, 0.125, "gelb", seg=12)
    m.box(0.12, 0.03, 0.02, 0.2, 0, 0.1, "schwarz")


@model("moebel_pfanne")
def _(m):
    m.cyl(0.14, 0.04, 0, 0, 0, "dunkelgrau", seg=12, r2=0.16)
    m.box(0.22, 0.03, 0.02, 0.26, 0, 0.03, "schwarz")


@model("moebel_spuele")
def _(m):
    m.box(1.2, 0.6, 0.85, 0, 0, 0, "weiss")
    m.box(1.22, 0.62, 0.04, 0, 0, 0.85, "grau")
    m.box(0.5, 0.4, 0.02, -0.25, 0.0, 0.88, "metall")
    m.cyl(0.015, 0.2, 0.0, -0.22, 0.89, "chrom", seg=6)
    m.box(0.02, 0.1, 0.02, 0.0, -0.17, 1.07, "chrom")


@model("moebel_haengeschrank")
def _(m):
    m.box(0.8, 0.35, 0.7, 0, 0, 1.5, "hellholz")
    m.box(0.38, 0.02, 0.62, -0.2, 0.185, 1.54, "holz")
    m.box(0.38, 0.02, 0.62, 0.2, 0.185, 1.54, "holz")


@model("moebel_esstisch")
def _(m):
    m.box(1.6, 0.8, 0.05, 0, 0, 0.72, "hellholz")
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.box(0.06, 0.06, 0.72, sx * 0.72, sy * 0.34, 0, "dunkelholz")


@model("moebel_bank")
def _(m):
    m.box(1.4, 0.35, 0.05, 0, 0, 0.45, "holz")
    for sx in (-1, 1):
        m.box(0.05, 0.3, 0.45, sx * 0.6, 0, 0, "dunkelgrau")


@model("moebel_gasbrenner")
def _(m):
    m.box(0.30, 0.20, 0.06, 0, 0, 0, "dunkelgrau")
    m.cyl(0.035, 0.12, 0, 0, 0.06, "silber", seg=8, r2=0.025)
    m.box(0.04, 0.05, 0.04, 0.12, 0, 0.06, "gelb")
    m.hcyl(0.008, 0.3, -0.25, 0, 0.03, "rot", seg=6)


@model("moebel_gasflasche")
def _(m):
    m.cyl(0.09, 0.55, 0, 0, 0, "rot", seg=10)
    m.cyl(0.09, 0.06, 0, 0, 0.55, "rot", seg=10, r2=0.03)
    m.cyl(0.03, 0.08, 0, 0, 0.61, "chrom", seg=8)
    m.box(0.06, 0.02, 0.02, 0.0, 0.0, 0.69, "schwarz")


@model("moebel_metalltonne")
def _(m):
    m.cyl(0.25, 0.6, 0, 0, 0, "grau", seg=12)
    m.cyl(0.255, 0.04, 0, 0, 0.30, "dunkelgrau", seg=12)
    m.cyl(0.26, 0.03, 0, 0, 0.6, "dunkelgrau", seg=12)
    m.box(0.30, 0.30, 0.02, 0, 0, 0.64, "gelb")


# ---------------------------------------------------------------- Labor / Werkstatt
@model("moebel_werkbank")
def _(m):
    m.box(1.8, 0.7, 0.06, 0, 0, 0.88, "holz")
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.box(0.07, 0.07, 0.88, sx * 0.82, sy * 0.28, 0, "dunkelgrau")
    m.box(1.7, 0.6, 0.03, 0, 0, 0.25, "grau")


@model("moebel_werkzeugwand")
def _(m):
    m.box(1.4, 0.04, 0.9, 0, 0, 1.2, "hellholz")
    m.box(0.04, 0.06, 0.3, -0.4, 0.04, 1.5, "metall")
    m.box(0.16, 0.05, 0.04, 0.2, 0.04, 1.6, "rot")
    m.box(0.04, 0.05, 0.22, 0.4, 0.04, 1.3, "blau")
    m.box(0.30, 0.04, 0.03, -0.1, 0.04, 1.3, "schwarz")


@model("moebel_loetkolben")
def _(m):
    m.hcyl(0.012, 0.22, 0, 0, 0.02, "schwarz", seg=6)
    m.hcyl(0.004, 0.06, 0.14, 0, 0.02, "metall", seg=4)
    m.box(0.07, 0.07, 0.03, -0.2, 0, 0, "dunkelgrau")


@model("moebel_labortisch")
def _(m):
    m.box(1.6, 0.8, 0.05, 0, 0, 0.88, "schwarz")
    m.box(1.5, 0.7, 0.88, 0, 0, 0, "weiss")
    for i in range(3):
        m.box(0.46, 0.02, 0.7, -0.5 + i * 0.5, 0.36, 0.08, "hellgrau")


@model("moebel_abzug_schrank")
def _(m):
    m.box(1.0, 0.6, 2.0, 0, 0, 0, "hellgrau")
    m.box(0.9, 0.02, 0.8, 0, 0.31, 1.0, "glas")


# ---------------------------------------------------------------- Lager / Akku
@model("moebel_palette")
def _(m):
    for y in (-0.5, 0.0, 0.5):
        m.box(1.2, 0.1, 0.1, 0, y * 0.9, 0.0, "hellholz")
    for x in (-0.55, 0.0, 0.55):
        m.box(0.12, 0.8, 0.08, x, 0, 0.1, "holz")
    for i in range(5):
        m.box(1.2, 0.12, 0.02, 0, -0.36 + i * 0.18, 0.18, "hellholz")


@model("moebel_karton")
def _(m):
    m.box(0.4, 0.3, 0.3, 0, 0, 0, "karton")
    m.box(0.42, 0.04, 0.01, 0, 0, 0.3, "hellholz")
    m.box(0.12, 0.31, 0.01, 0, 0, 0.0, "hellholz")
    m.box(0.12, 0.001, 0.08, 0.1, 0.151, 0.15, "weiss")


@model("moebel_lagerregal")
def _(m):
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.box(0.06, 0.06, 2.4, sx * 0.95, sy * 0.4, 0, "blau")
    for z in (0.1, 0.9, 1.7):
        m.box(1.96, 0.9, 0.05, 0, 0, z, "orange")
    m.box(1.96, 0.04, 0.04, 0, 0.4, 2.35, "orange")


@model("moebel_rollwagen")
def _(m):
    m.box(0.9, 0.55, 0.04, 0, 0, 0.12, "grau")
    m.box(0.04, 0.55, 0.85, -0.43, 0, 0.12, "dunkelgrau")
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.cyl(0.05, 0.04, sx * 0.38, sy * 0.22, 0.0, "schwarz", seg=8)


@model("moebel_akku_ladeschrank")
def _(m):
    m.box(0.9, 0.6, 1.9, 0, 0, 0, "rot")
    m.box(0.86, 0.02, 1.8, 0, 0.31, 0.05, "dunkelrot")
    m.box(0.12, 0.03, 0.12, 0.3, 0.33, 1.5, "gelb")
    m.box(0.04, 0.03, 0.30, -0.35, 0.33, 1.0, "chrom")
    m.box(0.35, 0.01, 0.20, 0, 0.32, 1.65, "gelb")


@model("moebel_akku_quarantaenebox")
def _(m):
    m.box(0.5, 0.4, 0.32, 0, 0, 0, "orange")
    m.box(0.52, 0.42, 0.04, 0, 0, 0.32, "dunkelgrau")
    m.box(0.20, 0.01, 0.14, 0, 0.205, 0.10, "gelb")
    m.box(0.04, 0.012, 0.08, 0, 0.21, 0.13, "schwarz")


@model("item_akku")
def _(m):
    m.box(0.07, 0.035, 0.12, 0, 0, 0, "silber")
    m.box(0.07, 0.036, 0.04, 0, 0, 0.02, "blau")
    m.box(0.02, 0.03, 0.015, 0, 0, 0.12, "gelb")


@model("item_akku_beschaedigt")
def _(m):
    m.box(0.07, 0.035, 0.12, 0, 0, 0, "dunkelgrau")
    m.box(0.07, 0.036, 0.04, 0, 0, 0.02, "dunkelrot")
    m.box(0.03, 0.037, 0.05, 0.02, 0, 0.06, "schwarz")
    m.box(0.02, 0.03, 0.015, 0, 0, 0.12, "orange")


@model("item_akku_geblaeht")
def _(m):
    m.box(0.075, 0.06, 0.125, 0, 0, 0, "silber")
    m.box(0.085, 0.045, 0.10, 0, 0, 0.01, "metall")
    m.box(0.07, 0.07, 0.04, 0, 0, 0.04, "hellgrau")
    m.box(0.02, 0.03, 0.015, 0, 0, 0.125, "gelb")


@model("item_powerbank")
def _(m):
    m.box(0.07, 0.025, 0.14, 0, 0, 0, "schwarz")
    m.box(0.05, 0.026, 0.02, 0, 0, 0.11, "gruen")


@model("item_powerbank_geblaeht")
def _(m):
    m.box(0.075, 0.05, 0.145, 0, 0, 0, "schwarz")
    m.box(0.065, 0.06, 0.1, 0, 0, 0.02, "grau")
    m.box(0.05, 0.052, 0.02, 0, 0, 0.12, "rot")


@model("item_handscanner")
def _(m):
    m.box(0.07, 0.04, 0.12, 0, 0, 0.0, "schwarz")
    m.box(0.06, 0.03, 0.05, 0, 0.03, 0.10, "dunkelgrau")
    m.box(0.055, 0.005, 0.07, 0, -0.022, 0.03, "hellblau")
    m.box(0.04, 0.03, 0.02, 0, 0.06, 0.12, "rot")


@model("item_ladegeraet")
def _(m):
    m.box(0.05, 0.03, 0.06, 0, 0, 0, "weiss")
    m.hcyl(0.004, 0.4, 0, 0.2, 0.01, "weiss", seg=4, axis="y")


# ---------------------------------------------------------------- Rauch- und Brandschutztechnik
@model("moebel_rauchmelder")
def _(m):
    m.cyl(0.06, 0.03, 0, 0, 0.0, "weiss", seg=12)
    m.cyl(0.03, 0.015, 0, 0, 0.03, "hellgrau", seg=10)
    m.box(0.012, 0.012, 0.004, 0.04, 0, 0.0, "rot")


@model("moebel_druckknopfmelder")
def _(m):
    m.box(0.10, 0.04, 0.10, 0, 0, 1.2, "rot")
    m.box(0.07, 0.01, 0.07, 0, 0.025, 1.215, "weiss")
    m.box(0.03, 0.012, 0.03, 0, 0.03, 1.235, "dunkelrot")
    m.box(0.10, 0.044, 0.02, 0, 0, 1.19, "schwarz")


@model("moebel_sprinkler")
def _(m):
    m.cyl(0.012, 0.08, 0, 0, 0.0, "chrom", seg=6)
    m.cyl(0.02, 0.012, 0, 0, -0.012, "rot", seg=8)
    m.cyl(0.035, 0.004, 0, 0, -0.04, "chrom", seg=8)


@model("moebel_alarmsirene")
def _(m):
    m.box(0.14, 0.07, 0.14, 0, 0, 0, "rot")
    m.cyl(0.04, 0.04, 0, 0.04, 0.05, "weiss", seg=10, rot=(math.pi / 2, 0, 0))


@model("moebel_erste_hilfe_kasten")
def _(m):
    m.box(0.32, 0.12, 0.28, 0, 0, 1.2, "gruen")
    m.box(0.16, 0.125, 0.04, 0, 0, 1.32, "weiss")
    m.box(0.04, 0.125, 0.16, 0, 0, 1.26, "weiss")


@model("moebel_sammelplatz_schild")
def _(m):
    m.cyl(0.03, 2.2, 0, 0, 0, "grau", seg=6)
    m.box(0.8, 0.04, 0.8, 0, 0, 1.5, "gruen")
    m.box(0.7, 0.045, 0.7, 0, 0, 1.55, "dunkelgruen")
    for i in range(4):
        a = i * math.pi / 2
        m.box(0.2, 0.05, 0.06, math.cos(a) * 0.17, 0.0, 1.85 + math.sin(a) * 0.17, "weiss",
              rot=(0, -a, 0))


# ---------------------------------------------------------------- Schilder (flache Tafeln, Symbole aus Quadern)
def sign(m, bg, fg, kind, w=0.30, h=0.30, z=1.5):
    m.box(w, 0.02, h, 0, 0, z, bg)
    m.box(w - 0.03, 0.022, h - 0.03, 0, 0, z + 0.015, fg if kind == "rahmen" else bg)
    if kind == "rahmen":
        return
    sx = w * 0.5
    if kind == "loescher":
        m.box(0.06, 0.03, 0.14, -0.02, 0, z + h * 0.18, fg)
        m.box(0.07, 0.03, 0.02, 0.01, 0, z + h * 0.68, fg)
        m.box(0.02, 0.03, 0.10, 0.07, 0, z + h * 0.45, fg)
    elif kind == "notausgang":
        m.box(0.05, 0.03, 0.09, -0.02, 0, z + h * 0.35, fg)
        m.box(0.035, 0.03, 0.035, -0.02, 0, z + h * 0.72, fg)
        m.box(0.10, 0.03, 0.025, 0.06, 0, z + h * 0.48, fg)
    elif kind == "pfeil":
        m.box(0.15, 0.03, 0.04, 0, 0, z + h * 0.45, fg)
        m.box(0.05, 0.03, 0.12, 0.09, 0, z + h * 0.40, fg, rot=(0, 0.6, 0))
    elif kind == "verbot":
        m.box(0.20, 0.03, 0.035, 0, 0, z + h * 0.45, fg, rot=(0, math.pi / 4, 0))
    elif kind == "flamme":
        m.cyl(0.07, 0.12, 0, 0, z + h * 0.18, fg, seg=6, r2=0.0)
        m.box(0.04, 0.03, 0.05, 0, 0, z + h * 0.22, "gelb")
    elif kind == "blitz":
        m.box(0.04, 0.03, 0.12, 0, 0, z + h * 0.35, "schwarz", rot=(0, 0.4, 0))
        m.box(0.04, 0.03, 0.10, 0.02, 0, z + h * 0.2, "schwarz", rot=(0, -0.4, 0))
    elif kind == "akku":
        m.box(0.10, 0.03, 0.14, 0, 0, z + h * 0.25, "schwarz")
        m.box(0.04, 0.03, 0.02, 0, 0, z + h * 0.75, "schwarz")


for _n, _bg, _fg, _k in [
    ("loescher", "rot", "weiss", "loescher"),
    ("notausgang", "gruen", "weiss", "notausgang"),
    ("fluchtweg_pfeil", "gruen", "weiss", "pfeil"),
    ("feuer_verboten", "rot", "weiss", "verbot"),
    ("rauchen_verboten", "rot", "weiss", "verbot"),
    ("warnung_feuergefahr", "gelb", "rot", "flamme"),
    ("warnung_elektrisch", "gelb", "schwarz", "blitz"),
    ("warnung_akku", "gelb", "schwarz", "akku"),
    ("brandmelder", "rot", "weiss", "flamme"),
]:
    MODELS["schild_" + _n] = (lambda bg, fg, k: (lambda m: sign(m, bg, fg, k, z=0.0)))(_bg, _fg, _k)


@model("schild_fluchtplan")
def _(m):
    m.box(0.6, 0.02, 0.42, 0, 0, 0, "gruen")
    m.box(0.56, 0.022, 0.38, 0, 0, 0.02, "weiss")
    m.box(0.12, 0.024, 0.08, -0.12, 0, 0.18, "hellblau")
    m.box(0.10, 0.024, 0.18, 0.10, 0, 0.1, "hellgrau")
    m.box(0.20, 0.024, 0.02, 0.0, 0, 0.05, "gruen")
    m.box(0.03, 0.026, 0.03, 0.18, 0, 0.30, "rot")


@model("schild_brandschutzordnung")
def _(m):
    m.box(0.45, 0.02, 0.6, 0, 0, 0, "weiss")
    m.box(0.45, 0.022, 0.08, 0, 0, 0.52, "rot")
    for i in range(5):
        m.box(0.34, 0.024, 0.015, 0, 0, 0.1 + i * 0.07, "grau")


# ---------------------------------------------------------------- Deko / Hub
@model("deko_bilderrahmen")
def _(m):
    m.box(0.5, 0.03, 0.38, 0, 0, 0, "dunkelholz")
    m.box(0.44, 0.032, 0.32, 0, 0, 0.03, "hellblau")
    m.box(0.20, 0.034, 0.08, 0, 0, 0.05, "gruen")


@model("deko_wanduhr")
def _(m):
    m.cyl(0.18, 0.03, 0, 0, 0, "schwarz", seg=14, rot=(math.pi / 2, 0, 0))
    m.cyl(0.16, 0.035, 0, 0, 0.0, "weiss", seg=14, rot=(math.pi / 2, 0, 0))
    m.box(0.015, 0.04, 0.10, 0, 0.01, 0.0, "schwarz")
    m.box(0.012, 0.04, 0.13, 0.02, 0.01, 0.0, "rot", rot=(0, 1.2, 0))


@model("deko_teppich")
def _(m):
    m.box(2.0, 1.4, 0.015, 0, 0, 0, "blau")
    m.box(1.8, 1.2, 0.017, 0, 0, 0, "hellblau")


@model("deko_tafel_klassenzimmer")
def _(m):
    m.box(2.6, 0.05, 1.1, 0, 0, 0.9, "dunkelholz")
    m.box(2.5, 0.055, 1.0, 0, 0, 0.95, "dunkelgruen")
    m.box(2.4, 0.07, 0.03, 0, 0.03, 0.87, "hellholz")


@model("deko_schulbank")
def _(m):
    m.box(0.7, 0.5, 0.04, 0, 0, 0.72, "hellholz")
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.box(0.035, 0.035, 0.72, sx * 0.32, sy * 0.21, 0, "grau")
    m.box(0.4, 0.4, 0.04, 0, -0.55, 0.43, "orange")
    m.box(0.4, 0.04, 0.35, 0, -0.73, 0.43, "orange")
    for sx in (-1, 1):
        m.box(0.03, 0.03, 0.43, sx * 0.17, -0.55, 0, "grau")


@model("deko_missionstisch")
def _(m):
    m.box(1.6, 0.8, 0.06, 0, 0, 0.85, "dunkelholz")
    m.box(1.5, 0.7, 0.85, 0, 0, 0, "holz")
    m.box(0.6, 0.4, 0.01, 0, 0, 0.91, "weiss")
    m.box(0.4, 0.3, 0.012, 0, 0, 0.92, "rot")


@model("deko_pass_stempel")
def _(m):
    m.cyl(0.05, 0.05, 0, 0, 0, "schwarz", seg=8)
    m.cyl(0.015, 0.06, 0, 0, 0.05, "dunkelholz", seg=6)
    m.cyl(0.03, 0.03, 0, 0, 0.11, "dunkelholz", seg=8)


@model("deko_brandschutzpass")
def _(m):
    m.box(0.11, 0.015, 0.15, 0, 0, 0, "rot")
    m.box(0.07, 0.017, 0.05, 0, 0, 0.07, "weiss")
    m.box(0.025, 0.018, 0.025, 0, 0, 0.02, "gelb")


@model("deko_loeschi_maskottchen")
def _(m):
    # Löschi: kleiner, runder Feuerlöscher mit Gesicht, Armen und Füßen (ca. 0.75 m hoch)
    for sx in (-1, 1):
        m.box(0.11, 0.17, 0.06, sx * 0.09, 0.02, 0.0, "schwarz")            # Füße
        m.box(0.07, 0.07, 0.07, sx * 0.09, 0.0, 0.05, "dunkelgrau")
    m.cyl(0.19, 0.46, 0, 0, 0.11, "rot", seg=10)                             # Körper
    m.cyl(0.20, 0.07, 0, 0, 0.30, "gelb", seg=10)                            # gelbes Band
    m.cyl(0.14, 0.07, 0, 0, 0.57, "rot", seg=10, r2=0.07)                    # Schulter
    m.cyl(0.06, 0.05, 0, 0, 0.64, "metall", seg=8)                           # Hals
    m.box(0.07, 0.05, 0.03, -0.12, -0.02, 0.70, "metall")                    # kleines Ventil seitlich
    # Schlauch
    m.box(0.03, 0.03, 0.30, 0.17, 0.05, 0.28, "schwarz")
    m.box(0.06, 0.06, 0.05, 0.17, 0.08, 0.26, "metall")
    # Gesicht (Vorderseite = +y)
    for sx in (-1, 1):
        m.box(0.10, 0.03, 0.11, sx * 0.075, 0.185, 0.46, "weiss")
        m.box(0.05, 0.03, 0.06, sx * 0.075 + sx * 0.005, 0.20, 0.47, "schwarz")
        m.box(0.02, 0.03, 0.02, sx * 0.075 + sx * 0.012, 0.21, 0.51, "weiss")
        m.box(0.10, 0.03, 0.025, sx * 0.075, 0.19, 0.58, "dunkelrot")       # Augenbrauen
    m.box(0.12, 0.03, 0.025, 0, 0.19, 0.39, "dunkelrot")                     # Mund
    m.box(0.03, 0.03, 0.03, -0.075, 0.19, 0.405, "dunkelrot")
    m.box(0.03, 0.03, 0.03, 0.075, 0.19, 0.405, "dunkelrot")
    # Arme
    for sx in (-1, 1):
        m.box(0.07, 0.07, 0.20, sx * 0.25, 0.02, 0.36, "rot", rot=(0, sx * 0.35, 0))
        m.box(0.08, 0.08, 0.07, sx * 0.30, 0.02, 0.31, "weiss")             # Handschuh
    # Helm
    m.cyl(0.11, 0.05, 0, -0.02, 0.76, "gelb", seg=8, r2=0.07)
    m.box(0.26, 0.20, 0.03, 0, 0.0, 0.745, "gelb")


@model("moebel_wandhydrant")
def _(m):
    m.box(0.70, 0.22, 0.80, 0, 0, 0.55, "rot")
    m.box(0.62, 0.02, 0.72, 0, 0.115, 0.59, "dunkelrot")
    m.cyl(0.22, 0.06, 0, 0.14, 0.75, "grau", seg=12, rot=(math.pi / 2, 0, 0))
    m.box(0.05, 0.03, 0.30, 0.3, 0.13, 0.78, "chrom")


# ---------------------------------------------------------------- Türen (Rahmen und Blatt getrennt, Blatt dreht sich um die Angel)
# Rahmen: Ursprung Mitte am Boden. Blatt: Ursprung an der Angel (x=0), Blatt reicht nach +x.
DOORS = {
    # name: (Breite, Höhe, Rahmenmaterial)
    "buero": (0.9, 2.05, "hellholz"),
    "brandschutz": (0.95, 2.05, "dunkelgrau"),
    "flucht": (1.0, 2.05, "dunkelgruen"),
    "glas": (0.9, 2.1, "dunkelgrau"),
}


def _frame(m, w, h, mt, depth=0.14):
    t = 0.07
    m.box(t, depth, h, -w / 2 - t / 2, 0, 0, mt)
    m.box(t, depth, h, w / 2 + t / 2, 0, 0, mt)
    m.box(w + 2 * t, depth, t, 0, 0, h, mt)
    m.box(w + 0.02, depth * 0.9, 0.02, 0, 0, 0.0, "dunkelgrau")  # Schwelle


for _n, (_w, _h, _f) in DOORS.items():
    MODELS["tuer_rahmen_" + _n] = (lambda w, h, f: (lambda m: _frame(m, w, h, f)))(_w, _h, _f)


@model("tuer_blatt_buero")
def _(m):
    w, h = DOORS["buero"][:2]
    m.box(w, 0.05, h, w / 2, 0, 0, "holz")
    m.box(0.30, 0.056, 0.60, w / 2, 0, 1.1, "dunkelholz")
    m.box(0.30, 0.056, 0.60, w / 2, 0, 0.25, "dunkelholz")
    m.box(0.02, 0.08, 0.02, w - 0.08, 0, 1.0, "chrom")
    m.box(0.12, 0.02, 0.02, w - 0.13, 0.045, 1.0, "chrom")
    m.box(0.03, 0.06, 0.12, 0.0, 0, 0.3, "chrom")
    m.box(0.03, 0.06, 0.12, 0.0, 0, 1.6, "chrom")


@model("tuer_blatt_brandschutz")
def _(m):
    w, h = DOORS["brandschutz"][:2]
    m.box(w, 0.07, h, w / 2, 0, 0, "hellgrau")
    m.box(0.30, 0.075, 0.14, w / 2, 0, 1.55, "rot")
    m.box(0.24, 0.078, 0.02, w / 2, 0, 1.60, "weiss")
    m.box(0.12, 0.02, 0.02, w - 0.13, 0.05, 1.0, "schwarz")
    m.box(0.02, 0.1, 0.02, w - 0.08, 0.02, 1.0, "schwarz")
    m.box(0.30, 0.04, 0.06, w * 0.6, -0.06, 2.0, "dunkelgrau")  # Türschließer
    m.box(0.20, 0.02, 0.02, w * 0.6 + 0.12, -0.07, 2.03, "silber")
    m.box(0.04, 0.08, 0.10, 0.0, 0, 0.3, "dunkelgrau")
    m.box(0.04, 0.08, 0.10, 0.0, 0, 1.7, "dunkelgrau")


@model("tuer_blatt_flucht")
def _(m):
    w, h = DOORS["flucht"][:2]
    m.box(w, 0.07, h, w / 2, 0, 0, "gruen")
    m.box(w - 0.22, 0.02, 0.05, w / 2, 0.045, 1.0, "chrom")  # Panikstange
    m.box(0.30, 0.075, 0.30, w / 2, 0, 1.6, "dunkelgruen")
    m.box(0.22, 0.078, 0.22, w / 2, 0, 1.64, "weiss")
    m.box(0.04, 0.08, 0.10, 0.0, 0, 0.3, "dunkelgruen")


@model("tuer_blatt_glas")
def _(m):
    w, h = DOORS["glas"][:2]
    m.box(w, 0.05, h, w / 2, 0, 0, "grau")
    m.box(w - 0.18, 0.052, 1.40, w / 2, 0, 0.45, "glas")
    m.box(0.02, 0.08, 0.40, w - 0.08, 0, 0.9, "chrom")


@model("tuer_keil")
def _(m):
    m.box(0.12, 0.06, 0.05, 0, 0, 0, "holz")
    m.box(0.06, 0.06, 0.03, 0.03, 0, 0.05, "holz")


@model("moebel_fenster")
def _(m):
    m.box(1.2, 0.10, 0.06, 0, 0, 0.9, "weiss")
    m.box(1.2, 0.10, 0.06, 0, 0, 2.0, "weiss")
    m.box(0.06, 0.10, 1.16, -0.57, 0, 0.9, "weiss")
    m.box(0.06, 0.10, 1.16, 0.57, 0, 0.9, "weiss")
    m.box(0.04, 0.08, 1.1, 0, 0, 0.93, "weiss")
    m.box(1.1, 0.02, 1.1, 0, 0, 0.93, "glas")
    m.box(1.3, 0.14, 0.04, 0, 0.03, 0.86, "weiss")   # Fensterbank


@model("moebel_ventilator_stand")
def _(m):
    m.cyl(0.14, 0.03, 0, 0, 0, "dunkelgrau", seg=10)
    m.cyl(0.02, 0.85, 0, 0, 0.03, "metall", seg=6)
    m.box(0.12, 0.14, 0.14, 0, 0, 0.88, "dunkelgrau")
    m.hcyl(0.15, 0.015, 0, 0.09, 0.95, "metall", seg=12, axis="y")


@model("moebel_ventilator_blatt")
def _(m):
    # Rotor mit Ursprung in der Mitte, dreht sich um die Y-Achse (Blender) = Blickrichtung
    for i in range(4):
        a = i * math.pi / 2
        m.box(0.12, 0.012, 0.13, math.cos(a) * 0.075, 0, math.sin(a) * 0.075 - 0.0, "hellblau", rot=(0, a + 0.4, 0))
    m.hcyl(0.025, 0.04, 0, 0, 0.0, "schwarz", seg=8, axis="y")


# ---------------------------------------------------------------- Büro
@model("moebel_schreibtisch")
def _(m):
    m.box(1.4, 0.7, 0.04, 0, 0, 0.72, "hellholz")
    for sx in (-1, 1):
        m.box(0.04, 0.6, 0.72, sx * 0.66, 0, 0, "dunkelgrau")
    m.box(1.28, 0.02, 0.35, 0, -0.3, 0.37, "dunkelgrau")
    m.box(0.35, 0.5, 0.5, 0.5, 0, 0.22, "grau")
    for z in (0.28, 0.45, 0.62):
        m.box(0.30, 0.01, 0.12, 0.5, 0.255, z - 0.06, "dunkelgrau")


@model("moebel_buerostuhl")
def _(m):
    m.cyl(0.04, 0.35, 0, 0, 0.08, "dunkelgrau", seg=6)
    for i in range(5):
        a = i * math.tau / 5
        m.box(0.28, 0.04, 0.03, math.cos(a) * 0.14, math.sin(a) * 0.14, 0.05, "schwarz", rot=(0, 0, a))
        m.cyl(0.03, 0.04, math.cos(a) * 0.27, math.sin(a) * 0.27, 0.0, "schwarz", seg=6)
    m.box(0.46, 0.46, 0.08, 0, 0, 0.43, "blau")
    m.box(0.44, 0.07, 0.52, 0, -0.21, 0.53, "blau")
    m.box(0.05, 0.38, 0.04, 0.27, 0, 0.62, "schwarz")
    m.box(0.05, 0.38, 0.04, -0.27, 0, 0.62, "schwarz")


@model("moebel_aktenschrank")
def _(m):
    m.box(0.5, 0.6, 1.4, 0, 0, 0, "grau")
    for z in (0.05, 0.40, 0.75, 1.10):
        m.box(0.46, 0.02, 0.30, 0, 0.31, z, "hellgrau")
        m.box(0.14, 0.03, 0.025, 0, 0.335, z + 0.2, "schwarz")


@model("moebel_regal")
def _(m):
    for sx in (-1, 1):
        m.box(0.04, 0.35, 1.9, sx * 0.48, 0, 0, "dunkelholz")
    for z in (0.0, 0.45, 0.90, 1.35, 1.86):
        m.box(1.0, 0.35, 0.04, 0, 0, z, "holz")
    m.box(0.96, 0.02, 1.86, 0, -0.17, 0.02, "dunkelholz")


@model("moebel_drucker")
def _(m):
    m.box(0.55, 0.45, 0.30, 0, 0, 0, "hellgrau")
    m.box(0.50, 0.40, 0.10, 0, 0, 0.30, "grau")
    m.box(0.30, 0.20, 0.01, 0, 0.1, 0.405, "weiss")
    m.box(0.20, 0.08, 0.02, 0.13, 0.19, 0.34, "dunkelgrau")
    m.box(0.08, 0.02, 0.04, -0.15, 0.226, 0.2, "gruen")


@model("moebel_whiteboard")
def _(m):
    m.box(1.6, 0.04, 1.0, 0, 0, 1.0, "grau")
    m.box(1.52, 0.045, 0.92, 0, 0, 1.04, "weiss")
    m.box(0.5, 0.06, 0.03, 0, 0.04, 0.97, "dunkelgrau")


@model("moebel_pflanze")
def _(m):
    m.cyl(0.18, 0.32, 0, 0, 0, "orange", seg=8, r2=0.14)
    m.cyl(0.15, 0.02, 0, 0, 0.30, "erde", seg=8)
    for i in range(6):
        a = i * math.tau / 6
        m.cyl(0.02, 0.5, math.cos(a) * 0.06, math.sin(a) * 0.06, 0.32, "blatt", seg=4, r2=0.14,
              rot=(math.sin(a) * 0.5, -math.cos(a) * 0.5, 0))


@model("moebel_deckenlampe")
def _(m):
    m.box(0.6, 0.6, 0.04, 0, 0, 0.0, "hellgrau")
    m.box(0.54, 0.54, 0.01, 0, 0, -0.005, "weiss")


@model("moebel_heizluefter")
def _(m):
    m.box(0.30, 0.16, 0.30, 0, 0, 0, "orange")
    m.box(0.26, 0.01, 0.20, 0, 0.085, 0.05, "dunkelgrau")
    m.box(0.10, 0.04, 0.03, 0, 0.0, 0.30, "schwarz")
    m.box(0.30, 0.04, 0.02, 0, -0.1, 0.0, "schwarz")


@model("moebel_steckdosenleiste")
def _(m):
    m.box(0.42, 0.06, 0.035, 0, 0, 0, "weiss")
    for i in range(5):
        m.box(0.05, 0.062, 0.025, -0.16 + i * 0.08, 0, 0.005, "schwarz")
    m.box(0.04, 0.02, 0.02, 0.24, 0, 0.01, "rot")
    m.hcyl(0.006, 0.5, 0.45, 0, 0.012, "schwarz", seg=4)


@model("moebel_kaffeemaschine")
def _(m):
    m.box(0.26, 0.30, 0.04, 0, 0, 0, "schwarz")
    m.box(0.26, 0.10, 0.34, 0, -0.10, 0, "schwarz")
    m.box(0.26, 0.28, 0.06, 0, 0.0, 0.30, "schwarz")
    m.cyl(0.07, 0.16, 0, 0.07, 0.04, "glas", seg=8)
    m.cyl(0.072, 0.06, 0, 0.07, 0.04, "dunkelgrau", seg=8)
    m.box(0.03, 0.02, 0.03, 0.09, -0.04, 0.2, "rot")


@model("moebel_wasserkocher")
def _(m):
    m.cyl(0.08, 0.2, 0, 0, 0.02, "weiss", seg=8, r2=0.07)
    m.cyl(0.09, 0.03, 0, 0, 0.0, "schwarz", seg=8)
    m.box(0.02, 0.05, 0.14, 0.09, 0, 0.06, "schwarz")
    m.box(0.04, 0.03, 0.03, 0, 0.0, 0.23, "schwarz")


@model("moebel_papierstapel")
def _(m):
    for i in range(14):
        m.box(0.21 + (i % 3) * 0.005, 0.30, 0.012, ((i * 7) % 5 - 2) * 0.004, ((i * 3) % 5 - 2) * 0.004, i * 0.012, "weiss")


@model("moebel_kartons_stapel")
def _(m):
    # Ordentlich gestapelte Versandkartons mit Klebeband
    for x in (-0.125, 0.125):
        m.box(0.245, 0.4, 0.28, x, 0, 0, "karton")
        m.box(0.06, 0.402, 0.282, x, 0, 0.0, "hellholz")
        m.box(0.235, 0.38, 0.26, x, 0, 0.28, "karton")
        m.box(0.06, 0.382, 0.262, x, 0, 0.28, "hellholz")
    m.box(0.32, 0.32, 0.22, 0.02, 0.01, 0.54, "karton")
    m.box(0.06, 0.322, 0.222, 0.02, 0.01, 0.54, "hellholz")


@model("moebel_papierkorb")
def _(m):
    m.cyl(0.14, 0.34, 0, 0, 0, "dunkelgrau", seg=10, r2=0.17)
    m.cyl(0.17, 0.02, 0, 0, 0.33, "schwarz", seg=10)


@model("moebel_laptop")
def _(m):
    m.box(0.32, 0.22, 0.015, 0, 0, 0, "silber")
    m.box(0.30, 0.01, 0.2, 0, -0.105, 0.0, "silber", rot=(-0.3, 0, 0))
    m.box(0.27, 0.005, 0.17, 0, -0.095, 0.01, "schwarz", rot=(-0.3, 0, 0))


@model("moebel_monitor")
def _(m):
    m.box(0.55, 0.04, 0.33, 0, 0, 0.17, "schwarz")
    m.box(0.52, 0.012, 0.30, 0, 0.021, 0.185, "hellblau")
    m.box(0.05, 0.04, 0.14, 0, 0, 0.03, "dunkelgrau")
    m.box(0.22, 0.16, 0.02, 0, 0, 0.0, "dunkelgrau")


@model("moebel_whiteboard_tafelstift")
def _(m):
    m.hcyl(0.008, 0.13, 0, 0, 0.008, "blau", seg=6)


@model("moebel_wasserspender")
def _(m):
    m.box(0.32, 0.32, 0.95, 0, 0, 0, "weiss")
    m.cyl(0.13, 0.40, 0, 0, 0.95, "glas", seg=10)
    m.box(0.06, 0.04, 0.05, -0.04, 0.17, 0.72, "blau")
    m.box(0.06, 0.04, 0.05, 0.04, 0.17, 0.72, "rot")


# ---------------------------------------------------------------- Küche
@model("moebel_herd")
def _(m):
    m.box(0.6, 0.6, 0.9, 0, 0, 0, "weiss")
    m.box(0.58, 0.58, 0.02, 0, 0, 0.9, "schwarz")
    for x, y in ((-0.14, -0.14), (0.14, -0.14), (-0.14, 0.14), (0.14, 0.14)):
        m.cyl(0.08, 0.01, x, y, 0.92, "dunkelgrau", seg=10)
    m.box(0.50, 0.02, 0.38, 0, 0.30, 0.20, "schwarz")
    m.box(0.50, 0.02, 0.04, 0, 0.30, 0.78, "silber")
    for i in range(4):
        m.cyl(0.02, 0.03, -0.18 + i * 0.12, 0.31, 0.83, "schwarz", seg=6, rot=(math.pi / 2, 0, 0))


@model("moebel_fritteuse")
def _(m):
    m.box(0.4, 0.45, 0.30, 0, 0, 0, "chrom")
    m.box(0.34, 0.32, 0.12, 0, 0.0, 0.30, "schwarz")
    m.box(0.30, 0.28, 0.01, 0, 0, 0.42, "gelb")
    m.box(0.20, 0.03, 0.03, 0, 0.22, 0.2, "schwarz")


@model("moebel_topf_oel")
def _(m):
    m.cyl(0.13, 0.14, 0, 0, 0, "silber", seg=12)
    m.cyl(0.115, 0.01, 0, 0, 0.125, "gelb", seg=12)
    m.box(0.12, 0.03, 0.02, 0.2, 0, 0.1, "schwarz")


@model("moebel_pfanne")
def _(m):
    m.cyl(0.14, 0.04, 0, 0, 0, "dunkelgrau", seg=12, r2=0.16)
    m.box(0.22, 0.03, 0.02, 0.26, 0, 0.03, "schwarz")


@model("moebel_spuele")
def _(m):
    m.box(1.2, 0.6, 0.85, 0, 0, 0, "weiss")
    m.box(1.22, 0.62, 0.04, 0, 0, 0.85, "grau")
    m.box(0.5, 0.4, 0.02, -0.25, 0.0, 0.88, "metall")
    m.cyl(0.015, 0.2, 0.0, -0.22, 0.89, "chrom", seg=6)
    m.box(0.02, 0.1, 0.02, 0.0, -0.17, 1.07, "chrom")


@model("moebel_haengeschrank")
def _(m):
    m.box(0.8, 0.35, 0.7, 0, 0, 1.5, "hellholz")
    m.box(0.38, 0.02, 0.62, -0.2, 0.185, 1.54, "holz")
    m.box(0.38, 0.02, 0.62, 0.2, 0.185, 1.54, "holz")


@model("moebel_esstisch")
def _(m):
    m.box(1.6, 0.8, 0.05, 0, 0, 0.72, "hellholz")
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.box(0.06, 0.06, 0.72, sx * 0.72, sy * 0.34, 0, "dunkelholz")


@model("moebel_bank")
def _(m):
    m.box(1.4, 0.35, 0.05, 0, 0, 0.45, "holz")
    for sx in (-1, 1):
        m.box(0.05, 0.3, 0.45, sx * 0.6, 0, 0, "dunkelgrau")


@model("moebel_gasbrenner")
def _(m):
    m.box(0.30, 0.20, 0.06, 0, 0, 0, "dunkelgrau")
    m.cyl(0.035, 0.12, 0, 0, 0.06, "silber", seg=8, r2=0.025)
    m.box(0.04, 0.05, 0.04, 0.12, 0, 0.06, "gelb")
    m.hcyl(0.008, 0.3, -0.25, 0, 0.03, "rot", seg=6)


@model("moebel_gasflasche")
def _(m):
    m.cyl(0.09, 0.55, 0, 0, 0, "rot", seg=10)
    m.cyl(0.09, 0.06, 0, 0, 0.55, "rot", seg=10, r2=0.03)
    m.cyl(0.03, 0.08, 0, 0, 0.61, "chrom", seg=8)
    m.box(0.06, 0.02, 0.02, 0.0, 0.0, 0.69, "schwarz")


@model("moebel_metalltonne")
def _(m):
    m.cyl(0.25, 0.6, 0, 0, 0, "grau", seg=12)
    m.cyl(0.255, 0.04, 0, 0, 0.30, "dunkelgrau", seg=12)
    m.cyl(0.26, 0.03, 0, 0, 0.6, "dunkelgrau", seg=12)
    m.box(0.30, 0.30, 0.02, 0, 0, 0.64, "gelb")


# ---------------------------------------------------------------- Labor / Werkstatt
@model("moebel_werkbank")
def _(m):
    m.box(1.8, 0.7, 0.06, 0, 0, 0.88, "holz")
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.box(0.07, 0.07, 0.88, sx * 0.82, sy * 0.28, 0, "dunkelgrau")
    m.box(1.7, 0.6, 0.03, 0, 0, 0.25, "grau")


@model("moebel_werkzeugwand")
def _(m):
    m.box(1.4, 0.04, 0.9, 0, 0, 1.2, "hellholz")
    m.box(0.04, 0.06, 0.3, -0.4, 0.04, 1.5, "metall")
    m.box(0.16, 0.05, 0.04, 0.2, 0.04, 1.6, "rot")
    m.box(0.04, 0.05, 0.22, 0.4, 0.04, 1.3, "blau")
    m.box(0.30, 0.04, 0.03, -0.1, 0.04, 1.3, "schwarz")


@model("moebel_loetkolben")
def _(m):
    m.hcyl(0.012, 0.22, 0, 0, 0.02, "schwarz", seg=6)
    m.hcyl(0.004, 0.06, 0.14, 0, 0.02, "metall", seg=4)
    m.box(0.07, 0.07, 0.03, -0.2, 0, 0, "dunkelgrau")


@model("moebel_labortisch")
def _(m):
    m.box(1.6, 0.8, 0.05, 0, 0, 0.88, "schwarz")
    m.box(1.5, 0.7, 0.88, 0, 0, 0, "weiss")
    for i in range(3):
        m.box(0.46, 0.02, 0.7, -0.5 + i * 0.5, 0.36, 0.08, "hellgrau")


@model("moebel_abzug_schrank")
def _(m):
    m.box(1.0, 0.6, 2.0, 0, 0, 0, "hellgrau")
    m.box(0.9, 0.02, 0.8, 0, 0.31, 1.0, "glas")


# ---------------------------------------------------------------- Lager / Akku
@model("moebel_palette")
def _(m):
    for y in (-0.5, 0.0, 0.5):
        m.box(1.2, 0.1, 0.1, 0, y * 0.9, 0.0, "hellholz")
    for x in (-0.55, 0.0, 0.55):
        m.box(0.12, 0.8, 0.08, x, 0, 0.1, "holz")
    for i in range(5):
        m.box(1.2, 0.12, 0.02, 0, -0.36 + i * 0.18, 0.18, "hellholz")


@model("moebel_karton")
def _(m):
    m.box(0.4, 0.3, 0.3, 0, 0, 0, "karton")
    m.box(0.42, 0.04, 0.01, 0, 0, 0.3, "hellholz")
    m.box(0.12, 0.31, 0.01, 0, 0, 0.0, "hellholz")
    m.box(0.12, 0.001, 0.08, 0.1, 0.151, 0.15, "weiss")


@model("moebel_lagerregal")
def _(m):
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.box(0.06, 0.06, 2.4, sx * 0.95, sy * 0.4, 0, "blau")
    for z in (0.1, 0.9, 1.7):
        m.box(1.96, 0.9, 0.05, 0, 0, z, "orange")
    m.box(1.96, 0.04, 0.04, 0, 0.4, 2.35, "orange")


@model("moebel_rollwagen")
def _(m):
    m.box(0.9, 0.55, 0.04, 0, 0, 0.12, "grau")
    m.box(0.04, 0.55, 0.85, -0.43, 0, 0.12, "dunkelgrau")
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.cyl(0.05, 0.04, sx * 0.38, sy * 0.22, 0.0, "schwarz", seg=8)


@model("moebel_akku_ladeschrank")
def _(m):
    m.box(0.9, 0.6, 1.9, 0, 0, 0, "rot")
    m.box(0.86, 0.02, 1.8, 0, 0.31, 0.05, "dunkelrot")
    m.box(0.12, 0.03, 0.12, 0.3, 0.33, 1.5, "gelb")
    m.box(0.04, 0.03, 0.30, -0.35, 0.33, 1.0, "chrom")
    m.box(0.35, 0.01, 0.20, 0, 0.32, 1.65, "gelb")


@model("moebel_akku_quarantaenebox")
def _(m):
    m.box(0.5, 0.4, 0.32, 0, 0, 0, "orange")
    m.box(0.52, 0.42, 0.04, 0, 0, 0.32, "dunkelgrau")
    m.box(0.20, 0.01, 0.14, 0, 0.205, 0.10, "gelb")
    m.box(0.04, 0.012, 0.08, 0, 0.21, 0.13, "schwarz")


@model("item_akku")
def _(m):
    m.box(0.07, 0.035, 0.12, 0, 0, 0, "silber")
    m.box(0.07, 0.036, 0.04, 0, 0, 0.02, "blau")
    m.box(0.02, 0.03, 0.015, 0, 0, 0.12, "gelb")


@model("item_akku_beschaedigt")
def _(m):
    m.box(0.07, 0.035, 0.12, 0, 0, 0, "dunkelgrau")
    m.box(0.07, 0.036, 0.04, 0, 0, 0.02, "dunkelrot")
    m.box(0.03, 0.037, 0.05, 0.02, 0, 0.06, "schwarz")
    m.box(0.02, 0.03, 0.015, 0, 0, 0.12, "orange")


@model("item_akku_geblaeht")
def _(m):
    m.box(0.075, 0.06, 0.125, 0, 0, 0, "silber")
    m.box(0.085, 0.045, 0.10, 0, 0, 0.01, "metall")
    m.box(0.07, 0.07, 0.04, 0, 0, 0.04, "hellgrau")
    m.box(0.02, 0.03, 0.015, 0, 0, 0.125, "gelb")


@model("item_powerbank")
def _(m):
    m.box(0.07, 0.025, 0.14, 0, 0, 0, "schwarz")
    m.box(0.05, 0.026, 0.02, 0, 0, 0.11, "gruen")


@model("item_powerbank_geblaeht")
def _(m):
    m.box(0.075, 0.05, 0.145, 0, 0, 0, "schwarz")
    m.box(0.065, 0.06, 0.1, 0, 0, 0.02, "grau")
    m.box(0.05, 0.052, 0.02, 0, 0, 0.12, "rot")


@model("item_handscanner")
def _(m):
    m.box(0.07, 0.04, 0.12, 0, 0, 0.0, "schwarz")
    m.box(0.06, 0.03, 0.05, 0, 0.03, 0.10, "dunkelgrau")
    m.box(0.055, 0.005, 0.07, 0, -0.022, 0.03, "hellblau")
    m.box(0.04, 0.03, 0.02, 0, 0.06, 0.12, "rot")


@model("item_ladegeraet")
def _(m):
    m.box(0.05, 0.03, 0.06, 0, 0, 0, "weiss")
    m.hcyl(0.004, 0.4, 0, 0.2, 0.01, "weiss", seg=4, axis="y")


# ---------------------------------------------------------------- Rauch- und Brandschutztechnik
@model("moebel_rauchmelder")
def _(m):
    m.cyl(0.06, 0.03, 0, 0, 0.0, "weiss", seg=12)
    m.cyl(0.03, 0.015, 0, 0, 0.03, "hellgrau", seg=10)
    m.box(0.012, 0.012, 0.004, 0.04, 0, 0.0, "rot")


@model("moebel_druckknopfmelder")
def _(m):
    m.box(0.10, 0.04, 0.10, 0, 0, 1.2, "rot")
    m.box(0.07, 0.01, 0.07, 0, 0.025, 1.215, "weiss")
    m.box(0.03, 0.012, 0.03, 0, 0.03, 1.235, "dunkelrot")
    m.box(0.10, 0.044, 0.02, 0, 0, 1.19, "schwarz")


@model("moebel_sprinkler")
def _(m):
    m.cyl(0.012, 0.08, 0, 0, 0.0, "chrom", seg=6)
    m.cyl(0.02, 0.012, 0, 0, -0.012, "rot", seg=8)
    m.cyl(0.035, 0.004, 0, 0, -0.04, "chrom", seg=8)


@model("moebel_alarmsirene")
def _(m):
    m.box(0.14, 0.07, 0.14, 0, 0, 0, "rot")
    m.cyl(0.04, 0.04, 0, 0.04, 0.05, "weiss", seg=10, rot=(math.pi / 2, 0, 0))


@model("moebel_erste_hilfe_kasten")
def _(m):
    m.box(0.32, 0.12, 0.28, 0, 0, 1.2, "gruen")
    m.box(0.16, 0.125, 0.04, 0, 0, 1.32, "weiss")
    m.box(0.04, 0.125, 0.16, 0, 0, 1.26, "weiss")


@model("moebel_sammelplatz_schild")
def _(m):
    m.cyl(0.03, 2.2, 0, 0, 0, "grau", seg=6)
    m.box(0.8, 0.04, 0.8, 0, 0, 1.5, "gruen")
    m.box(0.7, 0.045, 0.7, 0, 0, 1.55, "dunkelgruen")
    for i in range(4):
        a = i * math.pi / 2
        m.box(0.2, 0.05, 0.06, math.cos(a) * 0.17, 0.0, 1.85 + math.sin(a) * 0.17, "weiss",
              rot=(0, -a, 0))


# ---------------------------------------------------------------- Schilder (flache Tafeln, Symbole aus Quadern)
def sign(m, bg, fg, kind, w=0.30, h=0.30, z=1.5):
    m.box(w, 0.02, h, 0, 0, z, bg)
    m.box(w - 0.03, 0.022, h - 0.03, 0, 0, z + 0.015, fg if kind == "rahmen" else bg)
    if kind == "rahmen":
        return
    sx = w * 0.5
    if kind == "loescher":
        m.box(0.06, 0.03, 0.14, -0.02, 0, z + h * 0.18, fg)
        m.box(0.07, 0.03, 0.02, 0.01, 0, z + h * 0.68, fg)
        m.box(0.02, 0.03, 0.10, 0.07, 0, z + h * 0.45, fg)
    elif kind == "notausgang":
        m.box(0.05, 0.03, 0.09, -0.02, 0, z + h * 0.35, fg)
        m.box(0.035, 0.03, 0.035, -0.02, 0, z + h * 0.72, fg)
        m.box(0.10, 0.03, 0.025, 0.06, 0, z + h * 0.48, fg)
    elif kind == "pfeil":
        m.box(0.15, 0.03, 0.04, 0, 0, z + h * 0.45, fg)
        m.box(0.05, 0.03, 0.12, 0.09, 0, z + h * 0.40, fg, rot=(0, 0.6, 0))
    elif kind == "verbot":
        m.box(0.20, 0.03, 0.035, 0, 0, z + h * 0.45, fg, rot=(0, math.pi / 4, 0))
    elif kind == "flamme":
        m.cyl(0.07, 0.12, 0, 0, z + h * 0.18, fg, seg=6, r2=0.0)
        m.box(0.04, 0.03, 0.05, 0, 0, z + h * 0.22, "gelb")
    elif kind == "blitz":
        m.box(0.04, 0.03, 0.12, 0, 0, z + h * 0.35, "schwarz", rot=(0, 0.4, 0))
        m.box(0.04, 0.03, 0.10, 0.02, 0, z + h * 0.2, "schwarz", rot=(0, -0.4, 0))
    elif kind == "akku":
        m.box(0.10, 0.03, 0.14, 0, 0, z + h * 0.25, "schwarz")
        m.box(0.04, 0.03, 0.02, 0, 0, z + h * 0.75, "schwarz")


for _n, _bg, _fg, _k in [
    ("loescher", "rot", "weiss", "loescher"),
    ("notausgang", "gruen", "weiss", "notausgang"),
    ("fluchtweg_pfeil", "gruen", "weiss", "pfeil"),
    ("feuer_verboten", "rot", "weiss", "verbot"),
    ("rauchen_verboten", "rot", "weiss", "verbot"),
    ("warnung_feuergefahr", "gelb", "rot", "flamme"),
    ("warnung_elektrisch", "gelb", "schwarz", "blitz"),
    ("warnung_akku", "gelb", "schwarz", "akku"),
    ("brandmelder", "rot", "weiss", "flamme"),
]:
    MODELS["schild_" + _n] = (lambda bg, fg, k: (lambda m: sign(m, bg, fg, k, z=0.0)))(_bg, _fg, _k)


@model("schild_fluchtplan")
def _(m):
    m.box(0.6, 0.02, 0.42, 0, 0, 0, "gruen")
    m.box(0.56, 0.022, 0.38, 0, 0, 0.02, "weiss")
    m.box(0.12, 0.024, 0.08, -0.12, 0, 0.18, "hellblau")
    m.box(0.10, 0.024, 0.18, 0.10, 0, 0.1, "hellgrau")
    m.box(0.20, 0.024, 0.02, 0.0, 0, 0.05, "gruen")
    m.box(0.03, 0.026, 0.03, 0.18, 0, 0.30, "rot")


@model("schild_brandschutzordnung")
def _(m):
    m.box(0.45, 0.02, 0.6, 0, 0, 0, "weiss")
    m.box(0.45, 0.022, 0.08, 0, 0, 0.52, "rot")
    for i in range(5):
        m.box(0.34, 0.024, 0.015, 0, 0, 0.1 + i * 0.07, "grau")


# ---------------------------------------------------------------- Deko / Hub
@model("deko_bilderrahmen")
def _(m):
    m.box(0.5, 0.03, 0.38, 0, 0, 0, "dunkelholz")
    m.box(0.44, 0.032, 0.32, 0, 0, 0.03, "hellblau")
    m.box(0.20, 0.034, 0.08, 0, 0, 0.05, "gruen")


@model("deko_wanduhr")
def _(m):
    m.cyl(0.18, 0.03, 0, 0, 0, "schwarz", seg=14, rot=(math.pi / 2, 0, 0))
    m.cyl(0.16, 0.035, 0, 0, 0.0, "weiss", seg=14, rot=(math.pi / 2, 0, 0))
    m.box(0.015, 0.04, 0.10, 0, 0.01, 0.0, "schwarz")
    m.box(0.012, 0.04, 0.13, 0.02, 0.01, 0.0, "rot", rot=(0, 1.2, 0))


@model("deko_teppich")
def _(m):
    m.box(2.0, 1.4, 0.015, 0, 0, 0, "blau")
    m.box(1.8, 1.2, 0.017, 0, 0, 0, "hellblau")


@model("deko_tafel_klassenzimmer")
def _(m):
    m.box(2.6, 0.05, 1.1, 0, 0, 0.9, "dunkelholz")
    m.box(2.5, 0.055, 1.0, 0, 0, 0.95, "dunkelgruen")
    m.box(2.4, 0.07, 0.03, 0, 0.03, 0.87, "hellholz")


@model("deko_schulbank")
def _(m):
    m.box(0.7, 0.5, 0.04, 0, 0, 0.72, "hellholz")
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.box(0.035, 0.035, 0.72, sx * 0.32, sy * 0.21, 0, "grau")
    m.box(0.4, 0.4, 0.04, 0, -0.55, 0.43, "orange")
    m.box(0.4, 0.04, 0.35, 0, -0.73, 0.43, "orange")
    for sx in (-1, 1):
        m.box(0.03, 0.03, 0.43, sx * 0.17, -0.55, 0, "grau")


@model("deko_missionstisch")
def _(m):
    m.box(1.6, 0.8, 0.06, 0, 0, 0.85, "dunkelholz")
    m.box(1.5, 0.7, 0.85, 0, 0, 0, "holz")
    m.box(0.6, 0.4, 0.01, 0, 0, 0.91, "weiss")
    m.box(0.4, 0.3, 0.012, 0, 0, 0.92, "rot")


@model("deko_pass_stempel")
def _(m):
    m.cyl(0.05, 0.05, 0, 0, 0, "schwarz", seg=8)
    m.cyl(0.015, 0.06, 0, 0, 0.05, "dunkelholz", seg=6)
    m.cyl(0.03, 0.03, 0, 0, 0.11, "dunkelholz", seg=8)


@model("deko_brandschutzpass")
def _(m):
    m.box(0.11, 0.015, 0.15, 0, 0, 0, "rot")
    m.box(0.07, 0.017, 0.05, 0, 0, 0.07, "weiss")
    m.box(0.025, 0.018, 0.025, 0, 0, 0.02, "gelb")


@model("deko_loeschi_maskottchen")
def _(m):
    # Löschi: kleiner, runder Feuerlöscher mit Gesicht, Armen und Füßen (ca. 0.75 m hoch)
    for sx in (-1, 1):
        m.box(0.11, 0.17, 0.06, sx * 0.09, 0.02, 0.0, "schwarz")            # Füße
        m.box(0.07, 0.07, 0.07, sx * 0.09, 0.0, 0.05, "dunkelgrau")
    m.cyl(0.19, 0.46, 0, 0, 0.11, "rot", seg=10)                             # Körper
    m.cyl(0.20, 0.07, 0, 0, 0.30, "gelb", seg=10)                            # gelbes Band
    m.cyl(0.14, 0.07, 0, 0, 0.57, "rot", seg=10, r2=0.07)                    # Schulter
    m.cyl(0.05, 0.08, 0, 0, 0.64, "metall", seg=8)                           # Hals
    m.box(0.16, 0.07, 0.05, 0, 0, 0.71, "schwarz")                           # Ventilkopf
    m.box(0.03, 0.05, 0.10, 0.10, 0, 0.69, "dunkelgrau")                     # Hebel
    m.box(0.07, 0.05, 0.03, -0.09, 0, 0.72, "metall")
    # Schlauch
    m.box(0.03, 0.03, 0.30, 0.17, 0.05, 0.28, "schwarz")
    m.box(0.06, 0.06, 0.05, 0.17, 0.08, 0.26, "metall")
    # Gesicht (Vorderseite = +y)
    for sx in (-1, 1):
        m.box(0.10, 0.03, 0.11, sx * 0.075, 0.185, 0.46, "weiss")
        m.box(0.05, 0.03, 0.06, sx * 0.075 + sx * 0.005, 0.20, 0.47, "schwarz")
        m.box(0.02, 0.03, 0.02, sx * 0.075 + sx * 0.012, 0.21, 0.51, "weiss")
        m.box(0.09, 0.03, 0.018, sx * 0.075, 0.19, 0.585, "dunkelrot")       # Augenbrauen
    m.box(0.12, 0.03, 0.025, 0, 0.19, 0.39, "dunkelrot")                     # Mund
    m.box(0.03, 0.03, 0.03, -0.075, 0.19, 0.405, "dunkelrot")
    m.box(0.03, 0.03, 0.03, 0.075, 0.19, 0.405, "dunkelrot")
    # Arme hängen seitlich herab
    for sx in (-1, 1):
        m.box(0.06, 0.07, 0.24, sx * 0.235, 0.02, 0.30, "rot")
        m.box(0.07, 0.08, 0.07, sx * 0.235, 0.02, 0.24, "weiss")            # Handschuh
    # Feuerwehrhelm direkt auf dem Kopf
    m.cyl(0.13, 0.07, 0, 0.0, 0.70, "gelb", seg=10, r2=0.09)
    m.box(0.30, 0.22, 0.025, 0, 0.0, 0.69, "gelb")                           # Krempe
    m.box(0.10, 0.02, 0.04, 0, 0.12, 0.74, "rot")                            # Helmschild


@model("deko_feuerwehrauto")
def _(m):
    m.box(2.4, 1.0, 0.5, 0, 0, 0.35, "rot")
    m.box(0.8, 1.0, 0.5, 0.8, 0, 0.85, "rot")
    m.box(0.5, 1.02, 0.25, 0.85, 0, 0.9, "glas")
    m.box(1.4, 0.06, 0.04, -0.35, 0, 0.88, "weiss")
    m.box(0.5, 0.2, 0.04, 0.8, 0, 1.35, "blau")
    for x in (-0.8, 0.8):
        for y in (-0.5, 0.5):
            m.cyl(0.18, 0.12, x, y, 0.18, "schwarz", seg=10, rot=(math.pi / 2, 0, 0))
            m.cyl(0.10, 0.125, x, y, 0.18, "grau", seg=10, rot=(math.pi / 2, 0, 0))
    m.box(2.0, 0.02, 0.04, -0.2, 0.505, 0.62, "gelb")


@model("deko_tuer_klassenzimmer_schild")
def _(m):
    m.box(0.3, 0.02, 0.1, 0, 0, 0, "blau")
    m.box(0.22, 0.022, 0.025, 0, 0, 0.04, "weiss")


@model("deko_kaffeetasse")
def _(m):
    m.cyl(0.04, 0.09, 0, 0, 0, "weiss", seg=10, r2=0.036)
    m.box(0.015, 0.03, 0.05, 0.05, 0, 0.02, "weiss")
    m.cyl(0.034, 0.002, 0, 0, 0.085, "dunkelholz", seg=10)


@model("deko_stuhl_schlicht")
def _(m):
    m.box(0.42, 0.42, 0.04, 0, 0, 0.45, "holz")
    m.box(0.42, 0.04, 0.42, 0, -0.19, 0.49, "holz")
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.box(0.04, 0.04, 0.45, sx * 0.18, sy * 0.18, 0, "dunkelholz")


@model("deko_sofa")
def _(m):
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.box(0.06, 0.06, 0.1, sx * 0.82, sy * 0.33, 0.0, "dunkelholz")   # Füße
    m.box(1.8, 0.8, 0.30, 0, 0, 0.1, "blau")
    m.box(1.8, 0.2, 0.45, 0, -0.3, 0.4, "blau")
    for sx in (-1, 1):
        m.box(0.15, 0.8, 0.50, sx * 0.82, 0, 0.1, "hellblau")
    m.box(0.7, 0.55, 0.12, -0.4, 0.05, 0.4, "hellblau")
    m.box(0.7, 0.55, 0.12, 0.4, 0.05, 0.4, "hellblau")


@model("deko_kuehlschrank")
def _(m):
    m.box(0.6, 0.65, 1.8, 0, 0, 0, "weiss")
    m.box(0.58, 0.01, 0.02, 0, 0.33, 1.15, "grau")
    m.box(0.03, 0.04, 0.4, 0.22, 0.34, 1.25, "silber")
    m.box(0.03, 0.04, 0.25, 0.22, 0.34, 0.6, "silber")


@model("deko_mikrowelle")
def _(m):
    m.box(0.45, 0.35, 0.28, 0, 0, 0, "weiss")
    m.box(0.28, 0.01, 0.2, -0.05, 0.18, 0.04, "schwarz")
    m.box(0.07, 0.01, 0.2, 0.15, 0.18, 0.04, "grau")


# ---------------------------------------------------------------- Logistikzentrum
@model("deko_foerderband")
def _(m):
    m.box(3.0, 0.7, 0.12, 0, 0, 0.7, "dunkelgrau")
    m.box(2.9, 0.6, 0.02, 0, 0, 0.82, "schwarz")
    for x in (-1.3, 0, 1.3):
        for y in (-0.3, 0.3):
            m.box(0.06, 0.06, 0.7, x, y, 0, "gelb")


@model("deko_hubwagen")
def _(m):
    for sx in (-1, 1):
        m.box(0.16, 1.1, 0.08, sx * 0.19, 0.05, 0.0, "rot")                # Gabelzinken liegen auf
    m.box(0.55, 0.3, 0.3, 0, -0.5, 0.0, "rot")                             # Hydraulik-Block
    m.box(0.06, 0.06, 1.1, 0, -0.5, 0.25, "dunkelgrau", rot=(0.6, 0, 0))
    m.box(0.18, 0.04, 0.04, 0, -0.7, 0.9, "schwarz")


@model("deko_gabelstapler")
def _(m):
    m.box(1.2, 2.0, 0.6, 0, -0.2, 0.3, "gelb")
    m.box(1.1, 0.6, 0.15, 0, -0.9, 0.9, "schwarz")
    for sx in (-1, 1):
        m.box(0.04, 0.04, 1.2, sx * 0.5, -0.55, 0.9, "schwarz")
        m.box(0.04, 0.04, 1.4, sx * 0.55, 0.9, 0.0, "dunkelgrau")
        m.box(0.12, 1.1, 0.05, sx * 0.4, 1.2, 0.05, "metall")
    m.box(1.0, 0.04, 1.4, 0, 0.6, 0.0, "dunkelgrau")
    m.box(0.9, 0.9, 0.04, 0, -0.1, 1.7, "schwarz")
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.cyl(0.22, 0.18, sx * 0.55, sy * 0.6 - 0.2, 0.22, "schwarz", seg=10, rot=(0, math.pi / 2, 0))


# ---------------------------------------------------------------- Figuren (stehen für Spieler/NPCs)
def person(m, shirt, trousers="dunkelgrau", hair="dunkelholz", hat=None):
    m.box(0.11, 0.2, 0.75, -0.08, 0, 0.0, trousers)
    m.box(0.11, 0.2, 0.75, 0.08, 0, 0.0, trousers)
    m.box(0.4, 0.22, 0.62, 0, 0, 0.75, shirt)
    for sx in (-1, 1):
        m.box(0.10, 0.12, 0.60, sx * 0.25, 0, 0.77, shirt)
        m.box(0.09, 0.10, 0.09, sx * 0.25, 0, 0.70, "haut")
    m.box(0.24, 0.24, 0.26, 0, 0, 1.37, "haut")
    m.box(0.26, 0.26, 0.09, 0, 0, 1.56, hair)
    m.box(0.04, 0.02, 0.04, -0.06, 0.125, 1.46, "schwarz")
    m.box(0.04, 0.02, 0.04, 0.06, 0.125, 1.46, "schwarz")
    if hat:
        m.box(0.30, 0.30, 0.08, 0, 0, 1.62, hat)


@model("figur_frau_funke")
def _(m):
    # Frau Funke: Brandschutzbeauftragte, rote Bluse, gelbe Warnweste, Dutt, Brille, Klemmbrett
    for sx in (-1, 1):
        m.box(0.12, 0.26, 0.07, sx * 0.08, 0.03, 0.0, "schwarz")             # Schuhe
        m.box(0.11, 0.17, 0.78, sx * 0.08, 0, 0.07, "dunkelgrau")            # Hosenbeine
    m.box(0.36, 0.20, 0.12, 0, 0, 0.82, "dunkelgrau")                        # Hüfte
    m.box(0.38, 0.21, 0.58, 0, 0, 0.93, "rot")                               # Bluse
    m.box(0.39, 0.22, 0.46, 0, 0, 0.95, "gelb")                              # Warnweste
    m.box(0.10, 0.225, 0.40, -0.10, 0, 0.96, "rot")                          # Weste offen vorn (Bluse sichtbar)
    m.box(0.39, 0.225, 0.05, 0, 0, 1.12, "weiss")                            # Reflexstreifen
    m.box(0.39, 0.225, 0.05, 0, 0, 1.28, "weiss")
    m.box(0.10, 0.02, 0.07, 0.11, 0.115, 1.30, "weiss")                      # Namensschild
    for sx in (-1, 1):
        m.box(0.09, 0.11, 0.50, sx * 0.25, 0, 0.98, "rot")                   # Arme
        m.box(0.09, 0.10, 0.09, sx * 0.25, 0, 0.90, "haut")                  # Hände
    # Klemmbrett in der linken Hand
    m.box(0.14, 0.03, 0.19, 0.27, 0.10, 0.90, "hellholz")
    m.box(0.11, 0.032, 0.15, 0.27, 0.10, 0.92, "weiss")


@model("figur_frau_funke_kopf")
def _(m):
    # Kopf mit Hals, Ursprung am Halsansatz (1.5 m), damit er sich einzeln bewegen lässt
    m.box(0.10, 0.09, 0.06, 0, 0, 0.010, "haut")                              # Hals
    m.box(0.22, 0.21, 0.24, 0, 0, 0.060, "haut")
    m.box(0.24, 0.23, 0.07, 0, -0.01, 0.260, "orange")                        # Haar oben
    m.box(0.24, 0.07, 0.24, 0, -0.10, 0.060, "orange")                        # Haar hinten
    for sx in (-1, 1):
        m.box(0.03, 0.14, 0.20, sx * 0.125, -0.03, 0.070, "orange")           # Seiten
    m.box(0.12, 0.12, 0.11, 0, -0.13, 0.260, "orange")                        # Dutt
    # Gesicht (Vorderseite = +y)
    for sx in (-1, 1):
        m.box(0.07, 0.015, 0.05, sx * 0.055, 0.112, 0.140, "weiss")
        m.box(0.03, 0.017, 0.04, sx * 0.055, 0.115, 0.145, "schwarz")
        m.box(0.085, 0.018, 0.01, sx * 0.055, 0.118, 0.190, "dunkelholz")     # Brille oben
        m.box(0.085, 0.018, 0.01, sx * 0.055, 0.118, 0.115, "dunkelholz")
    m.box(0.02, 0.018, 0.01, 0, 0.118, 0.165, "dunkelholz")
    m.box(0.07, 0.015, 0.015, 0, 0.112, 0.080, "dunkelrot")                   # Mund




@model("figur_azubi")
def _(m): person(m, "blau", "dunkelgrau", "holz")


def feuerwehr(m, helm="leucht", tank=False, leiter=False):
    # Einsatzkleidung (dunkelblau mit Reflexstreifen), Stiefel, Handschuhe, Helm mit Visier und Nackenschutz
    for sx in (-1, 1):
        m.box(0.13, 0.28, 0.16, sx * 0.09, 0.02, 0.0, "schwarz")                  # Stiefel
        m.box(0.13, 0.20, 0.64, sx * 0.09, 0, 0.15, "marine")                    # Hosenbeine
        m.box(0.135, 0.205, 0.05, sx * 0.09, 0, 0.30, "leucht")                  # Reflexband
        m.box(0.136, 0.206, 0.018, sx * 0.09, 0, 0.317, "silber")
    m.box(0.40, 0.23, 0.12, 0, 0, 0.77, "marine")                               # Hüfte
    m.box(0.44, 0.26, 0.64, 0, 0, 0.84, "marine")                               # Jacke
    for z in (0.93, 1.24):
        m.box(0.445, 0.265, 0.055, 0, 0, z, "leucht")
        m.box(0.447, 0.267, 0.02, 0, 0, z + 0.018, "silber")
    m.box(0.03, 0.268, 0.58, 0, 0, 0.88, "dunkelgrau")                          # Reißverschluss
    m.box(0.07, 0.05, 0.12, -0.13, 0.14, 1.30, "schwarz")                       # Funkgerät
    m.box(0.012, 0.012, 0.1, -0.15, 0.14, 1.42, "schwarz")
    m.box(0.05, 0.05, 0.05, 0.13, 0.14, 1.32, "gelb")                           # Helmlampe/Handlampe
    if leiter:
        m.box(0.45, 0.27, 0.36, 0, 0, 1.02, "weiss")                            # Einsatzleiter-Weste
        m.box(0.452, 0.272, 0.08, 0, 0, 1.18, "rot")
        m.box(0.452, 0.272, 0.08, 0, 0, 1.04, "rot")
    for sx in (-1, 1):
        m.box(0.11, 0.14, 0.58, sx * 0.28, 0, 0.88, "marine")                   # Arme
        m.box(0.115, 0.145, 0.045, sx * 0.28, 0, 1.06, "leucht")
        m.box(0.11, 0.12, 0.11, sx * 0.28, 0, 0.78, "schwarz")                  # Handschuhe
    m.box(0.26, 0.22, 0.06, 0, 0, 1.47, "marine")                               # Kragen
    m.box(0.22, 0.22, 0.20, 0, 0, 1.50, "haut")                                 # Kopf
    m.box(0.04, 0.02, 0.035, -0.055, 0.112, 1.58, "schwarz")
    m.box(0.04, 0.02, 0.035, 0.055, 0.112, 1.58, "schwarz")
    m.box(0.07, 0.015, 0.015, 0, 0.112, 1.53, "dunkelrot")
    m.box(0.30, 0.30, 0.16, 0, -0.01, 1.64, helm)                               # Helm
    m.box(0.24, 0.24, 0.06, 0, -0.01, 1.80, helm)
    m.box(0.305, 0.305, 0.03, 0, -0.01, 1.69, "silber")                         # Reflexring
    m.box(0.25, 0.03, 0.07, 0, 0.155, 1.60, "glas")                             # Visier (hochgeklappt)
    m.box(0.30, 0.05, 0.13, 0, -0.16, 1.50, "marine")                           # Nackenschutz
    if tank:
        m.box(0.30, 0.05, 0.50, 0, -0.15, 0.92, "schwarz")                      # Tragegestell
        m.cyl(0.085, 0.56, 0, -0.23, 0.88, "silber", seg=10)                    # Pressluftflasche
        m.box(0.06, 0.06, 0.05, 0, -0.23, 1.44, "rot")                          # Ventil
        m.box(0.14, 0.08, 0.12, 0.12, 0.15, 0.95, "schwarz")                    # Atemschutzmaske am Gurt


@model("figur_feuerwehr")
def _(m): feuerwehr(m, "helm", leiter=True)


@model("figur_feuerwehr_trupp")
def _(m): feuerwehr(m, "leucht", tank=True)


@model("figur_feuerwehr_maschinist")
def _(m): feuerwehr(m, "leucht")


@model("figur_kollege")
def _(m): person(m, "gruen", "grau", "schwarz")


@model("figur_kollegin")
def _(m): person(m, "lila", "schwarz", "hellholz")


@model("figur_ersthelfer")
def _(m): person(m, "weiss", "dunkelgrau", "holz", hat=None)


# ---------------------------------------------------------------- Wände und Boden (Bausteine für Maps)
@model("bau_wand_2m")
def _(m):
    m.box(2.0, 0.15, 3.0, 0, 0, 0, "wand")
    m.box(2.0, 0.16, 0.10, 0, 0, 0, "hellgrau")


@model("bau_boden_2m")
def _(m):
    m.box(2.0, 2.0, 0.1, 0, 0, -0.1, "hellgrau")
    m.box(1.96, 1.96, 0.02, 0, 0, -0.02, "grau")


@model("bau_decke_2m")
def _(m):
    m.box(2.0, 2.0, 0.1, 0, 0, 3.0, "weiss")


@model("bau_saeule")
def _(m):
    m.box(0.4, 0.4, 3.0, 0, 0, 0, "hellgrau")
    m.box(0.45, 0.45, 0.1, 0, 0, 0, "grau")


@model("bau_treppe")
def _(m):
    for i in range(8):
        m.box(1.2, 0.28, 0.19 * (i + 1), 0, i * 0.28, 0, "hellgrau")
    for sx in (-1, 1):
        m.box(0.04, 2.2, 0.04, sx * 0.62, 1.1, 1.1, "dunkelgrau")


@model("bau_rauch_wolke")
def _(m):
    for i, (x, y, z, s) in enumerate([(0, 0, 0.3, 0.5), (0.4, 0.1, 0.4, 0.4), (-0.35, -0.1, 0.45, 0.45), (0.1, 0.25, 0.7, 0.35)]):
        m.box(s, s, s, x, y, z, "dunkelgrau", rot=(0.3 * i, 0.2 * i, 0.5 * i))


@model("bau_flamme")
def _(m):
    m.cyl(0.14, 0.40, 0, 0, 0, "orange", seg=6, r2=0.0)
    m.cyl(0.09, 0.30, 0, 0, 0.0, "gelb", seg=6, r2=0.0)
    m.cyl(0.05, 0.2, 0.0, 0, 0.0, "weiss", seg=6, r2=0.0)



@model("moebel_tastatur")
def _(m):
    m.box(0.44, 0.15, 0.02, 0, 0, 0, "schwarz")
    for r in range(4):                                  # Tastenreihen
        y = 0.05 - r * 0.033
        for c in range(13):
            x = -0.19 + c * 0.0317
            m.box(0.026, 0.026, 0.012, x, y, 0.02, "dunkelgrau")
    m.box(0.15, 0.026, 0.012, 0.0, -0.082 + 0.0, 0.02, "dunkelgrau")   # Leertaste
    m.box(0.02, 0.012, 0.006, 0.18, 0.068, 0.02, "gruen")              # Status-LED


@model("moebel_maus")
def _(m):
    m.box(0.06, 0.10, 0.022, 0, 0, 0, "schwarz")
    m.box(0.05, 0.08, 0.012, 0, -0.005, 0.022, "dunkelgrau")
    m.box(0.004, 0.035, 0.004, 0, 0.025, 0.034, "schwarz")             # Tastenspalt
    m.box(0.008, 0.012, 0.006, 0, 0.02, 0.034, "rot")                  # Mausrad


# ---------------------------------------------------------------- Strom (ohne eingebaute Kabel, die zieht das Spiel)
@model("moebel_wandsteckdose")
def _(m):
    # Doppelsteckdose, flach an der Wand. Steckplätze auf beiden Seiten, damit die Ausrichtung egal ist.
    m.box(0.17, 0.025, 0.09, 0, 0, 0, "weiss")
    for x in (-0.04, 0.04):
        m.hcyl(0.025, 0.03, x, 0, 0.045, "hellgrau", seg=10, axis="y")
        m.hcyl(0.006, 0.032, x - 0.01, 0, 0.045, "schwarz", seg=4, axis="y")
        m.hcyl(0.006, 0.032, x + 0.01, 0, 0.045, "schwarz", seg=4, axis="y")


@model("moebel_bodentank")
def _(m):
    # Bodensteckdose unter dem Schreibtisch-Block
    m.box(0.32, 0.32, 0.02, 0, 0, 0, "grau")
    m.box(0.28, 0.28, 0.035, 0, 0, 0.0, "dunkelgrau")
    for x in (-0.07, 0.07):
        m.cyl(0.035, 0.04, x, 0, 0.0, "hellgrau", seg=10)
        m.box(0.012, 0.012, 0.042, x - 0.012, 0, 0.0, "schwarz")
        m.box(0.012, 0.012, 0.042, x + 0.012, 0, 0.0, "schwarz")


@model("moebel_mehrfachstecker")
def _(m):
    # Steckdosenleiste ohne Kabel (das Kabel kommt aus dem Spiel und führt zur Wand)
    m.box(0.42, 0.07, 0.04, 0, 0, 0, "weiss")
    for i in range(5):
        m.cyl(0.022, 0.042, -0.15 + i * 0.075, 0, 0.0, "hellgrau", seg=8)
        m.box(0.008, 0.008, 0.044, -0.155 + i * 0.075, 0, 0.0, "schwarz")
        m.box(0.008, 0.008, 0.044, -0.145 + i * 0.075, 0, 0.0, "schwarz")
    m.box(0.04, 0.05, 0.05, 0.19, 0, 0.0, "rot")


@model("item_steckernetzteil")
def _(m):
    # Ladegerät-Würfel, das Kabel zieht das Spiel
    m.box(0.06, 0.05, 0.07, 0, 0, 0, "weiss")
    m.box(0.02, 0.012, 0.02, 0, 0.0, 0.07, "hellgrau")


@model("moebel_pc_tower")
def _(m):
    m.box(0.2, 0.42, 0.44, 0, 0, 0, "dunkelgrau")
    m.box(0.205, 0.02, 0.36, 0, -0.2, 0.04, "schwarz")
    m.box(0.04, 0.022, 0.04, 0.0, -0.21, 0.36, "gruen")


@model("item_eimer")
def _(m):
    # Eimer mit Wasser und Bügel
    m.cyl(0.13, 0.28, 0, 0, 0, "metall", seg=10, r2=0.15)
    m.cyl(0.135, 0.01, 0, 0, 0.24, "blau", seg=10)
    m.box(0.02, 0.02, 0.06, -0.15, 0, 0.26, "dunkelgrau")
    m.box(0.02, 0.02, 0.06, 0.15, 0, 0.26, "dunkelgrau")
    m.box(0.32, 0.02, 0.02, 0, 0, 0.37, "dunkelgrau")


run("props.blend")
