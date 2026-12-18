import bpy, math, os
from mathutils import Vector

GLB = os.path.abspath("assets/models/city/downtown_district.glb")
OUT = os.path.abspath("preview")
os.makedirs(OUT, exist_ok=True)

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=GLB)

meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
if not meshes:
    raise RuntimeError("No mesh objects imported from downtown_district.glb")

pts = []
for obj in meshes:
    for corner in obj.bound_box:
        pts.append(obj.matrix_world @ Vector(corner))
mins = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
maxs = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
center = (mins + maxs) * 0.5
size = maxs - mins
span = max(size.x, size.y, size.z)
scene = bpy.context.scene
# Blender 5.0 on Ubuntu exposes the Eevee engine as BLENDER_EEVEE.
scene.render.engine = "BLENDER_EEVEE"
scene.render.resolution_x = 1280
scene.render.resolution_y = 720
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.render.film_transparent = False
scene.view_settings.view_transform = "Standard"
scene.view_settings.look = "Medium High Contrast"
scene.view_settings.exposure = 0
scene.view_settings.gamma = 1
world = bpy.data.worlds.new("Preview Sky") if not bpy.data.worlds else bpy.data.worlds[0]
scene.world = world
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.18, 0.25, 0.34, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.8

def aim(obj, target):
    obj.rotation_euler = (Vector(target) - obj.location).to_track_quat("-Z", "Y").to_euler()

def add_area(name, loc, power, scale):
    data = bpy.data.lights.new(name, "AREA")
    data.energy = power
    data.shape = "DISK"
    data.size = scale
    ob = bpy.data.objects.new(name, data)
    scene.collection.objects.link(ob)
    ob.location = loc
    aim(ob, center)

add_area("Preview Key", center + Vector((span*0.8, -span*0.9, span*1.3)), span*span*1.2, span*0.8)
add_area("Preview Fill", center + Vector((-span, span*0.6, span*0.8)), span*span*0.5, span)

cam_data = bpy.data.cameras.new("Top Camera")
cam = bpy.data.objects.new("Top Camera", cam_data)
scene.collection.objects.link(cam)
cam.location = center + Vector((0, 0, span*1.8))
aim(cam, center)
cam_data.type = "ORTHO"
cam_data.ortho_scale = max(size.x, size.y) * 1.12
scene.camera = cam
scene.render.filepath = os.path.join(OUT, "city_top_view.png")
bpy.ops.render.render(write_still=True)

cam.location = center + Vector((span*1.0, -span*1.35, span*0.9))
aim(cam, center)
cam_data.type = "PERSP"
cam_data.lens = 45
scene.render.filepath = os.path.join(OUT, "city_street_angle.png")
bpy.ops.render.render(write_still=True)

print("PREVIEW_SUCCESS meshes=%d bounds=%.2f x %.2f x %.2f" % (len(meshes), size.x, size.y, size.z))
