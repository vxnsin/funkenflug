"""Erzeugt die Pixel-Grafiken für Menü, Ladebildschirm und Banner (ohne Zusatzpakete, nur Python).

Aufruf:  python3 tools/art/make_art.py
Schreibt assets/ui/logo.png, menu_bg.png, banner.png, icon.png und docs/assets/banner.png.
Gezeichnet wird in niedriger Auflösung (240x135) und dann 4x vergrößert, damit die Pixel schön groß sind.
"""
import os
import random
import struct
import zlib

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
UI = os.path.join(ROOT, "assets", "ui")
os.makedirs(UI, exist_ok=True)
os.makedirs(os.path.join(ROOT, "docs", "assets"), exist_ok=True)


def hexc(h, a=255):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


class Img:
    def __init__(self, w, h, fill=(0, 0, 0, 0)):
        self.w, self.h = w, h
        self.px = [fill] * (w * h)

    def set(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[y * self.w + x] = c

    def get(self, x, y):
        return self.px[y * self.w + x]

    def rect(self, x, y, w, h, c):
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.set(xx, yy, c)

    def disc(self, cx, cy, r, c):
        for yy in range(cy - r, cy + r + 1):
            for xx in range(cx - r, cx + r + 1):
                if (xx - cx) ** 2 + (yy - cy) ** 2 <= r * r:
                    self.set(xx, yy, c)

    def blit(self, other, ox, oy):
        for y in range(other.h):
            for x in range(other.w):
                c = other.px[y * other.w + x]
                if c[3]:
                    self.set(ox + x, oy + y, c)

    def scaled(self, k):
        o = Img(self.w * k, self.h * k)
        for y in range(self.h):
            row = []
            for x in range(self.w):
                row += [self.px[y * self.w + x]] * k
            for j in range(k):
                o.px[(y * k + j) * o.w:(y * k + j + 1) * o.w] = row
        return o

    def save(self, path):
        raw = bytearray()
        for y in range(self.h):
            raw.append(0)
            for x in range(self.w):
                raw += bytes(self.px[y * self.w + x])

        def chunk(t, d):
            c = struct.pack(">I", len(d)) + t + d
            return c + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
        png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", self.w, self.h, 8, 6, 0, 0, 0))
        png += chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
        open(path, "wb").write(png)


# ---------------------------------------------------------------- 5x7-Schrift (nur die Buchstaben für den Titel)
FONT = {
    "F": ["#####", "#....", "#....", "####.", "#....", "#....", "#...."],
    "U": ["#...#", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
    "K": ["#...#", "#..#.", "#.#..", "##...", "#.#..", "#..#.", "#...#"],
    "G": [".###.", "#...#", "#....", "#.###", "#...#", "#...#", ".###."],
    "A": [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
    "B": ["####.", "#...#", "#...#", "####.", "#...#", "#...#", "####."],
    "C": [".###.", "#...#", "#....", "#....", "#....", "#...#", ".###."],
    "E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
    "H": ["#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
    "I": [".###.", "..#..", "..#..", "..#..", "..#..", "..#..", ".###."],
    "L": ["#....", "#....", "#....", "#....", "#....", "#....", "#####"],
    "N": ["#...#", "##..#", "#.#.#", "#..##", "#...#", "#...#", "#...#"],
    "R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
    "S": [".####", "#....", "#....", ".###.", "....#", "....#", "####."],
    "T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
    "V": ["#...#", "#...#", "#...#", "#...#", "#...#", ".#.#.", "..#.."],
    "2": [".###.", "#...#", "....#", "...#.", "..#..", ".#...", "#####"],
}


def text_img(s, color):
    w = len(s) * 6 - 1
    im = Img(w, 7)
    for i, ch in enumerate(s):
        g = FONT.get(ch)
        if not g:
            continue
        for y, row in enumerate(g):
            for x, c in enumerate(row):
                if c == "#":
                    im.set(i * 6 + x, y, color)
    return im


def outlined(src, fill_top, fill_bottom, outline, shadow):
    """Text mit Farbverlauf (zwei Stufen), Umriss und Schlagschatten."""
    o = Img(src.w + 6, src.h + 6)
    for y in range(src.h):
        for x in range(src.w):
            if src.get(x, y)[3]:
                for dy in (-1, 0, 1, 2):
                    for dx in (-1, 0, 1, 2):
                        o.set(x + 3 + dx, y + 3 + dy, shadow if (dx == 2 or dy == 2) and dx > -1 and dy > -1 else outline)
    for y in range(src.h):
        for x in range(src.w):
            if src.get(x, y)[3]:
                o.set(x + 3, y + 3, fill_top if y < 3 else fill_bottom)
    # Glanzpixel
    for y in range(src.h):
        for x in range(src.w):
            if src.get(x, y)[3] and y == 0:
                o.set(x + 3, y + 3, hexc("fff3b0"))
    return o


# ---------------------------------------------------------------- Löschi
LOESCHI = [
    "...KKKKK....", "....GGG.KK..", "...RRRRR.K..", "..RRRRRRR.K.", "..RWKRWKR.K.", "..RWWRWWR...",
    "..RRRRRRR...", "..RRDDDRR...", "..YYYYYYY...", "..YYKYKYY...", "..YYYYYYY...", "..RRRRRRR...",
    "..RRRRRRR...", "..RRRRRRR...", "..DDDDDDD...", "..KK...KK...",
]
LC = {"R": hexc("d62828"), "D": hexc("8c1c1c"), "W": hexc("f1f1ec"), "K": hexc("1d1f23"), "Y": hexc("fcbf49"), "G": hexc("8d9199")}


def loeschi():
    im = Img(12, 16)
    for y, row in enumerate(LOESCHI):
        for x, ch in enumerate(row):
            if ch != ".":
                im.set(x, y, LC[ch])
    return im


FLAME = [
    ".....R......", "....RR......", "...RRO.R....", "...ROORR....", "..RROOORR...", "..ROOYOOR.R.",
    ".RROYYYORRR.", ".ROOYWYYOOR.", ".ROYYWWYYOR.", ".ROYWWWWYOR.", ".ROOYWWYOOR.", "..ROOYYOOR..", "...RROOORR..", "....RRRRR...",
]
FC = {"R": hexc("d62828"), "O": hexc("f77f00"), "Y": hexc("fcbf49"), "W": hexc("f1f1ec")}


def flame():
    im = Img(12, 14)
    for y, row in enumerate(FLAME):
        for x, ch in enumerate(row):
            if ch != ".":
                im.set(x, y, FC[ch])
    return im


# ---------------------------------------------------------------- Logo
def make_logo():
    """Wortmarke "Funkenflug": zwei Zeilen, unten eine Flamme neben FLUG, Funken fliegen darüber."""
    t1 = outlined(text_img("FUNKEN", hexc("fcbf49")), hexc("fcbf49"), hexc("f77f00"), hexc("5a0f0f"), hexc("2a0707"))
    t2 = outlined(text_img("FLUG", hexc("fcbf49")), hexc("fcbf49"), hexc("f77f00"), hexc("5a0f0f"), hexc("2a0707"))
    fl = flame()
    W = max(t1.w, t2.w + fl.w) + 8
    logo = Img(W, t1.h + t2.h + 4)
    logo.blit(t1, (W - t1.w) // 2, 3)
    x2 = (W - (t2.w + fl.w)) // 2
    logo.blit(t2, x2, t1.h + 2)
    logo.blit(fl, x2 + t2.w, t1.h - 2)
    # Funken
    for (x, y, c) in ((W - 4, 1, "fcbf49"), (W - 7, 4, "f77f00"), (2, 2, "f77f00"), (W - 2, 6, "d62828"), (5, 0, "fcbf49")):
        logo.set(x, y, hexc(c))
    return logo


# ---------------------------------------------------------------- Stadt bei Nacht
def make_scene(w=240, h=135, seed=11, with_logo=False, truck=True):
    rnd = random.Random(seed)
    im = Img(w, h)
    # Himmel in Stufen (Nachtblau nach glühendem Orange am Horizont, weil es irgendwo brennt)
    stops = ["0b0a18", "10102a", "171640", "261a4f", "3d1f55", "5e2650", "8a2f48", "b5413a", "d9622e"]
    horizon = int(h * 0.78)
    for y in range(horizon):
        k = y / horizon
        idx = min(len(stops) - 1, int(k ** 1.35 * len(stops)))
        for x in range(w):
            c = hexc(stops[idx])
            # Dithering an den Bandgrenzen
            if idx + 1 < len(stops) and (x + y) % 2 == 0 and (k ** 1.35 * len(stops) - idx) > 0.7:
                c = hexc(stops[idx + 1])
            im.set(x, y, c)
    # Mond
    im.disc(w - 42, 24, 11, hexc("f4efd6"))
    im.disc(w - 38, 21, 3, hexc("dcd5b4"))
    im.disc(w - 46, 28, 2, hexc("dcd5b4"))
    im.disc(w - 36, 30, 2, hexc("dcd5b4"))
    for dx, dy in ((14, 6), (-13, 2), (4, -15)):
        im.set(w - 42 + dx, 24 + dy, hexc("f4efd6"))
    # Wolken (flache Bänder)
    for cx, cy, cw in ((30, 22, 30), (110, 14, 40), (170, 38, 26), (70, 44, 34)):
        for i in range(cw):
            dy = 0 if 3 < i < cw - 4 else 1
            im.set(cx + i, cy + dy, hexc("2a2350"))
            if 4 < i < cw - 5:
                im.set(cx + i, cy - 1, hexc("2a2350"))
    # Skyline hinten (heller, ferner) und vorn (dunkel mit Fenstern)
    def skyline(y0, base, colors, lit):
        x = -4
        while x < w:
            bw = rnd.randint(14, 30)
            bh = rnd.randint(14, 44)
            top = horizon - bh + y0
            im.rect(x, top, bw, horizon - top + 4, base)
            # Dachformen
            r = rnd.random()
            if r < 0.3:
                for i in range(bw // 2):
                    im.rect(x + i, top - (i if i < bw // 4 else bw // 2 - i), 1, 1, base)
            elif r < 0.45:
                im.rect(x + bw - 6, top - 5, 3, 5, base)
            if colors:
                for wy in range(top + 3, horizon - 2, 5):
                    for wx in range(x + 3, x + bw - 3, 5):
                        if rnd.random() < lit:
                            im.rect(wx, wy, 2, 3, colors[rnd.randint(0, len(colors) - 1)])
            x += bw + rnd.randint(0, 3)
    skyline(-6, hexc("2b2147"), [hexc("6a4f7a")], 0.12)
    skyline(0, hexc("14121f"), [hexc("fcbf49"), hexc("f7a531"), hexc("f1f1ec")], 0.35)
    # Boden/Straße
    im.rect(0, horizon + 4, w, h - horizon - 4, hexc("0e0d17"))
    im.rect(0, horizon + 4, w, 2, hexc("2a2d38"))
    for x in range(0, w, 16):
        im.rect(x, horizon + 12, 8, 1, hexc("55586a"))
    # Laternen
    for lx in (28, 96, 164, 222):
        im.rect(lx, horizon - 14, 1, 18, hexc("2a2d38"))
        im.rect(lx - 1, horizon - 15, 4, 2, hexc("fcbf49"))
        im.set(lx - 2, horizon - 13, hexc("5e4a2a"))
        im.set(lx + 3, horizon - 13, hexc("5e4a2a"))
    # Brennendes Haus rechts (die Flammen werden im Spiel animiert darübergelegt)
    bx, bw_, bt = 196, 38, horizon - 34
    im.rect(bx, bt, bw_, horizon - bt + 4, hexc("241520"))
    im.rect(bx - 2, bt - 2, bw_ + 4, 3, hexc("3a2230"))
    for wy in (bt + 5, bt + 15, bt + 25):
        for wx in (bx + 4, bx + 15, bx + 26):
            im.rect(wx, wy, 7, 6, hexc("f77f00") if (wx + wy) % 3 else hexc("d62828"))
            im.rect(wx, wy, 7, 1, hexc("fcbf49"))
    im.rect(bx + 16, horizon - 8, 6, 12, hexc("0e0d17"))
    # Feuerwehrauto direkt davor, größer, mit Wasserstrahl aufs Haus
    if truck:
        fx, fy = 146, horizon + 4
        im.rect(fx, fy - 8, 32, 8, hexc("d62828"))
        im.rect(fx + 22, fy - 14, 10, 6, hexc("d62828"))
        im.rect(fx + 24, fy - 13, 7, 3, hexc("8ecae6"))
        im.rect(fx + 2, fy - 5, 18, 1, hexc("f1f1ec"))
        im.rect(fx + 2, fy - 2, 18, 1, hexc("8c1c1c"))
        for wx in (fx + 6, fx + 25):
            im.disc(wx, fy, 3, hexc("1d1f23"))
            im.disc(wx, fy, 1, hexc("55586a"))
        im.rect(fx + 10, fy - 11, 6, 3, hexc("2b6cb0"))     # Blaulicht
        im.rect(fx + 10, fy - 10, 6, 1, hexc("8ecae6"))
        for i in range(0, 34):
            t = i / 33.0
            ax = fx + 8 + int(t * 38)
            ay = fy - 12 - int(4 * t * (1 - t) * 24) + int(t * 8)
            im.set(ax, ay, hexc("8ecae6"))
            if i % 3 == 0:
                im.set(ax, ay + 1, hexc("f1f1ec"))
    if with_logo:
        lg = make_logo()
        im.blit(lg, (w - lg.w) // 2, 16)
        l = loeschi()
        im.blit(l, 14, horizon - 14)
    return im


def make_icon():
    im = Img(16, 16, hexc("1d1f23"))
    l = loeschi()
    im.blit(l, 2, 0)
    return im


def make_wordmark_svg(path):
    """README-Wortmarke als Pixel-SVG (hell/dunkel): Flamme links, FUNKEN in Textfarbe, FLUG in Orange."""
    px = 6
    rects = []
    for y, row in enumerate(FLAME):
        for x, ch in enumerate(row):
            if ch != ".":
                cls = "c" if ch in "YW" else "f"
                rects.append((x * px + 6, y * px + 6, cls))
    x0 = 16 * px
    for i, ch in enumerate("FUNKENFLUG"):
        g = FONT.get(ch)
        cls = "t" if i < 6 else "a"
        for y, row in enumerate(g):
            for x, c in enumerate(row):
                if c == "#":
                    rects.append((x0 + (i * 6 + x) * px, 30 + y * px, cls))
    w = x0 + 10 * 6 * px
    out = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d 96" width="%d" height="96" role="img" aria-label="Funkenflug" shape-rendering="crispEdges">' % (w, w),
           '<style>.t{fill:#24292f}.a{fill:#e8590c}.f{fill:#e8590c}.c{fill:#ffc53d}@media (prefers-color-scheme:dark){.t{fill:#f0f3f6}.a{fill:#ff7a2f}.f{fill:#ff7a2f}}</style>']
    out += ['<rect x="%d" y="%d" width="%d" height="%d" class="%s"/>' % (x, y, px, px, c) for (x, y, c) in rects]
    out.append("</svg>")
    with open(path, "w") as f:
        f.write("".join(out) + "\n")


if __name__ == "__main__":
    make_wordmark_svg(os.path.join(ROOT, "docs", "assets", "wordmark.svg"))
    logo = make_logo()
    logo.scaled(4).save(os.path.join(UI, "logo.png"))
    make_scene(with_logo=False, truck=False).scaled(4).save(os.path.join(UI, "menu_bg.png"))
    banner = make_scene(240, 80, seed=5, with_logo=True)
    banner.scaled(4).save(os.path.join(UI, "banner.png"))
    banner.scaled(4).save(os.path.join(ROOT, "docs", "assets", "banner.png"))
    make_icon().scaled(4).save(os.path.join(UI, "icon.png"))
    loeschi().scaled(6).save(os.path.join(UI, "loeschi.png"))
    flame().scaled(6).save(os.path.join(UI, "flamme.png"))
    print("ok")
