"""Zeichnet die Sicherheitsschilder als Pixel-Piktogramme (angelehnt an die echten Zeichen nach ISO 7010).

Aufruf:  python3 tools/art/make_signs.py
Schreibt assets/textures/signs/<schild>.png. Im Spiel baut WorldBuilder daraus ein flaches Schild
mit Zusatztext darunter (siehe SIGN_INFO in world_builder.gd).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from make_art import Img, hexc, ROOT  # noqa: E402

OUT = os.path.join(ROOT, "assets", "textures", "signs")
os.makedirs(OUT, exist_ok=True)

RED = hexc("d52b1e")
GREEN = hexc("16884a")
YELLOW = hexc("f9cf1c")
WHITE = hexc("ffffff")
BLACK = hexc("1a1a1a")
GREY = hexc("9aa0a8")
LGREY = hexc("d9dde2")
BLUE = hexc("8fc4ea")
DGREEN = hexc("0e5f33")


# ---------------------------------------------------------------- Zeichenhilfen
def poly(img, pts, c):
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    for y in range(int(min(ys)), int(max(ys)) + 1):
        for x in range(int(min(xs)), int(max(xs)) + 1):
            px, py = x + 0.5, y + 0.5
            inside = False
            j = len(pts) - 1
            for i in range(len(pts)):
                xi, yi = pts[i]
                xj, yj = pts[j]
                if (yi > py) != (yj > py) and px < (xj - xi) * (py - yi) / (yj - yi) + xi:
                    inside = not inside
                j = i
            if inside:
                img.set(x, y, c)


def line(img, x0, y0, x1, y1, c, w=2.0):
    minx, maxx = int(min(x0, x1) - w), int(max(x0, x1) + w) + 1
    miny, maxy = int(min(y0, y1) - w), int(max(y0, y1) + w) + 1
    dx, dy = x1 - x0, y1 - y0
    ll = dx * dx + dy * dy or 1
    for y in range(miny, maxy):
        for x in range(minx, maxx):
            px, py = x + 0.5, y + 0.5
            t = max(0.0, min(1.0, ((px - x0) * dx + (py - y0) * dy) / ll))
            qx, qy = x0 + t * dx, y0 + t * dy
            if (px - qx) ** 2 + (py - qy) ** 2 <= (w / 2.0) ** 2:
                img.set(x, y, c)


def ring(img, cx, cy, r_out, r_in, c, a0=0.0, a1=360.0):
    for y in range(int(cy - r_out) - 1, int(cy + r_out) + 2):
        for x in range(int(cx - r_out) - 1, int(cx + r_out) + 2):
            dx, dy = x + 0.5 - cx, y + 0.5 - cy
            d = math.hypot(dx, dy)
            if r_in <= d <= r_out:
                a = math.degrees(math.atan2(dy, dx)) % 360
                if a0 <= a <= a1 or (a0 > a1 and (a >= a0 or a <= a1)):
                    img.set(x, y, c)


def disc(img, cx, cy, r, c):
    ring(img, cx, cy, r, -1, c)


def flame(img, x, y, w, h, c, inner=None):
    """Flamme mit Spitze oben und Nebenzunge links; inner = Farbe des Innenausschnitts."""
    pts = [(0.58, 0.0), (0.72, 0.2), (0.86, 0.4), (0.98, 0.62), (0.96, 0.82), (0.8, 0.97), (0.55, 1.0),
           (0.3, 0.98), (0.1, 0.86), (0.02, 0.66), (0.08, 0.44), (0.2, 0.26), (0.26, 0.46), (0.38, 0.38), (0.46, 0.18)]
    poly(img, [(x + px * w, y + py * h) for px, py in pts], c)
    if inner:
        pts2 = [(0.56, 0.42), (0.7, 0.62), (0.74, 0.8), (0.6, 0.92), (0.42, 0.92), (0.3, 0.8), (0.36, 0.62), (0.46, 0.66)]
        poly(img, [(x + px * w, y + py * h) for px, py in pts2], inner)


def running_man(img, ox, oy, s, c, flip=False):
    """Laufende Figur wie auf dem Rettungszeichen, Bezugsfeld 20x26 * s."""
    def P(x, y):
        return ((20 - x) if flip else x) * s + ox, y * s + oy
    hx, hy = P(11, 3)
    disc(img, hx, hy, 2.6 * s, c)
    for a, b, w in [((10, 7), (7, 15), 3.6), ((9, 8), (3, 11), 2.2), ((10, 8), (15, 12), 2.2), ((15, 12), (18, 10), 2.0),
                    ((7, 15), (3, 21), 2.6), ((3, 21), (0, 21), 2.4), ((7, 15), (12, 19), 2.6), ((12, 19), (12, 25), 2.6)]:
        line(img, *P(*a), *P(*b), c, w * s)


def prohibition(img, n):
    c = n / 2.0
    ring(img, c, c, n * 0.47, n * 0.37, RED)
    k = n * 0.37 * 0.72
    line(img, c - k, c - k, c + k, c + k, RED, n * 0.09)


def warning(img, n):
    tri = [(n / 2.0, 1.5), (n - 1.0, n - 4.0), (1.0, n - 4.0)]
    poly(img, tri, BLACK)
    m = 3.4
    poly(img, [(n / 2.0, 1.5 + m * 1.9), (n - 1.0 - m * 1.6, n - 4.0 - m), (1.0 + m * 1.6, n - 4.0 - m)], YELLOW)


# ---------------------------------------------------------------- Schilder
N = 40
SIGNS = {}


def sign(name, w=N, h=N):
    def d(fn):
        SIGNS[name] = (fn, w, h)
        return fn
    return d


@sign("schild_loescher")
def _(img):
    img.rect(0, 0, N, N, RED)
    # Löscher
    img.rect(12, 13, 9, 21, WHITE)
    img.rect(13, 34, 7, 1, WHITE)
    img.rect(14, 9, 5, 4, WHITE)
    line(img, 18, 9.5, 25, 7.5, WHITE, 2.2)
    line(img, 14, 10.5, 9, 13, WHITE, 2.0)
    line(img, 9, 13, 8, 24, WHITE, 2.0)
    img.rect(12, 18, 9, 2, RED)
    # Flamme rechts
    flame(img, 25, 20, 10, 14, WHITE, RED)


@sign("schild_notausgang")
def _(img):
    img.rect(0, 0, N, N, GREEN)
    img.rect(25, 6, 11, 29, WHITE)
    img.rect(27, 8, 7, 27, GREEN)
    running_man(img, 4, 7, 1.0, WHITE)
    line(img, 21, 21, 29, 21, WHITE, 2.4)
    poly(img, [(28, 17), (33, 21), (28, 25)], WHITE)


@sign("schild_fluchtweg_pfeil")
def _(img):
    img.rect(0, 0, N, N, GREEN)
    img.rect(5, 16, 20, 8, WHITE)
    poly(img, [(22, 8), (36, 20), (22, 32)], WHITE)


@sign("schild_feuer_verboten")
def _(img):
    img.rect(0, 0, N, N, WHITE)
    flame(img, 12, 8, 16, 22, BLACK, WHITE)
    img.rect(11, 30, 18, 2, BLACK)
    prohibition(img, N)


@sign("schild_rauchen_verboten")
def _(img):
    img.rect(0, 0, N, N, WHITE)
    img.rect(8, 22, 18, 5, BLACK)
    img.rect(9, 23, 12, 3, WHITE)
    img.rect(26, 22, 3, 5, BLACK)
    img.rect(30, 22, 2, 5, BLACK)
    for i in range(3):
        img.set(27 - i, 19 - i * 2, BLACK)
        img.set(28 - i, 18 - i * 2, BLACK)
        img.set(26 + (i % 2), 13 - i, BLACK)
    line(img, 27, 19, 25, 15, BLACK, 1.4)
    line(img, 25, 15, 27, 11, BLACK, 1.4)
    prohibition(img, N)


@sign("schild_warnung_feuergefahr")
def _(img):
    img.rect(0, 0, N, N, WHITE)
    warning(img, N)
    flame(img, 14, 13, 12, 17, BLACK, YELLOW)
    img.rect(13, 30, 14, 2, BLACK)


@sign("schild_warnung_elektrisch")
def _(img):
    img.rect(0, 0, N, N, WHITE)
    warning(img, N)
    poly(img, [(22, 12), (15, 24), (20, 24), (17, 32), (26, 20), (21, 20), (24, 12)], BLACK)
    poly(img, [(17, 32), (15, 28), (19, 29)], BLACK)


@sign("schild_warnung_akku")
def _(img):
    img.rect(0, 0, N, N, WHITE)
    warning(img, N)
    img.rect(14, 16, 12, 16, BLACK)
    img.rect(16, 18, 8, 12, YELLOW)
    img.rect(17, 14, 6, 2, BLACK)
    img.rect(19, 19, 2, 4, BLACK)
    img.rect(18, 20, 4, 2, BLACK)
    img.rect(18, 26, 4, 2, BLACK)


@sign("schild_brandmelder")
def _(img):
    img.rect(0, 0, N, N, RED)
    img.rect(7, 11, 17, 19, WHITE)
    img.rect(9, 13, 13, 15, RED)
    disc(img, 15.5, 20.5, 4.2, WHITE)
    disc(img, 15.5, 20.5, 2.2, RED)
    for r in (5, 9, 13):
        ring(img, 24, 20.5, r + 1.4, r, WHITE, 300, 60)


@sign("schild_fluchtplan", 72, 50)
def _(img):
    W, H = 72, 50
    img.rect(0, 0, W, H, WHITE)
    img.rect(0, 0, W, 9, GREEN)
    # Grundriss
    g = hexc("3c4048")
    for x0, y0, x1, y1 in [(4, 12, 68, 12), (4, 46, 68, 46), (4, 12, 4, 46), (68, 12, 68, 46), (26, 12, 26, 30),
                           (46, 12, 46, 30), (4, 30, 20, 30), (30, 30, 42, 30), (52, 30, 68, 30)]:
        line(img, x0, y0, x1, y1, g, 1.2)
    img.rect(6, 14, 18, 14, LGREY)
    img.rect(28, 14, 16, 14, BLUE)
    img.rect(48, 14, 18, 14, LGREY)
    # Fluchtweg
    for x0, y0, x1, y1 in [(15, 22, 15, 38), (36, 22, 36, 38), (57, 22, 57, 38), (8, 38, 62, 38)]:
        line(img, x0, y0, x1, y1, GREEN, 1.6)
    poly(img, [(61, 35), (66, 38), (61, 41)], GREEN)
    img.rect(66, 34, 3, 9, GREEN)
    # Standort und Löscher
    disc(img, 36, 21, 2.6, RED)
    img.rect(5, 40, 3, 4, RED)
    img.rect(50, 40, 3, 4, RED)


@sign("schild_brandschutzordnung", 45, 60)
def _(img):
    W, H = 45, 60
    img.rect(0, 0, W, H, WHITE)
    img.rect(0, 0, W, 10, RED)
    rows = [(14, RED, "flamme"), (25, GREEN, "mann"), (36, RED, "loescher"), (47, hexc("1f5fb4"), "tel")]
    for y, c, kind in rows:
        img.rect(3, y, 9, 9, c)
        if kind == "flamme":
            flame(img, 4, y + 1, 7, 7, WHITE)
        elif kind == "mann":
            running_man(img, 4, y + 1, 0.3, WHITE)
        elif kind == "loescher":
            img.rect(6, y + 2, 3, 6, WHITE)
            img.rect(6, y + 1, 2, 1, WHITE)
        else:
            img.rect(5, y + 3, 5, 3, WHITE)
            img.rect(6, y + 2, 3, 1, WHITE)
        for k in range(3):
            ln = [28, 24, 18][k]
            img.rect(15, y + 1 + k * 3, ln, 1, GREY)


if __name__ == "__main__":
    for name, (fn, w, h) in SIGNS.items():
        img = Img(w, h)
        fn(img)
        img.save(os.path.join(OUT, name + ".png"))
    print("ok", len(SIGNS))
