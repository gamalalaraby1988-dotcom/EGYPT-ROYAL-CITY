extends Node3D

## Procedural first-pass environment for EGYPT ROYAL CITY.
## All geometry is lightweight and generated at runtime; no external downloads required.

const CITY_SIZE := 220.0
const ROAD_WIDTH := 14.0
const ROAD_LENGTH := 190.0

func _ready() -> void:
	_build_sky()
	_build_lighting()
	_build_sea_and_ground()
	_build_roads()
	_build_sidewalks()
	_build_street_lights()
	_build_egyptian_columns()
	_build_rear_scenic_loop()
	print("EGYPT ROYAL CITY: starter environment ready")


func _material(color: Color, roughness: float = 0.9) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	return mat


func _mesh_instance(mesh: Mesh, material: Material, node_name: String, position: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = position
	return instance


func _build_sky() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.12, 0.42, 0.72)
	sky_material.sky_horizon_color = Color(0.72, 0.83, 0.91)
	sky_material.ground_bottom_color = Color(0.16, 0.20, 0.22)
	sky_material.ground_horizon_color = Color(0.58, 0.60, 0.57)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.78, 0.86)
	environment.ambient_light_energy = 0.65
	var world_environment := WorldEnvironment.new()
	world_environment.name = "CityEnvironment"
	world_environment.environment = environment
	add_child(world_environment)


func _build_lighting() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_color = Color(1.0, 0.91, 0.76)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)


func _build_sea_and_ground() -> void:
	var sea_mesh := PlaneMesh.new()
	sea_mesh.size = Vector2(620.0, 620.0)
	var sea := _mesh_instance(sea_mesh, _material(Color(0.025, 0.29, 0.43), 0.28), "Sea", Vector3(0.0, -1.1, 0.0))
	add_child(sea)

	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(CITY_SIZE, CITY_SIZE)
	var ground := _mesh_instance(ground_mesh, _material(Color(0.78, 0.68, 0.49)), "CitySandGround", Vector3(0.0, -0.45, 0.0))
	add_child(ground)


func _build_roads() -> void:
	var asphalt := _material(Color(0.105, 0.12, 0.135), 0.96)
	var road_mesh := BoxMesh.new()
	road_mesh.size = Vector3(ROAD_WIDTH, 0.16, ROAD_LENGTH)
	add_child(_mesh_instance(road_mesh, asphalt, "MainRoadNorthSouth", Vector3(0.0, -0.02, 0.0)))

	var cross_mesh := BoxMesh.new()
	cross_mesh.size = Vector3(ROAD_LENGTH, 0.16, ROAD_WIDTH)
	add_child(_mesh_instance(cross_mesh, asphalt, "MainRoadEastWest", Vector3(0.0, -0.015, 0.0)))

	var yellow := _material(Color(1.0, 0.78, 0.08), 0.72)
	for z in range(-84, 85, 12):
		_add_box("YellowRoadMark", Vector3(0.22, 0.025, 5.0), Vector3(0.0, 0.075, float(z)), yellow)
	for x in range(-84, 85, 12):
		_add_box("YellowRoadMark", Vector3(5.0, 0.025, 0.22), Vector3(float(x), 0.08, 0.0), yellow)


func _build_sidewalks() -> void:
	var curb := _material(Color(0.78, 0.75, 0.67))
	var pavement := _material(Color(0.62, 0.59, 0.52))
	for side in [-1.0, 1.0]:
		var offset: float = side * (ROAD_WIDTH * 0.5 + 2.0)
		_add_box("SidewalkNorthSouth", Vector3(4.0, 0.28, ROAD_LENGTH), Vector3(offset, 0.06, 0.0), pavement)
		_add_box("CurbNorthSouth", Vector3(0.22, 0.34, ROAD_LENGTH), Vector3(side * (ROAD_WIDTH * 0.5 + 0.12), 0.09, 0.0), curb)
		_add_box("SidewalkEastWest", Vector3(ROAD_LENGTH, 0.28, 4.0), Vector3(0.0, 0.06, offset), pavement)
		_add_box("CurbEastWest", Vector3(ROAD_LENGTH, 0.34, 0.22), Vector3(0.0, 0.09, side * (ROAD_WIDTH * 0.5 + 0.12)), curb)


func _build_street_lights() -> void:
	var pole_mat := _material(Color(0.12, 0.13, 0.15), 0.55)
	var gold_mat := _material(Color(0.72, 0.48, 0.16), 0.42)
	for side in [-1.0, 1.0]:
		for z in range(-72, 73, 36):
			var x: float = side * 10.5
			_add_cylinder("StreetLightPole", 0.14, 6.0, Vector3(x, 3.0, float(z)), pole_mat)
			_add_box("StreetLightArm", Vector3(1.5, 0.12, 0.12), Vector3(x - side * 0.65, 5.8, float(z)), gold_mat)
			_add_box("StreetLightFixture", Vector3(0.7, 0.18, 0.38), Vector3(x - side * 1.35, 5.65, float(z)), _material(Color(1.0, 0.88, 0.56), 0.3))


func _build_egyptian_columns() -> void:
	var stone := _material(Color(0.83, 0.75, 0.58))
	var capital := _material(Color(0.72, 0.49, 0.19), 0.5)
	for side in [-1.0, 1.0]:
		for z in range(-60, 61, 30):
			var x: float = side * 18.0
			_add_cylinder("EgyptianStreetColumn", 0.72, 5.5, Vector3(x, 2.75, float(z)), stone, 12)
			_add_cylinder("ColumnGoldenCapital", 0.95, 0.45, Vector3(x, 5.55, float(z)), capital, 12)


func _add_box(node_name: String, size: Vector3, position: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	add_child(_mesh_instance(mesh, material, node_name, position))


func _add_cylinder(node_name: String, radius: float, height: float, position: Vector3, material: Material, radial_segments: int = 12) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = radial_segments
	add_child(_mesh_instance(mesh, material, node_name, position))


## Rear scenic ring road and elevated panorama deck.
func _build_rear_scenic_loop() -> void:
	var center_z := -285.0
	var radius := 76.0
	var road_width := 12.0
	var segments := 48
	var segment_length := (TAU * radius / float(segments)) + 0.65
	var asphalt := _material(Color(0.105, 0.12, 0.135), 0.96)
	var lane_yellow := _material(Color(1.0, 0.76, 0.08), 0.68)
	var edge_white := _material(Color(0.88, 0.86, 0.78), 0.72)
	var road_mesh := BoxMesh.new()
	road_mesh.size = Vector3(segment_length, 0.18, road_width)

	for index in range(segments):
		var angle := TAU * float(index) / float(segments)
		var point := Vector3(sin(angle) * radius, 0.0, center_z + cos(angle) * radius)
		var road := _mesh_instance(road_mesh, asphalt, "RearScenicLoopRoad", point + Vector3(0.0, -0.015, 0.0))
		road.rotation.y = angle
		add_child(road)

		# Short center dashes keep the circular route readable without a median.
		if index % 2 == 0:
			var dash_mesh := BoxMesh.new()
			dash_mesh.size = Vector3(segment_length * 0.42, 0.035, 0.22)
			var dash := _mesh_instance(dash_mesh, lane_yellow, "RearLoopCenterDash", point + Vector3(0.0, 0.095, 0.0))
			dash.rotation.y = angle
			add_child(dash)

		# Fine pale edge lines define both sides of the asphalt.
		for edge_side in [-1.0, 1.0]:
			var edge_point := Vector3(sin(angle) * radius, 0.0, center_z + cos(angle) * radius)
			var edge_mesh := BoxMesh.new()
			edge_mesh.size = Vector3(segment_length * 0.92, 0.025, 0.16)
			var edge := _mesh_instance(edge_mesh, edge_white, "RearLoopRoadEdge", edge_point + Vector3(0.0, 0.09, edge_side * (road_width * 0.5 - 0.55)))
			edge.rotation.y = angle
			add_child(edge)

	# A landscaped circular island holds the raised viewing terrace.
	var stone := _material(Color(0.78, 0.70, 0.55), 0.82)
	var light_stone := _material(Color(0.91, 0.85, 0.72), 0.76)
	var gold := _material(Color(0.72, 0.48, 0.16), 0.42)
	var island_mesh := CylinderMesh.new()
	island_mesh.top_radius = 29.0
	island_mesh.bottom_radius = 30.0
	island_mesh.height = 0.7
	island_mesh.radial_segments = 64
	add_child(_mesh_instance(island_mesh, stone, "PanoramaIslandBase", Vector3(0.0, 0.12, center_z)))

	var lower_deck := CylinderMesh.new()
	lower_deck.top_radius = 23.0
	lower_deck.bottom_radius = 24.0
	lower_deck.height = 0.55
	lower_deck.radial_segments = 64
	add_child(_mesh_instance(lower_deck, light_stone, "PanoramaViewingDeck", Vector3(0.0, 0.72, center_z)))

	var upper_deck := CylinderMesh.new()
	upper_deck.top_radius = 18.0
	upper_deck.bottom_radius = 18.5
	upper_deck.height = 0.35
	upper_deck.radial_segments = 64
	add_child(_mesh_instance(upper_deck, stone, "PanoramaUpperTerrace", Vector3(0.0, 1.16, center_z)))

	# Gold balustrade posts and rails frame the view while keeping the skyline open.
	for index in range(20):
		var angle := TAU * float(index) / 20.0
		var post_position := Vector3(sin(angle) * 17.0, 2.45, center_z + cos(angle) * 17.0)
		_add_cylinder("PanoramaGoldBalustradePost", 0.16, 2.15, post_position, gold, 10)
		var rail_mesh := BoxMesh.new()
		rail_mesh.size = Vector3(5.35, 0.16, 0.16)
		var rail_angle := angle + TAU * 0.5 / 20.0
		var rail_position := Vector3(sin(rail_angle) * 17.0, 3.35, center_z + cos(rail_angle) * 17.0)
		var rail := _mesh_instance(rail_mesh, gold, "PanoramaGoldTopRail", rail_position)
		rail.rotation.y = rail_angle
		add_child(rail)

	# Broad stone promenade links the deck to the city-facing side of the loop.
	var promenade_mesh := BoxMesh.new()
	promenade_mesh.size = Vector3(5.0, 0.24, 56.0)
	add_child(_mesh_instance(promenade_mesh, light_stone, "PanoramaAccessPromenade", Vector3(0.0, 0.18, center_z + 42.0)))

	var sign := Label3D.new()
	sign.name = "PanoramaViewSign"
	sign.text = "PANORAMA VIEW"
	sign.font_size = 48
	sign.pixel_size = 0.012
	sign.modulate = Color(0.88, 0.68, 0.32)
	sign.position = Vector3(0.0, 4.0, center_z - 2.0)
	add_child(sign)

	print("REAR_SCENIC_LOOP_READY radius=", radius, " platform=raised panorama deck")
