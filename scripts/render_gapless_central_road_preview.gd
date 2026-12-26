extends SceneTree

const CITY_SCENE := preload("res://assets/models/city/downtown_district.glb")
const ROUNDABOUT_SCENE := preload("res://assets/models/roundabout/roundabout.glb")
const CITY_SCALE := 0.85
const BACK_CITY_OFFSET := -570.0
const ROAD_WIDTH := 120.0
const ROAD_THICKNESS := 0.12
const ROUNDABOUT_SCALE := 1.8
const MEDIAN_WIDTH := 8.0
const LANE_WIDTH := 28.0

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

func _add_box(root: Node3D, name: String, size: Vector3, position: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var item := MeshInstance3D.new()
	item.name = name
	item.mesh = mesh
	item.material_override = material
	item.position = position
	root.add_child(item)

func _add_tree(root: Node3D, z: float, x: float, bark: Material, foliage: Material) -> void:
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.24
	trunk_mesh.bottom_radius = 0.34
	trunk_mesh.height = 3.4
	var trunk := MeshInstance3D.new()
	trunk.name = "MedianTree_Trunk_Preview"
	trunk.mesh = trunk_mesh
	trunk.material_override = bark
	trunk.position = Vector3(x, 1.82, z)
	root.add_child(trunk)

	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 1.65
	crown_mesh.height = 3.3
	var crown := MeshInstance3D.new()
	crown.name = "MedianTree_Canopy_Preview"
	crown.mesh = crown_mesh
	crown.material_override = foliage
	crown.position = Vector3(x, 4.35, z)
	root.add_child(crown)

func _add_light(root: Node3D, z: float, x: float, pole_material: Material, lamp_material: Material) -> void:
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.075
	pole_mesh.bottom_radius = 0.12
	pole_mesh.height = 7.2
	var pole := MeshInstance3D.new()
	pole.name = "MedianStreetLight_Pole_Preview"
	pole.mesh = pole_mesh
	pole.material_override = pole_material
	pole.position = Vector3(x, 3.7, z)
	root.add_child(pole)

	var arm := BoxMesh.new()
	arm.size = Vector3(1.6, 0.10, 0.12)
	var arm_item := MeshInstance3D.new()
	arm_item.name = "MedianStreetLight_Arm_Preview"
	arm_item.mesh = arm
	arm_item.material_override = pole_material
	arm_item.position = Vector3(x + 0.72, 7.15, z)
	root.add_child(arm_item)

	var lamp := BoxMesh.new()
	lamp.size = Vector3(0.65, 0.16, 0.32)
	var lamp_item := MeshInstance3D.new()
	lamp_item.name = "MedianStreetLight_Lamp_Preview"
	lamp_item.mesh = lamp
	lamp_item.material_override = lamp_material
	lamp_item.position = Vector3(x + 1.35, 7.02, z)
	root.add_child(lamp_item)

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

	var apron_mesh := CylinderMesh.new()
	apron_mesh.top_radius = 30.0
	apron_mesh.bottom_radius = 30.0
	apron_mesh.height = ROAD_THICKNESS
	apron_mesh.radial_segments = 96
	var apron := MeshInstance3D.new()
	apron.name = "Roundabout_Seamless_Asphalt_Apron"
	apron.mesh = apron_mesh
	apron.material_override = asphalt
	apron.position = Vector3(0.0, 0.03, center_z)
	root.add_child(apron)

	# Central raised landscaped island: two 2-lane carriageways, one each way.
	var paving := _material(Color(0.58, 0.57, 0.52), 0.9)
	var curb := _material(Color(0.72, 0.70, 0.63), 0.86)
	var soil := _material(Color(0.20, 0.16, 0.10), 1.0)
	var bark := _material(Color(0.25, 0.16, 0.09), 1.0)
	var foliage := _material(Color(0.16, 0.34, 0.17), 0.95)
	var pole := _material(Color(0.40, 0.43, 0.44), 0.7)
	var lamp := _material(Color(1.0, 0.88, 0.58), 0.45)

	var island_length := maxf(0.0, length - 12.0)
	_add_box(root, "CentralMedian_Paving_Preview", Vector3(MEDIAN_WIDTH, 0.28, island_length), Vector3(0.0, 0.19, center_z), paving)
	_add_box(root, "CentralMedian_PlanterBed_Preview", Vector3(MEDIAN_WIDTH - 1.0, 0.12, island_length - 2.0), Vector3(0.0, 0.39, center_z), soil)
	for side in [-1.0, 1.0]:
		_add_box(root, "CentralMedian_Curb_Preview", Vector3(0.32, 0.42, island_length), Vector3(side * (MEDIAN_WIDTH * 0.5 - 0.16), 0.28, center_z), curb)

	# Dashed white lane dividers; yellow outer edge lines.
	var white := _material(Color(0.91, 0.91, 0.86), 0.75)
	var yellow := _material(Color(1.0, 0.76, 0.06), 0.72)
	var half_gap := length * 0.5
	var roundabout_clearance := 34.0
	for side in [-1.0, 1.0]:
		var lane_x := side * (MEDIAN_WIDTH * 0.5 + LANE_WIDTH)
		var edge_x := side * (ROAD_WIDTH * 0.5 - 1.2)
		_add_box(root, "YellowOuterRoadEdge", Vector3(0.22, 0.025, length), Vector3(edge_x, 0.105, center_z), yellow)
		var segment_length := maxf(0.0, half_gap - roundabout_clearance)
		if segment_length < 5.0:
			continue
		for direction in [-1.0, 1.0]:
			var segment_center: float = center_z + direction * (roundabout_clearance + segment_length * 0.5)
			for offset in range(0, int(segment_length), 16):
				var dash := BoxMesh.new()
				dash.size = Vector3(0.20, 0.025, 6.0)
				var mark := MeshInstance3D.new()
				mark.name = "WhiteLaneDivider"
				mark.mesh = dash
				mark.material_override = white
				mark.position = Vector3(lane_x, 0.105, segment_center - direction * segment_length * 0.5 + direction * float(offset))
				root.add_child(mark)

	# Trees and lights are preview proxies pending isolation of complete source assets.
	var z := center_z - island_length * 0.5 + 13.0
	var index := 0
	while z < center_z + island_length * 0.5 - 8.0:
		_add_tree(root, z, 0.0, bark, foliage)
		if index % 2 == 0:
			_add_light(root, z + 9.0, 0.0, pole, lamp)
		z += 26.0
		index += 1

func _render() -> void:
	var scene := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Node3D
	get_root().add_child(scene)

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
