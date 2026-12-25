extends SceneTree

const CITY_SCENE := preload("res://assets/models/city/downtown_district.glb")
const BEACH_SCENE := preload("res://assets/models/beach/beach-with-waves-strip.glb")
const ROUNDABOUT_SCENE := preload("res://assets/models/roundabout/roundabout.glb")
const GAS_STATION_SCENE := preload("res://assets/models/gas_station/GLBGasStation.glb")
const BEACH_COUNT := 12
const BEACH_WIDTH := 24.0
const CITY_SCALE := 0.85
const BACK_CITY_Z := -570.0
const ROUNDABOUT_Z := -285.0

func _initialize() -> void:
	call_deferred("_render")

func _make_material(color: Color, roughness: float = 0.9) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material

func _add_box(parent: Node3D, node_name: String, position: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.material_override = material
	mesh_instance.position = position
	parent.add_child(mesh_instance)
	return mesh_instance

func root_add_station(root: Node3D, gas_station: Node3D) -> void:
	root.add_child(gas_station)
	var bounds := AABB()
	var found_mesh := false
	for node in gas_station.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		var mesh_bounds: AABB = mesh_instance.global_transform * mesh_instance.get_aabb()
		if not found_mesh:
			bounds = mesh_bounds
			found_mesh = true
		else:
			bounds = bounds.merge(mesh_bounds)
	if not found_mesh or bounds.size.x < 0.01 or bounds.size.z < 0.01:
		push_error("Gas station GLB contains no measurable mesh geometry")
		return
	var fit_scale := minf(96.0 / bounds.size.x, 88.0 / bounds.size.z)
	gas_station.scale = Vector3.ONE * fit_scale
	# Recalculate after scaling, then center the model on its reserved lot.
	var scaled_bounds := AABB()
	var first_scaled := true
	for node in gas_station.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		var mesh_bounds: AABB = mesh_instance.global_transform * mesh_instance.get_aabb()
		if first_scaled:
			scaled_bounds = mesh_bounds
			first_scaled = false
		else:
			scaled_bounds = scaled_bounds.merge(mesh_bounds)
	gas_station.position += Vector3(105.0 - scaled_bounds.get_center().x, -scaled_bounds.position.y, (ROUNDABOUT_Z - 60.0) - scaled_bounds.get_center().z)
	print("ORIGINAL_GAS_STATION_BOUNDS=", bounds, " FIT_SCALE=", fit_scale, " FINAL_BOUNDS=", scaled_bounds)

func _add_service_areas(root: Node3D) -> void:
	var asphalt := _make_material(Color(0.12, 0.13, 0.14))
	var concrete := _make_material(Color(0.58, 0.59, 0.56))
	var white := _make_material(Color(0.92, 0.92, 0.86))
	var canopy_roof := _make_material(Color(0.86, 0.84, 0.76))
	var fuel_red := _make_material(Color(0.72, 0.12, 0.08))
	var glass_blue := _make_material(Color(0.12, 0.34, 0.43), 0.35)
	var shop_wall := _make_material(Color(0.78, 0.73, 0.63))
	var green := _make_material(Color(0.20, 0.42, 0.22))

	# Place the original gas-station GLB at the red-marked northeast pocket beside the roundabout.
	var gas_station := GAS_STATION_SCENE.instantiate() as Node3D
	gas_station.name = "OriginalGasStation_KingOfEgypt"
	root_add_station(root, gas_station)
	# Join the station entrance directly to the roundabout east-west road using matching city asphalt.
	var station_access := MeshInstance3D.new()
	station_access.name = "GasStationAccessRoad_SeamlessToRoundabout"
	var station_access_mesh := BoxMesh.new()
	station_access_mesh.size = Vector3(24.0, 0.08, 48.0)
	station_access.mesh = station_access_mesh
	station_access.material_override = _get_source_material(_find_named_mesh(root, "Streets (tile layer) - Asphalt"))
	station_access.position = Vector3(105.0, 0.015, ROUNDABOUT_Z - 36.0)
	root.add_child(station_access)

	# A marked parking area and two modest service shops on the opposite side.
	_add_box(root, "PublicParkingLot", Vector3(250.0, -0.02, ROUNDABOUT_Z), Vector3(112.0, 0.12, 104.0), asphalt)
	_add_box(root, "ParkingEntryApron", Vector3(250.0, 0.055, ROUNDABOUT_Z + 42.0), Vector3(100.0, 0.06, 18.0), concrete)
	for index in range(9):
		var x := 205.0 + float(index) * 11.0
		_add_box(root, "ParkingBayLine", Vector3(x, 0.09, ROUNDABOUT_Z - 8.0), Vector3(0.35, 0.06, 34.0), white)
	_add_box(root, "ParkingRearLine", Vector3(249.0, 0.09, ROUNDABOUT_Z - 25.0), Vector3(98.0, 0.06, 0.35), white)
	_add_box(root, "ParkingFrontLine", Vector3(249.0, 0.09, ROUNDABOUT_Z + 9.0), Vector3(98.0, 0.06, 0.35), white)

	for shop_index in range(2):
		var shop_x := 224.0 + float(shop_index) * 54.0
		_add_box(root, "ServiceShop_%02d" % shop_index, Vector3(shop_x, 5.0, ROUNDABOUT_Z - 43.0), Vector3(34.0, 10.0, 22.0), shop_wall)
		_add_box(root, "ServiceShopWindow_%02d" % shop_index, Vector3(shop_x, 5.0, ROUNDABOUT_Z - 54.2), Vector3(24.0, 5.0, 0.25), glass_blue)

	# Small landscaped islands soften the hard edges of both service areas.
	for x in [-296.0, -204.0, 204.0, 296.0]:
		_add_box(root, "ServiceGreenIsland", Vector3(x, 0.12, ROUNDABOUT_Z + 45.0), Vector3(7.0, 0.25, 12.0), green)

func _find_named_mesh(root: Node, exact_name: String) -> MeshInstance3D:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		if mesh_node.name == exact_name:
			return mesh_node
	return null

func _get_source_material(mesh_node: MeshInstance3D) -> Material:
	if mesh_node == null or mesh_node.mesh == null or mesh_node.mesh.get_surface_count() == 0:
		return null
	var source_material := mesh_node.get_surface_override_material(0)
	if source_material == null:
		source_material = mesh_node.mesh.surface_get_material(0)
	return source_material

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
	district.scale = Vector3.ONE * CITY_SCALE
	root.add_child(district)
	# Save a durable diagnostic report before building the full preview.
	var road_report := FileAccess.open("res://city_road_candidates.txt", FileAccess.WRITE)
	if road_report:
		road_report.store_line("Imported city road mesh candidates")
		for road_node in district.find_children("*", "MeshInstance3D", true, false):
			var road_mesh_node := road_node as MeshInstance3D
			if road_mesh_node.mesh == null:
				continue
			var road_local_bounds := road_mesh_node.mesh.get_aabb()
			var node_label := road_mesh_node.name.to_lower()
			if node_label.contains("road") or node_label.contains("street") or road_local_bounds.size.x > road_local_bounds.size.z * 2.0 or road_local_bounds.size.z > road_local_bounds.size.x * 2.0:
				var candidate := "name=%s path=%s size=%s local_position=%s global_position=%s" % [road_mesh_node.name, str(road_mesh_node.get_path()), str(road_local_bounds.size), str(road_mesh_node.position), str(road_mesh_node.global_position)]
				print("CITY_ROAD_CANDIDATE ", candidate)
				road_report.store_line(candidate)
		road_report.close()
		print("CITY_ROAD_REPORT_SAVED=res://city_road_candidates.txt")
	else:
		push_error("Could not create city road candidate report")

	# Reuse the same imported city scene behind the roundabout at the same 15% reduction.
	var district_back := CITY_SCENE.instantiate() as Node3D
	district_back.name = "DowntownDistrict360_Back"
	district_back.scale = Vector3.ONE * CITY_SCALE
	district_back.position = Vector3(0.0, 0.0, BACK_CITY_Z)
	root.add_child(district_back)

	var roundabout := ROUNDABOUT_SCENE.instantiate() as Node3D
	roundabout.name = "CentralRoundaboutPreview"
	roundabout.scale = Vector3(3.2, 1.0, 3.2)
	root.add_child(roundabout)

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
	roundabout.position.z = ROUNDABOUT_Z
	print("CENTRAL_ROUNDABOUT_BOUNDS=", bounds)

	# Reuse the imported city's own asphalt and marking materials for the two road links.
	var asphalt_source := _find_named_mesh(district, "Streets (tile layer) - Asphalt")
	var white_source := _find_named_mesh(district, "Streets (tile layer) - Road markings, white")
	var yellow_source := _find_named_mesh(district, "Streets (tile layer) - Road markings, yellow")
	var asphalt_material := _get_source_material(asphalt_source)
	var white_material := _get_source_material(white_source)
	var yellow_material := _get_source_material(yellow_source)
	if asphalt_material == null:
		push_error("Could not find original city asphalt material")
		quit(3)
		return

	# Match only the roundabout's asphalt/road surfaces to the imported city's asphalt material.
	var matched_roundabout_asphalt := 0
	for roundabout_node in roundabout.find_children("*", "MeshInstance3D", true, false):
		var road_mesh_node := roundabout_node as MeshInstance3D
		if road_mesh_node.mesh == null:
			continue
		var node_label := road_mesh_node.name.to_lower()
		for surface_index in range(road_mesh_node.mesh.get_surface_count()):
			var surface_material := road_mesh_node.get_surface_override_material(surface_index)
			if surface_material == null:
				surface_material = road_mesh_node.mesh.surface_get_material(surface_index)
			var material_label := ""
			if surface_material != null:
				material_label = (surface_material.resource_name + " " + surface_material.resource_path).to_lower()
			var is_asphalt_surface := node_label.contains("asphalt") or node_label.contains("road") or material_label.contains("asphalt") or material_label.contains("road")
			if is_asphalt_surface:
				road_mesh_node.set_surface_override_material(surface_index, asphalt_material)
				matched_roundabout_asphalt += 1
	print("ROUNDABOUT_CITY_ASPHALT_SURFACES=", matched_roundabout_asphalt)
	for connector_z in [-190.0, -380.0]:
		var connector := MeshInstance3D.new()
		connector.name = "OriginalStyleRoadConnector"
		var road_surface := BoxMesh.new()
		road_surface.size = Vector3(24.0, 0.08, 104.0)
		connector.mesh = road_surface
		connector.material_override = asphalt_material
		connector.position = Vector3(0.0, 0.015, connector_z + (15.0 if connector_z < ROUNDABOUT_Z else -15.0))
		root.add_child(connector)
		if white_material != null:
			for edge_x in [-11.55, 11.55]:
				var edge := MeshInstance3D.new()
				edge.name = "OriginalWhiteRoadEdge"
				var edge_mesh := BoxMesh.new()
				edge_mesh.size = Vector3(0.16, 0.025, 103.6)
				edge.mesh = edge_mesh
				edge.material_override = white_material
				edge.position = Vector3(edge_x, 0.067, connector_z + (15.0 if connector_z < ROUNDABOUT_Z else -15.0))
				root.add_child(edge)
		if yellow_material != null:
			for dash_index in range(5):
				var dash := MeshInstance3D.new()
				dash.name = "OriginalYellowCenterDash"
				var dash_mesh := BoxMesh.new()
				dash_mesh.size = Vector3(0.14, 0.025, 2.8)
				dash.mesh = dash_mesh
				dash.material_override = yellow_material
				dash.position = Vector3(0.0, 0.068, connector_z - 28.0 + float(dash_index) * 14.0)
				root.add_child(dash)


	# Complete the east-west pair of roundabout exits to the outer edges of the central zone.
	# These links use the same original city asphalt and road-marking materials.
	for side in [-1.0, 1.0]:
		var horizontal := MeshInstance3D.new()
		horizontal.name = "OriginalStyleRoadConnector_EastWest"
		var horizontal_surface := BoxMesh.new()
		horizontal_surface.size = Vector3(110.0, 0.08, 24.0)
		horizontal.mesh = horizontal_surface
		horizontal.material_override = asphalt_material
		horizontal.position = Vector3(side * 98.0, 0.015, ROUNDABOUT_Z)
		root.add_child(horizontal)
		if white_material != null:
			for edge_z in [-11.55, 11.55]:
				var horizontal_edge := MeshInstance3D.new()
				horizontal_edge.name = "OriginalWhiteRoadEdge_EastWest"
				var horizontal_edge_mesh := BoxMesh.new()
				horizontal_edge_mesh.size = Vector3(109.6, 0.025, 0.16)
				horizontal_edge.mesh = horizontal_edge_mesh
				horizontal_edge.material_override = white_material
				horizontal_edge.position = Vector3(side * 98.0, 0.067, ROUNDABOUT_Z + edge_z)
				root.add_child(horizontal_edge)
		if yellow_material != null:
			for dash_index in range(5):
				var horizontal_dash := MeshInstance3D.new()
				horizontal_dash.name = "OriginalYellowCenterDash_EastWest"
				var horizontal_dash_mesh := BoxMesh.new()
				horizontal_dash_mesh.size = Vector3(2.8, 0.025, 0.14)
				horizontal_dash.mesh = horizontal_dash_mesh
				horizontal_dash.material_override = yellow_material
				horizontal_dash.position = Vector3(side * (72.0 + float(dash_index) * 16.0), 0.068, ROUNDABOUT_Z)
				root.add_child(horizontal_dash)

	_add_service_areas(root)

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
	camera.position = Vector3(0.0, 1240.0, ROUNDABOUT_Z)
	camera.fov = 42.0
	camera.far = 2600.0
	camera.current = true
	root.add_child(camera)
	camera.look_at(Vector3(0.0, 0.0, ROUNDABOUT_Z), Vector3.FORWARD)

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
