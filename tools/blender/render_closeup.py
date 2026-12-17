"""Rendert eine Auswahl Modelle groß nebeneinander. Aufruf:
Blender -b assets/blender/props.blend -P tools/blender/render_closeup.py -- ausgabe.png name1 name2 ..."""
import math, sys, bpy
from mathutils import Vector
out, names = sys.argv[sys.argv.index("--") + 1], sys.argv[sys.argv.index("--") + 2:]
sc = bpy.context.scene
for o in sc.objects: o.hide_render = o.name not in names
x = 0.0
for n in names:
    o = bpy.data.objects[n]; bb = max(o.dimensions.x, 0.3)
    o.location = (x + bb / 2, 0, 0); x += bb + 0.35
tot = x
H = max(bpy.data.objects[n].dimensions.z for n in names)
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam)
cam.data.type = "ORTHO"; t = math.radians(75)
cam.rotation_euler = (t, 0, 0)
cam.location = Vector((tot / 2, 0, H / 2)) + Vector((0, -math.sin(t) * 30, math.cos(t) * 30))
cam.data.ortho_scale = max(tot, H * 2.2) * 1.05; cam.data.clip_end = 200; sc.camera = cam
sc.render.engine = "BLENDER_WORKBENCH"; sc.display.shading.light = "STUDIO"; sc.display.shading.color_type = "MATERIAL"
sc.render.resolution_x = 1800; sc.render.resolution_y = int(1800 * H * 1.2 / tot) if tot else 800
sc.render.resolution_y = max(500, min(sc.render.resolution_y, 1400))
sc.world = bpy.data.worlds.new("w"); sc.world.color = (0.9, 0.92, 0.95); sc.render.filepath = out
bpy.ops.render.render(write_still=True)
