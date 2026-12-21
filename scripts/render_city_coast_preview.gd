extends SceneTree

const BEACH_SCENE := preload("res://assets/models/beach/beach-with-waves-strip.glb")
const BEACH_COUNT := 10
const BEACH_WIDTH := 24.0

func _initialize() -> void:
	call_deferred("_render")

func _render() -> void:
	var city_packed := load("res://scenes/main.tscn") as PackedScene
	if city_packed == null:
		push_error("Could not load city main scene")
		quit(1)
		return
	var root := city_packed.instantiate() as Node3D
	get_root().add_child(root)

	for index in range(BEACH_COUNT):
		var beach := BEACH_SCENE.instantiate() as Node3D
		beach.name = "CityCoastBeach_%02d" % index
		beach.position = Vector3((float(index) - float(BEACH_COUNT - 1) * 0.5) * BEACH_WIDTH, 0.0, 132.0)
		root.add_child(beach)

	var water_mesh := PlaneMesh.new()
	water_mesh.size = Vector2(260.0, 380.0)
	water_mesh.subdivide_width = 160
	water_mesh.subdivide_depth = 220
	var water_material := ShaderMaterial.new()
	water_material.shader = load("res://shaders/ocean_compatibility.gdshader")
	water_material.set_shader_parameter("shoreline_z", 156.0)
	water_material.set_shader_parameter("shoreline_width", 2.4)
	water_material.set_shader_parameter("foam_strength", 0.42)
	water_material.set_shader_parameter("foam_wave_scale", 0.17)
	var water := MeshInstance3D.new()
	water.name = "CityCoastOcean"
	water.mesh = water_mesh
	water.material_override = water_material
	water.position = Vector3(0.0, -0.12, 346.0)
	root.add_child(water)

	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 210.0, -150.0)
	camera.fov = 60.0
	camera.far = 1000.0
	camera.current = true
	root.add_child(camera)
	camera.look_at(Vector3(0.0, 0.0, 190.0), Vector3.UP)

	await process_frame
	await process_frame
	await create_timer(1.5).timeout
	var img := get_root().get_texture().get_image()
	var err := img.save_png("res://city_coast_preview.png")
	if err != OK:
		push_error("Failed to save city coast preview: %s" % err)
		quit(1)
		return
	print("CITY_COAST_PREVIEW_SAVED=res://city_coast_preview.png")
	quit(0)
