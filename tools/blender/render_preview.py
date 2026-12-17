"""Rendert assets/blender/preview.png (Übersicht aller Modelle aus props.blend).
Aufruf: Blender -b assets/blender/props.blend -P tools/blender/render_preview.py"""
import math, os, bpy
from mathutils import Vector
root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
sc = bpy.context.scene
objs = [o for o in sc.objects if o.type == "MESH"]
xs = [o.location.x for o in objs]; ys = [o.location.y for o in objs]
cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
w = max(xs) - min(xs) + 4; h = max(ys) - min(ys) + 4
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam)
cam.data.type = "ORTHO"
tilt = math.radians(55)
cam.rotation_euler = (tilt, 0, 0)
d = 60
cam.location = (cx, cy - d * math.cos(math.pi / 2 - tilt) , d * math.sin(math.pi / 2 - tilt) + 0)
cam.location = Vector((cx, cy, 0)) + Vector((0, -math.sin(tilt) * d, math.cos(tilt) * d))
cam.data.ortho_scale = max(w, h / math.sin(tilt)) * 1.02
cam.data.clip_end = 500
sc.camera = cam
sc.render.engine = "BLENDER_WORKBENCH"
sc.display.shading.light = "STUDIO"; sc.display.shading.color_type = "MATERIAL"
sc.display.shading.show_shadows = True
sc.render.resolution_x = 3200; sc.render.resolution_y = int(3200 * (h / math.sin(tilt)) / w) if w else 2000
sc.render.resolution_y = min(sc.render.resolution_y, 3200)
sc.world = bpy.data.worlds.new("w"); sc.world.color = (0.92, 0.93, 0.95)
sc.render.filepath = os.path.join(root, "assets", "blender", "preview.png")
bpy.ops.render.render(write_still=True)
