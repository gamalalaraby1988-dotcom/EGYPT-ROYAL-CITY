extends SceneTree

const CITY_SCENE := preload("res://assets/models/city/downtown_district.glb")
const ROUNDABOUT_SCENE := preload("res://assets/models/roundabout/roundabout.glb")
const CITY_SCALE := 0.85
const BACK_CITY_OFFSET := -570.0
const ROAD_WIDTH := 120.0
const ROAD_THICKNESS := 0.12
const ROUNDABOUT_SCALE := 6.0

func _initialize() -> void:
	call_deferred("_render")

func _material(color: Color, roughness: float = 0.94) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material

func _mesh_bounds(node: Node3D) -> AABB:
	var result := AABB()
	var found := false
	for item in node.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := item as MeshInstance3D
		if mesh_instance.mesh == null or not mesh_instance.visible:
			continue
		var box: AABB = mesh_instance.global_transform * mesh_instance.get_aabb()
		if not found:
			result = box
			found = true
		else:
			result = result.merge(box)
	if not found:
		push_error("City GLB has no visible mesh geometry")
	return result

func _add_road_surface(root: Node3D, center_z: float, length: float) -> void:
	var asphalt := _material(Color(0.105, 0.12, 0.135), 0.97)
	var road_mesh := BoxMesh.new()
	road_mesh.size = Vector3(ROAD_WIDTH, ROAD_THICKNESS, length)
	var road := MeshInstance3D.new()
	road.name = "ContinuousCentralRoad_NoGaps"
	road.mesh = road_mesh
	road.material_override = asphalt
	road.position = Vector3(0.0, 0.025, center_z)
	root.add_child(road)

	# A wider asphalt apron under the roundabout uses the exact same material
	# and overlaps the road surface, so no seam or exposed ground can appear.
	var apron_mesh := CylinderMesh.new()
	apron_mesh.top_radius = 88.0
	apron_mesh.bottom_radius = 88.0
	apron_mesh.height = ROAD_THICKNESS
	apron_mesh.radial_segments = 96
	var apron := MeshInstance3D.new()
	apron.name = "Roundabout_Seamless_Asphalt_Apron"
	apron.mesh = apron_mesh
	apron.material_override = asphalt
	apron.position = Vector3(0.0, 0.03, center_z)
	root.add_child(apron)

	# Yellow center dashes stop before the roundabout and resume after it.
	var yellow := _material(Color(1.0, 0.78, 0.08), 0.72)
	var half_gap := length * 0.5
	var roundabout_clearance := 92.0
	for direction in [-1.0, 1.0]:
		var segment_length := maxf(0.0, half_gap - roundabout_clearance)
		if segment_length < 5.0:
			continue
		var segment_center: float = center_z + direction * (roundabout_clearance + segment_length * 0.5)
		for offset in range(0, int(segment_length), 16):
			var dash := BoxMesh.new()
			dash.size = Vector3(0.24, 0.025, 6.0)
			var mark := MeshInstance3D.new()
			mark.name = "YellowCenterDash"
			mark.mesh = dash
			mark.material_override = yellow
			mark.position = Vector3(0.0, 0.10, segment_center - direction * segment_length * 0.5 + direction * float(offset))
			root.add_child(mark)

func _render() -> void:
	var scene := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Node3D
	get_root().add_child(scene)

	# Hide only the starter test ground/roads. The imported city and its assets
	# remain unchanged; this is an isolated visual layout preview.
	for node_name in ["CitySandGround", "MainRoadNorthSouth", "MainRoadEastWest",
		"Sea", "SidewalkNorthSouth", "CurbNorthSouth", "SidewalkEastWest",
		"CurbEastWest", "EgyptianStreetColumn", "ColumnGoldenCapital"]:
		for item in scene.find_children(node_name, "MeshInstance3D", true, false):
			item.visible = false

	var front := CITY_SCENE.instantiate() as Node3D
	front.name = "City_One"
	front.scale = Vector3.ONE * CITY_SCALE
	scene.add_child(front)

	var back := CITY_SCENE.instantiate() as Node3D
	back.name = "City_Two"
	back.scale = Vector3.ONE * CITY_SCALE
	back.position = Vector3(0.0, 0.0, BACK_CITY_OFFSET)
	scene.add_child(back)

	var front_bounds := _mesh_bounds(front)
	var back_bounds := _mesh_bounds(back)
	var front_inner_edge := front_bounds.position.z
	var back_inner_edge := back_bounds.position.z + back_bounds.size.z
	var gap_length := front_inner_edge - back_inner_edge
	if gap_length <= 0.0:
		push_error("The two city footprints overlap; check city spacing before rendering.")
		quit(3)
		return

	var road_center_z := (front_inner_edge + back_inner_edge) * 0.5
	var road_length := gap_length + 8.0
	_add_road_surface(scene, road_center_z, road_length)

	var roundabout := ROUNDABOUT_SCENE.instantiate() as Node3D
	roundabout.name = "CentralRoundabout_JoinedToRoad"
	roundabout.scale = Vector3.ONE * ROUNDABOUT_SCALE
	scene.add_child(roundabout)
	var round_bounds := _mesh_bounds(roundabout)
	roundabout.position -= Vector3(round_bounds.get_center().x, round_bounds.position.y, round_bounds.get_center().z)
	roundabout.position.y = 0.10
	roundabout.position.z = road_center_z

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.48, 0.62, 0.72)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.80, 0.82)
	env.ambient_light_energy = 0.72
	var world := WorldEnvironment.new()
	world.environment = env
	scene.add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-44.0, -30.0, 0.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	scene.add_child(sun)

	var camera := Camera3D.new()
	camera.position = Vector3(0.0, maxf(gap_length * 1.05, 420.0), road_center_z)
	camera.fov = 43.0
	camera.far = maxf(gap_length * 5.0, 2400.0)
	camera.current = true
	scene.add_child(camera)
	camera.look_at(Vector3(0.0, 0.0, road_center_z), Vector3.FORWARD)

	await process_frame
	await process_frame
	await create_timer(2.0).timeout
	var image := get_root().get_texture().get_image()
	var error := image.save_png("res://gapless_central_road_preview.png")
	if error != OK:
		push_error("Could not save gapless road preview")
		quit(1)
		return
	print("GAPLESS_ROAD_PREVIEW_SAVED")
	print("FRONT_CITY_BOUNDS=", front_bounds)
	print("BACK_CITY_BOUNDS=", back_bounds)
	print("ROAD_WIDTH=", ROAD_WIDTH, " ROAD_LENGTH=", road_length)
	print("GAPLESS_ROAD_PREVIEW_SUCCESS")
	quit(0)
