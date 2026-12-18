import bpy, math, os, zipfile, tempfile
from pathlib import Path
from mathutils import Vector

ARCHIVE = Path("assets/models/sea/ocean-glb.zip").resolve()
OUT = Path("preview/ocean").resolve()
OUT.mkdir(parents=True, exist_ok=True)

def reset_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for datablocks in (bpy.data.meshes, bpy.data.curves, bpy.data.materials, bpy.data.cameras, bpy.data.lights):
        pass

def aim(obj, target):
    obj.rotation_euler = (Vector(target) - obj.location).to_track_quat("-Z", "Y").to_euler()

def render_asset(path, label):
    reset_scene()
    bpy.ops.import_scene.gltf(filepath=str(path))
    meshes=[o for o in bpy.context.scene.objects if o.type=="MESH"]
    if not meshes:
        raise RuntimeError(f"No mesh imported for {label}")
    corners=[o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
    lo=Vector((min(p.x for p in corners),min(p.y for p in corners),min(p.z for p in corners)))
    hi=Vector((max(p.x for p in corners),max(p.y for p in corners),max(p.z for p in corners)))
    center=(lo+hi)*0.5
    dims=hi-lo
    span=max(dims.x,dims.y,dims.z,0.1)
    scene=bpy.context.scene
    scene.render.engine="BLENDER_EEVEE"
    scene.render.resolution_x=960
    scene.render.resolution_y=540
    scene.render.resolution_percentage=75
    scene.render.image_settings.file_format="PNG"
    scene.view_settings.view_transform="Standard"
    scene.view_settings.look="Medium High Contrast"
    world=bpy.data.worlds.new("Ocean Preview World") if not bpy.data.worlds else bpy.data.worlds[0]
    scene.world=world
    world.use_nodes=True
    world.node_tree.nodes["Background"].inputs[0].default_value=(0.10,0.17,0.24,1)
    world.node_tree.nodes["Background"].inputs[1].default_value=0.7
    ground_mat=bpy.data.materials.new("Neutral Preview Ground")
    ground_mat.diffuse_color=(0.16,0.20,0.22,1)
    bpy.ops.mesh.primitive_plane_add(size=span*3, location=(center.x,lo.z-0.03,center.y))
    # Imported glTF coordinates are Z-up in Blender; ground plane is XY.
    plane=bpy.context.object
    plane.name="Preview Ground"
    plane.data.materials.append(ground_mat)
    key_data=bpy.data.lights.new("Key","AREA"); key_data.energy=span*span*2; key_data.size=span
    key=bpy.data.objects.new("Key",key_data); scene.collection.objects.link(key)
    key.location=center+Vector((span,-span,span*1.5)); aim(key,center)
    fill_data=bpy.data.lights.new("Fill","AREA"); fill_data.energy=span*span; fill_data.size=span*1.5
    fill=bpy.data.objects.new("Fill",fill_data); scene.collection.objects.link(fill)
    fill.location=center+Vector((-span,span,span)); aim(fill,center)
    cam_data=bpy.data.cameras.new("Asset Camera")
    cam=bpy.data.objects.new("Asset Camera",cam_data); scene.collection.objects.link(cam)
    cam.location=center+Vector((span*1.3,-span*1.8,span*1.25)); aim(cam,center)
    cam_data.type="ORTHO"; cam_data.ortho_scale=max(dims.x,dims.y,dims.z)*1.65
    scene.camera=cam
    scene.render.filepath=str(OUT/f"{label}.png")
    bpy.ops.render.render(write_still=True)
    print(f"ASSET={path.name} MESHES={len(meshes)} BOUNDS_XYZ={dims.x:.3f},{dims.y:.3f},{dims.z:.3f} MATERIALS={sum(1 for m in bpy.data.materials if m)}")

if not ARCHIVE.is_file():
    raise SystemExit("Ocean archive not found")
with zipfile.ZipFile(ARCHIVE) as z, tempfile.TemporaryDirectory(prefix="ocean-preview-") as td:
    glbs=[i for i in z.infolist() if not i.is_dir() and i.filename.lower().endswith(".glb")]
    if not glbs:
        raise SystemExit("No GLB files found in ocean archive")
    for info in glbs:
        name=Path(info.filename).name
        target=Path(td)/name
        with z.open(info) as src, target.open("wb") as dst:
            dst.write(src.read())
        label=Path(name).stem.lower().replace(" ","_")
        render_asset(target,label)
print("OCEAN_ASSET_PREVIEWS=SUCCESS")
