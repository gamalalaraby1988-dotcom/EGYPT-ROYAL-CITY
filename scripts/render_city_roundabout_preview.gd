extends SceneTree

const CITY_SCENE := preload("res://assets/models/city/downtown_district.glb")
const BEACH_SCENE := preload("res://assets/models/beach/beach-with-waves-strip.glb")
const ROUNDABOUT_SCENE := preload("res://assets/models/roundabout/roundabout.glb")
const BEACH_COUNT := 12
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

	for node_name in ["CitySandGround", "MainRoadNorthSouth", "MainRoadEastWest",
		"Sea", "SidewalkNorthSouth", "CurbNorthSouth", "SidewalkEastWest",
		"CurbEastWest", "EgyptianStreetColumn", "ColumnGoldenCapital"]:
		for node in root.find_children(node_name, "MeshInstance3D", true, false):
			node.visible = false

	var district := CITY_SCENE.instantiate() as Node3D
	district.name = "DowntownDistrict360_Front"
	root.add_child(district)

	# Reuse the same imported city scene behind the roundabout.
	var district_back := CITY_SCENE.instantiate() as Node3D
	district_back.name = "DowntownDistrict360_Back"
	district_back.position = Vector3(0.0, 0.0, -600.0)
	root.add_child(district_back)

	# Put the roundabout in the centered gap behind the first city.
	var roundabout := ROUNDABOUT_SCENE.instantiate() as Node3D
	roundabout.name = "CentralRoundaboutPreview"
	# Enlarge the 35 m source model so the plaza reads clearly between the 360 m city tiles.
	roundabout.scale = Vector3(6.0, 1.0, 6.0)
	root.add_child(roundabout)

	# Imported GLBs can have geometry far away from their root origin.
	# Recenter the actual mesh bounds and place the bottom on the road plane.
	var bounds := AABB()
	var found_mesh := false
	for node in roundabout.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh == null or not mesh_instance.visible:
			continue
		var mesh_bounds: AABB = mesh_instance.global_transform * mesh_instance.get_aabb()
		if not found_mesh:
			bounds = mesh_bounds
			found_mesh = true
		else:
			bounds = bounds.merge(mesh_bounds)
	if not found_mesh or bounds.size.length() < 0.01:
		push_error("Roundabout GLB contains no visible mesh geometry")
		quit(2)
		return
	roundabout.position -= Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	roundabout.position.y = 0.04
	roundabout.position.z = -300.0
	print("CENTRAL_ROUNDABOUT_BOUNDS=", bounds)

	# Short asphalt connectors close the gaps between each city tile
	# and the roundabout arms without changing either imported city model.
	var connector_material := StandardMaterial3D.new()
	connector_material.albedo_color = Color(0.105, 0.115, 0.125)
	connector_material.roughness = 0.94
	for connector_z in [-187.0, -413.0]:
		var connector_mesh := BoxMesh.new()
		connector_mesh.size = Vector3(24.0, 0.08, 32.0)
		var connector := MeshInstance3D.new()
		connector.name = "RoundaboutRoadConnector"
		connector.mesh = connector_mesh
		connector.material_override = connector_material
		connector.position = Vector3(0.0, 0.015, connector_z)
		root.add_child(connector)

	for index in range(BEACH_COUNT):
		var beach := BEACH_SCENE.instantiate() as Node3D
		beach.name = "CityCoastBeach_%02d" % index
		beach.position = Vector3((float(index) - float(BEACH_COUNT - 1) * 0.5) * BEACH_WIDTH, -0.05, 184.0)
		root.add_child(beach)

	var water_mesh := PlaneMesh.new()
	water_mesh.size = Vector2(288.0, 420.0)
	water_mesh.subdivide_width = 160
	water_mesh.subdivide_depth = 220
	var water_material := ShaderMaterial.new()
	water_material.shader = load("res://shaders/ocean_compatibility.gdshader")
	water_material.set_shader_parameter("shoreline_z", 208.0)
	water_material.set_shader_parameter("shoreline_width", 2.4)
	water_material.set_shader_parameter("foam_strength", 0.34)
	water_material.set_shader_parameter("foam_wave_scale", 0.17)
	var water := MeshInstance3D.new()
	water.name = "CityCoastOcean"
	water.mesh = water_mesh
	water.material_override = water_material
	water.position = Vector3(0.0, -0.16, 400.0)
	root.add_child(water)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.48, 0.62, 0.72)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.76, 0.80)
	env.ambient_light_energy = 0.48
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = env
	root.add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, -28.0, 0.0)
	sun.light_energy = 0.62
	sun.shadow_enabled = true
	root.add_child(sun)

	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 1240.0, -300.0)
	camera.fov = 42.0
	camera.far = 2600.0
	camera.current = true
	root.add_child(camera)
	camera.look_at(Vector3(0.0, 0.0, -300.0), Vector3.FORWARD)

	await process_frame
	await process_frame
	await create_timer(2.0).timeout
	var img := get_root().get_texture().get_image()
	var err := img.save_png("res://city_roundabout_integration_preview.png")
	if err != OK:
		push_error("Failed to save integrated preview: %s" % err)
		quit(1)
		return
	print("CITY_ROUNDABOUT_PREVIEW_SAVED=res://city_roundabout_integration_preview.png")
	print("FRONT_DISTRICT_CHILDREN=", district.get_child_count())
	print("BACK_DISTRICT_CHILDREN=", district_back.get_child_count())
	print("ROUNDABOUT_CHILDREN=", roundabout.get_child_count())
	quit(0)
