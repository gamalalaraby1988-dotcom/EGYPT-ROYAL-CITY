extends SceneTree

const CITY_SCENE := preload("res://assets/models/city/downtown_district.glb")
const ROUNDABOUT_SCENE := preload("res://assets/models/roundabout/roundabout.glb")

func _initialize() -> void:
	call_deferred("_render")

func _render() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("Cannot load main city scene")
		quit(1)
		return
	var root := packed.instantiate() as Node3D
	get_root().add_child(root)

	# Preserve the existing district model; only hide temporary procedural
	# starter surfaces that would otherwise z-fight with the imported city.
	for node_name in ["CitySandGround", "MainRoadNorthSouth", "MainRoadEastWest",
		"Sea", "SidewalkNorthSouth", "CurbNorthSouth", "SidewalkEastWest",
		"CurbEastWest", "EgyptianStreetColumn", "ColumnGoldenCapital"]:
		for node in root.find_children(node_name, "MeshInstance3D", true, false):
			node.visible = false

	var district := CITY_SCENE.instantiate() as Node3D
	district.name = "ExistingDowntownDistrict_Kept"
	root.add_child(district)

	var roundabout := ROUNDABOUT_SCENE.instantiate() as Node3D
	roundabout.name = "RoundaboutPreview_60m"
	roundabout.position = Vector3(0.0, 0.22, 0.0)
	root.add_child(roundabout)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.52, 0.65, 0.75)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82, 0.84, 0.88)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = env
	root.add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	root.add_child(sun)

	var camera := Camera3D.new()
	camera.position = Vector3(235.0, 285.0, -330.0)
	camera.fov = 52.0
	camera.far = 1800.0
	camera.current = true
	root.add_child(camera)
	camera.look_at(Vector3.ZERO, Vector3.UP)

	await process_frame
	await process_frame
	await create_timer(2.0).timeout
	var image := get_root().get_texture().get_image()
	var error := image.save_png("res://roundabout_city_preview.png")
	if error != OK:
		push_error("Could not save roundabout city preview: %s" % error)
		quit(1)
		return
	print("ROUNDABOUT_CITY_PREVIEW_SAVED=res://roundabout_city_preview.png")
	print("EXISTING_DISTRICT_PRESERVED=true")
	quit(0)
