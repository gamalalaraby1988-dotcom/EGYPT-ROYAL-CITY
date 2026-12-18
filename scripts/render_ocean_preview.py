import bpy, os, math
from mathutils import Vector

OUT = os.path.abspath("preview/ocean_preview.png")
os.makedirs(os.path.dirname(OUT), exist_ok=True)
scene = bpy.context.scene

meshes = [o for o in scene.objects if o.type == "MESH"]
if not meshes:
    raise RuntimeError("The ocean blend file contains no mesh objects")

points = []
for obj in meshes:
    for corner in obj.bound_box:
        points.append(obj.matrix_world @ Vector(corner))
mins = Vector((min(p.x for p in points), min(p.y for p in points), min(p.z for p in points)))
maxs = Vector((max(p.x for p in points), max(p.y for p in points), max(p.z for p in points)))
center = (mins + maxs) * 0.5
size = maxs - mins
span = max(size.x, size.y, size.z, 1.0)

if scene.camera is None:
    data = bpy.data.cameras.new("Ocean Preview Camera")
    cam = bpy.data.objects.new("Ocean Preview Camera", data)
    scene.collection.objects.link(cam)
    cam.location = center + Vector((span * 1.1, -span * 1.5, span * 1.15))
    cam.rotation_euler = (center - cam.location).to_track_quat("-Z", "Y").to_euler()
    data.lens = 45
    scene.camera = cam

scene.render.engine = "BLENDER_EEVEE"
scene.render.resolution_x = 1280
scene.render.resolution_y = 720
scene.render.resolution_percentage = 75
scene.render.image_settings.file_format = "PNG"
scene.render.filepath = OUT
scene.render.film_transparent = False
scene.render.image_settings.color_mode = "RGBA"
scene.frame_set(scene.frame_start)
bpy.ops.render.render(write_still=True)
print("OCEAN_PREVIEW_SUCCESS meshes=%d objects=%d frame=%d" % (len(meshes), len(scene.objects), scene.frame_current))
