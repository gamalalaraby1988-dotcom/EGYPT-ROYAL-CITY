import bpy
import math
import os
from mathutils import Vector, Matrix

ROOT = os.path.abspath(".")
ASSET_DIR = os.path.join(ROOT, "preview_assets")
OUT_DIR = os.path.join(ROOT, "preview")
os.makedirs(OUT_DIR, exist_ok=True)

# Clear the empty preview scene only; the source city is never loaded or edited.
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)

def material(name, color, metallic=0.0, roughness=0.8):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1.0)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (*color, 1.0)
        bsdf.inputs["Metallic"].default_value = metallic
        bsdf.inputs["Roughness"].default_value = roughness
    return mat

ground_mat = material("Warm neutral district ground", (0.48, 0.47, 0.43))
asphalt_mat = material("Dark grey asphalt - preview only", (0.105, 0.115, 0.12), roughness=0.94)
paving_mat = material("Light stone plaza paving", (0.58, 0.56, 0.51), roughness=0.82)
sidewalk_mat = material("Sidewalk stone", (0.42, 0.42, 0.39), roughness=0.9)
line_mat = material("Road marking warm yellow", (0.92, 0.72, 0.12), roughness=0.7)
white_mat = material("Road marking white", (0.88, 0.88, 0.82), roughness=0.7)
grass_mat = material("Landscape green", (0.16, 0.28, 0.12), roughness=1.0)

def box(name, location, dimensions, mat, bevel=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = dimensions
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(mat)
    if bevel:
        mod = obj.modifiers.new("Soft edge", "BEVEL")
        mod.width = bevel
        mod.segments = 2
    return obj

def plane(name, location, dimensions, mat):
    return box(name, location, (dimensions[0], dimensions[1], 0.35), mat, 0.12)

# Neutral site base and an independent road network for this proposal.
plane("District base", (0, 0, -0.28), (500, 430), ground_mat)
plane("Royal palace forecourt", (0, 36, -0.02), (150, 132), paving_mat)
plane("Hospital forecourt", (-142, -35, -0.01), (92, 78), paving_mat)
plane("Commercial forecourt", (130, 82, -0.01), (110, 70), paving_mat)

# Continuous preview roads. These are proposal geometry, not copied into the project.
road_specs = [
    ("Main boulevard", (0, -151, 0.02), (470, 22, 0.22)),
    ("North connector", (0, 143, 0.02), (430, 18, 0.22)),
    ("West connector", (-207, 0, 0.02), (18, 300, 0.22)),
    ("East connector", (207, 0, 0.02), (18, 300, 0.22)),
    ("Palace access", (0, -91, 0.02), (18, 100, 0.22)),
    ("Hospital access", (-142, -111, 0.02), (18, 80, 0.22)),
    ("Fuel access", (132, -122, 0.02), (18, 58, 0.22)),
]
# Internal collector roads connect the service blocks to the perimeter ring.
road_specs.extend([
    ("South internal connector", (0, -62, 0.02), (398, 14, 0.22)),
    ("North internal connector", (0, 104, 0.02), (398, 14, 0.22)),
    ("West internal connector", (-96, 0, 0.02), (14, 270, 0.22)),
    ("East internal connector", (96, 0, 0.02), (14, 270, 0.22)),
])
for name, loc, dims in road_specs:
    box(name, loc, dims, asphalt_mat, 0.08)

# Simple yellow centre dashes on the broad connecting roads; no raised median.
for x in range(-220, 221, 24):
    box("Boulevard centre dash", (x, -151, 0.145), (10, 0.22, 0.025), line_mat)
for y in range(-130, 132, 24):
    box("West road centre dash", (-207, y, 0.145), (0.22, 10, 0.025), line_mat)
    box("East road centre dash", (207, y, 0.145), (0.22, 10, 0.025), line_mat)

# Mark the new connected internal roads; keep the boulevard free of a raised median.
for x in range(-190, 191, 24):
    box("South connector centre dash", (x, -62, 0.145), (10, 0.22, 0.025), line_mat)
    box("North connector centre dash", (x, 104, 0.145), (10, 0.22, 0.025), line_mat)
for y in range(-125, 126, 24):
    box("West internal centre dash", (-96, y, 0.145), (0.22, 8, 0.025), line_mat)
    box("East internal centre dash", (96, y, 0.145), (0.22, 8, 0.025), line_mat)

def import_scaled(filename, label, target_xy, target_height, yaw=0.0):
    path = os.path.join(ASSET_DIR, filename)
    if not os.path.isfile(path):
        raise RuntimeError("Missing asset: " + path)
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    created = [o for o in bpy.data.objects if o not in before]
    meshes = [o for o in created if o.type == "MESH"]
    if not meshes:
        raise RuntimeError("No mesh imported from " + filename)

    corners = []
    for obj in meshes:
        for corner in obj.bound_box:
            corners.append(obj.matrix_world @ Vector(corner))
    lo = Vector((min(v.x for v in corners), min(v.y for v in corners), min(v.z for v in corners)))
    hi = Vector((max(v.x for v in corners), max(v.y for v in corners), max(v.z for v in corners)))
    size = hi - lo
    if size.z <= 0:
        raise RuntimeError("Invalid model height: " + filename)

    scale = target_height / size.z
    center = (lo + hi) * 0.5
    destination = Vector((target_xy[0], target_xy[1], target_height * 0.5))
    transform = Matrix.Translation(destination) @ Matrix.Rotation(yaw, 4, "Z") @ Matrix.Scale(scale, 4) @ Matrix.Translation(-center)
    for obj in created:
        obj.matrix_world = transform @ obj.matrix_world
        if obj.type == "MESH":
            obj.name = label + "_" + obj.name
    return {
        "asset": filename,
        "label": label,
        "position_xy_m": [target_xy[0], target_xy[1]],
        "target_height_m": target_height,
        "uniform_scale": round(scale, 4),
        "original_dimensions_m": [round(size.x, 3), round(size.y, 3), round(size.z, 3)],
        "placed_dimensions_m": [round(size.x*scale, 2), round(size.y*scale, 2), round(size.z*scale, 2)]
    }

placements = []
# The selected palace remains the visual centre of the district.
placements.append(import_scaled("royal-palace.glb", "Royal_Palace", (0, 38), 50.0, 0.0))
placements.append(import_scaled("hospital-building.glb", "City_Hospital", (-145, -34), 34.0, math.radians(90)))
placements.append(import_scaled("hotel-building.glb", "Royal_VIP_Hotel", (-120, -110), 38.0, math.radians(90)))
placements.append(import_scaled("modern-gas-station.glb", "Modern_Fuel_Station", (133, -101), 16.0, 0.0))
placements.append(import_scaled("modern-office-building.glb", "Luxury_Office_West", (-115, 105), 29.0, math.radians(90)))
placements.append(import_scaled("modern-office-building.glb", "Luxury_Office_East", (76, 132), 29.0, math.radians(-90)))
placements.append(import_scaled("supermarket-building.glb", "Supermarket", (135, 77), 15.0, math.radians(90)))
placements.append(import_scaled("modern-apartment-building.glb", "Royal_Residences_West", (-188, 82), 26.0, math.radians(90)))
placements.append(import_scaled("modern-apartment-building.glb", "Royal_Residences_East", (188, 88), 26.0, math.radians(-90)))
placements.append(import_scaled("modern-office-skyscraper.glb", "Business_Tower", (5, 145), 42.0, 0.0))
placements.append(import_scaled("modern-police-station.glb", "Police_Station", (-70, -95), 18.0, math.radians(90)))
placements.append(import_scaled("modern-school-building.glb", "Modern_School", (68, -70), 20.0, math.radians(-90)))
placements.append(import_scaled("modern-shopping-mall.glb", "Shopping_Mall", (145, -5), 24.0, math.radians(90)))
placements.append(import_scaled("modern-library-building.glb", "City_Library", (-190, -92), 17.0, math.radians(90)))

# Added public realm and Egyptian heritage zone, still isolated from the source city.
placements.append(import_scaled("city-park-diorama.glb", "Royal_Public_Park", (-125, 190), 18.0, 0.0))
placements.append(import_scaled("outdoor-parking-lot.glb", "Public_Outdoor_Parking", (130, 190), 8.0, 0.0))
placements.append(import_scaled("ancient-egyptian-obelisk.glb", "Egyptian_Obelisk", (-58, 178), 34.0, 0.0))
placements.append(import_scaled("great-sphinx-statue.glb", "Great_Sphinx", (60, 178), 10.0, 0.0))
placements.append(import_scaled("anubis-statue.glb", "Anubis_Statue", (-105, -185), 9.0, math.radians(90)))
placements.append(import_scaled("ancient-egyptian-pharaoh.glb", "Pharaoh_Statue", (-48, -185), 10.0, math.radians(-90)))
placements.append(import_scaled("abu-simbel-temple.glb", "Abu_Simbel_Temple", (105, -190), 22.0, math.radians(180)))
placements.append(import_scaled("ancient-egyptian-temple.glb", "Egyptian_Temple", (0, 220), 30.0, 0.0))


# A few landscaped islands and parking pads to make the district legible.
for name, loc, dims in [
    ("Palace garden west", (-92, 38, -0.02), (18, 58, 0.28)),
    ("Palace garden east", (92, 38, -0.02), (18, 58, 0.28)),
    ("Hospital parking pad", (-202, -28, -0.02), (42, 60, 0.28)),
    ("Retail parking pad", (135, 28, -0.02), (72, 24, 0.28)),
    ("Mall parking pad", (145, -35, -0.02), (78, 28, 0.28)),
    ("School green", (68, -45, -0.02), (58, 18, 0.28)),
    ("Residential green west", (-188, 45, -0.02), (38, 20, 0.28)),
    ("Residential green east", (188, 52, -0.02), (38, 20, 0.28)),
]:
    box(name, loc, dims, grass_mat if "garden" in name else paving_mat, 0.1)

# Lighting and render setup.
scene = bpy.context.scene
scene.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items.keys() else "BLENDER_EEVEE"
scene.render.resolution_x = 1800
scene.render.resolution_y = 1250
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.render.film_transparent = False
scene.render.filepath = os.path.join(OUT_DIR, "royal_district_overview.png")
scene.world.color = (0.22, 0.22, 0.22)
scene.view_settings.view_transform = "AgX"

sun_data = bpy.data.lights.new("Large soft daylight", "SUN")
sun = bpy.data.objects.new("Large soft daylight", sun_data)
scene.collection.objects.link(sun)
sun.rotation_euler = (math.radians(25), math.radians(-20), math.radians(-28))
sun_data.energy = 2.0

area_data = bpy.data.lights.new("Soft fill", "AREA")
area = bpy.data.objects.new("Soft fill", area_data)
scene.collection.objects.link(area)
area.location = (0, -80, 220)
area_data.energy = 18000
area_data.shape = "DISK"
area_data.size = 180

def set_camera(name, location, target, ortho=None, lens=55):
    data = bpy.data.cameras.new(name)
    cam = bpy.data.objects.new(name, data)
    scene.collection.objects.link(cam)
    cam.location = location
    direction = Vector(target) - cam.location
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    if ortho:
        data.type = "ORTHO"
        data.ortho_scale = ortho
    else:
        data.lens = lens
    scene.camera = cam
    return cam

set_camera("OverviewCamera", (350, -430, 330), (0, 0, 5), lens=48)
bpy.ops.render.render(write_still=True)

set_camera("TopCamera", (0, 0, 510), (0, 0, 0), ortho=510)
scene.render.filepath = os.path.join(OUT_DIR, "royal_district_top.png")
bpy.ops.render.render(write_still=True)

# Save a report and the editable Blender scene for later review.
with open(os.path.join(OUT_DIR, "placement_report.txt"), "w", encoding="utf-8") as f:
    f.write("EGYPT ROYAL CITY - independent royal service district preview\\n")
    f.write("This is a separate proposal. The original city and its roads were not modified.\\n")
    f.write("Road and plaza surfaces are temporary preview geometry, not final road matching.\\n\\n")
    for item in placements:
        f.write(str(item) + "\\n")
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT_DIR, "royal_service_district.blend"))
print("ROYAL_DISTRICT_PREVIEW_OK", len(placements), "asset placements")
