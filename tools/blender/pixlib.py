"""Gemeinsame Bausteine für alle Blender-Skripte: Palette, Pixel-Texturen, Model-Klasse, Export.

Pixel-Look: Jedes Material hat eine 16x16-Textur (Closest-Filter, wiederholt sich alle 0,5 m), die UVs
werden aus den Objektkoordinaten berechnet. Dadurch haben alle Flächen dieselbe Pixeldichte
(32 Pixel pro Meter), egal wie groß das Modell ist.
"""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "models")
BLEND = os.path.join(ROOT, "assets", "blender")
os.makedirs(OUT, exist_ok=True)
os.makedirs(BLEND, exist_ok=True)

TILE_M = 0.5   # eine Textur deckt 0,5 m ab -> 32 px pro Meter

# ---------------------------------------------------------------- Palette (Name -> Hex, Stil)
PAL = {
    "rot": "d62828", "dunkelrot": "8c1c1c", "orange": "f77f00", "gelb": "fcbf49", "gruen": "2a9d4f",
    "dunkelgruen": "1d6b35", "blau": "2b6cb0", "hellblau": "8ecae6", "weiss": "f1f1ec", "hellgrau": "c4c7cc",
    "grau": "8d9199", "dunkelgrau": "4a4f57", "schwarz": "1d1f23", "holz": "b07a45", "dunkelholz": "7a4f2a",
    "hellholz": "d9a86a", "karton": "c49a5b", "creme": "f2e3b8", "haut": "e8b890", "metall": "aeb4bb",
    "silber": "d5d9de", "glas": "9fd3e6", "blatt": "3f9b4a", "erde": "6b4a2f", "wand": "ebe4d2",
    "pink": "e07aa0", "lila": "7b5ea7", "chrom": "e4e8ec",
    "marine": "1f2a44", "leucht": "d8ec3c", "helm": "eeeae0",
    # Außenwelt
    "ziegel": "b5523b", "dach_rot": "9c3b2e", "dach_grau": "5b6068", "dach_braun": "6b4a3a", "putz_creme": "eadfc4",
    "putz_gelb": "f0cf7a", "putz_blau": "9db8d6", "putz_gruen": "a9c9a0", "putz_rosa": "e3b5b0",
    "beton": "a3a6ab", "asphalt": "3b3e44", "pflaster": "9a8f84", "gras": "4f9d4a", "gras_hell": "7bbf5c",
    "kies": "b8ad9a", "stamm": "6b4a2f", "tanne": "2f6b3c", "birke": "e6e2d8", "wellblech": "9fa8b3",
    "fassade_glas": "5d8fb0", "linie": "f1f1ec", "linie_gelb": "fcbf49", "sand": "d9c58f", "wasser": "4f8fd1",
}
STYLE = {
    "holz": "holz", "dunkelholz": "holz", "hellholz": "holz", "karton": "holz", "stamm": "rinde",
    "metall": "metall", "silber": "metall", "chrom": "metall", "wellblech": "wellblech",
    "glas": "glas", "fassade_glas": "glas", "blatt": "laub", "tanne": "laub", "gras": "gras", "gras_hell": "gras",
    "ziegel": "ziegel", "dach_rot": "dach", "dach_grau": "dach", "dach_braun": "dach",
    "asphalt": "asphalt", "pflaster": "pflaster", "kies": "kies", "beton": "beton", "wasser": "wasser",
}
_mats = {}


def _noise(rng, v, amt):
    return v * (1.0 + rng.uniform(-amt, amt))


def tile_pixels(name):
    """16x16 Pixel-Textur im Stil des Materials (sRGB-Werte 0..1)."""
    h = PAL[name]
    base = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    st = STYLE.get(name, "plain")
    rng = random.Random(hash(name) & 0xFFFF)
    px = []
    for y in range(16):
        for x in range(16):
            f = 1.0
            if st == "plain":
                f = 1.0 + rng.uniform(-0.035, 0.035)
                if y == 15 or x == 0:
                    f *= 0.96
            elif st == "holz":
                f = 1.0 + (0.06 if (y // 2) % 2 else -0.05) + rng.uniform(-0.03, 0.03)
                if rng.random() < 0.04:
                    f *= 0.78
            elif st == "rinde":
                f = 1.0 + (0.1 if (x // 2) % 2 else -0.1) + rng.uniform(-0.05, 0.05)
            elif st == "metall":
                f = 1.0 + rng.uniform(-0.03, 0.03) + (0.05 if x % 4 == 0 else 0)
                if y == 0:
                    f *= 1.08
            elif st == "wellblech":
                f = 1.0 + 0.09 * math.sin(x / 16 * math.tau * 2) + rng.uniform(-0.02, 0.02)
            elif st == "glas":
                f = 1.0 + rng.uniform(-0.02, 0.02)
                if (x + y) % 8 in (0, 1) and x > 2:
                    f *= 1.18
            elif st == "laub":
                f = 1.0 + rng.uniform(-0.17, 0.17)
            elif st == "gras":
                f = 1.0 + rng.uniform(-0.12, 0.12)
                if rng.random() < 0.08:
                    f *= 1.25
            elif st == "ziegel":
                row = y // 4
                off = 4 if row % 2 else 0
                if y % 4 == 3 or (x + off) % 8 == 7:
                    f = 0.72
                else:
                    f = 1.0 + rng.uniform(-0.07, 0.07)
            elif st == "dach":
                row = y // 4
                off = 3 if row % 2 else 0
                if y % 4 == 3:
                    f = 0.7
                elif (x + off) % 6 == 5:
                    f = 0.85
                else:
                    f = 1.0 + rng.uniform(-0.06, 0.06)
            elif st == "asphalt":
                f = 1.0 + rng.uniform(-0.09, 0.09)
                if rng.random() < 0.05:
                    f *= 1.35
            elif st == "pflaster":
                if y % 8 == 7 or (x + (4 if y // 8 else 0)) % 8 == 7:
                    f = 0.78
                else:
                    f = 1.0 + rng.uniform(-0.07, 0.07)
            elif st == "kies":
                f = 1.0 + rng.uniform(-0.14, 0.14)
            elif st == "beton":
                f = 1.0 + rng.uniform(-0.05, 0.05)
                if x == 15 or y == 15:
                    f *= 0.9
            elif st == "wasser":
                f = 1.0 + 0.08 * math.sin((x + y * 0.7) / 16 * math.tau * 2) + rng.uniform(-0.02, 0.02)
            px += [min(1.0, max(0.0, c * f)) for c in base] + [1.0]
    return px


def mat(name):
    if name in _mats:
        return _mats[name]
    m = bpy.data.materials.new("pal_" + name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    img = bpy.data.images.new("tex_" + name, 16, 16, alpha=False)
    img.pixels = tile_pixels(name)
    img.pack()
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    tex.interpolation = "Closest"
    tex.extension = "REPEAT"
    nt.links.new(tex.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 1.0
    h = PAL[name]
    m.diffuse_color = tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)) + (1,)
    _mats[name] = m
    return m


# ---------------------------------------------------------------- Bausteine
class Model:
    """Sammelt Teile und fügt sie am Ende zu einem Mesh zusammen."""

    def __init__(self, name):
        self.name = name
        self.parts = []

    def _add(self, bm, m, loc, rot):
        # Teile minimal aufblasen (je nach Reihenfolge 0 bis 7 mm), damit deckungsgleiche Flächen
        # verschiedener Teile nicht mehr flackern (Z-Fighting / "ineinander clippen").
        xs = [v.co.x for v in bm.verts]; ys = [v.co.y for v in bm.verts]; zs = [v.co.z for v in bm.verts]
        dims = (max(xs) - min(xs), max(ys) - min(ys), max(zs) - min(zs))
        ctr = ((max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2, (max(zs) + min(zs)) / 2)
        off = 0.0015 * (len(self.parts) % 6)
        fac = [1.0 + 2.0 * min(off, d * 0.2) / d if d > 1e-4 else 1.0 for d in dims]
        bmesh.ops.translate(bm, vec=(-ctr[0], -ctr[1], -ctr[2]), verts=bm.verts)
        bmesh.ops.scale(bm, vec=tuple(fac), verts=bm.verts)
        bmesh.ops.translate(bm, vec=ctr, verts=bm.verts)
        mesh = bpy.data.meshes.new(self.name)
        rx, ry, rz = rot
        mtx = Matrix.Translation(Vector(loc)) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Rotation(ry, 4, "Y") @ Matrix.Rotation(rx, 4, "X")
        bmesh.ops.transform(bm, matrix=mtx, verts=bm.verts)
        bm.to_mesh(mesh)
        bm.free()
        obj = bpy.data.objects.new(self.name, mesh)
        mesh.materials.append(mat(m))
        bpy.context.scene.collection.objects.link(obj)
        self.parts.append(obj)

    def box(self, w, d, h, x, y, z, m, rot=(0, 0, 0)):
        """Quader, (x,y) = Mitte, z = Unterkante."""
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.scale(bm, vec=(w, d, h), verts=bm.verts)
        bmesh.ops.translate(bm, vec=(0, 0, h / 2), verts=bm.verts)
        self._add(bm, m, (x, y, z), rot)

    def cyl(self, r, h, x, y, z, m, seg=8, r2=None, rot=(0, 0, 0)):
        """Zylinder/Kegelstumpf, z = Unterkante."""
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=seg,
                              radius1=r, radius2=r if r2 is None else r2, depth=h)
        bmesh.ops.translate(bm, vec=(0, 0, h / 2), verts=bm.verts)
        self._add(bm, m, (x, y, z), rot)

    def hcyl(self, r, length, x, y, z, m, seg=8, axis="x"):
        """Liegender Zylinder, (x,y,z) = Mitte."""
        rot = (0, math.pi / 2, 0) if axis == "x" else (math.pi / 2, 0, 0)
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=seg, radius1=r, radius2=r, depth=length)
        self._add(bm, m, (x, y, z), rot)

    def tube(self, pts, r, m, seg=6):
        """Schlauch/Rohr durch eine Punktliste. An jedem Knick sitzt ein Gelenk, damit nichts aufklafft."""
        for a, b in zip(pts, pts[1:]):
            a, b = Vector(a), Vector(b)
            d = b - a
            if d.length < 1e-4:
                continue
            bm = bmesh.new()
            bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=seg, radius1=r, radius2=r, depth=d.length + r * 0.6)
            q = Vector((0, 0, 1)).rotation_difference(d.normalized())
            bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=q.to_matrix())
            self._add(bm, m, tuple((a + b) / 2), (0, 0, 0))
        for p in pts[1:-1]:
            bm = bmesh.new()
            bmesh.ops.create_icosphere(bm, subdivisions=1, radius=r * 1.08)
            self._add(bm, m, tuple(p), (0, 0, 0))

    def gable(self, w, d, h, x, y, z, m, ridge="x"):
        """Satteldach: Grundfläche w x d, First in Richtung ridge. z = Unterkante."""
        bm = bmesh.new()
        hw, hd = w / 2, d / 2
        if ridge == "x":
            v = [bm.verts.new(c) for c in [(-hw, -hd, 0), (hw, -hd, 0), (hw, hd, 0), (-hw, hd, 0), (-hw, 0, h), (hw, 0, h)]]
            faces = [(0, 1, 5, 4), (2, 3, 4, 5), (0, 4, 3), (1, 2, 5), (3, 2, 1, 0)]
        else:
            v = [bm.verts.new(c) for c in [(-hw, -hd, 0), (hw, -hd, 0), (hw, hd, 0), (-hw, hd, 0), (0, -hd, h), (0, hd, h)]]
            faces = [(0, 1, 4), (2, 3, 5), (1, 2, 5, 4), (3, 0, 4, 5), (3, 2, 1, 0)]
        for f in faces:
            bm.faces.new([v[i] for i in f])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        self._add(bm, m, (x, y, z), (0, 0, 0))

    def finish(self):
        for o in bpy.context.view_layer.objects:
            o.select_set(False)
        for o in self.parts:
            o.select_set(True)
        bpy.context.view_layer.objects.active = self.parts[0]
        bpy.ops.object.join()
        obj = bpy.context.view_layer.objects.active
        obj.name = self.name
        obj.data.name = self.name
        for p in obj.data.polygons:
            p.use_smooth = False
        _pixel_uvs(obj)
        return obj


def _pixel_uvs(obj):
    """Box-Projektion mit fester Pixeldichte: eine Texturkachel = TILE_M Meter."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    uv = bm.loops.layers.uv.verify()
    k = 1.0 / TILE_M
    for f in bm.faces:
        n = f.normal
        ax = max(range(3), key=lambda i: abs(n[i]))
        for lp in f.loops:
            c = lp.vert.co
            if ax == 2:
                u, v = c.x, c.y
            elif ax == 0:
                u, v = c.y, c.z
            else:
                u, v = c.x, c.z
            lp[uv].uv = (u * k, v * k)
    bm.to_mesh(obj.data)
    bm.free()


MODELS = {}


def model(name):
    def deco(fn):
        MODELS[name] = fn
        return fn
    return deco


def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    for blk in (bpy.data.meshes, bpy.data.materials, bpy.data.images):
        for b in list(blk):
            blk.remove(b)
    _mats.clear()


def export(obj, name):
    for o in bpy.context.view_layer.objects:
        o.select_set(False)
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    loc = obj.location.copy()
    obj.location = (0, 0, 0)
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", use_selection=True,
        export_apply=True, export_yup=True, export_materials="EXPORT", export_cameras=False, export_lights=False,
        export_image_format="AUTO",
    )
    obj.location = loc


def run(blend_name, cols=10, gap=3.2):
    """Baut alle registrierten Modelle (oder nur die nach `--` genannten) und schreibt .glb + .blend."""
    only = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    clear_scene()
    built = []
    for n in [n for n in MODELS if not only or n in only]:
        m = Model(n)
        MODELS[n](m)
        built.append((n, m.finish()))
    for i, (n, obj) in enumerate(built):
        export(obj, n)
        obj.location = ((i % cols) * gap, -(i // cols) * gap, 0)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLEND, blend_name))
    print("FERTIG:", len(built), "Modelle")
